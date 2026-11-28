#import <Foundation/Foundation.h>
#import "../native/Kernels.h"
#import "../native/Nose.h"
#import "../native/Mahjong.h"
#include <assert.h>
#include <string.h>
#include <stdio.h>
static uint64_t rng=UINT64_C(0x123456789abcdef0);
static uint64_t random64(void) { rng^=rng<<13;rng^=rng>>7;rng^=rng<<17;return rng; }
int main(void) {
    @autoreleasepool {
        for(size_t trial=0;trial<50000;trial++) {
            PFMask a,l,r,p;
            for(size_t i=0;i<3;i++) { a.word[i]=random64();l.word[i]=random64();r.word[i]=random64();p.word[i]=random64(); }
            // Mix empty, sparse, and dense masks; all three words matter.
            if(trial%2==0) memset(&a,0,sizeof a);
            if(trial%3==0) memset(&l,0,sizeof l);
            if(trial%5==0) memset(&r,0,sizeof r);
            if(trial%7==0) for(size_t i=0;i<3;i++) p.word[i]=UINT64_C(1)<<(trial%64);
            assert(PFCanRemoveC(&a,&l,&r,&p)==PFCanRemove(&a,&l,&r,&p));
            uint64_t x[3],y[3];PFIntersection(&a,&p,x);PFIntersectionC(&a,&p,y);assert(memcmp(x,y,sizeof x)==0);
        }
        for(size_t count=0;count<=1024;count++) for(size_t offset=0;offset<4;offset++) {
            uint32_t a[1032],b[1032];memset(a,0x5a,sizeof a);memset(b,0x5a,sizeof b);uint32_t color=(uint32_t)random64();
            PFFillPixels(a+offset,color,count);PFFillPixelsC(b+offset,color,count);assert(memcmp(a,b,sizeof a)==0);
        }
        for(NSInteger level=0;level<3;level++) for(NSInteger trial=0;trial<8;trial++) {
            NSMutableDictionary *s=PFMJNewSolo(level);NSUInteger steps=0;
            while(steps++<100) {
                NSDictionary *hint=PFNoseSolo(s);if(!hint) break;
                assert(PFMJRemovePair(s,[hint[@"a"] integerValue],[hint[@"b"] integerValue]));assert(PFMJValidSolo(s));
            }
            for(NSDictionary *tile in s[@"tiles"]) assert([tile[@"removed"] boolValue]);
            s=PFMJNewSolo(level);NSArray *pairs=PFMJSoloHints(s);NSArray *other=[pairs lastObject];assert(PFMJRemovePair(s,[other[0] integerValue],[other[1] integerValue]));
            NSDictionary *h=PFNoseSolo(s);if(h) assert(PFMJRemovePair(s,[h[@"a"] integerValue],[h[@"b"] integerValue]));
            NSDictionary *trace=PFCPUSnapshot(s,0);assert([trace[@"free"] boolValue]==[PFMJFreeTiles(s) containsIndex:0]);
        }
        puts("PASS: 50,000 C/ASM comparisons, full-word traces, 4,100 pixel guard tests, complete Nos Fortela solutions on every level.");
        puts([PFCPURace() UTF8String]);
    }
    return 0;
}
