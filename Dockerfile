ARG BASE_IMAGE=debian:trixie-slim

FROM ${BASE_IMAGE} AS base
ARG USE_GIT_BRANCH=v0.25.3

# Enable deb-src entries (both deb822 and legacy APT formats) so that
# apt-get build-dep can fetch MPD's distribution build dependencies.
RUN if ls /etc/apt/sources.list.d/*.sources >/dev/null 2>&1; then \
        sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/*.sources; \
    fi; \
    if [ -f /etc/apt/sources.list ]; then \
        sed -i 's/^deb /deb-src /' /etc/apt/sources.list; \
    fi

# Install build tools plus the base distribution's MPD Build-Depends.
# Extra optional codecs not enabled by Debian's mpd package:
RUN apt-get update \
 && apt-get -y install --no-install-recommends \
    ca-certificates \
    git \
    g++ \
    meson \
    libaudiofile-dev \
    libgcrypt20-dev \
    libtwolame-dev \
 && apt-get -y build-dep --no-install-recommends mpd \
 && rm -rf /var/lib/apt/lists/*

RUN mkdir /source
WORKDIR /source
RUN git clone https://github.com/GioF71/MPD.git --branch ${USE_GIT_BRANCH}
WORKDIR /source/MPD
# ARMv5/armel has no 64-bit atomics; MPD uses std::atomic<FloatDuration>,
# so explicitly link libatomic (harmless on architectures that don't need it).
RUN meson setup . output/release --buildtype=release -Db_ndebug=false -Dcpp_link_args=-latomic
RUN ninja -C output/release
RUN mkdir -p /app/bin
RUN cp /source/MPD/output/release/mpd /app/bin/mpd
RUN git checkout ${USE_GIT_BRANCH}-ups
RUN ninja -C output/release
RUN cp /source/MPD/output/release/mpd /app/bin/mpd-ups

FROM ${BASE_IMAGE} AS intermediate

RUN apt-get update

# install upstream mpd, for dependencies
RUN apt-get -y install mpd --no-install-recommends

RUN apt-get install -y --no-install-recommends libsidplay2 \
    libsidutils0 \
    libresid-builder-dev \
    libaudiofile-dev \
    libatomic1

RUN apt-get -y autoremove
RUN rm -rf /var/lib/apt/lists/*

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
