#ifndef PF_PARADE_H
#define PF_PARADE_H
#include <stdbool.h>
#if defined(__x86_64__)
// Main-thread API. The module owns the overlay, timer, bitmaps and event handlers.
// owner receives -assemblyParadeFinished after normal completion or Escape.
// Cancellation releases all module-owned objects without invoking the callback.
bool PFParadeStart(void *gameWindow,void *dogPhoto,int mahjong,void *owner);
void PFParadeCancel(void);
bool PFParadeIsActive(void);
void PFParadePosition(double progress,double outXY[2]);
#endif
#endif
