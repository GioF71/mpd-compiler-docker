ARG BASE_IMAGE=debian:trixie-slim

FROM ${BASE_IMAGE} AS base
ARG USE_GIT_BRANCH=v0.25.3

ENV CC="ccache gcc" \
    CXX="ccache g++" \
    CCACHE_DIR=/ccache

# Enable deb-src entries (both deb822 and legacy APT formats) so that
# apt-get build-dep can fetch MPD's distribution build dependencies.
RUN if ls /etc/apt/sources.list.d/*.sources >/dev/null 2>&1; then \
        sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/*.sources; \
    fi; \
    if [ -f /etc/apt/sources.list ]; then \
        sed -i 's/^deb /deb-src /' /etc/apt/sources.list; \
    fi

# build toolchain
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && \
    apt-get -y install --no-install-recommends \
        ca-certificates \
        meson \
        g++ \
        ccache \
        git

# Install the base distribution's MPD Build-Depends.
# Extra optional codecs not enabled by Debian's mpd package:
# libaudiofile, libgcrypt, libtwolame.
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && \
    apt-get -y install --no-install-recommends \
        libaudiofile-dev \
        libgcrypt20-dev \
        libtwolame-dev && \
    apt-get -y build-dep --no-install-recommends mpd

RUN mkdir -p /source /app/bin
WORKDIR /source
RUN git clone --depth 1 --branch ${USE_GIT_BRANCH} https://github.com/GioF71/MPD.git
WORKDIR /source/MPD
# ARMv5/armel has no 64-bit atomics; MPD uses std::atomic<FloatDuration>,
# so explicitly link libatomic (harmless on architectures that don't need it).
RUN --mount=type=cache,target=/ccache,sharing=locked \
    meson setup . output/release --buildtype=release -Db_ndebug=false -Dcpp_link_args=-latomic
RUN --mount=type=cache,target=/ccache,sharing=locked \
    ninja -C output/release
RUN cp /source/MPD/output/release/mpd /app/bin/mpd
RUN git fetch --depth 1 origin ${USE_GIT_BRANCH}-ups && git checkout FETCH_HEAD
RUN --mount=type=cache,target=/ccache,sharing=locked \
    ninja -C output/release
RUN cp /source/MPD/output/release/mpd /app/bin/mpd-ups

FROM ${BASE_IMAGE} AS intermediate

# install upstream mpd, for dependencies
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && \
    apt-get -y install mpd --no-install-recommends && \
    apt-get install -y --no-install-recommends libsidplay2 \
        libsidutils0 \
        libresid-builder-dev \
        libaudiofile-dev \
        libatomic1 && \
    apt-get -y autoremove && \
    rm -rf /var/lib/apt/lists/*

RUN mkdir /app/bin/compiled -p

COPY --from=base /app/bin/mpd* /app/bin/compiled/

FROM scratch
COPY --from=intermediate / /

LABEL maintainer="GioF71"
LABEL source="https://github.com/GioF71/mpd-compiler-docker"

RUN mkdir -p /app/conf
RUN echo "yes" > /app/conf/integer_upsampling_support.txt
RUN echo "/app/bin/compiled/mpd" > /app/conf/mpd-compiled-path.txt
RUN echo "/app/bin/compiled/mpd-ups" > /app/conf/mpd-compiled-ups-path.txt

# there is not a lot to see here, this is a base image
# so I am setting bash as the entrypoint
ENTRYPOINT [ "/bin/bash" ]
