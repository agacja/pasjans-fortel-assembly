#import <Cocoa/Cocoa.h>
#import "../native/Parade.h"
#include <assert.h>
#include <stdio.h>
NSView *PFParadeTestView(void);
unsigned PFParadeTestResourceCount(void);
CGImageRef PFParadeTestResource(const char *);
int PFAuditCall(void (*)(void),const uintptr_t[6],double);
@interface ParadeOwner : NSObject
@property unsigned completions;
@end
@implementation ParadeOwner
- (void)assemblyParadeFinished { self.completions++;assert(!PFParadeIsActive());assert(!PFParadeTestResourceCount()); }
@end
int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSWindow *window=[[NSWindow alloc] initWithContentRect:NSMakeRect(120,120,760,540) styleMask:NSTitledWindowMask backing:NSBackingStoreBuffered defer:NO];
        [window setReleasedWhenClosed:NO];
        NSImage *photo=[[NSImage alloc] initWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"card-photo" ofType:@"png"]];assert(photo);
        ParadeOwner *owner=[[ParadeOwner alloc] init];
        assert(!PFParadeTestResource("missing-fortel-test-sprite"));
        CGImageRef sprite=PFParadeTestResource("parade-card-0");assert(sprite);CGImageRelease(sprite);
        assert(!PFParadeStart(window,nil,0,owner));assert(!PFParadeTestResourceCount());
        for(unsigned i=0;i<24;i++) {
            @autoreleasepool {
                uintptr_t args[6]={(uintptr_t)window,(uintptr_t)photo,i%2,(uintptr_t)owner,0,0};
                assert(PFAuditCall((void (*)(void))PFParadeStart,args,0));assert(PFParadeIsActive());
                assert(!PFParadeStart(window,photo,0,owner));
                if(i%2) {
                    NSEvent *escape=[NSEvent keyEventWithType:NSKeyDown location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil characters:@"\033" charactersIgnoringModifiers:@"\033" isARepeat:NO keyCode:53];
                    [PFParadeTestView() keyDown:escape];
                } else assert(PFAuditCall((void (*)(void))PFParadeCancel,args,0));
                assert(!PFParadeIsActive());assert(!PFParadeTestResourceCount());PFParadeCancel();
            }
        }
        assert(owner.completions==12);
        assert(PFParadeStart(window,photo,0,owner));
        NSTimeInterval started=[NSProcessInfo processInfo].systemUptime;
        while(PFParadeIsActive() && [NSProcessInfo processInfo].systemUptime-started<11.5) {
            @autoreleasepool { [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.02]]; }
        }
        NSTimeInterval duration=[NSProcessInfo processInfo].systemUptime-started;
        assert(!PFParadeIsActive() && !PFParadeTestResourceCount());assert(owner.completions==13);assert(duration>=9.9 && duration<10.5);
        [window close];[window release];[photo release];[owner release];
        printf("PASS: failed start, duplicate start, 24 cancel/Escape cycles, all owned resources cleared, real timer expiry in %.3f seconds.\n",duration);
    }return 0;
}
