#import <Cocoa/Cocoa.h>
#import "../native/TableView.h"
#include <assert.h>
#include <stdio.h>
@interface PFSecretView : NSView
@property(assign) PFTableView *owner;
@property(retain) NSTimer *timer;
@property NSUInteger frameIndex;
@property BOOL preview;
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
@interface PFTableView (WinTesting)
- (void)showWin;
@end
@interface WinOwner : PFTableView
@property NSUInteger starts;
@property BOOL usedDesktop;
@end
@implementation WinOwner
- (void)playSecret:(BOOL)preview desktop:(BOOL)desktop { assert(!preview);self.starts++;self.usedDesktop=desktop; }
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
        owner.ended=NO;view=[[PFSecretView alloc] initWithFrame:NSMakeRect(0,0,1366,768)];view.owner=owner;view.preview=YES;owner.secretView=view;[view start];
        [view advanceToFrame:80];Render(view,[root stringByAppendingPathComponent:@".build/secret-escape-preview.png"]);
        [view keyDown:[NSEvent keyEventWithType:NSKeyDown location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil characters:@"\033" charactersIgnoringModifiers:@"\033" isARepeat:NO keyCode:53]];
        assert(owner.ended && !owner.secretView && !view.timer);[view release];
        view=[[PFSecretView alloc] initWithFrame:owner.bounds];view.owner=owner;owner.secretView=view;[view start];owner.active=NO;[owner syncTimer];assert(!view.timer && !owner.secretView);[view release];
        PFCPUView *cpu=[[PFCPUView alloc] initWithFrame:NSMakeRect(0,0,600,400)];cpu.state=PFMJNewSolo(1);
        Render(cpu,[root stringByAppendingPathComponent:@".build/cpu-preview.png"]);
        for(NSUInteger i=0;i<4;i++) [cpu next:nil];assert(cpu.step==0);[cpu release];
        [owner shutdown];[owner release];
        NSUserDefaults *defaults=[NSUserDefaults standardUserDefaults];
        NSDictionary *oldArgs=[[defaults volatileDomainForName:NSArgumentDomain] copy];
        NSMutableDictionary *args=[NSMutableDictionary dictionaryWithDictionary:oldArgs];args[@"FortelDesktopParade"]=@YES;
        [defaults setVolatileDomain:args forName:NSArgumentDomain];
        WinOwner *win=[[WinOwner alloc] initWithFrame:NSMakeRect(0,0,760,540)];
        win.game=[[[TestGame alloc] init] autorelease];win.choosingGame=NO;win.dialogOpen=NO;
        for(NSInteger mode=0;mode<2;mode++) for(NSInteger level=0;level<3;level++) {
            if(mode) [win.game newFreeCellDifficulty:level];else [win.game newGameDifficulty:level];
            NSUInteger before=win.starts;[win showWin];assert(win.starts==before);
            NSMutableArray *cards=[NSMutableArray arrayWithArray:win.game.state[@"stock"]];
            [win.game.state[@"stock"] removeAllObjects];
            for(NSMutableArray *pile in win.game.state[@"tableau"]) { [cards addObjectsFromArray:pile];[pile removeAllObjects]; }
            for(NSMutableDictionary *card in cards) { card[@"up"]=@YES;[win.game.state[@"foundations"][[card[@"suit"] integerValue]] addObject:card]; }
            for(NSMutableArray *pile in win.game.state[@"foundations"]) [pile sortUsingComparator:^NSComparisonResult(id a,id b) { return [a[@"rank"] compare:b[@"rank"]]; }];
            assert([PFGame validState:win.game.state]);assert([win.game won]);[win showWin];
            assert(win.starts==before+1 && win.usedDesktop);
            win.dialogOpen=YES;[win showWin];assert(win.starts==before+1);win.dialogOpen=NO;
        }
        [win shutdown];[win release];[defaults setVolatileDomain:oldArgs forName:NSArgumentDomain];[oldArgs release];
        puts("PASS: in-window animation completion/cancellation, CPU steps, desktop win trigger for Klondike and FreeCell on all three levels.");
    }return 0;
}
