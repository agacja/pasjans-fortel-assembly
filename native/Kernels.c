#include "Kernels.h"
_Static_assert(sizeof(PFMask)==24, "Assembly expects three 64-bit mask words");
_Static_assert(sizeof(PFCardMove)==8 && offsetof(PFCardMove,kind)==6 && offsetof(PFCardMove,freeCell)==7,
               "Assembly expects the eight-byte card move layout");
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

int PFCardAcceptC(const PFCardMove *m) {
    if(m->kind==PFCardCell) return m->targetRank==0 && m->count==1;
    if(m->kind==PFCardFoundation)
        return m->count==1 && m->suit==m->targetSuit && m->rank==m->targetRank+1;
    if(m->freeCell && m->count>m->capacity) return 0;
    if(m->targetRank==0) return m->freeCell || m->rank==13;
    unsigned red=m->suit==1 || m->suit==2, targetRed=m->targetSuit==1 || m->targetSuit==2;
    return m->targetRank==m->rank+1 && red!=targetRed;
}

void PFXorBytesC(uint8_t *destination,const uint8_t *source,size_t length) {
    for(size_t i=0;i<length;i++) destination[i]^=source[i];
}
