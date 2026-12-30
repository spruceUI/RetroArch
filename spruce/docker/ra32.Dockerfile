# ra32: universal, h700 and a30, with the A30's toolchain. Its glibc 2.23 is
# the oldest among them. SDL2, EGL, GLES and udev headers come from Ubuntu 20.04:
# the A30's SDL2 is newer than the others', and it has neither GLES3 nor udev.
FROM ubuntu:20.04 AS headers

ENV DEBIAN_FRONTEND=noninteractive

RUN dpkg --add-architecture armhf && \
    sed -i 's/^deb http/deb [arch=amd64] http/g' /etc/apt/sources.list && \
    echo "deb [arch=armhf] http://ports.ubuntu.com/ubuntu-ports focal main universe" >> /etc/apt/sources.list && \
    echo "deb [arch=armhf] http://ports.ubuntu.com/ubuntu-ports focal-updates main universe" >> /etc/apt/sources.list && \
    apt-get update && \
    mkdir /debs /optional && cd /debs && \
    apt-get download libsdl2-dev:armhf libudev-dev:armhf libudev1:armhf \
        libegl-dev:armhf libegl1:armhf libgles-dev:armhf libgles2:armhf && \
    for deb in *.deb; do dpkg -x "$deb" /optional; done

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Basic build tools (no cross-compiler from apt — we use the A30 buildroot toolchain)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    build-essential \
    pkg-config \
    git \
    ca-certificates \
    python3 \
    wget \
    && rm -rf /var/lib/apt/lists/*

# Install A30 buildroot toolchain
# GCC 13.2.0, glibc 2.23 sysroot, Mali fbdev EGL/GLES2, SDL2 2.28.5
RUN wget -q -O /tmp/a30.tar.gz https://github.com/steward-fu/website/releases/download/miyoo-a30/a30_toolchain-v1.0.tar.gz && \
    echo "f8821f4a0ae894c5d5bb7ba9c0bb249e95040a3ba1df8d69fbff4266c2706a6d  /tmp/a30.tar.gz" | sha256sum -c - && \
    tar xzf /tmp/a30.tar.gz -C /opt && rm /tmp/a30.tar.gz

# Create toolchain wrapper scripts (buildroot wrappers weren't included in tarball)
# The .br_real binaries need --sysroot passed explicitly
# rm -f first: tarball may contain symlinks that would redirect the write
RUN SYSROOT=/opt/a30/arm-a30-linux-gnueabihf/sysroot && \
    rm -f /opt/a30/bin/arm-a30-linux-gnueabihf-gcc /opt/a30/bin/arm-a30-linux-gnueabihf-g++ && \
    printf '#!/bin/sh\nexec /opt/a30/bin/arm-a30-linux-gnueabihf-gcc-13.2.0.br_real --sysroot=%s "$@"\n' "$SYSROOT" > /opt/a30/bin/arm-a30-linux-gnueabihf-gcc && \
    printf '#!/bin/sh\nexec /opt/a30/bin/arm-a30-linux-gnueabihf-c++.br_real --sysroot=%s "$@"\n' "$SYSROOT" > /opt/a30/bin/arm-a30-linux-gnueabihf-g++ && \
    chmod +x /opt/a30/bin/arm-a30-linux-gnueabihf-gcc /opt/a30/bin/arm-a30-linux-gnueabihf-g++

# Restore sysroot/lib symlinks stripped by tarball (needed by glibc linker scripts)
RUN SYSROOT=/opt/a30/arm-a30-linux-gnueabihf/sysroot && \
    cd "$SYSROOT/lib" && \
    ln -sf ld-2.23.so ld-linux-armhf.so.3 && \
    ln -sf libc-2.23.so libc.so.6 && \
    ln -sf libpthread-2.23.so libpthread.so.0 && \
    ln -sf libdl-2.23.so libdl.so.2 && \
    ln -sf libm-2.23.so libm.so.6 && \
    ln -sf librt-2.23.so librt.so.1 && \
    ln -sf libresolv-2.23.so libresolv.so.2 && \
    ln -sf libnsl-2.23.so libnsl.so.1

# Create symlinks for the libraries that RetroArch's configure expects
RUN SYSROOT=/opt/a30/arm-a30-linux-gnueabihf/sysroot && \
    cd "$SYSROOT/usr/lib" && \
    ln -sf libSDL2-2.0.so.0.2800.5 libSDL2.so && \
    ln -sf libMali.so libEGL.so && \
    ln -sf libMali.so libGLESv2.so && \
    ln -sf libasound.so.2.0.0 libasound.so && \
    ln -sf libfreetype.so.6.20.1 libfreetype.so

# Not on the device, and it drags in libexpat and libpng16
RUN SYSROOT=/opt/a30/arm-a30-linux-gnueabihf/sysroot && \
    rm -f "$SYSROOT/usr/lib/libfontconfig"*

ENV PATH="/opt/a30/bin:${PATH}"

COPY --from=headers /optional /opt/optional
