#import <Foundation/Foundation.h>
#import "../native/Game.h"
#include <stdio.h>
#include <stdlib.h>
static NSUInteger checks=0;
#define CHECK(x) do { checks++; if(!(x)) { fprintf(stderr,"FAIL line %d: %s\n",__LINE__,#x); exit(1); } } while(0)
static NSMutableDictionary *Card(NSInteger rank,NSInteger suit,BOOL up) { return [NSMutableDictionary dictionaryWithDictionary:@{@"rank":@(rank),@"suit":@(suit),@"up":@(up)}]; }
static NSMutableDictionary *Empty(void) { return [PFGame snapshotOfState:@{@"version":@1,@"draw":@1,@"stock":@[],@"waste":@[],@"tableau":@[@[],@[],@[],@[],@[],@[],@[]],@"foundations":@[@[],@[],@[],@[]],@"moves":@0,@"elapsed":@0,@"started":@NO}]; }
int main(int argc,const char *argv[]) {
    @autoreleasepool {
        PFGame *game=[[PFGame alloc] init];
        CHECK([PFGame validState:game.state]); CHECK([game.state[@"stock"] count]==24);
        for(NSInteger i=0;i<7;i++) { CHECK([game.state[@"tableau"][i] count]==(NSUInteger)i+1); CHECK([[game.state[@"tableau"][i] lastObject][@"up"] boolValue]); }
        for(NSInteger mode=1;mode<=3;mode+=2) {
            [game newGame:mode]; NSDictionary *original=[PFGame snapshotOfState:game.state];
            for(NSInteger pass=0;pass<5;pass++) { [game draw]; CHECK([game.state[@"waste"] count]==(NSUInteger)mode); while([game.state[@"stock"] count]) [game draw]; CHECK([game.state[@"waste"] count]==24); [game draw]; CHECK([game.state[@"stock"] isEqual:original[@"stock"]]); CHECK([PFGame validState:game.state]); }
        }
        game.state=Empty(); [game.state[@"tableau"][0] addObjectsFromArray:@[Card(8,0,NO),Card(6,1,YES),Card(5,0,YES)]]; [game.state[@"tableau"][1] addObject:Card(7,3,YES)];
        CHECK([game move:PFRef(@"tableau",0,1) to:PFRef(@"tableau",1,-1)]); CHECK([game.state[@"tableau"][1] count]==3); CHECK([game.state[@"tableau"][0][0][@"up"] boolValue]);
        game.state=Empty(); [game.state[@"tableau"][0] addObjectsFromArray:@[Card(6,1,YES),Card(4,0,YES)]]; [game.state[@"tableau"][1] addObject:Card(7,3,YES)];
        CHECK(![game canMove:PFRef(@"tableau",0,0) to:PFRef(@"tableau",1,-1)]);
        game.state=Empty(); [game.state[@"tableau"][0] addObject:Card(12,1,YES)]; CHECK(![game canMove:PFRef(@"tableau",0,0) to:PFRef(@"tableau",1,-1)]); [game.state[@"tableau"][0] removeAllObjects]; [game.state[@"tableau"][0] addObjectsFromArray:@[Card(13,1,YES),Card(12,0,YES)]]; CHECK([game move:PFRef(@"tableau",0,0) to:PFRef(@"tableau",1,-1)]);
        game.state=Empty(); [game.state[@"waste"] addObject:Card(2,0,YES)]; CHECK(![game move:PFRef(@"waste",0,0) to:PFRef(@"foundation",0,-1)]); [game.state[@"waste"] removeAllObjects]; [game.state[@"waste"] addObject:Card(1,0,YES)]; CHECK(![game move:PFRef(@"waste",0,0) to:PFRef(@"foundation",1,-1)]); CHECK([game move:PFRef(@"waste",0,0) to:PFRef(@"foundation",0,-1)]);
        [game newGame:3]; NSDictionary *original=[PFGame snapshotOfState:game.state]; [game remember]; [game draw]; CHECK([game undo]); CHECK([game.state isEqual:original]);
        NSMutableDictionary *bad=[PFGame snapshotOfState:game.state]; [bad[@"stock"] removeLastObject]; CHECK(![PFGame validState:bad]); bad=[PFGame snapshotOfState:game.state]; bad[@"stock"][0]=bad[@"stock"][1]; CHECK(![PFGame validState:bad]); bad=[PFGame snapshotOfState:game.state]; bad[@"stock"][0][@"suit"]=[NSNull null]; CHECK(![PFGame validState:bad]); CHECK(![PFGame validState:@{}]);
        game.state=Empty(); for(NSInteger s=0;s<4;s++) { for(NSInteger r=1;r<=12;r++) [game.state[@"foundations"][s] addObject:Card(r,s,YES)]; [game.state[@"tableau"][s] addObject:Card(13,s,YES)]; } CHECK([PFGame validState:game.state]); CHECK([game canFinish]);
        while(![game won]) { BOOL moved=NO; for(NSDictionary *h in [game hints]) if([h[@"destination"][@"kind"] isEqual:@"foundation"]) { CHECK([game move:h[@"source"] to:h[@"destination"]]); moved=YES; break; } CHECK(moved); } CHECK([PFGame validState:game.state]);
        [game newGameDifficulty:0]; CHECK([game.state[@"stock"] count]==36); CHECK([game.state[@"draw"] integerValue]==1); CHECK([PFGame validState:game.state]);
        [game newGameDifficulty:1]; CHECK([game.state[@"stock"] count]==24); CHECK([game.state[@"draw"] integerValue]==1); CHECK([PFGame validState:game.state]);
        [game newGameDifficulty:2]; CHECK([game.state[@"stock"] count]==24); CHECK([game.state[@"draw"] integerValue]==3); CHECK([PFGame validState:game.state]);
        // Random legal games, bounded undo history, repeated allocation/deallocation.
        for(NSInteger trial=0;trial<100;trial++) {
            @autoreleasepool { [game newGameDifficulty:trial%3]; }
            for(NSInteger step=0;step<300;step++) {
                @autoreleasepool {
                    [game remember]; NSArray *hints=[game hints];
                    if([hints count] && arc4random_uniform(4)!=0) { NSDictionary *h=hints[arc4random_uniform((uint32_t)[hints count])]; CHECK([game move:h[@"source"] to:h[@"destination"]]); } else [game draw];
                    CHECK([PFGame validState:game.state]); CHECK([game.history count]<=100);
                    if(step%47==0) { CHECK([game undo]); CHECK([PFGame validState:game.state]); }
                }
            }
        }
        [game release];
        printf("PASS: native rules, undo, save validation, auto-finish and 30,000 random actions (%lu assertions).\n",(unsigned long)checks);
    }
    return 0;
}
