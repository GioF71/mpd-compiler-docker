# Build Notes & Performance TODO

This file tracks why GitHub Actions builds are slow and the planned
incremental improvements. Resume from the checklist below on another machine.

## Current behavior

Workflow: `.github/workflows/docker-multi-arch.yml`

- Triggered only on `release/*`, `main/*`, `devel/*`, `feature/*`, `daily/*` tags.
- Runs a single `ubuntu-latest` job with matrix `base: ["trixie"]`.
- `.github/scripts/prepare-docker-build.sh` selects these build platforms for
  `trixie`:

  ```text
  linux/amd64
  linux/arm64/v8
  linux/arm/v7
  ```

- All platforms are built in one `docker/build-push-action` invocation with
  `docker/setup-qemu-action` enabled.
- `Dockerfile` builds MPD twice from source (`mpd` and `mpd-ups`) in the `base`
  stage:
  - `apt-get update` + installs ~60 build dependencies
  - full `git clone` of `https://github.com/GioF71/MPD.git`
  - `meson setup` + `ninja` for `v0.25.2`
  - `git checkout v0.25.2-ups` + second `ninja`
- Final image is assembled from `base` and `intermediate` stages, ending in
  `FROM scratch`.

## Why it is slow on GitHub Actions

1. **QEMU emulation for `linux/arm/v7`**
   - `linux/amd64` and `linux/arm64/v8` build natively; `arm/v7` compiles C++
     under `qemu-user`.
   - C++ compilation under QEMU is typically 10–30× slower than native.
   - `linux/arm/v6` and `linux/arm/v5` were previously the slowest platforms
     and have been dropped.
2. **No build cache between runs**
   - GitHub-hosted runners are ephemeral.
   - `docker/build-push-action` has no `cache-from` / `cache-to`.
   - Every tag push rebuilds apt dependencies, clones MPD, and runs both
     `ninja` builds from scratch for every platform.
   - The workflow only triggers on tags, so there are no warm cache runs.
3. **Single job / single runner**
   - All five platform builds share one runner and its CPU/memory.
   - The matrix only has one `base` entry, so there is no per-platform
     parallelism across runners.
4. **Dockerfile is not build-optimized**
   - `git clone` is not shallow (`--depth 1`).
   - No BuildKit apt cache mount.
   - No `ccache`.
   - Both MPD builds are in the same sequence; a failure in the second build
     throws away the work for the next run.

## TODO / Incremental Plan

### Step 1 — Split into a per-platform matrix with native runners (done)

Goal: stop using QEMU for `amd64` and `arm64`, and give each platform its own
runner.

- [x] Convert the `release` job to a platform matrix, for example:

  ```yaml
  strategy:
    fail-fast: false
    matrix:
      include:
        - platform: linux/amd64
          runner: ubuntu-latest
        - platform: linux/arm64/v8
          runner: ubuntu-24.04-arm
        - platform: linux/arm/v7
          runner: ubuntu-latest   # QEMU
  ```

- [x] Set up QEMU only for the QEMU-based legs (or keep it for now; it only
  needs to run on the legs that need emulation).
- [x] Push each platform build under a temporary per-platform tag, e.g.
  `giof71/mpd-compiler:trixie-amd64`, `...:trixie-arm64`, etc.
  - Do **not** push single-platform builds directly to the final multi-arch
    tags, or each platform overwrites the previous manifest.
- [x] Add a final `merge` job (`needs:` the platform matrix) that combines the
  platform images into the final tags using:
  `docker buildx imagetools create -t <final-tag> <platform-tag-1> <platform-tag-2> ...`
- [x] Keep labels/config identical across merged images so the final manifest
  points to the right per-platform digests.
- [x] Verify final tags still include `:trixie`, `:trixie-slim`, `:latest`,
  `:stable`, and the versioned tags emitted by `prepare-docker-build.sh`.

### Step 2 — Add GitHub Actions build cache

- [x] Add Buildx cache to the build step:

  ```yaml
  cache-from: type=gha,scope=${{ matrix.platform_tag }}
  cache-to: type=gha,mode=max,scope=${{ matrix.platform_tag }}
  ```

- [x] Be careful with caching the `git clone` / source layer: a cached clone
  layer could serve stale MPD source after the branch advances. Either pin/cache
  key it via the build arg/version or split clone from build carefully.
- [ ] Consider a cache-warming workflow on `main` so tag builds start warm.

### Step 3 — Deal with legacy ARM platforms (done)

- [x] Decide whether `linux/arm/v5` and `linux/arm/v6` are still needed
  (they are the slowest QEMU builds).
- [ ] If still needed, evaluate cross-compiling `arm/v7` / `arm/v6` / `arm/v5`
  on native runners instead of compiling under QEMU.
- [x] Otherwise remove or move them to an optional/manual workflow.
  - `linux/arm/v5` and `linux/arm/v6` were removed from the workflow,
    prepare script, local build helpers, and prebuilt update script.

### Step 4 — Optimize the Dockerfile (done)

- [x] Make the MPD clone shallow and pinned to the target version:
  `git clone --depth 1 --branch ...`
- [x] Add BuildKit apt cache mounts for `apt-get` layers, e.g.
  `--mount=type=cache,target=/var/cache/apt,sharing=locked`.
- [x] Add `ccache` and wire it into the Meson build, mounted at a cache dir.
- [x] Reuse the existing build directory across `mpd` and `mpd-ups` (already
  done) and consider splitting long `RUN` steps for clearer failures/caching.
- [x] Clean up apt lists where appropriate without hurting layer reuse.

## Quick verification checklist after changes

- [ ] `release/...` tag produces all expected tags on Docker Hub.
- [ ] `docker manifest inspect giof71/mpd-compiler:<tag>` lists all intended
  platforms.
- [ ] Test a pull/run on `amd64` and `arm64` (or inspect the manifest).
- [ ] Compare Actions run duration before/after and note which job dominates.

## Related files

- `.github/workflows/docker-multi-arch.yml` — build workflow
- `.github/scripts/prepare-docker-build.sh` — computes platforms, base image,
  and tags
- `Dockerfile` — multi-stage MPD source build
- `build.sh` — local single-platform build helper
- `local-build-and-push-*.sh` — local per-arch build/push helpers
- `assets/precompiled/` — prebuilt binaries checked into the repo
