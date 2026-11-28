#ifndef PF_KERNELS_H
#define PF_KERNELS_H
#include <stddef.h>
#include <stdint.h>
typedef struct { uint64_t word[3]; } PFMask;
enum { PFCardTableau=0, PFCardFoundation=1, PFCardCell=2 };
// Valid cards and a selectable sequence; same-pile and covered-target checks belong to the caller.
typedef struct {
    uint8_t rank,suit,targetRank,targetSuit,count,capacity,kind,freeCell;
} PFCardMove;
int PFCardAcceptC(const PFCardMove *move);
// Buffers must be disjoint or identical, with at least length accessible bytes.
// Unaligned addresses and zero length are supported.
void PFXorBytesC(uint8_t *destination,const uint8_t *source,size_t length);
typedef int (*PFCheck)(const PFMask *,const PFMask *,const PFMask *,const PFMask *);
int PFCanRemoveC(const PFMask *above,const PFMask *left,const PFMask *right,const PFMask *present);
void PFFillPixelsC(uint32_t *pixels,uint32_t color,size_t count);
void PFIntersectionC(const PFMask *,const PFMask *,uint64_t out[3]);
#if defined(__x86_64__)
void PFXorBytesAsm(uint8_t *destination,const uint8_t *source,size_t length);
#define PFXorBytes PFXorBytesAsm
int PFCardAcceptAsm(const PFCardMove *move);
#define PFCardAccept PFCardAcceptAsm
void PFIntersectionAsm(const PFMask *,const PFMask *,uint64_t out[3]);
#define PFIntersection PFIntersectionAsm
int PFCanRemoveAsm(const PFMask *,const PFMask *,const PFMask *,const PFMask *);
void PFFillPixelsAsm(uint32_t *,uint32_t,size_t);
#define PFCanRemove PFCanRemoveAsm
#define PFFillPixels PFFillPixelsAsm
#else
#define PFXorBytes PFXorBytesC
#define PFCardAccept PFCardAcceptC
#define PFIntersection PFIntersectionC
#define PFCanRemove PFCanRemoveC
#define PFFillPixels PFFillPixelsC
#endif
#endif
