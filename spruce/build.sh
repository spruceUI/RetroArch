#!/bin/bash
# Build RetroArch for one spruceOS device and strip it. Run from anywhere:
#
#    spruce/build.sh <device> [output file]
#
# It needs that device's toolchain, see spruce/README.md.
set -e

DEVICE="$1"
cd "$(dirname "$0")/.."
OUTPUT="${2:-retroarch}"

SIZE="-ffunction-sections -fdata-sections"
LTO="-flto=auto"
UI_DEFS="-DHAVE_SCREEN_ORIENTATION -DGEOMETRY_MENU_ROTATION -D_GNU_SOURCE"
# --disable-zlib: RetroArch's built-in codec, so the device needs no libz
CONFIGURE=()
ARCH=""

UNIVERSAL=(--disable-x11 --disable-wayland --disable-opengl --disable-qt
   --disable-kms --disable-pulse --disable-jack --disable-oss
   --disable-discord --enable-udev --enable-opengles --enable-opengles3
   --enable-egl --enable-sdl2 --enable-alsa --enable-networking --enable-ssl
   --enable-command --enable-freetype --disable-zlib)
H700=("${UNIVERSAL[@]}" --enable-mali_fbdev --disable-opengl1
   --disable-opengl_core)

case "$DEVICE" in
   universal|a133p)
      HOST=aarch64-linux-gnu
      CONFIGURE=("${UNIVERSAL[@]}" --enable-vulkan)
      OPT="-O3 $SIZE $UI_DEFS"
      ;;
   universal32)
      HOST=arm-linux-gnueabihf
      CONFIGURE=("${UNIVERSAL[@]}" --disable-vulkan)
      OPT="-O3 $SIZE $UI_DEFS"
      ;;
   h700)
      HOST=aarch64-linux-gnu
      CONFIGURE=("${H700[@]}" --enable-vulkan --disable-neon)
      ARCH="-mcpu=cortex-a53"
      OPT="-O3 $SIZE -fomit-frame-pointer -DNDEBUG $UI_DEFS"
      ;;
   h700-32)
      HOST=arm-linux-gnueabihf
      CONFIGURE=("${H700[@]}" --disable-vulkan --enable-neon
         --enable-floathard)
      ARCH="-mcpu=cortex-a53 -mfpu=neon-fp-armv8 -mfloat-abi=hard"
      OPT="-O3 $SIZE -fomit-frame-pointer -DNDEBUG $UI_DEFS"
      ;;
   a30)
      HOST=arm-a30-linux-gnueabihf
      SYSROOT=/opt/a30/$HOST/sysroot
      CONFIGURE=(--disable-x11 --disable-wayland --disable-vulkan
         --disable-opengl --disable-qt --disable-kms --disable-pulse
         --disable-jack --disable-oss --disable-discord --disable-udev
         --enable-opengles --enable-egl --enable-mali_fbdev --enable-sdl2
         --enable-alsa --enable-networking --enable-ssl --enable-command
         --enable-freetype --disable-zlib --enable-neon)
      ARCH="--sysroot=$SYSROOT -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard"
      OPT="-O3 $SIZE -fomit-frame-pointer"
      LDFLAGS="$LDFLAGS -L$SYSROOT/usr/lib -static-libstdc++"
      ;;
   pixel2|rgds)
      # Built on arm64, not cross-compiled
      HOST=
      CONFIGURE=(--disable-qt --disable-discord --disable-neon --disable-vg
         --disable-sdl --disable-x11 --disable-vulkan
         --disable-vulkan_display --disable-opengl1 --disable-opengl_core
         --disable-jack --enable-alsa --enable-udev --disable-zlib
         --enable-freetype --enable-sdl2 --enable-kms --enable-ffmpeg
         --enable-wayland --enable-opengles --enable-opengles3
         --enable-opengles3_1 --enable-opengles3_2 --enable-opengl)
      ARCH="-mcpu=cortex-a55"
      [ "$DEVICE" = pixel2 ] && ARCH="-march=armv8-a -mtune=cortex-a35"
      OPT="-Ofast $SIZE -fomit-frame-pointer -DNDEBUG"
      ;;
   miyoomini)
      ;;
   *)
      echo "usage: $0 universal|universal32|h700|h700-32|a133p|a30|miyoomini|pixel2|rgds [output file]" >&2
      exit 1
      ;;
esac

# The checkout belongs to another user inside a container, and git then
# refuses to give the version its hash
if [ -f /.dockerenv ]; then
   git config --global --add safe.directory "$PWD"
fi

make clean >/dev/null 2>&1 || true

if [ "$DEVICE" = miyoomini ]; then
   make -f Makefile.miyoomini -j"$(nproc)"
   STRIP=/opt/miyoomini-toolchain/usr/bin/arm-linux-gnueabihf-strip
else
   STRIP=strip
   if [ -n "$HOST" ]; then
      export CC=$HOST-gcc CXX=$HOST-g++ AR=$HOST-ar
      STRIP=$HOST-strip
      LIBDIR="${SYSROOT}/usr/lib/$HOST/pkgconfig"
      if [ -n "$SYSROOT" ]; then
         LIBDIR="$SYSROOT/usr/lib/pkgconfig"
         export PKG_CONFIG_SYSROOT_DIR="$SYSROOT"
      fi
      export PKG_CONFIG_PATH="$LIBDIR" PKG_CONFIG_LIBDIR="$LIBDIR"
      CONFIGURE=("--host=$HOST" "${CONFIGURE[@]}")
   fi
   # The LTO link compiles again, so it needs the architecture as well
   export CFLAGS="$CFLAGS $OPT $ARCH $LTO -DHAVE_FILTERS_BUILTIN"
   export CXXFLAGS="$CXXFLAGS $OPT $ARCH $LTO -DHAVE_FILTERS_BUILTIN"
   export LDFLAGS="$LDFLAGS $ARCH -Wl,--gc-sections $LTO"

   ./configure "${CONFIGURE[@]}"
   case "$DEVICE" in
      h700|h700-32|a30)
         grep -q '^HAVE_MALI_FBDEV = 1' config.mk || {
            echo "FATAL: configure did not enable mali_fbdev" >&2; exit 1; }
         ;;
   esac
   make SPRUCE_DEVICE="$DEVICE" HAVE_STATIC_VIDEO_FILTERS=1 \
      HAVE_STATIC_AUDIO_FILTERS=1 -j"$(nproc)"
fi

$STRIP -s retroarch
if [ "$OUTPUT" != retroarch ]; then
   mkdir -p "$(dirname "$OUTPUT")"
   cp retroarch "$OUTPUT"
fi
echo "=== Built $DEVICE: $OUTPUT ==="
