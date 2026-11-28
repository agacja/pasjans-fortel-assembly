#import "TableView.h"
#import "Kernels.h"
#import "Warp.h"
#include <dlfcn.h>
#include <math.h>

@interface PFBendWindow : NSWindow
@end
@implementation PFBendWindow
- (BOOL)canBecomeKeyWindow { return YES; }
@end
@interface PFBendView : NSView
@property(assign) PFTableView *owner;
@property(retain) NSTimer *timer;
@property(retain) NSBitmapImageRep *source;
@property(retain) NSBitmapImageRep *pixels;
@property(retain) NSBitmapImageRep *dogSource;
@property(retain) NSBitmapImageRep *dogPixels;
@property(retain) NSArray *sprites;
@property NSTimeInterval began;
@property NSUInteger frameIndex;
@property NSUInteger block;
- (void)stop;
@end
static NSBitmapImageRep *Bitmap(NSInteger w,NSInteger h) {
    return [[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:w*4 bitsPerPixel:32] autorelease];
}
static BOOL CopyImage(CGImageRef image,NSBitmapImageRep *bitmap) {
    if(!image || !bitmap.bitmapData) return NO;
    NSGraphicsContext *context=[NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
    if(!context.graphicsPort) return NO;
    CGContextDrawImage((CGContextRef)context.graphicsPort,CGRectMake(0,0,bitmap.pixelsWide,bitmap.pixelsHigh),image);
    return YES;
}
@implementation PFBendView
- (BOOL)acceptsFirstResponder { return YES; }
- (void)start {
    self.began=[NSProcessInfo processInfo].systemUptime;self.block=0;
    NSButton *stop=[[[PFExtraButton alloc] initWithFrame:NSMakeRect(16,self.bounds.size.height-48,220,30)] autorelease];
    stop.title=@"Przywróć pulpit · Esc";stop.bezelStyle=NSRoundedBezelStyle;stop.target=self;stop.action=@selector(finish:);[self addSubview:stop];
    [self advance:0];self.timer=[NSTimer scheduledTimerWithTimeInterval:1.0/24 target:self selector:@selector(tick:) userInfo:nil repeats:YES];self.timer.tolerance=.008;
}
- (void)advance:(NSUInteger)frame {
    if(frame>=240) { [self finish:nil];return; }
    self.frameIndex=frame;
    PFWarpFrame((const uint32_t *)self.source.bitmapData,(uint32_t *)self.pixels.bitmapData,(unsigned)self.pixels.pixelsWide,(unsigned)self.pixels.pixelsHigh,(unsigned)frame);
    if(frame>=145) {
        NSUInteger stage=MIN(5,(frame-145)/10),block=32>>stage;
        if(block!=self.block) {
            self.block=block;uint32_t *src=(uint32_t *)self.dogSource.bitmapData,*dst=(uint32_t *)self.dogPixels.bitmapData;
            for(NSUInteger y=0;y<256;y+=block) for(NSUInteger x=0;x<256;x+=block)
                for(NSUInteger row=0;row<block;row++) PFFillPixels(dst+(y+row)*256+x,src[(y+block/2)*256+x+block/2],block);
        }
    }
    [self setNeedsDisplay:YES];
}
- (void)tick:(NSTimer *)timer { [self advance:(NSUInteger)MAX(0,([NSProcessInfo processInfo].systemUptime-self.began)*24)]; }
- (void)stop { [self.timer invalidate];self.timer=nil; }
- (void)finish:(id)sender { [self retain];[self.owner cancelBend];[self release]; }
- (void)keyDown:(NSEvent *)event { if(event.keyCode==53) [self finish:nil]; }
- (void)drawRect:(NSRect)dirty {
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height,t=self.frameIndex/24.0;
    [[NSColor clearColor] setFill];NSRectFillUsingOperation(dirty,NSCompositeCopy);
    [NSGraphicsContext saveGraphicsState];CGContextRef cg=(CGContextRef)[NSGraphicsContext currentContext].graphicsPort;
    CGContextSetAlpha(cg,MIN(1,MAX(0,(10-t)/.9)));
    [self.pixels drawInRect:self.bounds fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1 respectFlipped:NO hints:@{NSImageHintInterpolation:@(NSImageInterpolationHigh)}];
    if(self.frameIndex>=65) {
        CGFloat appearance=MIN(1,(self.frameIndex-65)/25.0);
        for(NSUInteger i=0;i<16;i++) {
            CGFloat phase=fmod(t*.22+i/16.0,1),radius=phase*MIN(w,h)*.82;
            CGFloat angle=i*2.399+t*.42,cw=28+phase*85,ch=cw*1.4;
            [NSGraphicsContext saveGraphicsState];NSAffineTransform *tr=[NSAffineTransform transform];
            [tr translateXBy:w/2+cos(angle)*radius yBy:h/2+sin(angle)*radius*.70];[tr rotateByRadians:angle+M_PI/2];[tr concat];
            [self.sprites[i%self.sprites.count] drawInRect:NSMakeRect(-cw/2,-ch/2,cw,ch) fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:appearance*MIN(1,phase*5)];
            [NSGraphicsContext restoreGraphicsState];
        }
    }
    if(self.frameIndex>=145) {
        CGFloat emerge=MIN(1,(self.frameIndex-145)/45.0);emerge=emerge*emerge*(3-2*emerge);
        CGFloat size=(50+MIN(w,h)*.58*emerge);NSRect photo=NSMakeRect((w-size)/2,(h-size)/2,size,size);
        [[NSColor colorWithCalibratedRed:.88 green:.75 blue:.48 alpha:1] setFill];NSRectFill(NSInsetRect(photo,-8,-8));
        [self.dogPixels drawInRect:photo fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1 respectFlipped:NO hints:@{NSImageHintInterpolation:@(NSImageInterpolationNone)}];
    }
    [NSGraphicsContext restoreGraphicsState];
}
- (void)dealloc { [self stop];[_source release];[_pixels release];[_dogSource release];[_dogPixels release];[_sprites release];[super dealloc]; }
@end
@implementation PFTableView (DesktopBend)
- (void)bendUnavailable {
    self.dialogOpen=self.choosingGame;[self syncTimer];
    NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.messageText=@"Nie udało się przygotować pokazu";
    alert.informativeText=@"Brakuje grafiki lub pamięci na animację. Możesz dalej grać i spróbować ponownie później.";
    [alert addButtonWithTitle:@"Wróć do gry"];[self runAlert:alert];
}
- (void)bendDesktop:(id)sender {
    if([self extraIsOpen]) return;
    if(self.bendView || self.assemblyBusy || self.finishTimer || (self.dialogOpen && !self.choosingGame)) return;
    NSAlert *ask=[[[NSAlert alloc] init] autorelease];ask.messageText=@"Fortel wygina pulpit";
    ask.informativeText=@"10 sekund falowania pulpitu, tunel kart i wielki Fortel. Esc natychmiast kończy pokaz. Zrzut ekranu pozostaje tylko w pamięci; po pokazie jest usuwany. Możesz też użyć samego stołu gry.";
    [ask addButtonWithTitle:@"Użyj zrzutu pulpitu"];[ask addButtonWithTitle:@"Użyj stołu gry"];[ask addButtonWithTitle:@"Anuluj"];
    NSInteger choice=[self runAlert:ask];if(choice!=NSAlertFirstButtonReturn && choice!=NSAlertSecondButtonReturn) return;
    NSScreen *screen=self.window.screen?:[NSScreen mainScreen];CGImageRef screenshot=NULL;
    if(choice==NSAlertFirstButtonReturn) {
        BOOL (*preflight)(void)=(BOOL (*)(void))dlsym(RTLD_DEFAULT,"CGPreflightScreenCaptureAccess");
        BOOL (*request)(void)=(BOOL (*)(void))dlsym(RTLD_DEFAULT,"CGRequestScreenCaptureAccess");
        if(preflight && !preflight()) {
            BOOL granted=request?request():NO;
            if(!granted && !preflight()) {
                NSAlert *permission=[[[NSAlert alloc] init] autorelease];permission.messageText=@"Pulpit wymaga zgody macOS";
                permission.informativeText=@"Gra nie ma jeszcze dostępu do zrzutu pulpitu. W ustawieniach włącz Pasjans Fortel Assembly w sekcji nagrywania ekranu. macOS może poprosić o ponowne uruchomienie gry. Możesz teraz uruchomić ten sam efekt ze zdjęciem stołu gry.";
                [permission addButtonWithTitle:@"Uruchom ze stołem gry"];[permission addButtonWithTitle:@"Otwórz ustawienia"];[permission addButtonWithTitle:@"Anuluj"];
                NSInteger action=[self runAlert:permission];
                if(action==NSAlertFirstButtonReturn) choice=NSAlertSecondButtonReturn;
                else {
                    if(action==NSAlertSecondButtonReturn) [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"]];
                    return;
                }
            }
        }
        CGDirectDisplayID display=[screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
        if(choice==NSAlertFirstButtonReturn) screenshot=CGWindowListCreateImage(CGDisplayBounds(display),kCGWindowListOptionOnScreenOnly,kCGNullWindowID,kCGWindowImageDefault);
    }
    if(choice==NSAlertSecondButtonReturn) {
        NSBitmapImageRep *rep=[self bitmapImageRepForCachingDisplayInRect:self.bounds];if(rep) [self cacheDisplayInRect:self.bounds toBitmapImageRep:rep];screenshot=rep.CGImage?CGImageRetain(rep.CGImage):NULL;
    }
    if(!screenshot) {
        NSAlert *failed=[[[NSAlert alloc] init] autorelease];failed.messageText=@"Nie udało się pobrać pulpitu";
        failed.informativeText=@"Jeśli właśnie włączono zgodę, uruchom grę ponownie. Możesz też użyć stołu gry.";
        [failed addButtonWithTitle:@"Uruchom ze stołem gry"];[failed addButtonWithTitle:@"Anuluj"];
        if([self runAlert:failed]!=NSAlertFirstButtonReturn) return;
        NSBitmapImageRep *rep=[self bitmapImageRepForCachingDisplayInRect:self.bounds];if(rep) [self cacheDisplayInRect:self.bounds toBitmapImageRep:rep];screenshot=rep.CGImage?CGImageRetain(rep.CGImage):NULL;
        if(!screenshot) { [self bendUnavailable];return; }
    }
    self.dialogOpen=YES;[self syncTimer];
    PFBendView *view=[[[PFBendView alloc] initWithFrame:NSMakeRect(0,0,screen.frame.size.width,screen.frame.size.height)] autorelease];view.owner=self;
    NSInteger width=384,height=MAX(128,MIN(512,lround(width*screen.frame.size.height/screen.frame.size.width)));
    view.source=Bitmap(width,height);view.pixels=Bitmap(width,height);BOOL captured=CopyImage(screenshot,view.source);CGImageRelease(screenshot);
    view.dogSource=Bitmap(256,256);view.dogPixels=Bitmap(256,256);
    if(!captured || !view.pixels.bitmapData || !view.dogPixels.bitmapData || !CopyImage([self.cardPhoto CGImageForProposedRect:NULL context:nil hints:nil],view.dogSource)) { [self bendUnavailable];return; }
    NSMutableArray *sprites=[NSMutableArray array];
    for(NSUInteger i=0;i<8;i++) {
        NSImage *image=[[[NSImage alloc] initWithContentsOfFile:[[NSBundle mainBundle] pathForResource:[NSString stringWithFormat:@"parade-card-%lu",(unsigned long)i] ofType:@"png"]] autorelease];
        if(image) [sprites addObject:image];
    }
    if(sprites.count!=8) { [self bendUnavailable];return; }view.sprites=sprites;
    PFBendWindow *window=[[[PFBendWindow alloc] initWithContentRect:screen.frame styleMask:NSBorderlessWindowMask backing:NSBackingStoreBuffered defer:NO] autorelease];
    if(!window) { [self bendUnavailable];return; }
    window.releasedWhenClosed=NO;window.opaque=NO;window.backgroundColor=[NSColor clearColor];window.hasShadow=NO;window.level=NSFloatingWindowLevel;window.contentView=view;
    self.bendView=view;self.bendWindow=window;[window makeKeyAndOrderFront:nil];[window makeFirstResponder:view];[view start];
}
- (void)cancelBend {
    PFBendView *view=(PFBendView *)self.bendView;if(!view) return;[view stop];view.owner=nil;
    [self.bendWindow orderOut:nil];[self.bendWindow close];self.bendView=nil;self.bendWindow=nil;
    self.dialogOpen=self.choosingGame;[self.window makeFirstResponder:self];[self syncTimer];[self setNeedsDisplay:YES];
}
@end
