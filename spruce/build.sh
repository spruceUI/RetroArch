#!/bin/bash
# Build RetroArch for the spruceOS devices and strip it. Run from anywhere:
#
#    spruce/build.sh ra64|ra32|miyoomini [output file]
#
# It needs that build's toolchain, see spruce/README.md.
set -e

BUILD="$1"
cd "$(dirname "$0")/.."
OUTPUT="${2:-retroarch}"

# --disable-zlib: RetroArch's built-in codec, so the device needs no libz
CONFIGURE=(--disable-x11 --disable-opengl --disable-opengl1 --disable-qt
   --disable-sdl --disable-ffmpeg --disable-jack --disable-oss
   --disable-discord --disable-zlib --enable-udev --enable-opengles
   --enable-opengles3 --enable-egl --enable-mali_fbdev --enable-sdl2
   --enable-alsa --enable-networking --enable-ssl --enable-command
   --enable-freetype)
FLAGS="-O3 -ffunction-sections -fdata-sections -fomit-frame-pointer -DNDEBUG
   -DHAVE_SCREEN_ORIENTATION -DGEOMETRY_MENU_ROTATION -D_GNU_SOURCE
   -DHAVE_FILTERS_BUILTIN"

# Where the Dockerfiles put what is not in every device's system
OPTIONAL=/opt/optional
LAZY="$PWD/obj-unix/lazylib"

case "$BUILD" in
   ra64)
      HOST=aarch64-linux-gnu
      CONFIGURE+=(--enable-vulkan --enable-wayland --enable-kms
         --enable-pulse --enable-pipewire --disable-neon)
      ARCH="-march=armv8-a -mtune=cortex-a53"
      REQUIRE="MALI_FBDEV VULKAN WAYLAND KMS PULSE PIPEWIRE UDEV OPENGLES3"
      ;;
   ra32)
      HOST=arm-a30-linux-gnueabihf
      SYSROOT=/opt/a30/$HOST/sysroot
      CONFIGURE+=(--disable-vulkan --disable-wayland --disable-kms
         --disable-pulse --disable-pipewire --enable-neon --enable-floathard)
      ARCH="--sysroot=$SYSROOT -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard"
      LDFLAGS="$LDFLAGS -L$SYSROOT/usr/lib -static-libstdc++ -static-libgcc"
      REQUIRE="MALI_FBDEV UDEV OPENGLES3 NEON"
      ;;
   miyoomini)
      ;;
   *)
      echo "usage: $0 ra64|ra32|miyoomini [output file]" >&2
      exit 1
      ;;
esac

# lazy <name> <symbol prefix> <sonames> [eager]: a stand-in that opens the
# library when it is first called
lazy()
{
   LAZY_CFLAGS="$ARCH" spruce/lazylib/lazylib.sh "$LAZY" "$1" \
      "$(find $OPTIONAL -name "lib$1.so*" | sort | head -n 1)" "$2" "$3" "$4"
}

# package <name> <version from> <cflags> <libs>: its pkg-config file
package()
{
   local version="$2"
   [ -f "$version" ] && version="$(sed -n 's/^Version: *//p' "$version")"
   printf 'Name: %s\nDescription: %s\nVersion: %s\nCflags: %s\nLibs: %s\n' \
      "$1" "$1" "$version" "$3" "$4" > "$LAZY/pkgconfig/$1.pc"
}

lazy_ra64()
{
   local inc="$OPTIONAL/usr/include" lib="$OPTIONAL/usr/lib/$HOST"
   local pc="$lib/pkgconfig" xml="$OPTIONAL/usr/share/wayland/wayland.xml"

   lazy wayland-client 'wl_' libwayland-client.so.0
   lazy wayland-cursor 'wl_' libwayland-cursor.so.0
   lazy wayland-egl    'wl_' libwayland-egl.so.1
   lazy xkbcommon      'xkb_' libxkbcommon.so.0
   lazy gbm            'gbm_' libgbm.so.1
   lazy drm            'drm' libdrm.so.2
   lazy pulse          'pa_' libpulse.so.0
   lazy pipewire-0.3   'pw_' libpipewire-0.3.so.0

   # The interface tables are data, which a stub cannot stand in for
   wayland-scanner private-code "$xml" "$LAZY/wayland-interfaces.c"
   $CC $ARCH -O2 -I"$inc" -c -o "$LAZY/wayland-interfaces.o" \
      "$LAZY/wayland-interfaces.c"
   $AR rs "$LAZY/libwayland-client.a" "$LAZY/wayland-interfaces.o"

   # By path: the system has shared libraries of the same names
   package wayland-client "$pc/wayland-client.pc" "-I$inc" \
      "$LAZY/libwayland-client.a -ldl"
   package wayland-cursor "$pc/wayland-cursor.pc" "-I$inc" \
      "$LAZY/libwayland-cursor.a $LAZY/libwayland-client.a -ldl"
   package wayland-egl "$pc/wayland-egl.pc" "-I$inc" \
      "$LAZY/libwayland-egl.a $LAZY/libwayland-client.a -ldl"
   package xkbcommon "$pc/xkbcommon.pc" "-I$inc" "$LAZY/libxkbcommon.a -ldl"
   package gbm "$pc/gbm.pc" "-I$inc" "$LAZY/libgbm.a -ldl"
   package libdrm "$pc/libdrm.pc" "-I$inc -I$inc/libdrm" "$LAZY/libdrm.a -ldl"
   package libpulse "$pc/libpulse.pc" "-I$inc -D_REENTRANT" "$LAZY/libpulse.a -ldl"
   package libpipewire-0.3 "$pc/libpipewire-0.3.pc" \
      "-I$inc/pipewire-0.3 -I$inc/spa-0.2 -D_REENTRANT" \
      "$LAZY/libpipewire-0.3.a -ldl"
   package libspa-0.2 "$pc/libspa-0.2.pc" "-I$inc/spa-0.2 -D_REENTRANT" ""
   package libdecor-0 "$pc/libdecor-0.pc" "-I$inc/libdecor-0" ""
}

lazy_ra32()
{
   local inc="$OPTIONAL/usr/include"

   # Opened at startup, as cores may use their functions without linking them.
   # The A30 has only the names without a version.
   lazy EGL    'egl' libEGL.so.1,libEGL.so eager
   lazy GLESv2 'gl'  libGLESv2.so.2,libGLESv2.so eager
   lazy udev   'udev_' libudev.so.1,libudev.so.0

   # The headers alone: the sysroot's own include directory must stay first
   mkdir -p "$LAZY/include"
   cp -r "$inc/EGL" "$inc/GLES2" "$inc/GLES3" "$inc/SDL2" \
      "$inc/libudev.h" "$LAZY/include/"
   cp "$inc/arm-linux-gnueabihf/SDL2/"*.h "$LAZY/include/SDL2/"

   package egl 1.5 "-I$LAZY/include" "$LAZY/libEGL.a -ldl"
   package glesv2 3.2 "-I$LAZY/include" "$LAZY/libGLESv2.a -ldl"
   package libudev 245 "-I$LAZY/include" "$LAZY/libudev.a -ldl"
   package sdl2 2.0.10 "-I$LAZY/include/SDL2 -D_REENTRANT" "-lSDL2"
   package alsa "$SYSROOT/usr/lib/pkgconfig/alsa.pc" "" "-lasound"
   package freetype2 "$SYSROOT/usr/lib/pkgconfig/freetype2.pc" \
      "-I$SYSROOT/usr/include/freetype2" "-lfreetype"
}

# The checkout belongs to another user inside a container, and git then
# refuses to give the version its hash
if [ -f /.dockerenv ]; then
   git config --global --add safe.directory "$PWD"
fi

make clean >/dev/null 2>&1 || true

if [ "$BUILD" = miyoomini ]; then
   make -f Makefile.miyoomini -j"$(nproc)"
   STRIP=/opt/miyoomini-toolchain/usr/bin/arm-linux-gnueabihf-strip
else
   export CC=$HOST-gcc CXX=$HOST-g++ AR=$HOST-ar NM=$HOST-nm
   STRIP=$HOST-strip

   rm -rf "$LAZY"
   mkdir -p "$LAZY/pkgconfig"
   "lazy_$BUILD"

   # With a sysroot, only the packages written above. The A30 toolchain has a
   # pkg-config of its own, which puts the sysroot in front of each path.
   export PKG_CONF_PATH=/usr/bin/pkg-config
   export PKG_CONFIG_LIBDIR="$LAZY/pkgconfig"
   [ -n "$SYSROOT" ] || PKG_CONFIG_LIBDIR+=":/usr/lib/$HOST/pkgconfig"
   unset PKG_CONFIG_PATH

   # The LTO link compiles again, so it needs the architecture as well
   FLAGS="$(echo $FLAGS) $ARCH -flto=auto"
   export CFLAGS="$CFLAGS $FLAGS" CXXFLAGS="$CXXFLAGS $FLAGS"
   export LDFLAGS="$LDFLAGS $ARCH -Wl,--gc-sections -flto=auto"

   ./configure "--host=$HOST" "${CONFIGURE[@]}"
   for feature in $REQUIRE; do
      grep -q "^HAVE_$feature = 1" config.mk || {
         echo "FATAL: configure did not enable $feature" >&2; exit 1; }
   done
   make SPRUCE_DEVICE=unified HAVE_STATIC_VIDEO_FILTERS=1 \
      HAVE_STATIC_AUDIO_FILTERS=1 -j"$(nproc)"
fi

$STRIP -s retroarch
if [ "$OUTPUT" != retroarch ]; then
   mkdir -p "$(dirname "$OUTPUT")"
   cp retroarch "$OUTPUT"
fi
echo "=== Built $BUILD: $OUTPUT ==="
