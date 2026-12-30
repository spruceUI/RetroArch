# Testing the shared binaries

`ra64` and `ra32` replace the binaries built for one device each. Nothing here
has been run on a device yet: tick things off, or note what broke, as you go.

Binaries: [beta-spruce-unified](https://github.com/spruceUI/RetroArch/releases/tag/beta-spruce-unified).
The separate builds to compare with:
[beta-spruce](https://github.com/spruceUI/RetroArch/releases/tag/beta-spruce).
Both are from the same upstream commit, so a fault that only the shared binary
has comes from sharing it.

## The device is not detected

The binary takes its device from `SPRUCE_DEVICE` in the environment. Unset or
unknown means `universal`, so devices that ran `ra64.universal` or
`ra32.universal` need nothing. **The A30, H700, Pixel2, RG DS and TrimUI A133P
devices must have it set.** spruceOS does not set it yet.

## Installing

Paths are on the card, `/mnt/SDCARD`. The steps follow spruceOS `Development`
at `b380e4b` (2026-12-30).

1. Back up the binary in `RetroArch/` that the table names.
2. Copy the new one over it, **keeping the old file name**. spruceOS's scripts
   look for `ra64.*` and `ra32.*` by name: for the home button, sleep, the
   32-bit cores and save states. A file called just `ra64` misses those.
3. If the table gives a `SPRUCE_DEVICE`, add the line to the end of the file
   named, for example:

       export SPRUCE_DEVICE="a30"

4. Turn on Settings > Emulator Settings > Verbose emulator logging, and start a
   game from the spruce menu as usual.
5. Check `Saves/spruce/retroarch.log` for the device and the commit:

       [INFO] [spruce] Device: a30.

   `as SPRUCE_DEVICE names none that is known` after the name means that the
   variable did not arrive, or is misspelt.

Config files are under `spruce/scripts/platform/`.

| Device | Copy | Over | `SPRUCE_DEVICE` | Set it in |
|---|---|---|---|---|
| Miyoo A30 | `ra32` | `ra32.a30` | `a30` | `tina-stock/A30.cfg` |
| TrimUI Brick (stock and oakMOSS) | `ra64` | `ra64.a133p` | `a133p` | `tina-stock/Brick.cfg` |
| TrimUI Brick Pro | `ra64` | `ra64.a133p` | `a133p` | `tina-stock/BrickPro.cfg` |
| TrimUI Smart Pro | `ra64` | `ra64.a133p` | `a133p` | `tina-stock/SmartPro.cfg` |
| Anbernic H700 (RG28XX, 34XX, 35XX, 40XX, CubeXX, SP) | `ra64` and `ra32` | `ra64.h700` and `ra32.h700` | `h700` | `h700/AnbernicXXCommon.cfg` |
| GKD Pixel2, stock | `ra64` | `ra64.pixel2` | `pixel2` | `twig/Pixel2.cfg` |
| Anbernic RG DS | `ra64` | see below | `rgds` | see below |
| Miyoo Flip | `ra64` and `ra32` | `ra64.universal` and `ra32.universal` | not needed | |
| TrimUI Smart Pro S | `ra64` | `ra64.universal` | not needed | |
| dArkMoss devices, the Pixel2 on it too | `ra64` and `ra32` | `ra64.universal` and `ra32.universal` | not needed | |
| Pocket AIS | `ra64` and `ra32` | `ra64.universal` and `ra32.universal` | not needed | |
| Zero28, Zero40, XU20, V20, V90S (oakMOSS) | `ra64` | `ra64.universal` | not needed | |
| Miyoo Mini, all models | `ra32.mini` | `ra32.mini` | not used | |

The Miyoo Mini binds `ra32.mini` over `RetroArch/retroarch` at boot: restart
it after copying.

**RG DS:** PyUI starts `RetroArch/ra64.rgds` itself. Copy the binary to
`RetroArch/ra64`, and make `ra64.rgds` this script (executable):

    #!/bin/sh
    export SPRUCE_DEVICE=rgds
    exec /mnt/SDCARD/RetroArch/ra64 "$@"

Its in-game menu is on only if `/storage/RetroArch/IGM.txt` exists. Elsewhere
the file is `/mnt/SDCARD/RetroArch/IGM.txt`, which the launcher creates.

### From a shell

To see why a binary does not start, run it over SSH with the main menu closed,
with the `LD_LIBRARY_PATH` that the device's cfg sets:

    cd /mnt/SDCARD/RetroArch
    SPRUCE_DEVICE=a30 HOME=$PWD/ ./ra32.a30 -v --menu \
       --config /mnt/SDCARD/Saves/ra-configs/retroarch-A30.cfg

`[lazylib] <library> is not available` is normal for a library that the device
does not have. It is a fault for libEGL or libGLESv2 on any 32-bit device.

## Every device

- [ ] The log names the right device
- [ ] A game starts, at the right size and the right way up
- [ ] A game that uses the GPU starts (N64, Dreamcast or PSP)
- [ ] Sound, with no crackle, and still there after sleep and wake
- [ ] All buttons and sticks, and the hotkeys
- [ ] Rumble, where the device has it
- [ ] In-game menu: opens, looks right (size, font, battery), and save, load
      and exit work
- [ ] RetroArch's own menu: opens, scrolls smoothly, reads well
- [ ] A shader, a video filter and an overlay
- [ ] The home button and exit return to spruce, with the save made
- [ ] Speed in a demanding game, against the separate build

## By device

Most likely to break first.

**A30.** Built for GLES 3, on a GPU that has only GLES 2.
- [ ] The log has `[GL] Found GL context: "fbdev_mali"` and `OpenGL ES 2.0`
- [ ] The picture is upright in games, both menus, messages and overlays
- [ ] GPU cores, which can no longer tell from the build that GLES 3 is missing
- [ ] Buttons are not swapped (X as L1, Y as R1)
- [ ] The menu button, volume and power keys
- [ ] Sound returns after sleep

**H700.**
- [ ] The log has `[GL] Found GL context: "fbdev_mali"`, in 64-bit and 32-bit
- [ ] The RG28XX's picture is upright
- [ ] 32-bit: the pad works (joypad driver `linuxraw`)

**Pixel2, stock.**
- [ ] The picture, through Wayland or KMS, and sound, through PipeWire (the
      `pipewire` audio driver)
- [ ] Menu text, in-game menu and messages are the larger size
- [ ] No "Restart RetroArch" and no menu search
- [ ] Speed: it was built with `-Ofast` and a newer compiler before

**RG DS.** As the Pixel2, but with normal-sized menus, and
- [ ] The in-game menu's font and settings load from `/storage/RetroArch`

**Brick, Brick Pro, Smart Pro.**
- [ ] The log has `[GL] Found GL context: "gl_sdl"`
- [ ] Vulkan, with the video driver set to `vulkan` in RetroArch's settings:
      picture, speed, and opening and closing the menu

**Universal devices.**
- [ ] The log has `[GL] Found GL context: "gl_sdl"`
- [ ] 32-bit on the Flip, the dArkMoss devices and the Pocket AIS: both RA32
      from Apps, and a game set to 32-bit
- [ ] The Vulkan launch option on the Flip
- [ ] The touch screen, where there is one

**Miyoo Mini.** Still its own build. Test the picture, overlays, sound and in-game menu.

## Gone on purpose

- Pixel2 and RG DS: recording, streaming and FFmpeg's media player
- A30, Pixel2 and RG DS: pad motion sensors and touchpads

## Reporting a fault

Send the device, its firmware, `Saves/spruce/retroarch.log`, the core, and
whether the separate build from `beta-spruce` does the same.
