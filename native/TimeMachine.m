#import "TableView.h"
#import "History.h"
#include <math.h>

@implementation PFExtraButton
- (void)drawRect:(NSRect)dirty {
    NSColor *fill=self.enabled?[NSColor colorWithCalibratedRed:.94 green:.86 blue:.66 alpha:1]:[NSColor colorWithCalibratedRed:.30 green:.40 blue:.34 alpha:1];
    [fill setFill];[[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(self.bounds,1,1) xRadius:12 yRadius:12] fill];
    NSDictionary *style=@{NSFontAttributeName:[NSFont boldSystemFontOfSize:12],NSForegroundColorAttributeName:self.enabled?[NSColor colorWithCalibratedWhite:.12 alpha:1]:[NSColor colorWithCalibratedWhite:.75 alpha:1]};
    NSSize size=[self.title sizeWithAttributes:style];[self.title drawAtPoint:NSMakePoint((self.bounds.size.width-size.width)/2,(self.bounds.size.height-size.height)/2) withAttributes:style];
}
@end

@interface PFReplayGame : PFGame
@end
@implementation PFReplayGame
- (void)save {}
@end

@interface PFTimeMachineView : NSView
@property(assign) PFTableView *owner;
@property(retain) PFTableView *preview;
@property(retain) NSDictionary *current;
@property(retain) NSSlider *slider;
@property(retain) NSButton *resume;
@property(retain) NSButton *branch;
@property NSUInteger index;
- (void)close:(id)sender;
@end
@implementation PFTimeMachineView
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }
- (NSButton *)button:(NSString *)title action:(SEL)action {
    NSButton *b=[[[PFExtraButton alloc] initWithFrame:NSZeroRect] autorelease];b.title=title;b.target=self;b.action=action;b.bezelStyle=NSRoundedBezelStyle;[self addSubview:b];return b;
}
- (id)initWithFrame:(NSRect)frame {
    if((self=[super initWithFrame:frame])) {
        self.preview=[[[PFTableView alloc] initWithFrame:self.bounds] autorelease];
        self.preview.game=[[[PFReplayGame alloc] init] autorelease];self.preview.choosingGame=NO;self.preview.dialogOpen=YES;self.preview.active=NO;
        self.slider=[[[NSSlider alloc] initWithFrame:NSZeroRect] autorelease];self.slider.minValue=0;self.slider.continuous=YES;self.slider.target=self;self.slider.action=@selector(scrub:);[self addSubview:self.slider];
        self.resume=[self button:@"Kontynuuj stąd" action:@selector(resumeHere:)];
        self.branch=[self button:@"Zamień gałęzie" action:@selector(switchBranch:)];
        NSButton *close=[self button:@"Wróć · Esc" action:@selector(close:)];close.tag=42;
    }return self;
}
- (void)loadTimeline {
    self.preview.cardBack=self.owner.cardBack;self.preview.cardPhoto=self.owner.cardPhoto;
    self.current=[PFGame snapshotOfState:self.owner.game.state];self.index=self.owner.game.history.count;
    self.slider.maxValue=self.index;self.slider.integerValue=self.index;self.slider.enabled=self.index>0;
    self.branch.enabled=self.owner.game.alternateTimeline!=nil;[self scrub:nil];
}
- (void)scrub:(id)sender {
    self.index=MIN(self.owner.game.history.count,(NSUInteger)MAX(0,lround(self.slider.doubleValue)));
    self.slider.integerValue=self.index;
    self.preview.game.state=[PFGame snapshotOfState:self.index==self.owner.game.history.count?self.current:self.owner.game.history[self.index]];
    self.resume.enabled=self.index<self.owner.game.history.count;[self setNeedsDisplay:YES];
}
- (void)setFrameSize:(NSSize)size { [super setFrameSize:size];self.preview.frame=self.bounds;[self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)dirty {
    self.preview.frame=self.bounds;[self.preview drawRect:dirty];CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    [[NSColor colorWithCalibratedRed:.04 green:.18 blue:.15 alpha:1] setFill];NSRectFill(NSMakeRect(0,0,w,64));NSRectFill(NSMakeRect(0,h-69,w,69));
    NSDictionary *title=@{NSFontAttributeName:[NSFont fontWithName:@"Georgia-Bold" size:20],NSForegroundColorAttributeName:[NSColor colorWithCalibratedRed:.9 green:.79 blue:.55 alpha:1]};
    [@"Wehikuł czasu Fortela" drawAtPoint:NSMakePoint(20,10) withAttributes:title];
    NSUInteger count=self.owner.game.history.count,bytes=[(PFHistory *)self.owner.game.history storageBytes];
    NSString *text=[NSString stringWithFormat:@"Pozycja %lu / %lu · ruch %@ · historia %.1f KiB",(unsigned long)self.index,(unsigned long)count,self.preview.game.state[@"moves"],bytes/1024.0];
    NSDictionary *small=@{NSFontAttributeName:[NSFont systemFontOfSize:11],NSForegroundColorAttributeName:[NSColor colorWithCalibratedWhite:.86 alpha:1]};
    [text drawAtPoint:NSMakePoint(20,42) withAttributes:small];
    [@"Podgląd nie zmienia gry. Kontynuacja zachowa poprzednią gałąź do zamiany." drawAtPoint:NSMakePoint(20,h-28) withAttributes:small];
    self.slider.frame=NSMakeRect(20,h-63,w-40,26);
    self.resume.frame=NSMakeRect(w-430,14,140,32);self.branch.frame=NSMakeRect(w-286,14,146,32);
    [self viewWithTag:42].frame=NSMakeRect(w-136,14,116,32);
}
- (void)resumeHere:(id)sender {
    if([self.owner.game rewindToHistoryIndex:self.index]) [self close:nil];
}
- (void)switchBranch:(id)sender { if([self.owner.game switchTimeline]) [self loadTimeline]; }
- (void)keyDown:(NSEvent *)event { if(event.keyCode==53) [self close:nil];else [super keyDown:event]; }
- (void)close:(id)sender {
    [self retain];PFTableView *owner=self.owner;self.owner=nil;[self removeFromSuperview];owner.timeMachineView=nil;
    owner.dialogOpen=owner.choosingGame;owner.selection=nil;owner.hintMove=nil;owner.status=@"Wehikuł czasu zamknięty.";
    [owner.game save];[owner syncTimer];[owner setNeedsDisplay:YES];[owner.window makeFirstResponder:owner];[self release];
}
- (void)dealloc { [_preview shutdown];[_preview release];[_current release];[_slider release];[_resume release];[_branch release];[super dealloc]; }
@end
@implementation PFTableView (TimeMachine)
- (void)timeMachine:(id)sender {
    if([self extraIsOpen]) return;
    if(self.timeMachineView || self.assemblyBusy || self.finishTimer || (self.dialogOpen && !self.choosingGame)) return;
    self.dialogOpen=YES;[self syncTimer];
    PFTimeMachineView *v=[[[PFTimeMachineView alloc] initWithFrame:self.bounds] autorelease];v.owner=self;v.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;self.timeMachineView=v;
    [v loadTimeline];[self addSubview:v];[self.window makeFirstResponder:v];
}
- (void)closeTimeMachine {
    PFTimeMachineView *v=(PFTimeMachineView *)self.timeMachineView;v.owner=nil;[v removeFromSuperview];self.timeMachineView=nil;
}
@end
