#include <stdint.h>
void PFWarpFrameC(const uint32_t *source,uint32_t *output,unsigned width,unsigned height,unsigned frame);
#if defined(__x86_64__)
void PFWarpFrameAsm(const uint32_t *source,uint32_t *output,unsigned width,unsigned height,unsigned frame);
#define PFWarpFrame PFWarpFrameAsm
#else
#define PFWarpFrame PFWarpFrameC
#endif
