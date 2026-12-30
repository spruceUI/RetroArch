#ifndef SPRUCE_DEVICE_H
#define SPRUCE_DEVICE_H

#include <boolean.h>
#include <retro_common_api.h>

/*
 * The device a spruceOS build runs on.
 *
 * With HAVE_SPRUCE_RUNTIME one binary carries the patches of several devices,
 * and SPRUCE_DEVICE in the environment picks the device. Without it each patch
 * that is compiled in is on. See spruce/README.md.
 */

/* Named as the HAVE_SPRUCE_* defines, for SPRUCE_HAS() */
#define SPRUCE_FEATURE_PORTRAIT_ROTATION  (1 << 0)
#define SPRUCE_FEATURE_SYSFS_RUMBLE       (1 << 1)
#define SPRUCE_FEATURE_SDL_TOUCH          (1 << 2)
#define SPRUCE_FEATURE_IGM_FILTER_BYPASS  (1 << 3)
#define SPRUCE_FEATURE_A133_VULKAN        (1 << 4)
#define SPRUCE_FEATURE_SDL_SKIP_MIYOO_PAD (1 << 5)
#define SPRUCE_FEATURE_EVDEV_KEYBOARD     (1 << 6)
#define SPRUCE_FEATURE_SIGCONT_AUDIO      (1 << 7)
#define SPRUCE_FEATURE_NO_RESTART         (1 << 8)
#define SPRUCE_FEATURE_NO_MENU_SEARCH     (1 << 9)
#define SPRUCE_FEATURE_BLANK_CHECKERBOARD (1 << 10)
#define SPRUCE_FEATURE_TMP_PATHS          (1 << 11)
#define SPRUCE_FEATURE_OZONE_SCALE        (1 << 12)
#define SPRUCE_FEATURE_WIDGET_SCALE       (1 << 13)
/* What the separate builds had chosen in configure */
#define SPRUCE_FEATURE_MALI_FBDEV         (1 << 14) /* EGL on the framebuffer */
#define SPRUCE_FEATURE_SDL_GL             (1 << 15) /* EGL through SDL */
#define SPRUCE_FEATURE_DESKTOP            (1 << 16) /* Wayland, KMS, PulseAudio */
#define SPRUCE_FEATURE_GLES32             (1 << 17) /* Cores may ask for 3.2 */
#define SPRUCE_FEATURE_NO_UDEV            (1 << 18)
#define SPRUCE_FEATURE_GLES2              (1 << 19) /* No GLES 3 */

RETRO_BEGIN_DECLS

typedef struct spruce_device
{
   const char *name;
   const char *igm_base_dir;
   const char *igm_flag_path;
   const char *igm_font_primary;
   const char *igm_font_fallback;
   double igm_layout_scale;
   float igm_font_scale;
   unsigned features;
   bool igm_battery_small;
} spruce_device_t;

const spruce_device_t *spruce_device_get(void);

/* False when SPRUCE_DEVICE is unset or unknown, and the default is used */
bool spruce_device_is_named(void);

/* Whether this device's own build had the graphics context driver */
bool spruce_device_has_context(const char *ident);

RETRO_END_DECLS

#ifdef HAVE_SPRUCE_RUNTIME
#define SPRUCE_HAS(feature) \
   ((spruce_device_get()->features & SPRUCE_FEATURE_##feature) != 0)
#else
#define SPRUCE_HAS(feature) 1
#endif

/* Video Rotation where it stands for the panel's orientation, else 0 */
#define SPRUCE_PANEL_ROTATION(rotation) \
   (SPRUCE_HAS(PORTRAIT_ROTATION) ? (rotation) : 0)

#endif /* SPRUCE_DEVICE_H */
