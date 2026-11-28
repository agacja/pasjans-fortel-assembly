#import <Foundation/Foundation.h>
#import "../native/Game.h"
#include <stdio.h>
#include <stdlib.h>
static NSUInteger checks=0, actions=0;
#define CHECK(x) do { checks++; if(!(x)) { fprintf(stderr,"FAIL %d: %s\n",__LINE__,#x);exit(1); } } while(0)
static NSDictionary *Act(NSString *kind,NSInteger tile) { return @{@"kind":kind,@"player":@0,@"tile":@(tile)}; }
static NSArray *RemainingTypes(NSDictionary *s) { NSMutableArray *a=[NSMutableArray array];for(NSDictionary *t in s[@"tiles"]) if(![t[@"removed"] boolValue]) [a addObject:t[@"type"]];[a sortUsingSelector:@selector(compare:)];return a; }
int main(void) {
    @autoreleasepool {
        PFGame *game=[[PFGame alloc] init], *copy=[[PFGame alloc] init];
        for(NSInteger level=0;level<3;level++) for(NSInteger trial=0;trial<20;trial++) {
            @autoreleasepool {
                [game newMahjongSoloDifficulty:level];CHECK([PFGame validState:game.state]);CHECK([game.state[@"tiles"] count]==(NSUInteger)(48+48*level));
                NSArray *plan=[[game.state[@"solution"] copy] autorelease];CHECK(plan.count==(NSUInteger)(24+24*level));
                NSDictionary *before=[PFGame snapshotOfState:game.state];CHECK(!PFMJRemovePair(game.state,0,0));CHECK(!PFMJRemovePair(game.state,-1,5));CHECK([game.state isEqual:before]);
                NSUInteger moves=0;
                for(NSArray *pair in plan) { [game remember];CHECK(PFMJRemovePair(game.state,[pair[0] integerValue],[pair[1] integerValue]));CHECK([PFGame validState:game.state]);moves++; }
                CHECK([game won] && [game finished]);CHECK([game.state[@"moves"] unsignedIntegerValue]==moves);
                CHECK([copy restoreSavedData:[game savedData]]);CHECK([copy won]);CHECK([copy undo]);CHECK(![copy won]);CHECK([PFGame validState:copy.state]);
                [game newMahjongSoloDifficulty:level];NSArray *hint=[PFMJSoloHints(game.state) firstObject];CHECK(hint!=nil);CHECK(PFMJRemovePair(game.state,[hint[0] integerValue],[hint[1] integerValue]));
                NSArray *types=RemainingTypes(game.state);NSDictionary *old=[PFGame snapshotOfState:game.state];
                if(PFMJShuffle(game.state)) { CHECK([RemainingTypes(game.state) isEqual:types]);CHECK([PFGame validState:game.state]);NSArray *path=[[game.state[@"solution"] copy] autorelease];for(NSArray *pair in path) CHECK(PFMJRemovePair(game.state,[pair[0] integerValue],[pair[1] integerValue]));CHECK([game won]); }
                else CHECK([game.state isEqual:old]);
            }
        }
        // Blocking: top coverage, two-sided neighbours, and removal exposing a tile.
        [game newMahjongSoloDifficulty:0]; NSIndexSet *free=PFMJFreeTiles(game.state);CHECK([free containsIndex:0]);CHECK(![free containsIndex:1]);CHECK([free containsIndex:11]);
        game.state[@"tiles"][0][@"removed"]=@YES;free=PFMJFreeTiles(game.state);CHECK([free containsIndex:1]);
        CHECK(PFMJWinningHand(@[@0,@1,@2,@9,@10,@11,@18,@19,@20,@27,@27,@27,@31,@31],0));
        CHECK(PFMJWinningHand(@[@0,@0,@0,@1,@1,@1,@2,@2,@2,@3,@3,@3,@4,@4],0));
        CHECK(!PFMJWinningHand(@[@7,@8,@9,@10,@11,@12,@18,@19,@20,@27,@27,@27,@31,@31],0));
        CHECK(!PFMJWinningHand(@[@0,@1,@2,@9,@10,@11,@18,@19,@20,@27,@28,@29,@31,@31],0));
        CHECK(PFMJWinningHand(@[@0,@1,@2,@9,@10,@11,@27,@27],2));
        CHECK(!PFMJWinningHand(@[@0,@1,@2,@9,@10,@11,@27],2));
        // All difficulty levels play complete rounds, with conservation checked
        // after every draw, discard, call, kong and computer transition.
        NSUInteger wins=0,draws=0;
        for(NSInteger level=0;level<3;level++) for(NSInteger trial=0;trial<30;trial++) {
            @autoreleasepool {
                [game newMahjongTableDifficulty:level];CHECK([PFGame validState:game.state]);CHECK([game.state[@"wall"] count]==83);
                NSUInteger steps=0;
                while(![game finished] && steps++<800) {
                    @autoreleasepool {
                        if(PFMJNeedsComputer(game.state)) CHECK(PFMJComputerStep(game.state));
                        else {
                            NSArray *options=PFMJHumanActions(game.state);CHECK(options.count>0);
                            NSDictionary *action=options[0];
                            if([action[@"kind"] isEqual:@"discard"]) { NSInteger i=PFMJRecommendedDiscard(game.state,0,2);CHECK(i>=0);action=Act(@"discard",[game.state[@"hands"][0][i] integerValue]); }
                            NSDictionary *before=[PFGame snapshotOfState:game.state];CHECK(PFMJTableAction(game.state,action));[game rememberState:before];
                            if(steps%23==0) { CHECK([copy restoreSavedData:[game savedData]]);CHECK([copy.state isEqual:game.state]);CHECK([copy undo]);before=[PFGame snapshotOfState:before];CHECK([copy.state isEqual:before]); }
                        }
                        actions++;CHECK([PFGame validState:game.state]);CHECK(game.history.count<=100);
                    }
                }
                CHECK([game finished]);CHECK(steps<800);if([game.state[@"winner"] integerValue]==4) draws++;else wins++;
                CHECK([copy restoreSavedData:[game savedData]]);CHECK([copy finished]);
            }
        }
        // History from another game must never be loaded into a different mode.
        [game newGameDifficulty:1];[game remember];NSDictionary *cardSave=[PFGame snapshotOfState:game.history[0]];
        [game newMahjongTableDifficulty:1];[game.history addObject:cardSave];CHECK([copy restoreSavedData:[game savedData]]);CHECK(copy.history.count==0);
        NSMutableDictionary *bad=[PFGame snapshotOfState:game.state];bad[@"hands"][0][0]=@99;CHECK(![PFGame validState:bad]);
        bad=[PFGame snapshotOfState:game.state];[bad[@"wall"] removeLastObject];CHECK(![PFGame validState:bad]);
        CHECK(!PFMJTableAction(game.state,@{@"kind":@"win",@"player":@3,@"tile":@(-1)}));
        [game release];[copy release];
        printf("PASS: Mahjong solo solutions/shuffles/save/undo and 90 four-player rounds (%lu wins, %lu draws, %lu actions, %lu checks).\n",(unsigned long)wins,(unsigned long)draws,(unsigned long)actions,(unsigned long)checks);
    }
    return 0;
}
