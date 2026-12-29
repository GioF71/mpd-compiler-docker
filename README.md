# mpd-compiler-docker

Builds mpd from source code, specifically [this fork of MPD](https://github.com/gioF71/MPD).
Can be used as base for other container images.

## Reference

This repo creates builds for [MPD](https://musicpd.org/).

## Links

Source code on [GitHub](https://github.com/GioF71/mpd-compiler-docker)
Images on [DockerHub](https://hub.docker.com/r/giof71/mpd-compiler)

## News

Current builds use version 0.25.3.
Due to a mistake, a version with mpd 0.24.4 was never released. When I intended to release an image with version 0.24.4, a build with 0.24.3 would be contained in such images instead.
The issue had reflected itself on the [mpd-alsa-docker](https://github.com/GioF71/mpd-alsa-docker) images as well.
Now the issue is hopefully fixed with the upgrade to version 0.24.5.
Apologies for the inconvenience.

## Usage

Compiled binaries are available at the directory `/app/bin`. You will find that this directory include two files, `mpd` and `mpd-ups`.
The latter is a patched version, which will support a new configuration parameter named `integer_upsampling` for alsa outputs. If set to `yes` and if `allowed_formats` is set, this configuration will choose the first format which is an integer multiple of the currently playing audio file.
Example for `allowed_formats`: `"352800:*:* 384000:*:* *:dsd:*"`. Using this configuration, 44.1kHz will be upsampled to 352.8kHz and 48kHz will be upsampled to 384kHz.
This image is used by the [mpd-alsa-docker](https://github.com/GioF71/mpd-alsa-docker) repo. Using that it should be easy to adopt this patched version of mpd.

## Download compiled binaries

Run the following in order to copy the compiled binaries from the image in the current directory:

```text
docker run --rm --user $(id -u):$(id -g) -v "$(pwd)":/output --entrypoint cp giof71/mpd-compiler /app/bin/compiled/mpd /output/mpd.0.25.3
docker run --rm --user $(id -u):$(id -g) -v "$(pwd)":/output --entrypoint cp giof71/mpd-compiler /app/bin/compiled/mpd-ups /output/mpd.0.25.1.ups
```

Dependencies will be needed in order to run the binaries. The latest images use trixie, so these binaries will (should) work on debian trixie easily.

## Disclaimer

This is not supported by the [MPD](https://musicpd.org/) project. Use this patched version at your own risk.

## Change History

See the following table for changes starting from 2023-07-20.

Date|Major Changes
:---|:---
2026-12-29|Restore linux/arm/v5 build (v6 was redundant anyway)
2026-12-27|Drop linux/arm/v5 and linux/arm/v6 builds
2026-12-13|Bump to latest mpd version (see issue [#101](https://github.com/GioF71/mpd-compiler-docker/issues/101))
2026-12-06|Bump to latest mpd version (see issue [#99](https://github.com/GioF71/mpd-compiler-docker/issues/99))
2026-11-12|Bump to latest mpd version (see issue [#97](https://github.com/GioF71/mpd-compiler-docker/issues/97))
2026-10-31|Bump to latest mpd version (see issue [#95](https://github.com/GioF71/mpd-compiler-docker/issues/95))
2026-10-24|Bump to latest mpd version (see issue [#93](https://github.com/GioF71/mpd-compiler-docker/issues/93))
2026-10-18|Bump to latest mpd version (see issue [#91](https://github.com/GioF71/mpd-compiler-docker/issues/91))
2026-08-25|Bump to latest mpd version (see issue [#88](https://github.com/GioF71/mpd-compiler-docker/issues/88))
2026-07-20|Update github actions (see issue [#86](https://github.com/GioF71/mpd-compiler-docker/issues/86))
2026-07-20|Bump to latest mpd version (see issue [#84](https://github.com/GioF71/mpd-compiler-docker/issues/84))
2026-06-01|Bump to debian trixie
2026-05-16|Bump to latest mpd version (see issue [#77](https://github.com/GioF71/mpd-compiler-docker/issues/77))
2026-05-09|Bump to latest mpd version (see issue [#75](https://github.com/GioF71/mpd-compiler-docker/issues/75))
2026-04-08|Bump to latest mpd version (see issue [#73](https://github.com/GioF71/mpd-compiler-docker/issues/73))
2026-02-01|Bump to latest mpd version (see issue [#71](https://github.com/GioF71/mpd-compiler-docker/issues/71))
2025-10-22|Bump to latest mpd version (see issue [#69](https://github.com/GioF71/mpd-compiler-docker/issues/69))
2025-08-03|Remove wrong reference to 0.24.3
2025-08-02|Restore GitHub workflow
2025-08-02|Bump to latest mpd version
2025-06-15|Add support for linux/arm/v6 (see issue [#63](https://github.com/GioF71/mpd-compiler-docker/issues/63))
2025-05-27|Bump to latest mpd version (see issue [#61](https://github.com/GioF71/mpd-compiler-docker/issues/61))
2025-05-08|Build in release mode
2025-05-08|Avoid apt-get upgrade
2025-05-08|Remove non-lts ubuntu base images
2025-05-08|Sort debian versions in build.sh
2025-04-13|Bump to latest mpd version (see issue [#58](https://github.com/GioF71/mpd-compiler-docker/issues/58))
2025-03-27|Bump to latest mpd version (see issue [#56](https://github.com/GioF71/mpd-compiler-docker/issues/56))
2025-03-23|Bump to latest mpd version (see issue [#54](https://github.com/GioF71/mpd-compiler-docker/issues/54))
2025-02-07|Bump to latest mpd version (see issue [#50](https://github.com/GioF71/mpd-compiler-docker/issues/50))
2024-12-27|Bump to latest mpd version (see issue [#48](https://github.com/GioF71/mpd-compiler-docker/issues/48))
2024-06-13|Add support for noble (see issue [#46](https://github.com/GioF71/mpd-compiler-docker/issues/46))
2023-12-22|Dropped lunar builds (see issue [#44](https://github.com/GioF71/mpd-compiler-docker/issues/44))
2023-12-22|Bump to latest mpd version (see issue [#42](https://github.com/GioF71/mpd-compiler-docker/issues/42))
2023-10-11|Add support for mantic (see issue [#39](https://github.com/GioF71/mpd-compiler-docker/issues/39))
2023-10-10|Unified github workflow (see issue [#36](https://github.com/GioF71/mpd-compiler-docker/issues/36))
2023-10-10|Bump to latest mpd version (see issue [#37](https://github.com/GioF71/mpd-compiler-docker/issues/37))
2023-08-29|Debian builds for arm/v5 instead of v6 (see issue [#34](https://github.com/GioF71/mpd-compiler-docker/issues/34))
2023-07-21|Slim down image size, fix workflow warnings
2023-07-20|Apt install commands optimization (see issue [#31](https://github.com/GioF71/mpd-compiler-docker/issues/31))
2023-07-20|Dropped `bullseye` and `jammy` builds (see issue [#29](https://github.com/GioF71/mpd-compiler-docker/issues/29))
