#include "../native/Kernels.h"
#include "../native/Warp.h"
#include <assert.h>
#include <mach/mach_time.h>
#include <sys/resource.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int PFCardAcceptC_O3(const PFCardMove *);
int PFCanRemoveC_O3(const PFMask *,const PFMask *,const PFMask *,const PFMask *);
void PFFillPixelsC_O3(uint32_t *,uint32_t,size_t);
void PFXorBytesC_O3(uint8_t *,const uint8_t *,size_t);
void PFWarpFrameC_O3(const uint32_t *,uint32_t *,unsigned,unsigned,unsigned);
typedef void (*Warp)(const uint32_t *,uint32_t *,unsigned,unsigned,unsigned);
typedef void (*Fill)(uint32_t *,uint32_t,size_t);
typedef void (*Xor)(uint8_t *,const uint8_t *,size_t);
static Warp warps[]={PFWarpFrameC,PFWarpFrameAsm,PFWarpFrameC_O3};
static Fill fills[]={PFFillPixelsC,PFFillPixelsAsm,PFFillPixelsC_O3};
static Xor xors[]={PFXorBytesC,PFXorBytesAsm,PFXorBytesC_O3};
static int (*cards[])(const PFCardMove *)={PFCardAcceptC,PFCardAcceptAsm,PFCardAcceptC_O3};
static PFCheck masks[]={PFCanRemoveC,PFCanRemoveAsm,PFCanRemoveC_O3};
static const char *variants[]={"C_Os","ASM","C_O3"};
static volatile uint64_t sink;
static uint32_t source[384*512],output[384*512],reference[384*512];
static PFCardMove cardCases[6000];static size_t cardCount;
typedef struct { PFMask a,l,r,p; } MaskCase;
static MaskCase maskCases[288];
enum { WARP, MOSAIC, XOR, CARDS, MASKS };
typedef struct { const char *name;unsigned kind,width,height;size_t bytes; } Work;
static double cpuTime(void) {
    struct rusage usage;assert(getrusage(RUSAGE_SELF,&usage)==0);
    return usage.ru_utime.tv_sec+usage.ru_utime.tv_usec*1e-6+usage.ru_stime.tv_sec+usage.ru_stime.tv_usec*1e-6;
}
static void makeCards(int freeCell,unsigned difficulty) {
    cardCount=0;unsigned cells=6-2*difficulty;
    for(unsigned suit=0;suit<4;suit++) for(unsigned rank=1;rank<=13;rank++) {
        for(unsigned target=0;target<=52;target++) {
            unsigned cap=freeCell?(1+target%(cells+1))<<(target%4):52;if(cap>52) cap=52;
            cardCases[cardCount++]=(PFCardMove){rank,suit,target?(target-1)%13+1:0,target?(target-1)/13:0,1+target%rank,cap,PFCardTableau,freeCell};
        }
        for(unsigned suit2=0;suit2<4;suit2++) for(unsigned rank2=0;rank2<=13;rank2++)
            cardCases[cardCount++]=(PFCardMove){rank,suit,rank2,suit2,1,52,PFCardFoundation,freeCell};
        if(freeCell) for(unsigned occupied=0;occupied<2;occupied++)
            cardCases[cardCount++]=(PFCardMove){rank,suit,occupied?7:0,0,1,52,PFCardCell,1};
    }
}
static void mosaic(Fill fill,uint32_t *dst) {
    for(unsigned block=32;block;block>>=1)
        for(unsigned y=0;y<256;y+=block) for(unsigned x=0;x<256;x+=block)
            for(unsigned row=0;row<block;row++) fill(dst+(y+row)*256+x,source[(y+block/2)*256+x+block/2],block);
}
static void run(const Work *work,unsigned variant,unsigned repeats) {
    uint64_t sum=0;
    for(unsigned repeat=0;repeat<repeats;repeat++) {
        if(work->kind==WARP) {
            for(unsigned frame=0;frame<240;frame++) warps[variant](source,output,work->width,work->height,frame);
        } else if(work->kind==MOSAIC) mosaic(fills[variant],output);
        else if(work->kind==XOR) xors[variant]((uint8_t *)output,(uint8_t *)source,work->bytes);
        else if(work->kind==CARDS) for(size_t i=0;i<cardCount;i++) sum+=cards[variant](cardCases+i);
        else for(unsigned i=0;i<288;i++) { MaskCase *m=maskCases+i;sum+=masks[variant](&m->a,&m->l,&m->r,&m->p); }
    }
    sink=sum+output[0];
}
static void verify(const Work *w) {
    if(w->kind==WARP) {
        for(unsigned frame=0;frame<240;frame++) {
            warps[0](source,reference,w->width,w->height,frame);
            for(unsigned v=1;v<3;v++) { warps[v](source,output,w->width,w->height,frame);assert(!memcmp(reference,output,w->width*w->height*4)); }
        }
    } else if(w->kind==MOSAIC) {
        mosaic(fills[0],reference);for(unsigned v=1;v<3;v++) { mosaic(fills[v],output);assert(!memcmp(reference,output,256*256*4)); }
    } else if(w->kind==XOR) {
        memset(reference,0x73,w->bytes);xors[0]((uint8_t *)reference,(uint8_t *)source,w->bytes);
        for(unsigned v=1;v<3;v++) { memset(output,0x73,w->bytes);xors[v]((uint8_t *)output,(uint8_t *)source,w->bytes);assert(!memcmp(reference,output,w->bytes)); }
    } else if(w->kind==CARDS) {
        for(size_t i=0;i<cardCount;i++) for(unsigned v=1;v<3;v++) assert(cards[0](cardCases+i)==cards[v](cardCases+i));
    } else for(unsigned i=0;i<288;i++) for(unsigned v=1;v<3;v++) {
        MaskCase *m=maskCases+i;assert(masks[0](&m->a,&m->l,&m->r,&m->p)==masks[v](&m->a,&m->l,&m->r,&m->p));
    }
}
int main(void) {
    mach_timebase_info_data_t base;mach_timebase_info(&base);double scale=(double)base.numer/base.denom*1e-9;
    for(unsigned i=0;i<384*512;i++) source[i]=i*83u|0xff000000u;
    for(unsigned i=0;i<288;i++) for(unsigned k=0;k<3;k++) {
        maskCases[i].p.word[k]=UINT64_C(0x81f7a2d6580cb394)^(i*7919u);
        maskCases[i].a.word[k]=i%2?UINT64_C(1)<<((i+k)%64):0;
        maskCases[i].l.word[k]=i%3?UINT64_C(1)<<((i+k*7)%64):0;
        maskCases[i].r.word[k]=i%5?UINT64_C(1)<<((i+k*13)%64):0;
    }
    Work work[]={{"warp_384x216",WARP,384,216,0},{"warp_384x248",WARP,384,248,0},{"warp_384x512",WARP,384,512,0},
                 {"mosaic_six_stages",MOSAIC,0,0,0},{"history_xor_4096",XOR,0,0,4096},{"history_xor_65536",XOR,0,0,65536},
                 {"klondike_rules",CARDS,0,0,0},{"freecell_easy_rules",CARDS,1,0,0},{"freecell_standard_rules",CARDS,1,1,0},{"freecell_hard_rules",CARDS,1,2,0},{"mahjong_blockers_mixed",MASKS,0,0,0}};
    puts("case,variant,round,repeats,operations_per_repeat,wall_seconds,cpu_seconds");fflush(stdout);
    for(size_t i=0;i<sizeof(work)/sizeof(*work);i++) {
        Work *w=work+i;if(w->kind==CARDS) makeCards(w->width,w->height);verify(w);
        for(unsigned v=0;v<3;v++) run(w,v,2);
        unsigned repeats=1;double elapsed;
        do { uint64_t start=mach_absolute_time();run(w,0,repeats);elapsed=(mach_absolute_time()-start)*scale;if(elapsed<.04) repeats*=2; } while(elapsed<.04);
        unsigned long operations=w->kind==WARP?240:w->kind==CARDS?cardCount:w->kind==MASKS?288:1;
        for(unsigned round=0;round<11;round++) for(unsigned slot=0;slot<3;slot++) {
            unsigned v=(round+slot)%3;double cpu=cpuTime();uint64_t start=mach_absolute_time();run(w,v,repeats);
            double wall=(mach_absolute_time()-start)*scale;cpu=cpuTime()-cpu;
            printf("%s,%s,%u,%u,%lu,%.9f,%.9f\n",w->name,variants[v],round,repeats,operations,wall,cpu);
        }
        fflush(stdout);
    }
    return 0;
}
