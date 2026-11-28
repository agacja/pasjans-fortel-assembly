#import <Cocoa/Cocoa.h>
#include <CommonCrypto/CommonDigest.h>
#include <assert.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
#include <sys/resource.h>
#include <stdio.h>

// Use the production view without opening windows, starting timers or capturing the desktop.
@interface PFBendView : NSView
@property(retain) NSBitmapImageRep *source;
@property(retain) NSBitmapImageRep *pixels;
@property(retain) NSBitmapImageRep *dogSource;
@property(retain) NSBitmapImageRep *dogPixels;
@property(retain) NSArray *sprites;
@property NSUInteger block;
- (void)advance:(NSUInteger)frame;
@end

static NSBitmapImageRep *bitmap(NSInteger w, NSInteger h) {
    NSBitmapImageRep *rep=[[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
        pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES
        isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:w*4 bitsPerPixel:32] autorelease];
    assert(rep.bitmapData);memset(rep.bitmapData,0,w*h*4);return rep;
}
static double cpuTime(void) {
    struct rusage r;assert(!getrusage(RUSAGE_SELF,&r));
    return r.ru_utime.tv_sec+r.ru_stime.tv_sec+(r.ru_utime.tv_usec+r.ru_stime.tv_usec)*1e-6;
}
static void memory(uint64_t *resident,uint64_t *footprint) {
    task_vm_info_data_t info;mach_msg_type_number_t count=TASK_VM_INFO_COUNT;
    assert(task_info(mach_task_self(),TASK_VM_INFO,(task_info_t)&info,&count)==KERN_SUCCESS);
    *resident=info.resident_size;*footprint=info.phys_footprint;
}
static void cycle(PFBendView *view,NSBitmapImageRep *target,CC_SHA256_CTX *digest) {
    view.block=0;
    for(NSUInteger frame=0;frame<240;frame++) @autoreleasepool {
        [view advance:frame];[view drawRect:view.bounds];
        if(digest) CC_SHA256_Update(digest,target.bitmapData,(CC_LONG)(target.bytesPerRow*target.pixelsHigh));
    }
}
int main(int argc,const char **argv) {
    assert(argc==3);
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSString *root=[NSString stringWithUTF8String:argv[1]];
        NSString *resources=[NSString stringWithUTF8String:argv[2]];
        PFBendView *view=[[PFBendView alloc] initWithFrame:NSMakeRect(0,0,1366,768)];
        view.source=bitmap(384,216);view.pixels=bitmap(384,216);
        view.dogSource=bitmap(256,256);view.dogPixels=bitmap(256,256);
        for(unsigned i=0;i<384*216;i++) ((uint32_t *)view.source.bitmapData)[i]=(i*83u)|0xff000000u;
        NSImage *dog=[[[NSImage alloc] initWithContentsOfFile:[root stringByAppendingPathComponent:@"assets/card-photo.png"]] autorelease];assert(dog);
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:view.dogSource]];
        [dog drawInRect:NSMakeRect(0,0,256,256) fromRect:NSZeroRect operation:NSCompositeCopy fraction:1];
        [NSGraphicsContext restoreGraphicsState];
        NSMutableArray *sprites=[NSMutableArray array];
        for(unsigned i=0;i<8;i++) {
            NSImage *sprite=[[[NSImage alloc] initWithContentsOfFile:[resources stringByAppendingPathComponent:[NSString stringWithFormat:@"parade-card-%u.png",i]]] autorelease];
            assert(sprite);[sprites addObject:sprite];
        }
        view.sprites=sprites;
        NSBitmapImageRep *target=bitmap(1366,768);
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:target]];
        CC_SHA256_CTX digest;CC_SHA256_Init(&digest);cycle(view,target,&digest);
        unsigned char bytes[CC_SHA256_DIGEST_LENGTH];CC_SHA256_Final(bytes,&digest);
        printf("{\"sha256\":\"");for(unsigned i=0;i<sizeof(bytes);i++) printf("%02x",bytes[i]);printf("\",\"samples\":[");
        mach_timebase_info_data_t base;mach_timebase_info(&base);
        double scale=(double)base.numer/base.denom*1e-9;
        uint64_t rss,footprint;memory(&rss,&footprint);
        uint64_t beforeRSS=rss,beforeFootprint=footprint;
        for(unsigned round=0;round<3;round++) {
            double cpu=cpuTime();uint64_t start=mach_absolute_time();cycle(view,target,NULL);
            double wall=(mach_absolute_time()-start)*scale;cpu=cpuTime()-cpu;
            memory(&rss,&footprint);
            printf("%s{\"wall_seconds\":%.9f,\"cpu_seconds\":%.9f,\"resident_bytes\":%llu,\"footprint_bytes\":%llu}",
                round?",":"",wall,cpu,(unsigned long long)rss,(unsigned long long)footprint);
        }
        printf("],\"warm_resident_bytes\":%llu,\"warm_footprint_bytes\":%llu}\n",(unsigned long long)beforeRSS,(unsigned long long)beforeFootprint);
        [NSGraphicsContext restoreGraphicsState];[view release];
    }
    return 0;
}
