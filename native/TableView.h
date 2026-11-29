#import <Cocoa/Cocoa.h>
#import "Game.h"
#import "Layout.h"
#import "Theme.h"
@interface PFExtraButton : NSButton
@end
@interface PFTableView : NSView
@property(retain) PFGame *game;
@property(retain) NSImage *cardBack;
@property(retain) NSImage *cardPhoto;
@property(retain) NSMutableArray *hits;
@property(retain) NSDictionary *selection;
@property(retain) NSDictionary *hintMove;
@property(retain) NSDictionary *pressed;
@property(copy) NSString *status;
@property(retain) NSButton *undoButton;
@property(retain) NSButton *hintButton;
@property(retain) NSButton *dealButton;
@property(retain) NSButton *helpButton;
@property(retain) NSButton *extrasButton;
@property BOOL asmParadeActive;
@property BOOL paradePreview;
@property(retain) NSButton *finishButton;
@property(retain) NSArray *gameChoices;
@property(retain) NSArray *difficultyChoices;
@property(retain) NSButton *startButton;
@property(retain) NSButton *resumeButton;
@property BOOL choosingGame;
@property NSInteger chosenMode;
@property NSInteger chosenDifficulty;
@property(retain) NSTimer *clockTimer;
@property(retain) NSTimer *finishTimer;
@property(retain) NSTimer *computerTimer;
@property(retain) NSArray *mahjongButtons;
@property(retain) NSArray *mahjongOptions;
@property BOOL active;
@property BOOL assemblyBusy;
@property BOOL assemblyClosed;
@property(retain) NSView *secretView;
@property(retain) NSView *timeMachineView;
@property(retain) NSView *bendView;
@property(retain) NSWindow *bendWindow;
@property BOOL dialogOpen;
@property BOOL dragging;
@property NSPoint dragStart;
@property NSPoint dragPoint;
@property CGFloat cardWidth;
@property CGFloat cardHeight;
@property CGFloat tableBottom;
@property PFBoardLayout boardLayout;
@property NSInteger hintIndex;
- (BOOL)extraIsOpen;
- (void)newGame:(id)sender;
- (void)undo:(id)sender;
- (void)hint:(id)sender;
- (void)help:(id)sender;
- (void)finish:(id)sender;
- (void)syncTimer;
- (void)shutdown;
- (void)showWinResult;
- (NSInteger)runAlert:(NSAlert *)alert;
- (void)refresh:(NSString *)message;
- (void)addHit:(NSDictionary *)ref frame:(NSRect)frame card:(NSDictionary *)card;
- (void)layoutToolbarCompact:(BOOL)compact;
- (void)drawBrandCompact:(BOOL)compact;
@end
@interface PFTableView (MahjongView)
- (void)layoutMahjong;
- (void)drawMahjong:(NSRect)dirtyRect;
- (void)mahjongClick:(NSDictionary *)hit doubleClick:(BOOL)doubleClick;
- (void)mahjongHint;
- (void)mahjongAction:(NSButton *)sender;
- (void)mahjongShuffle;
- (void)mahjongComputerStep:(NSTimer *)timer;
@end

@interface PFTableView (AssemblyView)
- (void)showExtras:(id)sender;
- (void)routerRecovery:(id)sender;
- (void)assemblyParadeFinished;
- (void)nose:(id)sender;
- (void)cpuRace:(id)sender;
- (void)cpuMicroscope:(id)sender;
- (void)secretPreview:(id)sender;
- (void)escapeSettings:(id)sender;
- (void)playSecret:(BOOL)preview desktop:(BOOL)desktop;
- (void)secretEnded:(NSView *)view;
- (void)cancelSecret;
@end

void PFDrawCelebrationCard(NSInteger rank,NSInteger suit,NSRect rect,NSImage *back,NSImage *photo);

@interface PFTableView (TimeMachine)
- (void)timeMachine:(id)sender;
- (void)closeTimeMachine;
@end
@interface PFTableView (DesktopBend)
- (void)bendDesktop:(id)sender;
- (void)cancelBend;
@end
