ARG BASE_IMAGE=debian:trixie-slim

FROM ${BASE_IMAGE} AS base
ARG USE_GIT_BRANCH=v0.25.3

ENV CC="ccache gcc" \
    CXX="ccache g++" \
    CCACHE_DIR=/ccache

# build toolchain
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && \
    apt-get -y install meson \
        g++ \
        ccache \
        git

# libraries needed for building
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && \
    apt-get -y install \
        libfmt-dev \
        libpcre2-dev \
        libmad0-dev \
        libmpg123-dev \
        libid3tag0-dev \
        libflac-dev \
        libvorbis-dev \
        libopus-dev \
        libogg-dev \
        libadplug-dev \
        libaudiofile-dev \
        libsndfile1-dev \
        libfaad-dev \
        libfluidsynth-dev \
        libgme-dev \
        libmikmod-dev \
        libmodplug-dev \
        libmpcdec-dev \
        libwavpack-dev \
        libwildmidi-dev \
        libsidplay2-dev \
        libsidutils-dev \
        libresid-builder-dev \
        libavcodec-dev \
        libavformat-dev \
        libmp3lame-dev \
        libtwolame-dev \
        libshine-dev \
        libsamplerate0-dev \
        libsoxr-dev \
        libbz2-dev \
        libcdio-paranoia-dev \
        libiso9660-dev \
        libmms-dev \
        libzzip-dev \
        libcurl4-gnutls-dev \
        libyajl-dev \
        libexpat-dev \
        libasound2-dev \
        libao-dev \
        libjack-jackd2-dev \
        libopenal-dev \
        libpulse-dev \
        libshout3-dev \
        libsndio-dev \
        libmpdclient-dev \
        libnfs-dev \
        libupnp-dev \
        libavahi-client-dev \
        libsqlite3-dev \
        libsystemd-dev \
        libgtest-dev \
        libboost-dev \
        libicu-dev \
        libchromaprint-dev \
        libgcrypt20-dev

RUN mkdir -p /source /app/bin
WORKDIR /source
RUN git clone --depth 1 --branch ${USE_GIT_BRANCH} https://github.com/GioF71/MPD.git
WORKDIR /source/MPD
RUN --mount=type=cache,target=/ccache,sharing=locked \
    meson setup . output/release --buildtype=release -Db_ndebug=false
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
        libaudiofile-dev && \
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
