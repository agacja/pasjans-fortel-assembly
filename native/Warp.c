#include "Warp.h"
void PFWarpFrameC(const uint32_t *source,uint32_t *out,unsigned w,unsigned h,unsigned frame) {
    if(!w || !h) return;
    if(frame>240) frame=240;
    int amp=(frame<80?frame:80)/2,fold=frame>80?frame-80:0;
    if(fold>80) fold=80;int zoom=256+fold*6;
    for(unsigned y=0;y<h;y++) {
        int sy=(int)h/2+(((int)y-(int)h/2)*zoom>>8);
        int wave=((y+frame*3)&127)-64;if(wave<0) wave=-wave;
        int shift=((wave-32)*amp)>>5;
        for(unsigned x=0;x<w;x++) {
            int sx=(int)w/2+(((int)x-(int)w/2)*zoom>>8)+shift;
            *out++=(unsigned)sx<w && (unsigned)sy<h?source[sy*w+sx]:0xff203510;
        }
    }
}
