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
@interface PFTimeMachineView : NSView
@property(retain) NSSlider *slider;
- (void)scrub:(id)sender;
- (void)resumeHere:(id)sender;
- (void)close:(id)sender;
@end
@interface PFBendView : NSView
@property(assign) PFTableView *owner;
@property(retain) NSTimer *timer;
@property(retain) NSBitmapImageRep *source;
@property(retain) NSBitmapImageRep *pixels;
@property(retain) NSBitmapImageRep *dogSource;
@property(retain) NSBitmapImageRep *dogPixels;
@property(retain) NSArray *sprites;
- (void)start;
- (void)advance:(NSUInteger)frame;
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
@interface RaceOwner : PFTableView
@property NSInteger choice;
@property NSUInteger alerts;
@property(copy) NSString *report;
@end
@implementation RaceOwner
- (NSInteger)runAlert:(NSAlert *)alert {
    if(self.alerts++==0) return NSAlertFirstButtonReturn+self.choice;
    self.report=alert.informativeText;return NSAlertFirstButtonReturn;
}
- (void)dealloc { [_report release];[super dealloc]; }
@end
@interface TestOwner : PFTableView
@property BOOL ended;
@end
@implementation TestOwner
- (void)secretEnded:(NSView *)view { self.ended=YES;[self cancelSecret]; }
@end
static void Render(NSView *view,NSString *path) {
    NSImage *image=[[NSImage alloc] initWithSize:view.bounds.size];[image lockFocusFlipped:view.isFlipped];[view drawRect:view.bounds];[image unlockFocus];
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
        owner.active=YES;owner.dialogOpen=NO;owner.choosingGame=NO;
        for(NSUInteger i=0;i<4;i++) { [owner.game remember];[owner.game draw]; }
        NSDictionary *present=[PFGame snapshotOfState:owner.game.state];
        [owner timeMachine:nil];PFTimeMachineView *timeline=(PFTimeMachineView *)owner.timeMachineView;assert(timeline);
        timeline.slider.integerValue=1;[timeline scrub:nil];Render(timeline,[root stringByAppendingPathComponent:@".build/time-machine-preview.png"]);
        assert([owner.game.state isEqual:present]);[timeline close:nil];assert(!owner.timeMachineView);
        [owner timeMachine:nil];timeline=(PFTimeMachineView *)owner.timeMachineView;timeline.slider.integerValue=1;[timeline scrub:nil];[timeline resumeHere:nil];
        assert(!owner.timeMachineView && owner.game.history.count==1 && owner.game.alternateTimeline);assert([owner.game switchTimeline]);assert([owner.game.state isEqual:present]);
        PFBendView *bend=[[PFBendView alloc] initWithFrame:NSMakeRect(0,0,1366,768)];bend.owner=owner;
        NSBitmapImageRep *(^bitmap)(NSInteger,NSInteger)=^NSBitmapImageRep *(NSInteger w,NSInteger h) { return [[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:w*4 bitsPerPixel:32] autorelease]; };
        bend.source=bitmap(384,216);bend.pixels=bitmap(384,216);bend.dogSource=bitmap(256,256);bend.dogPixels=bitmap(256,256);
        memset(bend.source.bitmapData,0x77,384*216*4);
        [NSGraphicsContext saveGraphicsState];[NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:bend.dogSource]];
        [owner.cardPhoto drawInRect:NSMakeRect(0,0,256,256) fromRect:NSZeroRect operation:NSCompositeCopy fraction:1];[NSGraphicsContext restoreGraphicsState];
        bend.sprites=@[owner.cardPhoto];owner.bendView=bend;[bend start];assert(bend.timer.valid);
        [bend advance:185];Render(bend,[root stringByAppendingPathComponent:@".build/bend-preview.png"]);
        [bend advance:240];assert(!owner.bendView && !bend.timer);[bend release];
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
        RaceOwner *race=[[RaceOwner alloc] initWithFrame:NSMakeRect(0,0,760,540)];
        race.game=[[[TestGame alloc] init] autorelease];[race.game newFreeCellDifficulty:2];
        race.choosingGame=YES;race.chosenDifficulty=2;race.dialogOpen=YES;
        NSDictionary *before=[PFGame snapshotOfState:race.game.state];
        for(NSInteger choice=0;choice<3;choice++) {
            race.choice=choice;race.alerts=0;race.report=nil;[race cpuRace:nil];
            NSDate *limit=[NSDate dateWithTimeIntervalSinceNow:3];
            while(race.assemblyBusy && [limit timeIntervalSinceNow]>0)
                [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.01]];
            assert(!race.assemblyBusy && race.alerts==2);
#if defined(__x86_64__)
            assert(([race.report rangeOfString:@[@"Klasyczny pasjans",@"FreeCell · trudny",@"Mahjong solo"][choice]].location!=NSNotFound));
#endif
            assert([race.game.state isEqual:before]);assert(race.dialogOpen && race.choosingGame);
        }
        race.choice=3;race.alerts=0;race.report=nil;[race cpuRace:nil];
        assert(!race.assemblyBusy && race.alerts==1 && !race.report);
        [race shutdown];[race release];
        puts("PASS: in-window animation completion/cancellation, CPU steps, desktop win trigger on all levels; CPU race selection; time scrub/branch; desktop warp completion and cleanup.");
    }return 0;
}
