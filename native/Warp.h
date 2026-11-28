#include <stdint.h>
// Distinct, tightly packed width*height RGBA buffers; dimensions 1..32767.
// Zero width or height performs no memory access. Frames above 240 are clamped.
void PFWarpFrameC(const uint32_t *source,uint32_t *output,unsigned width,unsigned height,unsigned frame);
#if defined(__x86_64__)
void PFWarpFrameAsm(const uint32_t *source,uint32_t *output,unsigned width,unsigned height,unsigned frame);
#define PFWarpFrame PFWarpFrameAsm
#else
#define PFWarpFrame PFWarpFrameC
#endif
