#import <Foundation/Foundation.h>
#import "../native/Game.h"
#include <stdio.h>
#include <stdlib.h>

static NSUInteger checks=0, actions=0;
#define CHECK(x) do { checks++; if(!(x)) { fprintf(stderr,"FAIL line %d: %s\n",__LINE__,#x); exit(1); } } while(0)
static NSMutableDictionary *Card(NSInteger rank,NSInteger suit) { return [NSMutableDictionary dictionaryWithDictionary:@{@"rank":@(rank),@"suit":@(suit),@"up":@YES}]; }
static void Empty(PFGame *game) {
    [game newFreeCell];
    for(NSMutableArray *pile in game.state[@"tableau"]) [pile removeAllObjects];
}
// Partial position for exhaustive transfer-capacity checks. Source is column 0,
// destination is column 1; the remaining columns provide temporary workspaces.
static void TransferPositionAtDifficulty(PFGame *game, NSInteger difficulty, NSInteger cells, NSInteger spaces, BOOL emptyDestination, NSInteger length) {
    [game newFreeCellDifficulty:difficulty];
    for(NSMutableArray *pile in game.state[@"tableau"]) [pile removeAllObjects];
    for(NSInteger i=cells;i<(NSInteger)[game.state[@"cells"] count];i++) [game.state[@"cells"][i] addObject:Card(13,3)];
    for(NSInteger i=0;i<length;i++) [game.state[@"tableau"][0] addObject:Card(12-i,i%2?0:1)];
    if(!emptyDestination) [game.state[@"tableau"][1] addObject:Card(13,0)];
    for(NSInteger i=2+spaces;i<8;i++) [game.state[@"tableau"][i] addObject:Card(13,3)];
}
static void TransferPosition(PFGame *game, NSInteger cells, NSInteger spaces, BOOL emptyDestination, NSInteger length) {
    TransferPositionAtDifficulty(game,1,cells,spaces,emptyDestination,length);
}
int main(void) {
    @autoreleasepool {
        PFGame *game=[[PFGame alloc] init], *restored=[[PFGame alloc] init];
        for(NSInteger difficulty=0;difficulty<3;difficulty++) {
            [game newFreeCellDifficulty:difficulty];
            CHECK([PFGame validState:game.state]); CHECK([game.state[@"cells"] count]==(NSUInteger)(6-2*difficulty));
            CHECK([game sequenceCapacityTo:PFRef(@"tableau",1,-1)]==(NSUInteger)(7-2*difficulty));
            CHECK([restored restoreSavedData:[game savedData]]); CHECK([restored.state isEqual:game.state]);
            // Every cell, including the fifth and sixth on Easy, accepts moves
            // and participates in hint generation.
            for(NSInteger cell=0;cell<6-2*difficulty;cell++) {
                NSArray *pile=game.state[@"tableau"][cell];
                CHECK([game move:PFRef(@"tableau",cell,[pile count]-1) to:PFRef(@"cell",cell,-1)]);
                CHECK([PFGame validState:game.state]);
            }
        }
        [game newFreeCellDifficulty:0];
        for(NSMutableArray *pile in game.state[@"tableau"]) [pile removeAllObjects];
        [game.state[@"cells"][5] addObject:Card(1,2)];
        BOOL sixthCellHint=NO;
        for(NSDictionary *hint in [game hints]) if([hint[@"source"][@"kind"] isEqual:@"cell"] && [hint[@"source"][@"pile"] integerValue]==5 && [hint[@"destination"][@"kind"] isEqual:@"foundation"]) sixthCellHint=YES;
        CHECK(sixthCellHint);
        [game newFreeCell];
        CHECK([game isFreeCell]); CHECK([PFGame validState:game.state]); CHECK(![game draw]);
        CHECK([game.state[@"stock"] count]==0 && [game.state[@"waste"] count]==0);
        for(NSInteger i=0;i<8;i++) CHECK([game.state[@"tableau"][i] count]==(NSUInteger)(i<4?7:6));
        for(NSArray *pile in game.state[@"tableau"]) for(NSDictionary *card in pile) CHECK([card[@"up"] boolValue]);
        CHECK(![game canMove:PFRef(@"tableau",0,0) to:PFRef(@"cell",0,-1)]);
        NSDictionary *original=[PFGame snapshotOfState:game.state];
        [game remember]; CHECK([game move:PFRef(@"tableau",0,6) to:PFRef(@"cell",0,-1)]);
        CHECK([PFGame validState:game.state]); CHECK([game.state[@"cells"][0] count]==1);
        CHECK(![game move:PFRef(@"tableau",1,6) to:PFRef(@"cell",0,-1)]);
        CHECK([restored restoreSavedData:[game savedData]]); CHECK([restored.state isEqual:game.state]);
        restored.state[@"elapsed"]=@75; CHECK([restored undo]);
        NSMutableDictionary *expected=[PFGame snapshotOfState:original]; expected[@"elapsed"]=@75;
        CHECK([restored.state isEqual:expected]); CHECK([game undo]); CHECK([game.state isEqual:original]);

        // One card per cell, any rank on an empty column, alternating colours.
        Empty(game); [game.state[@"tableau"][0] addObject:Card(5,1)];
        CHECK([game move:PFRef(@"tableau",0,0) to:PFRef(@"cell",0,-1)]);
        CHECK([game move:PFRef(@"cell",0,0) to:PFRef(@"tableau",1,-1)]);
        [game.state[@"tableau"][2] addObject:Card(6,2)];
        CHECK(![game move:PFRef(@"tableau",1,0) to:PFRef(@"tableau",2,-1)]);
        [game.state[@"tableau"][3] addObject:Card(6,0)];
        CHECK([game move:PFRef(@"tableau",1,0) to:PFRef(@"tableau",3,-1)]);
        CHECK(![game move:PFRef(@"tableau",3,0) to:PFRef(@"cell",0,-1)]);
        CHECK(![game canMove:PFRef(@"tableau",3,0) to:PFRef(@"tableau",3,-1)]);
        CHECK(![game canMove:PFRef(@"tableau",8,0) to:PFRef(@"cell",0,-1)]);
        CHECK(![game canMove:PFRef(@"tableau",3,-1) to:PFRef(@"cell",0,-1)]);

        // Exercise the 2-, 4- and 6-cell variants, occupied and empty destinations.
        // Destination-empty exclusion is tested separately from empty auxiliaries.
        for(NSInteger difficulty=0;difficulty<3;difficulty++)
        for(NSInteger cells=0;cells<=6-2*difficulty;cells++) for(NSInteger spaces=0;spaces<=6;spaces++)
            for(NSInteger empty=0;empty<=1;empty++) for(NSInteger length=1;length<=12;length++) {
                @autoreleasepool {
                    TransferPositionAtDifficulty(game,difficulty,cells,spaces,empty,length);
                    NSUInteger capacity=MIN(52,(cells+1)*(1<<spaces));
                    NSDictionary *from=PFRef(@"tableau",0,0), *to=PFRef(@"tableau",1,-1);
                    CHECK([game sequenceCapacityTo:to]==capacity);
                    CHECK([game canMove:from to:to]==(length<=(NSInteger)capacity));
                    if(length>(NSInteger)capacity) {
                        NSDictionary *before=[PFGame snapshotOfState:game.state];
                        CHECK(![game move:from to:to]); CHECK([game.state isEqual:before]);
                    } else {
                        [game remember]; NSDictionary *before=[PFGame snapshotOfState:game.state];
                        CHECK([game move:from to:to]); CHECK([game.state[@"tableau"][0] count]==0);
                        CHECK([game.state[@"tableau"][1] count]==(NSUInteger)(length+(empty?0:1)));
                        CHECK([game undo]); CHECK([game.state isEqual:before]);
                    }
                }
            }
        Empty(game); [game.state[@"tableau"][0] addObjectsFromArray:@[Card(7,0),Card(5,1)]];
        CHECK(![game canSelect:PFRef(@"tableau",0,0)]); CHECK([game canSelect:PFRef(@"tableau",0,1)]);
        CHECK(![game canMove:PFRef(@"tableau",0,0) to:PFRef(@"tableau",1,-1)]);
        TransferPosition(game,4,1,YES,12);
        [game.state[@"tableau"][0] insertObject:Card(13,0) atIndex:0];
        CHECK(![game canMove:PFRef(@"tableau",0,0) to:PFRef(@"tableau",1,-1)]);
        [game.state[@"tableau"][3] removeAllObjects];
        CHECK([game move:PFRef(@"tableau",0,0) to:PFRef(@"tableau",1,-1)]);
        CHECK([game.state[@"tableau"][1] count]==13);

        // Foundations accept one card in suit order, including cards from cells.
        Empty(game); [game.state[@"cells"][0] addObject:Card(1,2)];
        CHECK(![game move:PFRef(@"cell",0,0) to:PFRef(@"foundation",1,-1)]);
        CHECK([game move:PFRef(@"cell",0,0) to:PFRef(@"foundation",2,-1)]);
        [game.state[@"tableau"][0] addObject:Card(3,2)];
        CHECK(![game move:PFRef(@"tableau",0,0) to:PFRef(@"foundation",2,-1)]);
        CHECK([game move:PFRef(@"foundation",2,0) to:PFRef(@"cell",1,-1)]);

        // All cards face up alone must not enable automatic collection.
        Empty(game); [game.state[@"tableau"][0] addObjectsFromArray:@[Card(1,0),Card(13,1)]];
        CHECK(![game canFinish]);
        Empty(game);
        for(NSInteger suit=0;suit<4;suit++) for(NSInteger rank=13;rank>=1;rank--) [game.state[@"tableau"][suit] addObject:Card(rank,suit)];
        CHECK([PFGame validState:game.state]); CHECK([game canFinish]);
        for(NSInteger step=0;step<52;step++) {
            BOOL moved=NO;
            for(NSDictionary *hint in [game hints]) if([hint[@"destination"][@"kind"] isEqual:@"foundation"]) {
                CHECK([game move:hint[@"source"] to:hint[@"destination"]]); moved=YES; break;
            }
            CHECK(moved); CHECK([PFGame validState:game.state]);
        }
        CHECK([game won]); CHECK(![game canFinish]);

        // Corrupt saves cannot turn into a partial deck or multi-card free cell.
        [game newFreeCell];
        NSMutableDictionary *bad=[PFGame snapshotOfState:game.state]; bad[@"tableau"][0][0][@"up"]=@NO;
        CHECK(![PFGame validState:bad]);
        bad=[PFGame snapshotOfState:game.state]; bad[@"mode"]=@"unknown"; CHECK(![PFGame validState:bad]);
        bad=[PFGame snapshotOfState:game.state]; [bad[@"tableau"] removeLastObject]; CHECK(![PFGame validState:bad]);
        bad=[PFGame snapshotOfState:game.state]; [bad[@"cells"][0] addObjectsFromArray:[bad[@"tableau"][0] subarrayWithRange:NSMakeRange(0,2)]]; [bad[@"tableau"][0] removeObjectsInRange:NSMakeRange(0,2)];
        CHECK(![PFGame validState:bad]);
        CHECK(![restored restoreSavedData:[@"not JSON" dataUsingEncoding:NSUTF8StringEncoding]]);
        // Existing 1.0/1.1 saves without a mode keep both the deal and undo history.
        [game newGameDifficulty:2]; [game.state removeObjectForKey:@"mode"]; [game remember]; [game draw];
        CHECK([restored restoreSavedData:[game savedData]]); CHECK(![restored isFreeCell]); CHECK([restored.state isEqual:game.state]);
        CHECK([restored undo]); CHECK([PFGame validState:restored.state]); CHECK([restored.state[@"stock"] count]==24);

        // Validity, hints, undo, save/resume and bounded allocation under play.
        for(NSInteger trial=0;trial<40;trial++) {
            [game newFreeCellDifficulty:trial%3]; CHECK([game.history count]==0);
            for(NSInteger step=0;step<200;step++) {
                @autoreleasepool {
                    NSArray *hints=[game hints];
                    if(![hints count]) break;
                    NSDictionary *hint=hints[arc4random_uniform((uint32_t)[hints count])];
                    [game remember]; CHECK([game move:hint[@"source"] to:hint[@"destination"]]);
                    actions++;
                    CHECK([PFGame validState:game.state]); CHECK([game.history count]<=100);
                    if(step%47==0) { CHECK([restored restoreSavedData:[game savedData]]); CHECK([restored.state isEqual:game.state]); CHECK([game undo]); CHECK([PFGame validState:game.state]); }
                }
            }
        }
        [game release]; [restored release];
        printf("PASS: FreeCell deal, cells, all transfer capacities, foundations, finishing, legacy saves, resume and %lu legal actions (%lu checks).\n",(unsigned long)actions,(unsigned long)checks);
    }
    return 0;
}
