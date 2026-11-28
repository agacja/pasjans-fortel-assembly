#import "../native/Game.h"
#import "../native/History.h"
#import "../native/Kernels.h"
#import "../native/Warp.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

int main(void) {
    @autoreleasepool {
        uint8_t a[1056],b[1056],source[1056];
        for(NSUInteger i=0;i<sizeof source;i++) source[i]=(i*37)&255;
        for(NSUInteger n=0;n<=1024;n++) for(NSUInteger offset=0;offset<16;offset++) {
            memset(a,0x5a,sizeof a);memcpy(b,a,sizeof a);PFXorBytes(a+offset,source+offset,n);PFXorBytesC(b+offset,source+offset,n);assert(!memcmp(a,b,sizeof a));
            PFXorBytes(a+offset,source+offset,n);for(NSUInteger i=0;i<sizeof a;i++) assert(a[i]==0x5a);
        }
        uint32_t input[384*256],out[384*256+8],reference[384*256+8];
        for(NSUInteger i=0;i<384*256;i++) input[i]=0xff000000u|(uint32_t)(i*83);
        unsigned sizes[][2]={{1,1},{17,13},{383,215},{384,256}};
        for(unsigned s=0;s<4;s++) for(unsigned frame=0;frame<=241;frame++) {
            memset(out,0xa5,sizeof out);memset(reference,0xa5,sizeof reference);
            PFWarpFrame(input,out+4,sizes[s][0],sizes[s][1],frame);PFWarpFrameC(input,reference+4,sizes[s][0],sizes[s][1],frame);
            assert(!memcmp(out,reference,sizeof out));
        }
        PFGame *g=[[PFGame alloc] init],*loaded=[[PFGame alloc] init];
        for(NSUInteger mode=0;mode<4;mode++) for(NSUInteger level=0;level<3;level++) {
            if(mode==0) [g newGameDifficulty:level];else if(mode==1) [g newFreeCellDifficulty:level];else if(mode==2) [g newMahjongSoloDifficulty:level];else [g newMahjongTableDifficulty:level];
            NSMutableArray *expected=[NSMutableArray array];
            for(NSUInteger i=0;i<140;i++) {
                g.state[@"moves"]=@(i);g.state[@"elapsed"]=@(i);[expected addObject:[PFGame snapshotOfState:g.state]];[g remember];
            }
            assert(g.history.count==100);
            for(NSUInteger i=0;i<100;i++) assert([g.history[i] isEqual:expected[i+40]]);
            assert([loaded restoreSavedData:[g savedData]]);assert([loaded.history isEqualToArray:g.history]);
            NSDictionary *current=[PFGame snapshotOfState:g.state];
            assert([g rewindToHistoryIndex:37]);assert(g.history.count==37 && [g.state[@"moves"] integerValue]==77);
            assert(g.alternateTimeline);assert([loaded restoreSavedData:[g savedData]]);assert([loaded switchTimeline]);assert([loaded.state isEqual:current]);
            g.state[@"moves"]=@999;assert([g switchTimeline]);assert([g.state isEqual:current]);assert([g switchTimeline]);assert([g.state[@"moves"] integerValue]==999);
            NSData *json=[NSJSONSerialization dataWithJSONObject:@{@"state":current,@"history":expected} options:0 error:NULL];
            assert([loaded restoreSavedData:json]);assert(loaded.history.count==100);assert([loaded.state isEqual:current]);
        }
        PFHistory *bad=[[[PFHistory alloc] init] autorelease];assert(![bad appendEncodedRecord:[NSData data]]);
        PFHistory *h=(PFHistory *)g.history;NSMutableData *corrupt=[[[h encodedRecords][0] mutableCopy] autorelease];((uint8_t *)corrupt.mutableBytes)[corrupt.length-1]^=255;assert(![bad appendEncodedRecord:corrupt]);
        [g newGameDifficulty:1];
        for(NSUInteger i=0;i<100;i++) { [g remember];NSArray *moves=[g hints];if(moves.count) [g move:moves[0][@"source"] to:moves[0][@"destination"]];else [g draw]; }
        NSUInteger jsonBytes=[[NSJSONSerialization dataWithJSONObject:g.history options:0 error:NULL] length],packed=[(PFHistory *)g.history storageBytes];
        assert(packed<jsonBytes);
        printf("PASS: 16,400 guarded XOR round trips, 968 warp frames, all modes/levels history, checkpoints, branches, legacy saves and corruption rejection.\n100-position history: %lu bytes packed vs %lu bytes JSON.\n",(unsigned long)packed,(unsigned long)jsonBytes);
        [g release];[loaded release];
    }return 0;
}
