# spruceOS patches

This tree is upstream RetroArch plus the device patches from
[spruceUI/RA](https://github.com/spruceUI/RA). Every patch is behind a
`HAVE_SPRUCE_*` define that a make variable switches on. With none set, the
code that gets compiled is upstream's.

There are three binaries:

| Binary | Devices |
|---|---|
| `ra64` | universal, a133p, h700, pixel2, rgds |
| `ra32` | universal, h700, a30 |
| `ra32.mini` | Miyoo Mini |

## Choosing the device

`ra64` and `ra32` carry the patches of every device they run on. They do not
detect the device: the launcher names it in `SPRUCE_DEVICE`.

| Device | Launch |
|---|---|
| Miyoo A30 | `SPRUCE_DEVICE=a30 ./ra32` |
| TrimUI Brick, Brick Pro, Smart Pro | `SPRUCE_DEVICE=a133p ./ra64` |
| Anbernic H700 (RG28XX, 34XX, 35XX, 40XX, CubeXX, SP) | `SPRUCE_DEVICE=h700 ./ra64` |
| Anbernic H700, 32-bit cores | `SPRUCE_DEVICE=h700 ./ra32` |
| GKD Pixel2, stock firmware | `SPRUCE_DEVICE=pixel2 ./ra64` |
| Anbernic RG DS | `SPRUCE_DEVICE=rgds ./ra64` |
| Miyoo Flip, TrimUI Smart Pro S, Pocket AIS, Zero28, Zero40, XU20, V20, V90S, dArkMoss devices (Pixel2 too) | `SPRUCE_DEVICE=universal ./ra64` |
| Miyoo Flip, Pocket AIS, dArkMoss devices, 32-bit cores | `SPRUCE_DEVICE=universal ./ra32` |
| Miyoo Mini, all models | `./ra32.mini` |

The usual arguments follow, for example:

    SPRUCE_DEVICE=a30 ./ra32 --config retroarch.cfg -L core_libretro.so game.zip

When the name is unset or unknown, `universal` is used. The log gives the
device in either case: look for `[spruce] Device:`. For installing the
binaries in spruceOS, see [TESTING.md](TESTING.md#installing).

[`../spruce_device.c`](../spruce_device.c) has the table: each device's
patches, its in-game menu paths and scale, and what its own build used to
settle in configure, such as which graphics context drivers may be tried. The
Miyoo Mini stays apart: it has SDL 1.2, no GPU and drivers of its own.

The patches were ported to upstream commit
`33ae74b271f6f1dd33c2f8c564aa496f7720547e` (2026-12-30).

## Building

[`build.sh`](build.sh) configures, builds and strips a binary:

    spruce/build.sh ra64|ra32|miyoomini [output file]

| Build | Toolchain |
|---|---|
| ra64 | `docker/ra64.Dockerfile` |
| ra32 | `docker/ra32.Dockerfile` |
| miyoomini | `aemiii91/miyoomini-toolchain` image |

For example, from the root of the repository:

    docker build -t spruce-ra64 - < spruce/docker/ra64.Dockerfile
    docker run --rm -v "$PWD:/src" spruce-ra64 /src/spruce/build.sh ra64

GitHub does the same: run the "Build RetroArch" workflow
(`.github/workflows/spruce-build.yml`) with a build or "all". It uploads the
binaries to the branch's prerelease, `beta-<branch>`, replacing the last ones.
It never runs by itself.

By hand, after `./configure`, `make SPRUCE_DEVICE=unified` builds for every
device but the Miyoo Mini, and `make -f Makefile.miyoomini` for that one.
Patches can be switched one at a time, and are then always on, or left out:

    make HAVE_SPRUCE_SYSFS_RUMBLE=1
    make SPRUCE_DEVICE=unified HAVE_SPRUCE_SYSFS_RUMBLE=0

Run `make clean` whenever these change; make does not rebuild for them.

### Libraries that only some devices have

`ra64` and `ra32` must start on a device without Wayland, PulseAudio or udev.
[`lazylib/lazylib.sh`](lazylib/lazylib.sh) makes a static stand-in for such a
library, from the symbols of the real one. It opens the library at the first
call. If the library or a function is missing, the call returns 0, and the
driver fails and is passed over as on any system without it.

- `ra64`: libwayland-client, -cursor and -egl, libxkbcommon, libgbm, libdrm,
  libpulse, libpipewire
- `ra32`: libEGL, libGLESv2 (both opened at startup, as cores may use them
  without linking them) and libudev

Stand-ins cover functions only. `wl_*_interface`, Wayland's data, is generated
from its XML and linked in. Another library with data symbols needs the same:
the link fails with an undefined reference if one is missed.

The other libraries are linked as usual. `ra64` needs glibc 2.29 and `ra32`
2.16. SDL2's headers are 2.0.10's, the oldest among the devices, so the newer
SDL features (pad sensors, touchpads, LEDs) are off everywhere.

## Patches

In `ra64` and `ra32` a patch is on for the devices in "Used by".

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
| `DRM_MODE_FALLBACK` | none | First DRM mode used when none is preferred, in the OGA driver (only built for Lakka) |
| `NO_BRIGHTNESS` | none | No brightness control in the OGA driver (only built for Lakka) |
| `NO_MENU_SEARCH` | pixel2, rgds | No menu search |
| `BLANK_CHECKERBOARD` | pixel2, rgds | Black Vulkan dummy texture |
| `TMP_PATHS` | pixel2, rgds | Default directories under `/tmp` |
| `NO_PIPEWIRE_CAMERA` | all but miyoomini | No PipeWire camera driver |
| `OZONE_SCALE` | pixel2 | Ozone at 1.5x |
| `WIDGET_SCALE` | pixel2 | Widgets at 1.5x under ozone |
| `GLES2_CONTEXT` | a30 | Lets a GLES 3 build run on a GLES 2 context (checked at run time) |
| `RUNTIME` | all but miyoomini | The choice of device itself |

"Common" is universal, h700, a133p and a30.

The rest of the Miyoo Mini port (its video, audio and joypad drivers, extra
video filters, NEON scalers) is behind `MIYOOMINI`, which
`Makefile.miyoomini` defines.

## Status

- All three binaries build in GitHub Actions.
- `ra64` and `ra32` were run under emulation on Ubuntu, not on a device. They
  start for every `SPRUCE_DEVICE`. The menu ran for 40 frames as universal,
  upright and rotated, through SDL; `ra64` as pixel2 and rgds through Wayland;
  and `ra32` on a GLES 2 context.
- **Nothing has been run on a device** as of 2026-12-30. [TESTING.md](TESTING.md)
  has what to test, and how to launch it on each device. Test these first: the
  in-game menu on every device, `ra32` on the A30 (built for GLES 3, which the
  A30 lacks), mali_fbdev on the A30 and h700, PulseAudio and KMS on pixel2 and
  rgds, Vulkan on the a133p, and the Miyoo Mini's video and overlays.
- `ra32` requires a CPU with NEON.
- Each device's code was compared with its patch list. The differences found
  were upstream API changes and the patches listed under
  [Not ported](#not-ported).

Update this section when something here is tested or changes.

### Lost by sharing a binary

- FFmpeg on pixel2 and rgds: recording, streaming and the FFmpeg player. It is
  tied to one FFmpeg version and changes the menus at compile time. The
  built-in media player remains, as on the other devices.
- pixel2 and rgds are built with `-O3`, not `-Ofast`, and by GCC 9, not 13.
- SDL features newer than 2.0.10 on a30, pixel2 and rgds.

## Repository

- `spruce` is the default branch: upstream plus the patches.
- `master` is upstream as it was at the port. Do not push to it: it still has
  upstream's workflows, over 100, and a push would run them. `spruce` has only
  `spruce-build.yml`.
- This replaces [spruceUI/RA](https://github.com/spruceUI/RA), which applies
  patch files to pinned upstream versions. Make changes here.

## Changing or adding a patch

- Put it behind `#ifdef HAVE_SPRUCE_<NAME>`, with upstream's lines left as
  they are in the `#else`. With no flags set, the build must stay stock.
- Inside it, test `SPRUCE_HAS(<NAME>)` from `spruce_device.h`, and do what
  upstream does when it is false. It is always true in a build that does not
  choose a device at run time.
- Add `SPRUCE_FEATURE_<NAME>` to `spruce_device.h`, and to the devices that use
  it in `spruce_device.c`. Add `<NAME>` to `SPRUCE_FEATURES_unified` in
  `spruce.mk`, and to the table above.
- To check that flags off is still upstream, run `unifdef` with `-U` for every
  `HAVE_SPRUCE_*` and for `MIYOOMINI` on each changed file, and compare with the
  upstream commit last merged. Only blank lines, `gfx/video_filter.c`'s conditions, the
  PipeWire camera condition in `configuration.c` and the include and PipeWire
  guard in `Makefile.common` should differ.
- Build every binary that has it, and read the warnings.

A new device is a row in `spruce_device.c`, if one of the binaries can run on
it: compare its glibc, SDL2 and libraries with those above.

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
- The old builds used `--enable-builtinzlib`, which upstream removed. They now
  use `--disable-zlib`, which selects upstream's own codec.
- The binaries are much larger than the old ones (`ra64` is about
  25 MB, from 15 MB). That is upstream's growth, not the patches'.

## Updating from upstream

    git remote add upstream https://github.com/libretro/RetroArch.git
    git fetch upstream
    git checkout spruce
    git merge upstream/master

The merge brings upstream's workflows back, as conflicts or as new files.
Remove them before committing it, or they run on the next push:

    git ls-files .github/workflows | grep -v spruce- | sort -u | xargs -r git rm -f

Upstream lines are left as they are beside the guarded ones, so a conflict
shows where a patch needs attention. Build each binary afterwards: a driver
table whose layout changed can compile with only a warning
(`-Wincompatible-pointer-types`) and crash when used.
