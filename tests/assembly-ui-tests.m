#import <Cocoa/Cocoa.h>
#import "../native/TableView.h"
#include <assert.h>
#include <stdio.h>
@interface PFSecretView : NSView
@property(assign) PFTableView *owner;
@property(retain) NSTimer *timer;
@property NSUInteger frameIndex;
@property BOOL preview;
@property BOOL desktop;
@property NSPoint home;
- (void)start;
- (void)advanceToFrame:(NSUInteger)frame;
- (void)stop;
@end
@interface PFCPUView : NSView
@property(retain) NSDictionary *state;
@property NSUInteger step;
- (void)next:(id)sender;
@end
@interface TestGame : PFGame
@end
@implementation TestGame
- (void)save {}
@end
@interface TestOwner : PFTableView
@property BOOL ended;
@end
@implementation TestOwner
- (void)secretEnded:(NSView *)view { self.ended=YES;[self cancelSecret]; }
@end
static void Render(NSView *view,NSString *path) {
    NSImage *image=[[NSImage alloc] initWithSize:view.bounds.size];[image lockFocusFlipped:YES];[view drawRect:view.bounds];[image unlockFocus];
    NSBitmapImageRep *rep=[NSBitmapImageRep imageRepWithData:[image TIFFRepresentation]];
    [[rep representationUsingType:NSPNGFileType properties:@{}] writeToFile:path atomically:YES];[image release];
}
int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSString *root=[[[NSString stringWithUTF8String:__FILE__] stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
        TestOwner *owner=[[TestOwner alloc] initWithFrame:NSMakeRect(0,0,760,540)];owner.game=[[[TestGame alloc] init] autorelease];owner.choosingGame=NO;owner.dialogOpen=NO;
        owner.cardPhoto=[[[NSImage alloc] initWithContentsOfFile:[root stringByAppendingPathComponent:@"assets/card-photo.png"]] autorelease];assert(owner.cardPhoto);
        PFSecretView *view=[[PFSecretView alloc] initWithFrame:owner.bounds];view.owner=owner;view.preview=YES;owner.secretView=view;[view start];assert(view.timer.valid);
        [view advanceToFrame:75];
        Render(view,[root stringByAppendingPathComponent:@".build/secret-preview.png"]);
        [view advanceToFrame:240];assert(owner.ended);assert(!owner.secretView);assert(!view.timer);[view release];
        owner.ended=NO;view=[[PFSecretView alloc] initWithFrame:NSMakeRect(0,0,1366,768)];view.owner=owner;view.preview=YES;view.desktop=YES;view.home=NSMakePoint(600,400);owner.secretView=view;[view start];
        [view advanceToFrame:80];Render(view,[root stringByAppendingPathComponent:@".build/parade-preview.png"]);
        [view keyDown:[NSEvent keyEventWithType:NSKeyDown location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil characters:@"\033" charactersIgnoringModifiers:@"\033" isARepeat:NO keyCode:53]];
        assert(owner.ended && !owner.secretView && !view.timer);[view release];
        view=[[PFSecretView alloc] initWithFrame:owner.bounds];view.owner=owner;owner.secretView=view;[view start];owner.active=NO;[owner syncTimer];assert(!view.timer && !owner.secretView);[view release];
        PFCPUView *cpu=[[PFCPUView alloc] initWithFrame:NSMakeRect(0,0,600,400)];cpu.state=PFMJNewSolo(1);
        Render(cpu,[root stringByAppendingPathComponent:@".build/cpu-preview.png"]);
        for(NSUInteger i=0;i<4;i++) [cpu next:nil];assert(cpu.step==0);[cpu release];
        [owner shutdown];[owner release];
        puts("PASS: animation completes at 240 frames / 10 seconds, Escape and background cancellation stop timers, CPU microscope steps wrap; offscreen visual previews rendered.");
    }return 0;
}
