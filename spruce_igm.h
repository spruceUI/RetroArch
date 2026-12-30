#ifndef SPRUCE_IGM_H
#define SPRUCE_IGM_H

#include <boolean.h>

#include "gfx/gfx_display.h"

bool spruce_igm_is_enabled(void);
void spruce_igm_toggle(void);
bool spruce_igm_is_active(void);
void spruce_igm_process_pending(void);
void spruce_igm_frame(
      gfx_display_t *p_disp,
      void *userdata,
      unsigned video_dims);

#endif /* SPRUCE_IGM_H */
