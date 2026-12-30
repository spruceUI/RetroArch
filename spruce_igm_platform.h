#ifndef SPRUCE_IGM_PLATFORM_H
#define SPRUCE_IGM_PLATFORM_H

/*
 * Everything that differs between devices in the in-game menu: the device's
 * own (spruce_device.c) in a build for several, else fixed.
 */

#ifdef HAVE_SPRUCE_RUNTIME
#include "spruce_device.h"
#define IGM_BASE_DIR      (spruce_device_get()->igm_base_dir)
#define IGM_FLAG_PATH     (spruce_device_get()->igm_flag_path)
#define IGM_FONT_PRIMARY  (spruce_device_get()->igm_font_primary)
#define IGM_FONT_FALLBACK (spruce_device_get()->igm_font_fallback)
#define IGM_LAYOUT_SCALE  (spruce_device_get()->igm_layout_scale)
#define IGM_FONT_SCALE    (spruce_device_get()->igm_font_scale)
#define IGM_BATTERY_SMALL (spruce_device_get()->igm_battery_small)
#else
#define IGM_BASE_DIR      "/mnt/SDCARD/RetroArch"
#define IGM_FLAG_PATH     IGM_BASE_DIR "/IGM.txt"
#define IGM_FONT_PRIMARY  "/mnt/SDCARD/Themes/SPRUCE/nunwen.ttf"
#define IGM_FONT_FALLBACK "/mnt/SDCARD/App/PixelReader/resources/fonts/nunwen.ttf"
#define IGM_LAYOUT_SCALE  1.0
#define IGM_FONT_SCALE    1.0f
#define IGM_BATTERY_SMALL 1
#endif

#endif /* SPRUCE_IGM_PLATFORM_H */
