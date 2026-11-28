#ifndef PF_KERNELS_H
#define PF_KERNELS_H
#include <stddef.h>
#include <stdint.h>
typedef struct { uint64_t word[3]; } PFMask;
typedef int (*PFCheck)(const PFMask *,const PFMask *,const PFMask *,const PFMask *);
int PFCanRemoveC(const PFMask *above,const PFMask *left,const PFMask *right,const PFMask *present);
void PFFillPixelsC(uint32_t *pixels,uint32_t color,size_t count);
void PFIntersectionC(const PFMask *,const PFMask *,uint64_t out[3]);
#if defined(__x86_64__)
void PFIntersectionAsm(const PFMask *,const PFMask *,uint64_t out[3]);
#define PFIntersection PFIntersectionAsm
int PFCanRemoveAsm(const PFMask *,const PFMask *,const PFMask *,const PFMask *);
void PFFillPixelsAsm(uint32_t *,uint32_t,size_t);
#define PFCanRemove PFCanRemoveAsm
#define PFFillPixels PFFillPixelsAsm
#else
#define PFIntersection PFIntersectionC
#define PFCanRemove PFCanRemoveC
#define PFFillPixels PFFillPixelsC
#endif
#endif
