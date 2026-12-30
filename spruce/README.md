# spruceOS patches

This tree is upstream RetroArch plus the device patches from
[spruceUI/RA](https://github.com/spruceUI/RA). Every patch is behind a
`HAVE_SPRUCE_*` define that a make variable switches on. With none set, the
code that gets compiled is upstream's.

The patches were ported to upstream commit
`33ae74b271f6f1dd33c2f8c564aa496f7720547e` (2026-12-30).

## Building

Run `./configure` as usual, then name the device:

    make SPRUCE_DEVICE=a30

Single patches can be switched on or off, alone or on top of a device:

    make HAVE_SPRUCE_SYSFS_RUMBLE=1
    make SPRUCE_DEVICE=a30 HAVE_SPRUCE_SYSFS_RUMBLE=0

Run `make clean` whenever these change; make does not rebuild for them.

The Miyoo Mini has its own makefile, needs no configure, and sets its device
itself:

    make -f Makefile.miyoomini

The device lists are in [`spruce.mk`](spruce.mk).

## Patches

| `HAVE_SPRUCE_` | Used by | What it does |
|---|---|---|
| `IGM` | all but miyoomini | In-game menu, drawn as a widget |
| `IGM_FILTER_BYPASS` | common | Video filter off while the in-game menu is open. Needs `IGM` |
| `PORTRAIT_ROTATION` | common | Whole UI turned by Video Rotation, for portrait panels (gl2, mali_fbdev, ozone) |
| `SYSFS_RUMBLE` | common | Rumble through sysfs when the joypad driver has none |
| `SDL_TOUCH` | common | Touch screen as the mouse in the SDL2 input driver |
| `A133_VULKAN` | a133p | Display mode choice and swapchain reuse for `khr_display` |
| `SDL_SKIP_MIYOO_PAD` | a30 | MIYOO Pad1 opened as a joystick, not as an Xbox 360 pad |
| `EVDEV_KEYBOARD` | a30 | Keyboard read from evdev in the SDL2 input driver |
| `SIGCONT_AUDIO` | a30 | Audio restarted after SIGCONT |
| `IGM_SW` | miyoomini | In-game menu drawn in software |
| `NO_RESTART` | pixel2, rgds | No "Restart RetroArch" entry |
| `DRM_MODE_FALLBACK` | pixel2, rgds | First DRM mode used when none is preferred |
| `NO_BRIGHTNESS` | pixel2, rgds | No brightness control in the OGA driver (only built for Lakka) |
| `NO_MENU_SEARCH` | pixel2, rgds | No menu search |
| `BLANK_CHECKERBOARD` | pixel2, rgds | Black Vulkan dummy texture |
| `TMP_PATHS` | pixel2, rgds | Default directories under `/tmp` |
| `NO_PIPEWIRE_CAMERA` | pixel2, rgds | No PipeWire camera driver |
| `OZONE_SCALE` | pixel2 | Ozone at 1.5x |
| `WIDGET_SCALE` | pixel2 | Widgets at 1.5x under ozone |

"Common" is universal, universal32, h700, h700-32, a133p and a30.
`SPRUCE_IGM_VARIANT=pixel2` or `rgds` picks that device's paths for the
in-game menu, and is set along with the device.

The rest of the Miyoo Mini port (its video, audio and joypad drivers, extra
video filters, NEON scalers) is behind `MIYOOMINI`, which
`Makefile.miyoomini` defines.

## Configure flags

These are the flags of the spruceUI/RA build scripts, less
`--enable-builtinzlib`, which upstream has removed. Except for the Miyoo Mini,
builds also pass
`HAVE_STATIC_VIDEO_FILTERS=1 HAVE_STATIC_AUDIO_FILTERS=1` to make and
`-DHAVE_FILTERS_BUILTIN` in `CFLAGS` and `CXXFLAGS`.

**universal, a133p** (`--host=aarch64-linux-gnu`), **universal32**
(`--host=arm-linux-gnueabihf`)

    --disable-x11 --disable-wayland --disable-opengl --disable-qt
    --disable-kms --disable-pulse --disable-jack --disable-oss
    --disable-discord --enable-udev --enable-opengles --enable-opengles3
    --enable-egl --enable-sdl2 --enable-alsa --enable-networking
    --enable-ssl --enable-command --enable-freetype --enable-zlib

with `--enable-vulkan` for the 64-bit ones and `--disable-vulkan` for
universal32. `CFLAGS` add `-DHAVE_SCREEN_ORIENTATION -DGEOMETRY_MENU_ROTATION
-D_GNU_SOURCE`.

For universal32 and h700-32, `spruce.mk` also leaves two upstream files out of
LTO, and builds universal32 with `-mfpu=neon`: Ubuntu 20.04's GCC 9 fails
otherwise. This follows `SPRUCE_DEVICE` only.

**h700, h700-32**

    --enable-mali_fbdev --enable-egl --enable-opengles --enable-opengles3
    --enable-sdl2 --enable-udev --enable-alsa --enable-networking
    --enable-ssl --enable-command --enable-freetype --enable-zlib
    --disable-kms --disable-opengl --disable-opengl1 --disable-opengl_core
    --disable-x11 --disable-wayland --disable-qt --disable-pulse
    --disable-jack --disable-oss --disable-discord

h700 adds `--host=aarch64-linux-gnu --enable-vulkan --disable-neon` and
`-mcpu=cortex-a53`. h700-32 adds `--host=arm-linux-gnueabihf --disable-vulkan
--enable-neon --enable-floathard` and
`-mcpu=cortex-a53 -mfpu=neon-fp-armv8 -mfloat-abi=hard`, which must be in
`LDFLAGS` too when linking with LTO. Both have universal's three defines.

**a30**

    --host=arm-a30-linux-gnueabihf --disable-x11 --disable-wayland
    --disable-vulkan --disable-opengl --disable-qt --disable-kms
    --disable-pulse --disable-jack --disable-oss --disable-discord
    --disable-udev --enable-opengles --enable-egl --enable-mali_fbdev
    --enable-sdl2 --enable-alsa --enable-networking --enable-ssl
    --enable-command --enable-freetype --enable-zlib --enable-neon

**pixel2, rgds**

    --disable-qt --disable-discord --disable-neon --disable-vg
    --disable-sdl --disable-x11 --disable-vulkan --disable-vulkan_display
    --disable-opengl1 --disable-opengl_core --disable-jack --enable-alsa
    --enable-udev --enable-zlib --enable-freetype --enable-sdl2
    --enable-kms --enable-ffmpeg --enable-wayland --enable-opengles
    --enable-opengles3 --enable-opengles3_1 --enable-opengles3_2
    --enable-opengl

## Status

As of the port on 2026-12-30:

- All nine device builds, and a stock build with no flags, compile and link.
  The devices were built with `-O3` and LTO, except the Miyoo Mini, which used
  its makefile's own flags.
- **Nothing has been run on a device.** Test these first, as they needed the
  most adapting: the in-game menu on every device, the Miyoo Mini's video and
  overlays, and screen rotation on the A30.
- pixel2 and rgds were cross-compiled on Ubuntu 24.04 against its standard
  libraries, not on an ARM runner with libmali as spruceUI/RA builds them.
- universal32 now requires a CPU with NEON (see [Configure flags](#configure-flags)).
- Each device's code was compared with its patch list. The differences found
  were upstream API changes and the patches listed under
  [Not ported](#not-ported).

Update this section when something here is tested or changes.

## Repository

- `spruce` is the default branch: upstream plus the patches. `master` is
  upstream, untouched; do not commit to it.
- GitHub Actions is turned off. Upstream has over 100 workflow files that
  would run on every push: remove or trim them before turning it on.
- [spruceUI/RA](https://github.com/spruceUI/RA) still has its own build
  scripts, Dockerfiles and patches, and did not use this tree at the time of
  the port. To switch it over: clone this repo in place of upstream, drop the
  steps that apply patches and copy `common_src` and `miyoomini_src`, remove
  `--enable-builtinzlib`, and pass `SPRUCE_DEVICE` to make.

## Changing or adding a patch

- Put it behind `#ifdef HAVE_SPRUCE_<NAME>`, with upstream's lines left as
  they are in the `#else`. With no flags set, the build must stay stock.
- Add `<NAME>` in `spruce.mk`, both to the devices that use it and to the
  list that makes the `-D` flags (the `foreach` over every feature), and to
  the table above.
- To check that flags off is still upstream, run `unifdef` with `-U` for every
  `HAVE_SPRUCE_*` and for `MIYOOMINI` on each changed file, and compare with
  `master`. Only blank lines, `gfx/video_filter.c`'s conditions and the
  include and PipeWire guard in `Makefile.common` should differ.
- Build every device that uses it, and read the warnings.

## Not ported

Upstream already does these, so there is nothing to switch on:

- SDL GL profile re-applied before window creation (common 0004)
- TLS handshake timeout, idle connection limit and stalled transfer timeout
  (common 0006, 0007, 0008 and their copies for other devices)
- Fast-forward frame limiter precision (miyoomini 0003)
- Swapchain hand-over order (part of the a133p patch)

The libgo2 part of the OGA patch is gone because upstream dropped libgo2.

## Differences from the old patches

- Upstream now packs widths and heights into one value and has new driver
  interfaces. The patches follow that, so their text differs from the
  originals.
- `TMP_PATHS`: upstream looks for assets and shaders in the packaged
  directories first; the patch changes only the fallback.
- Miyoo Mini: `normal2x` and `normal4x` keep upstream's threading around the
  NEON scalers.
- `gfx/video_filter.c` has reordered preprocessor conditions. They select the
  same code as upstream unless `MIYOOMINI` is defined.

## Updating from upstream

    git remote add upstream https://github.com/libretro/RetroArch.git
    git fetch upstream
    git push origin upstream/master:master
    git checkout spruce
    git merge upstream/master

Upstream lines are left as they are beside the guarded ones, so a conflict
shows where a patch needs attention. Build each device afterwards: a driver
table whose layout changed can compile with only a warning
(`-Wincompatible-pointer-types`) and crash when used.
