#import <Cocoa/Cocoa.h>
#import "../native/TableView.h"
#include <stdio.h>
#include <stdlib.h>

@interface PFTableView (LayoutTesting)
- (void)layoutTable;
- (void)drawChooser;
- (void)chooseMode:(NSButton *)sender;
- (void)chooseDifficulty:(NSButton *)sender;
- (void)startChosenGame:(id)sender;
- (void)resumeGame:(id)sender;
@end
@interface PFLayoutTestGame : PFGame
@end
@implementation PFLayoutTestGame
- (void)save {} // Geometry tests never change the user's saved game.
@end
static NSUInteger checks=0;
#define CHECK(x) do { checks++; if(!(x)) { fprintf(stderr,"FAIL line %d: %s\n",__LINE__,#x); exit(1); } } while(0)

static void CheckView(PFTableView *view, NSSize size) {
    [view setFrameSize:size]; [view layoutTable];
    CHECK(NSEqualSizes(view.frame.size,size));
    CHECK(!view.enclosingScrollView);
    PFBoardLayout layout=view.boardLayout;
    for(NSDictionary *hit in view.hits) {
        NSRect frame=[hit[@"frame"] rectValue];
        CHECK(NSMinX(frame)>=0 && NSMaxX(frame)<=size.width);
        CHECK(NSMinY(frame)>=0 && NSMaxY(frame)<=layout.statusY-7);
    }
    for(NSView *button in @[view.dealButton,view.undoButton,view.hintButton,view.helpButton,view.extrasButton,view.finishButton]) {
        CHECK(NSContainsRect(view.bounds,button.frame));
    }
    for(NSButton *button in @[view.dealButton,view.undoButton,view.hintButton,view.helpButton])
        CHECK(!NSIntersectsRect(button.frame,view.extrasButton.frame));
    CHECK(layout.footerY+24<=size.height);
    CHECK(layout.faceUpStep>=layout.cardWidth*PFCardIndexHeight/112);
    CHECK(layout.clockY+39<layout.stockY-22);
}

static void LongStack(PFGame *game) {
    [game newGameDifficulty:1];
    NSMutableArray *cards=[NSMutableArray arrayWithArray:game.state[@"stock"]];
    for(NSMutableArray *pile in game.state[@"tableau"]) { [cards addObjectsFromArray:pile]; [pile removeAllObjects]; }
    for(NSMutableDictionary *card in cards) card[@"up"]=@NO;
    NSMutableArray *longPile=game.state[@"tableau"][6];
    for(NSInteger rank=1;rank<=6;rank++) {
        for(NSMutableDictionary *card in [[cards copy] autorelease]) if([card[@"suit"] integerValue]==3 && [card[@"rank"] integerValue]==rank) { [longPile addObject:card]; [cards removeObjectIdenticalTo:card]; break; }
    }
    for(NSInteger rank=13;rank>=1;rank--) {
        for(NSMutableDictionary *card in [[cards copy] autorelease]) if([card[@"suit"] integerValue]==(rank%2?0:1) && [card[@"rank"] integerValue]==rank) { card[@"up"]=@YES; [longPile addObject:card]; [cards removeObjectIdenticalTo:card]; break; }
    }
    for(NSInteger col=0;col<6;col++) { NSMutableDictionary *card=[cards lastObject]; card[@"up"]=@YES; [game.state[@"tableau"][col] addObject:card]; [cards removeLastObject]; }
    game.state[@"stock"]=cards;
    CHECK([PFGame validState:game.state]); CHECK([longPile count]==19);
}
int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        PFTableView *view=[[PFTableView alloc] initWithFrame:NSMakeRect(0,0,1366,768)];
        PFLayoutTestGame *game=[[PFLayoutTestGame alloc] init]; view.game=game;
        view.choosingGame=NO; view.dialogOpen=NO;
        NSSize sizes[]={NSMakeSize(1366,768),NSMakeSize(1366,724),NSMakeSize(1366,700),NSMakeSize(1140,640),NSMakeSize(1140,626),NSMakeSize(1280,660),NSMakeSize(1024,600),NSMakeSize(1024,560),NSMakeSize(760,540),NSMakeSize(1140,820)};
        for(NSInteger mode=0;mode<3;mode++) {
            [game newGameDifficulty:mode];
            for(NSUInteger i=0;i<sizeof(sizes)/sizeof(sizes[0]);i++) CheckView(view,sizes[i]);
        }
        LongStack(game);
        for(NSUInteger i=0;i<sizeof(sizes)/sizeof(sizes[0]);i++) {
            CheckView(view,sizes[i]);
            printf("19-card column fits %.0fx%.0f; cards %.0fx%.0f; no scroll view.\n",sizes[i].width,sizes[i].height,view.cardWidth,view.cardHeight);
        }
        CGFloat previousWidth=0;
        for(CGFloat height=540;height<=1000;height+=10) {
            CheckView(view,NSMakeSize(1140,height));
            CHECK(view.cardWidth>=previousWidth); previousWidth=view.cardWidth;
        }
        // Repeated growing/shrinking windows cannot retain an oversized document.
        for(NSUInteger i=0;i<100;i++) CheckView(view,sizes[i%(sizeof(sizes)/sizeof(sizes[0]))]);
        for(NSInteger difficulty=0;difficulty<3;difficulty++) {
          [game newFreeCellDifficulty:difficulty]; CHECK([PFGame validState:game.state]);
          for(NSUInteger i=0;i<sizeof(sizes)/sizeof(sizes[0]);i++) {
            CheckView(view,sizes[i]);
            NSUInteger cells=0, foundations=0, cards=0;
            for(NSDictionary *hit in view.hits) {
                if([hit[@"ref"][@"kind"] isEqual:@"cell"]) cells++;
                if([hit[@"ref"][@"kind"] isEqual:@"foundation"]) foundations++;
                if(hit[@"card"]) cards++;
                CHECK(![hit[@"ref"][@"kind"] isEqual:@"stock"] && ![hit[@"ref"][@"kind"] isEqual:@"waste"]);
            }
            CHECK(cells==(NSUInteger)(6-2*difficulty) && foundations==4 && cards==52);
            printf("FreeCell level %ld fits %.0fx%.0f; cards %.0fx%.0f.\n",(long)difficulty,sizes[i].width,sizes[i].height,view.cardWidth,view.cardHeight);
          }
        }
        // Long mixed FreeCell columns must also fit; unlike Klondike their
        // initial face-up cards are not necessarily in alternating order.
        for(NSInteger difficulty=0;difficulty<3;difficulty++) {
            [game newFreeCellDifficulty:difficulty];
            NSMutableArray *longColumn=game.state[@"tableau"][7];
            for(NSInteger i=0;i<3;i++) { [longColumn addObjectsFromArray:game.state[@"tableau"][i]]; [game.state[@"tableau"][i] removeAllObjects]; }
            CHECK([PFGame validState:game.state]); CHECK([longColumn count]==27);
            for(NSUInteger i=0;i<sizeof(sizes)/sizeof(sizes[0]);i++) CheckView(view,sizes[i]);
            previousWidth=0;
            for(CGFloat height=540;height<=1000;height+=10) {
                CheckView(view,NSMakeSize(1140,height));
                CHECK(view.cardWidth>=previousWidth); previousWidth=view.cardWidth;
            }
        }
        // The chooser is reversible; shortcuts cannot mutate a paused deal.
        NSDictionary *before=[PFGame snapshotOfState:game.state];
        [view newGame:nil]; CHECK(view.choosingGame && view.dialogOpen && !view.clockTimer);
        [view undo:nil]; [view hint:nil]; CHECK([game.state isEqual:before]);
        for(NSUInteger i=0;i<sizeof(sizes)/sizeof(sizes[0]);i++) {
            [view setFrameSize:sizes[i]];
            NSImage *surface=[[NSImage alloc] initWithSize:sizes[i]];
            [surface lockFocus]; [view drawRect:view.bounds]; [surface unlockFocus]; [surface release];
            NSMutableArray *controls=[NSMutableArray arrayWithArray:view.gameChoices]; [controls addObjectsFromArray:view.difficultyChoices]; [controls addObjectsFromArray:@[view.startButton,view.resumeButton,view.extrasButton]];
            for(NSButton *control in controls) {
                CHECK(!control.hidden); CHECK(NSContainsRect(view.bounds,control.frame));
                for(NSButton *other in controls) if(control!=other) CHECK(!NSIntersectsRect(control.frame,other.frame));
            }
            CHECK(view.undoButton.hidden && view.dealButton.hidden && view.finishButton.hidden);
        }
        [view resumeGame:nil]; CHECK(!view.choosingGame && !view.dialogOpen); CHECK([game.state isEqual:before]);
        for(NSInteger mode=0;mode<4;mode++) for(NSInteger level=0;level<3;level++) {
            [view newGame:nil]; [view chooseMode:view.gameChoices[mode]]; [view chooseDifficulty:view.difficultyChoices[level]];
            CHECK(view.chosenMode==mode && view.chosenDifficulty==level);
            [view startChosenGame:nil];
            CHECK(!view.choosingGame && !view.dialogOpen);
            CHECK([game gameKind]==mode && [game.state[@"difficulty"] integerValue]==level);
            CHECK([PFGame validState:game.state]); for(NSUInteger i=0;i<sizeof(sizes)/sizeof(sizes[0]);i++) { CheckView(view,sizes[i]); for(NSButton *b in view.mahjongButtons) if(!b.hidden) CHECK(NSContainsRect(view.bounds,b.frame)); }
        }
        [view shutdown]; [view release]; [game release];
        printf("PASS: %lu layout checks, all Klondike levels and FreeCell, including long columns.\n",(unsigned long)checks);
    }
    return 0;
}
