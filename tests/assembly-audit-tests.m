#import <Foundation/Foundation.h>
#import "../native/Kernels.h"
#import "../native/Warp.h"
#import "../native/Parade.h"
#include <assert.h>
#include <sys/mman.h>
#include <unistd.h>
#include <string.h>
#include <stdio.h>

int PFAuditCall(void (*function)(void),const uintptr_t arguments[6],double floating);
void PFParadeTestConfigure(double,double,double,double);
void PFParadeTestBounds(unsigned,double[4]);
void PFParadeTestMosaic(const uint32_t *,unsigned,uint32_t *);
typedef struct { uint8_t *mapping,*bytes;size_t mappingSize,capacity; } Guarded;
static BOOL guardAtEnd;
static Guarded Buffer(size_t bytes) {
    size_t page=(size_t)sysconf(_SC_PAGESIZE),capacity=((MAX(bytes,1)+page-1)/page)*page;
    uint8_t *mapping=mmap(NULL,capacity+2*page,PROT_NONE,MAP_PRIVATE|MAP_ANON,-1,0);assert(mapping!=MAP_FAILED);
    assert(mprotect(mapping+page,capacity,PROT_READ|PROT_WRITE)==0);
    return (Guarded){mapping,mapping+page+(guardAtEnd?capacity-bytes:0),capacity+2*page,capacity};
}
static void Release(Guarded b) { assert(munmap(b.mapping,b.mappingSize)==0); }
static void Check(void (*function)(void),uintptr_t a,uintptr_t b,uintptr_t c,uintptr_t d,uintptr_t e,double fp) {
    uintptr_t args[6]={a,b,c,d,e,0};assert(PFAuditCall(function,args,fp));
}
#define FN(f) ((void (*)(void))(f))
#define PTR(p) ((uintptr_t)(p))
int main(void) {
    @autoreleasepool {
      for(unsigned edge=0;edge<2;edge++) {
        guardAtEnd=edge!=0;
        Guarded mask=Buffer(24),other=Buffer(24),intersection=Buffer(24),move=Buffer(8);
        memset(mask.bytes,0,24);memset(other.bytes,255,24);
        Check(FN(PFCanRemoveAsm),PTR(mask.bytes),PTR(other.bytes),PTR(other.bytes),PTR(other.bytes),0,0);
        Check(FN(PFIntersectionAsm),PTR(mask.bytes),PTR(other.bytes),PTR(intersection.bytes),0,0,0);
        PFIntersectionAsm((PFMask *)mask.bytes,(PFMask *)other.bytes,(uint64_t *)intersection.bytes);
        for(unsigned i=0;i<24;i++) assert(!intersection.bytes[i]);
        for(unsigned kind=0;kind<3;kind++) {
            *(PFCardMove *)move.bytes=(PFCardMove){1,1,0,1,1,4,kind,1};
            Check(FN(PFCardAcceptAsm),PTR(move.bytes),0,0,0,0,0);
            assert(PFCardAcceptAsm((PFCardMove *)move.bytes)==PFCardAcceptC((PFCardMove *)move.bytes));
        }
        Release(mask);Release(other);Release(intersection);Release(move);
        for(unsigned count=0;count<=1024;count++) {
            Guarded src=Buffer(count),dst=Buffer(count),pixels=Buffer(count*4);
            memset(src.bytes,0x35,count);memset(dst.bytes,0x59,count);
            Check(FN(PFXorBytesAsm),PTR(dst.bytes),PTR(src.bytes),count,0,0,0);
            for(unsigned i=0;i<count;i++) assert(dst.bytes[i]==(0x35^0x59));
            Check(FN(PFFillPixelsAsm),PTR(pixels.bytes),0x12345678,count,0,0,0);
            for(unsigned i=0;i<count;i++) assert(((uint32_t *)pixels.bytes)[i]==0x12345678);
            Release(src);Release(dst);Release(pixels);
        }
        unsigned sizes[][2]={{1,1},{17,13},{383,215},{384,512}};
        for(unsigned size=0;size<4;size++) {
            unsigned w=sizes[size][0],h=sizes[size][1];size_t bytes=w*h*4;
            Guarded src=Buffer(bytes),dst=Buffer(bytes),reference=Buffer(bytes);
            for(unsigned i=0;i<w*h;i++) ((uint32_t *)src.bytes)[i]=i*41;
            for(unsigned frame=0;frame<242;frame++) {
                Check(FN(PFWarpFrameAsm),PTR(src.bytes),PTR(dst.bytes),w,h,frame,0);
                PFWarpFrameC((uint32_t *)src.bytes,(uint32_t *)reference.bytes,w,h,frame);
                assert(!memcmp(dst.bytes,reference.bytes,bytes));
            }
            Release(src);Release(dst);Release(reference);
        }
        Check(FN(PFWarpFrameAsm),0,0,0,512,0,0);Check(FN(PFWarpFrameAsm),0,0,384,0,0,0);
        PFParadeTestConfigure(1366,724,683,362);double xy[2],bounds[4];
        for(unsigned frame=0;frame<240;frame++) {
            Check(FN(PFParadePosition),PTR(xy),0,0,0,0,frame/239.0);
            Check(FN(PFParadeTestBounds),frame,PTR(bounds),0,0,0,0);
        }
        Guarded source=Buffer(256*256*4),out=Buffer(256*256*4);
        memset(source.bytes,0x7e,256*256*4);
        for(unsigned stage=0;stage<6;stage++) Check(FN(PFParadeTestMosaic),PTR(source.bytes),stage*10,PTR(out.bytes),0,0,0);
        Release(source);Release(out);
        Check(FN(PFParadeIsActive),0,0,0,0,0,0);Check(FN(PFParadeCancel),0,0,0,0,0,0);
      }
        puts("PASS: 7,026 ABI calls; guard pages at both ends of mask/card, XOR/fill, warp and mosaic buffers; zero-size no-access paths.");
    }return 0;
}
