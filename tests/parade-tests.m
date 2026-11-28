#import <Foundation/Foundation.h>
#import "../native/Parade.h"
#include <assert.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
void PFParadeTestConfigure(double w,double h,double x,double y);
void PFParadeTestBounds(unsigned frame,double out[4]);
void PFParadeTestMosaic(const uint32_t *source,unsigned frame,uint32_t *out);
static uint32_t source[256*256],output[256*256+8];
int main(void) {
    @autoreleasepool {
        double sizes[][2]={{1366,724},{1728,1050},{1024,600}};
        for(unsigned s=0;s<3;s++) {
            double w=sizes[s][0],h=sizes[s][1],xy[2];PFParadeTestConfigure(w,h,w/2,h/2);
            PFParadePosition(0,xy);assert(fabs(xy[0]-w/2)<1e-9 && fabs(xy[1]-h/2)<1e-9);
            PFParadePosition(.22,xy);assert(fabs(xy[0]-165)<1e-9 && fabs(xy[1]-h*.74)<1e-9);
            PFParadePosition(.56,xy);assert(fabs(xy[0]-(w-165))<1e-9);
            PFParadePosition(1,xy);assert(fabs(xy[0]-w/2)<1e-9 && fabs(xy[1]-h/2)<1e-9);
            for(unsigned frame=0;frame<240;frame++) {
                double bounds[4];PFParadeTestBounds(frame,bounds);PFParadePosition(frame/239.0,xy);
                assert(isfinite(xy[0]) && isfinite(xy[1]));assert(bounds[0]<=xy[0]-114 && bounds[1]<=xy[1]-144);
                assert(bounds[2]>=xy[0]+114 && bounds[3]>=xy[1]+144);
                assert(bounds[0]>=0 && bounds[1]>=0 && bounds[2]<=w && bounds[3]<=h);
            }
        }
        for(unsigned i=0;i<256*256;i++) source[i]=0xff000000u|i*13;
        for(unsigned stage=0;stage<6;stage++) {
            for(unsigned i=0;i<256*256+8;i++) output[i]=0x12345678;
            PFParadeTestMosaic(source,stage*10,output+4);unsigned block=32>>stage;
            for(unsigned y=0;y<256;y++) for(unsigned x=0;x<256;x++) {
                unsigned sy=block==1?y:(y/block)*block+block/2,sx=block==1?x:(x/block)*block+block/2;
                assert(output[4+y*256+x]==source[sy*256+sx]);
            }
            for(unsigned i=0;i<4;i++) { assert(output[i]==0x12345678);assert(output[256*256+4+i]==0x12345678); }
        }
        assert(!PFParadeIsActive());PFParadeCancel();assert(!PFParadeIsActive());
        puts("PASS: handwritten assembly motion endpoints, 720 scene bounds and all 393,216 mosaic pixels, including output canaries.");
    }return 0;
}
