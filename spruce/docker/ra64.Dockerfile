# ra64: universal, a133p, h700, pixel2 and rgds.
# The libraries that only pixel2 and rgds have come from Ubuntu 24.04, whose
# versions those devices match. They are opened at run time, not linked.
FROM ubuntu:24.04 AS optional

ENV DEBIAN_FRONTEND=noninteractive

RUN dpkg --add-architecture arm64 && \
    rm -f /etc/apt/sources.list.d/* && \
    echo "deb [arch=amd64] http://archive.ubuntu.com/ubuntu noble main universe" > /etc/apt/sources.list && \
    echo "deb [arch=arm64] http://ports.ubuntu.com/ubuntu-ports noble main universe" >> /etc/apt/sources.list && \
    apt-get update && \
    mkdir /debs /optional && cd /debs && \
    apt-get download \
        libwayland-dev:arm64 libwayland-client0:arm64 libwayland-cursor0:arm64 \
        libwayland-egl1:arm64 libxkbcommon-dev:arm64 libxkbcommon0:arm64 \
        libgbm-dev:arm64 libgbm1:arm64 libdrm-dev:arm64 libdrm2:arm64 \
        libpulse-dev:arm64 libpulse0:arm64 libpipewire-0.3-dev:arm64 \
        libpipewire-0.3-0t64:arm64 libspa-0.2-dev:arm64 libdecor-0-dev:arm64 && \
    for deb in *.deb; do dpkg -x "$deb" /optional; done

# Ubuntu 20.04 on purpose: its glibc 2.31 is the newest the others can load.
FROM ubuntu:20.04

ENV DEBIAN_FRONTEND=noninteractive

# Configure multiarch for arm64 cross-compilation
RUN dpkg --add-architecture arm64 && \
    sed -i 's/^deb http/deb [arch=amd64] http/g' /etc/apt/sources.list && \
    echo "deb [arch=arm64] http://ports.ubuntu.com/ubuntu-ports focal main restricted universe multiverse" >> /etc/apt/sources.list && \
    echo "deb [arch=arm64] http://ports.ubuntu.com/ubuntu-ports focal-updates main restricted universe multiverse" >> /etc/apt/sources.list && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
    build-essential \
    gcc-aarch64-linux-gnu \
    g++-aarch64-linux-gnu \
    pkg-config \
    git \
    ca-certificates \
    python3 \
    libsdl2-dev:arm64 \
    libasound2-dev:arm64 \
    libfreetype6-dev:arm64 \
    libgles2-mesa-dev:arm64 \
    libegl1-mesa-dev:arm64 \
    libudev-dev:arm64 \
    libvulkan-dev:arm64 \
    kmod \
    && rm -rf /var/lib/apt/lists/*

COPY --from=optional /optional /opt/optional
