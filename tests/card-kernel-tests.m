#import "../native/Game.h"
#import "../native/Kernels.h"
#import "../native/Nose.h"
#include <assert.h>
#include <stdio.h>
#include <stddef.h>

// Pre-kernel rules serve as a regression oracle for the game integration.
static BOOL OriginalMove(PFGame *g,NSDictionary *source,NSDictionary *dest) {
    NSArray *from=[g pile:source],*to=[g pile:dest];NSInteger index=[source[@"index"] integerValue];
    if(!from || !to || from==to || [dest[@"kind"] isEqual:@"waste"] || ![g canSelect:source]) return NO;
    NSDictionary *card=from[index];
    if([dest[@"kind"] isEqual:@"cell"]) return !to.count && index==(NSInteger)from.count-1;
    if([dest[@"kind"] isEqual:@"foundation"])
        return index==(NSInteger)from.count-1 && [card[@"suit"] integerValue]==[dest[@"pile"] integerValue] && [card[@"rank"] integerValue]==(NSInteger)to.count+1;
    if(g.isFreeCell && from.count-index>[g sequenceCapacityTo:dest]) return NO;
    NSDictionary *top=to.lastObject;
    return top?[top[@"up"] boolValue] && [top[@"rank"] integerValue]==[card[@"rank"] integerValue]+1 && PFRed(top)!=PFRed(card):g.isFreeCell || [card[@"rank"] integerValue]==13;
}
int main(void) {
    @autoreleasepool {
        assert(sizeof(PFCardMove)==8 && offsetof(PFCardMove,kind)==6 && offsetof(PFCardMove,freeCell)==7);
        NSUInteger kernels=0,moves=0;
        unsigned capacities[]={1,2,4,8,52};
        for(unsigned rank=1;rank<=13;rank++) for(unsigned suit=0;suit<4;suit++)
        for(unsigned targetRank=0;targetRank<=13;targetRank++) for(unsigned targetSuit=0;targetSuit<4;targetSuit++)
        for(unsigned kind=0;kind<3;kind++) for(unsigned freeCell=0;freeCell<2;freeCell++)
        for(unsigned stack=0;stack<2;stack++) for(unsigned limit=0;limit<5;limit++) {
            PFCardMove m={rank,suit,targetRank,targetSuit,stack?rank:1,capacities[limit],kind,freeCell};
            assert(PFCardAcceptC(&m)==PFCardAccept(&m));kernels++;
        }
        PFGame *g=[[PFGame alloc] init];
        for(NSUInteger mode=0;mode<2;mode++) for(NSInteger level=0;level<3;level++) {
            if(mode) [g newFreeCellDifficulty:level];else [g newGameDifficulty:level];
            for(NSUInteger step=0;step<80;step++) {
                @autoreleasepool {
                    NSMutableArray *sources=[NSMutableArray array],*targets=[NSMutableArray arrayWithObject:PFRef(@"waste",0,-1)];
                    for(NSString *kind in @[@"tableau",@"foundation",@"cell",@"waste"]) {
                        NSUInteger count=[kind isEqual:@"tableau"]?[g.state[@"tableau"] count]:[kind isEqual:@"foundation"]?4:[kind isEqual:@"cell"]?[g.state[@"cells"] count]:1;
                        for(NSUInteger pile=0;pile<count;pile++) {
                            NSDictionary *ref=PFRef(kind,pile,0);NSArray *cards=[g pile:ref];
                            [targets addObject:PFRef(kind,pile,-1)];
                            for(NSInteger index=-1;index<=(NSInteger)cards.count;index++) [sources addObject:PFRef(kind,pile,index)];
                        }
                    }
                    for(NSDictionary *source in sources) for(NSDictionary *target in targets) {
                        assert([g canMove:source to:target]==OriginalMove(g,source,target));moves++;
                    }
                    NSArray *hints=[g hints];
                    if(hints.count) {
                        NSDictionary *hint=hints[(step*17)%hints.count];[g remember];
                        assert([g move:hint[@"source"] to:hint[@"destination"]]);
                    } else if(![g draw]) { if(mode) [g newFreeCellDifficulty:level];else [g newGameDifficulty:level]; }
                    if(step%11==0) [g undo];
                    assert([PFGame validState:g.state]);
                }
            }
        }
        [g release];
        printf("PASS: %lu C/ASM card cases and %lu move verdicts against original rules, both games and all levels.\n",(unsigned long)kernels,(unsigned long)moves);
        puts([PFCardCPURace(NO,1) UTF8String]);
        for(NSInteger level=0;level<3;level++) puts([PFCardCPURace(YES,level) UTF8String]);
    }return 0;
}
