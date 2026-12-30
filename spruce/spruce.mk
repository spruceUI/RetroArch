# spruceOS device patches. See spruce/README.md.
#
#    make SPRUCE_DEVICE=unified           every device but the Miyoo Mini: the
#                                         SPRUCE_DEVICE in the environment of
#                                         the running program picks one
#    make SPRUCE_DEVICE=miyoomini         the Miyoo Mini
#    make HAVE_SPRUCE_<FEATURE>=1         one patch, always on
#    make SPRUCE_DEVICE=unified HAVE_SPRUCE_SYSFS_RUMBLE=0
#                                         a build, less one patch
#
# With none of these set, the build is stock RetroArch.
# Run "make clean" when changing them: objects are not rebuilt by themselves.

SPRUCE_FEATURES_unified   := RUNTIME IGM IGM_FILTER_BYPASS PORTRAIT_ROTATION \
                             SYSFS_RUMBLE SDL_TOUCH A133_VULKAN \
                             SDL_SKIP_MIYOO_PAD EVDEV_KEYBOARD SIGCONT_AUDIO \
                             NO_RESTART NO_MENU_SEARCH BLANK_CHECKERBOARD \
                             TMP_PATHS NO_PIPEWIRE_CAMERA OZONE_SCALE \
                             WIDGET_SCALE GLES2_CONTEXT
SPRUCE_FEATURES_miyoomini := IGM_SW

# Built by name only: their drivers are Lakka's
SPRUCE_FEATURES_other     := DRM_MODE_FALLBACK NO_BRIGHTNESS

ifneq ($(SPRUCE_DEVICE),)
   ifeq ($(filter unified miyoomini,$(SPRUCE_DEVICE)),)
      $(error Unknown SPRUCE_DEVICE "$(SPRUCE_DEVICE)": use unified or \
         miyoomini. The other devices are picked when the program runs)
   endif
   $(foreach f,$(SPRUCE_FEATURES_$(SPRUCE_DEVICE)),\
      $(eval HAVE_SPRUCE_$(f) ?= 1))
endif

# The in-game menu is drawn as a widget over the menu's fonts
ifneq ($(HAVE_MENU)$(HAVE_GFX_WIDGETS), 11)
   override HAVE_SPRUCE_IGM = 0
endif

# The filter bypass asks the in-game menu whether it is open
ifneq ($(HAVE_SPRUCE_IGM), 1)
   override HAVE_SPRUCE_IGM_FILTER_BYPASS = 0
endif

SPRUCE_ENABLED := $(strip $(foreach f,$(SPRUCE_FEATURES_unified) \
      $(SPRUCE_FEATURES_miyoomini) $(SPRUCE_FEATURES_other),\
   $(if $(filter 1,$(HAVE_SPRUCE_$(f))),$(f))))

ifneq ($(SPRUCE_ENABLED),)
   DEFINES += -DHAVE_SPRUCE $(addprefix -DHAVE_SPRUCE_,$(SPRUCE_ENABLED))
endif

ifeq ($(HAVE_SPRUCE_RUNTIME), 1)
   OBJ += spruce_device.o
endif
ifeq ($(HAVE_SPRUCE_IGM), 1)
   OBJ += spruce_igm.o
endif
ifeq ($(HAVE_SPRUCE_IGM_SW), 1)
   OBJ += spruce_igm_sw.o
endif
ifneq ($(filter 1,$(HAVE_SPRUCE_IGM) $(HAVE_SPRUCE_IGM_SW)),)
   OBJ += spruce_igm_theme.o \
          spruce_igm_items.o
endif
