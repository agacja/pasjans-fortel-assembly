#include "Kernels.h"
static int intersects(const PFMask *a,const PFMask *p) {
    return ((a->word[0]&p->word[0])|(a->word[1]&p->word[1])|(a->word[2]&p->word[2]))!=0;
}
// Same contract as the assembly. Compiled with the same optimization level.
int PFCanRemoveC(const PFMask *a,const PFMask *l,const PFMask *r,const PFMask *p) {
    return !intersects(a,p) && (!intersects(l,p) || !intersects(r,p));
}
void PFFillPixelsC(uint32_t *pixels,uint32_t color,size_t count) {
    for(size_t i=0;i<count;i++) pixels[i]=color;
}

void PFIntersectionC(const PFMask *a,const PFMask *b,uint64_t out[3]) { for(size_t i=0;i<3;i++) out[i]=a->word[i]&b->word[i]; }
