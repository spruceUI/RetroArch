#include "spruce_device.h"

#include <stdlib.h>
#include <string.h>

#include <compat/strl.h>
#include <retro_miscellaneous.h>

#define SPRUCE_DEVICE_COMMON ( \
     SPRUCE_FEATURE_PORTRAIT_ROTATION \
   | SPRUCE_FEATURE_SYSFS_RUMBLE \
   | SPRUCE_FEATURE_SDL_TOUCH \
   | SPRUCE_FEATURE_IGM_FILTER_BYPASS)

#define SPRUCE_DEVICE_RK3566 ( \
     SPRUCE_FEATURE_NO_RESTART \
   | SPRUCE_FEATURE_NO_MENU_SEARCH \
   | SPRUCE_FEATURE_BLANK_CHECKERBOARD \
   | SPRUCE_FEATURE_TMP_PATHS \
   | SPRUCE_FEATURE_DESKTOP \
   | SPRUCE_FEATURE_GLES32)

#define SPRUCE_IGM_SDCARD \
   "/mnt/SDCARD/RetroArch", \
   "/mnt/SDCARD/RetroArch/IGM.txt", \
   "/mnt/SDCARD/Themes/SPRUCE/nunwen.ttf", \
   "/mnt/SDCARD/App/PixelReader/resources/fonts/nunwen.ttf"

#define SPRUCE_IGM_STORAGE \
   "/storage/RetroArch", \
   "/storage/RetroArch/IGM.txt", \
   "/storage/RetroArch/nunwen.ttf", \
   "/storage/RetroArch/nunwen.ttf"

/* The first is the default */
static const spruce_device_t spruce_devices[] = {
   { "universal", SPRUCE_IGM_SDCARD, 1.0, 1.0f,
      SPRUCE_DEVICE_COMMON | SPRUCE_FEATURE_SDL_GL, true },
   { "a133p",     SPRUCE_IGM_SDCARD, 1.0, 1.0f,
      SPRUCE_DEVICE_COMMON | SPRUCE_FEATURE_SDL_GL
         | SPRUCE_FEATURE_A133_VULKAN, true },
   { "h700",      SPRUCE_IGM_SDCARD, 1.0, 1.0f,
      SPRUCE_DEVICE_COMMON | SPRUCE_FEATURE_MALI_FBDEV, true },
   { "a30",       SPRUCE_IGM_SDCARD, 1.0, 1.0f,
      SPRUCE_DEVICE_COMMON | SPRUCE_FEATURE_MALI_FBDEV
         | SPRUCE_FEATURE_SDL_SKIP_MIYOO_PAD
         | SPRUCE_FEATURE_EVDEV_KEYBOARD
         | SPRUCE_FEATURE_SIGCONT_AUDIO
         | SPRUCE_FEATURE_NO_UDEV
         | SPRUCE_FEATURE_GLES2, true },
   { "pixel2",    SPRUCE_IGM_SDCARD, 1.2, 1.2f,
      SPRUCE_DEVICE_RK3566 | SPRUCE_FEATURE_OZONE_SCALE
         | SPRUCE_FEATURE_WIDGET_SCALE, false },
   { "rgds",      SPRUCE_IGM_STORAGE, 1.2, 1.2f,
      SPRUCE_DEVICE_RK3566, false }
};

static const spruce_device_t *spruce_device_find(void)
{
   size_t i;
   const char *name = getenv("SPRUCE_DEVICE");
   if (name)
      for (i = 0; i < ARRAY_SIZE(spruce_devices); i++)
         if (!strcmp(name, spruce_devices[i].name))
            return &spruce_devices[i];
   return NULL;
}

const spruce_device_t *spruce_device_get(void)
{
   /* Threads that race here store the same pointer */
   static const spruce_device_t * volatile current = NULL;
   const spruce_device_t *device = current;
   if (!device)
   {
      if (!(device = spruce_device_find()))
         device = &spruce_devices[0];
      current   = device;
   }
   return device;
}

bool spruce_device_is_named(void)
{
   return spruce_device_find() != NULL;
}

bool spruce_device_has_context(const char *ident)
{
   if (!strcmp(ident, "fbdev_mali"))
      return SPRUCE_HAS(MALI_FBDEV);
   if (!strcmp(ident, "gl_sdl"))
      return SPRUCE_HAS(SDL_GL);
   if (     !strcmp(ident, "wayland")
         || !strcmp(ident, "vk_wayland")
         || !strcmp(ident, "kms"))
      return SPRUCE_HAS(DESKTOP);
   return true;
}
