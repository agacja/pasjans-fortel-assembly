#import "Game.h"
#import "Kernels.h"
#import "History.h"
#include <math.h>
NSDictionary *PFRef(NSString *kind, NSInteger pile, NSInteger index) { return @{ @"kind":kind, @"pile":@(pile), @"index":@(index) }; }
BOOL PFRed(NSDictionary *card) { NSInteger s=[card[@"suit"] integerValue]; return s==1 || s==2; }
static NSMutableArray *PFShuffledDeck(BOOL faceUp) {
    NSMutableArray *deck=[NSMutableArray array];
    for(NSInteger suit=0;suit<4;suit++) for(NSInteger rank=1;rank<=13;rank++)
        [deck addObject:[NSMutableDictionary dictionaryWithDictionary:@{@"suit":@(suit),@"rank":@(rank),@"up":@(faceUp)}]];
    for(NSInteger i=51;i>0;i--) [deck exchangeObjectAtIndex:i withObjectAtIndex:arc4random_uniform((uint32_t)i+1)];
    return deck;
}
@implementation PFGame
- (id)init { if ((self=[super init])) { self.history=[[[PFHistory alloc] init] autorelease]; [self newGame:1]; } return self; }
+ (NSMutableDictionary *)snapshotOfState:(NSDictionary *)state {
    NSData *data=[NSJSONSerialization dataWithJSONObject:state options:0 error:NULL];
    return data ? [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:NULL] : nil;
}
- (void)newGame:(NSInteger)draw { [self newGameDifficulty:draw==3?2:1]; }
- (void)newGameDifficulty:(NSInteger)difficulty {
    if(difficulty<0 || difficulty>2) difficulty=1;
    NSInteger draw=difficulty==2?3:1;
    NSMutableArray *deck=PFShuffledDeck(NO);
    NSMutableArray *columns=[NSMutableArray array], *foundations=[NSMutableArray array];
    for (NSInteger i=0;i<7;i++) {
        NSMutableArray *p=[NSMutableArray array];
        NSInteger count=difficulty==0 ? 1+i/2 : i+1;
        for (NSInteger j=0;j<count;j++) { NSMutableDictionary *c=[deck lastObject]; c[@"up"]=@(j==count-1); [p addObject:c]; [deck removeLastObject]; }
        [columns addObject:p];
    }
    for(NSInteger i=0;i<4;i++) [foundations addObject:[NSMutableArray array]];
    self.state=[[@{@"version":@1,@"mode":@"klondike",@"difficulty":@(difficulty),@"draw":@(draw),@"stock":deck,@"waste":[NSMutableArray array],@"tableau":columns,@"foundations":foundations,@"moves":@0,@"elapsed":@0,@"started":@NO} mutableCopy] autorelease];
    [self.history removeAllObjects];self.alternateTimeline=nil;
}
- (BOOL)isFreeCell { return [self.state[@"mode"] isEqual:@"freecell"]; }
- (BOOL)isMahjongSolo { return [self.state[@"mode"] isEqual:@"mahjong-solo"]; }
- (BOOL)isMahjongTable { return [self.state[@"mode"] isEqual:@"mahjong-table"]; }
- (NSInteger)gameKind { return [self isMahjongTable]?3:[self isMahjongSolo]?2:[self isFreeCell]?1:0; }
- (void)newMahjongSoloDifficulty:(NSInteger)difficulty { self.state=PFMJNewSolo(difficulty); [self.history removeAllObjects];self.alternateTimeline=nil; }
- (void)newMahjongTableDifficulty:(NSInteger)difficulty { self.state=PFMJNewTable(difficulty); [self.history removeAllObjects];self.alternateTimeline=nil; }
- (void)newFreeCell { [self newFreeCellDifficulty:1]; }
- (void)newFreeCellDifficulty:(NSInteger)difficulty {
    if(difficulty<0 || difficulty>2) difficulty=1;
    NSMutableArray *columns=[NSMutableArray array], *cells=[NSMutableArray array], *foundations=[NSMutableArray array];
    for(NSInteger i=0;i<8;i++) [columns addObject:[NSMutableArray array]];
    for(NSInteger i=0;i<6-2*difficulty;i++) [cells addObject:[NSMutableArray array]];
    for(NSInteger i=0;i<4;i++) [foundations addObject:[NSMutableArray array]];
    NSInteger index=0;
    for(NSDictionary *card in PFShuffledDeck(YES)) [columns[index++%8] addObject:card];
    self.state=[NSMutableDictionary dictionaryWithDictionary:@{@"version":@1,@"mode":@"freecell",@"difficulty":@(difficulty),@"draw":@1,@"stock":[NSMutableArray array],@"waste":[NSMutableArray array],@"cells":cells,@"tableau":columns,@"foundations":foundations,@"moves":@0,@"elapsed":@0,@"started":@NO}];
    [self.history removeAllObjects];self.alternateTimeline=nil;
}
- (NSMutableArray *)pile:(NSDictionary *)ref {
    if (!ref) return nil;
    NSString *kind=ref[@"kind"]; NSInteger n=[ref[@"pile"] integerValue];
    if ([kind isEqualToString:@"waste"]) return self.state[@"waste"];
    NSArray *groups=[kind isEqualToString:@"tableau"] ? self.state[@"tableau"] : [kind isEqualToString:@"foundation"] ? self.state[@"foundations"] : [kind isEqualToString:@"cell"] && [self isFreeCell] ? self.state[@"cells"] : nil;
    return n>=0 && n<(NSInteger)[groups count] ? groups[n] : nil;
}
- (BOOL)canSelect:(NSDictionary *)source {
    NSArray *from=[self pile:source]; NSInteger index=[source[@"index"] integerValue];
    if(!from || index<0 || index>=(NSInteger)[from count] || ![from[index][@"up"] boolValue]) return NO;
    if(![source[@"kind"] isEqual:@"tableau"]) return index==(NSInteger)[from count]-1;
    for(NSInteger i=index;i<(NSInteger)[from count]-1;i++) {
        NSDictionary *a=from[i], *b=from[i+1];
        if(![b[@"up"] boolValue] || [a[@"rank"] integerValue]!=[b[@"rank"] integerValue]+1 || PFRed(a)==PFRed(b)) return NO;
    }
    return YES;
}
- (NSUInteger)sequenceCapacityTo:(NSDictionary *)dest {
    if(![self isFreeCell]) return 52;
    NSUInteger capacity=1;
    for(NSArray *cell in self.state[@"cells"]) if(![cell count]) capacity++;
    // The destination is not a temporary workspace, even if it is empty.
    for(NSArray *column in self.state[@"tableau"]) if(![column count] && column!=[self pile:dest]) capacity*=2;
    return MIN(capacity,52);
}
- (BOOL)canMove:(NSDictionary *)source to:(NSDictionary *)dest {
    NSMutableArray *from=[self pile:source], *to=[self pile:dest]; NSInteger index=[source[@"index"] integerValue];
    if (!from || !to || from==to || [dest[@"kind"] isEqualToString:@"waste"] || ![self canSelect:source]) return NO;
    NSDictionary *card=from[index];
    NSDictionary *top=[to lastObject];
    uint8_t kind=[dest[@"kind"] isEqual:@"cell"]?PFCardCell:[dest[@"kind"] isEqual:@"foundation"]?PFCardFoundation:PFCardTableau;
    if(kind==PFCardTableau && top && ![top[@"up"] boolValue]) return NO;
    BOOL freeCell=[self isFreeCell];
    PFCardMove move={
        [card[@"rank"] unsignedCharValue], [card[@"suit"] unsignedCharValue],
        kind==PFCardFoundation?(uint8_t)[to count]:[top[@"rank"] unsignedCharValue],
        kind==PFCardFoundation?(uint8_t)[dest[@"pile"] integerValue]:[top[@"suit"] unsignedCharValue],
        (uint8_t)([from count]-index), (uint8_t)(freeCell && kind==PFCardTableau?[self sequenceCapacityTo:dest]:52), kind, freeCell
    };
    return PFCardAccept(&move);
}
- (void)remember { [self rememberState:self.state]; }
- (void)rememberState:(NSDictionary *)state { [self.history addObject:state]; if ([self.history count]>100) [self.history removeObjectAtIndex:0]; }
- (BOOL)move:(NSDictionary *)fromRef to:(NSDictionary *)toRef {
    if (![self canMove:fromRef to:toRef]) return NO;
    NSMutableArray *from=[self pile:fromRef], *to=[self pile:toRef]; NSInteger index=[fromRef[@"index"] integerValue];
    NSRange range=NSMakeRange(index,[from count]-index); [to addObjectsFromArray:[from subarrayWithRange:range]]; [from removeObjectsInRange:range];
    if ([from count] && [fromRef[@"kind"] isEqualToString:@"tableau"]) ((NSMutableDictionary *)[from lastObject])[@"up"]=@YES;
    self.state[@"moves"]=@([self.state[@"moves"] integerValue]+1); self.state[@"started"]=@YES; return YES;
}
- (BOOL)draw {
    if([self gameKind]!=0) return NO;
    NSMutableArray *stock=self.state[@"stock"], *waste=self.state[@"waste"];
    if ([stock count]) {
        for (NSInteger i=0;i<[self.state[@"draw"] integerValue] && [stock count];i++) { NSMutableDictionary *c=[stock lastObject]; c[@"up"]=@YES; [waste addObject:c]; [stock removeLastObject]; }
    } else if ([waste count]) { while([waste count]) { NSMutableDictionary *c=[waste lastObject]; c[@"up"]=@NO; [stock addObject:c]; [waste removeLastObject]; } }
    else return NO;
    self.state[@"moves"]=@([self.state[@"moves"] integerValue]+1); self.state[@"started"]=@YES; return YES;
}
- (BOOL)undo {
    if (![self.history count]) return NO;
    NSNumber *elapsed=[[self.state[@"elapsed"] retain] autorelease]; self.state=[self.history lastObject]; self.state[@"elapsed"]=elapsed; [self.history removeLastObject]; return YES;
}
- (BOOL)won {
    if([self isMahjongTable]) return [self.state[@"winner"] integerValue]==0;
    if([self isMahjongSolo]) { for(NSDictionary *tile in self.state[@"tiles"]) if(![tile[@"removed"] boolValue]) return NO; return YES; }
    NSInteger n=0; for(NSArray *p in self.state[@"foundations"]) n+=[p count]; return n==52;
}
- (BOOL)finished { return [self isMahjongTable]?[self.state[@"winner"] integerValue]>=0:[self won]; }
- (BOOL)canFinish {
    if([self gameKind]>=2) return NO;
    if ([self.state[@"stock"] count] || [self won]) return NO;
    for(NSArray *p in self.state[@"tableau"]) {
        NSInteger previous=14;
        for(NSDictionary *c in p) {
            if(![c[@"up"] boolValue]) return NO;
            // Face-up FreeCell cards can still trap lower ranks.
            if([self isFreeCell] && [c[@"rank"] integerValue]>=previous) return NO;
            previous=[c[@"rank"] integerValue];
        }
    }
    return YES;
}
- (NSArray *)hints {
    NSMutableArray *sources=[NSMutableArray array], *results=[NSMutableArray array]; NSArray *waste=self.state[@"waste"];
    if ([waste count]) [sources addObject:PFRef(@"waste",0,[waste count]-1)];
    NSInteger columns=[self.state[@"tableau"] count];
    for(NSInteger i=0;i<columns;i++) { NSArray *p=self.state[@"tableau"][i]; for(NSInteger j=0;j<(NSInteger)[p count];j++) if ([self canSelect:PFRef(@"tableau",i,j)]) [sources addObject:PFRef(@"tableau",i,j)]; }
    NSInteger cells=[self isFreeCell]?[self.state[@"cells"] count]:0;
    if([self isFreeCell]) for(NSString *kind in @[@"cell",@"foundation"]) for(NSInteger i=0;i<([kind isEqual:@"cell"]?cells:4);i++) {
        NSArray *p=[self pile:PFRef(kind,i,0)]; if([p count]) [sources addObject:PFRef(kind,i,[p count]-1)];
    }
    for(NSDictionary *source in sources) {
        NSArray *p=[self pile:source]; NSInteger index=[source[@"index"] integerValue];
        for(NSInteger k=0;k<4+columns+cells;k++) {
            NSDictionary *dest=k<4?PFRef(@"foundation",k,-1):k<4+columns?PFRef(@"tableau",k-4,-1):PFRef(@"cell",k-4-columns,-1);
            if (![self canMove:source to:dest]) continue;
            NSInteger score=k<4?3:0;
            if ([source[@"kind"] isEqualToString:@"waste"]) score+=2;
            if ([source[@"kind"] isEqualToString:@"tableau"] && index>0 && ![p[index-1][@"up"] boolValue]) score+=5;
            if([dest[@"kind"] isEqual:@"tableau"] && index==0 && [source[@"kind"] isEqual:@"tableau"] && ![[self pile:dest] count]) continue;
            if([dest[@"kind"] isEqual:@"cell"]) { if([source[@"kind"] isEqual:@"cell"]) continue; score-=2; }
            if([source[@"kind"] isEqual:@"cell"]) score+=2;
            if([source[@"kind"] isEqual:@"foundation"]) score-=8;
            [results addObject:@{@"source":source,@"destination":dest,@"score":@(score)}];
        }
    }
    [results sortUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b) { return [b[@"score"] compare:a[@"score"]]; }];
    return results;
}
+ (NSString *)cardName:(NSDictionary *)c {
    NSArray *r=@[@"",@"As",@"2",@"3",@"4",@"5",@"6",@"7",@"8",@"9",@"10",@"Walet",@"Dama",@"Król"], *s=@[@"pik",@"kier",@"karo",@"trefl"];
    return [NSString stringWithFormat:@"%@ %@",r[[c[@"rank"] integerValue]],s[[c[@"suit"] integerValue]]];
}
+ (BOOL)validState:(id)s {
    if (![s isKindOfClass:[NSDictionary class]] || ![s[@"version"] isEqual:@1]) return NO;
    for(NSString *key in @[@"moves",@"elapsed",@"started"]) if (![s[key] isKindOfClass:[NSNumber class]] || [s[key] doubleValue]<0 || !isfinite([s[key] doubleValue]) || floor([s[key] doubleValue])!=[s[key] doubleValue]) return NO;
    if([s[@"mode"] isEqual:@"mahjong-solo"]) return PFMJValidSolo(s);
    if([s[@"mode"] isEqual:@"mahjong-table"]) return PFMJValidTable(s);
    if(![s[@"draw"] isEqual:@1] && ![s[@"draw"] isEqual:@3]) return NO;
    if(s[@"mode"] && ![s[@"mode"] isEqual:@"klondike"] && ![s[@"mode"] isEqual:@"freecell"]) return NO;
    BOOL freeCell=[s[@"mode"] isEqual:@"freecell"];
    if(s[@"difficulty"] && (![s[@"difficulty"] isKindOfClass:[NSNumber class]] || [s[@"difficulty"] integerValue]<0 || [s[@"difficulty"] integerValue]>2)) return NO;
    NSInteger difficulty=s[@"difficulty"]?[s[@"difficulty"] integerValue]:1;
    NSInteger columns=freeCell?8:7, cells=freeCell?6-2*difficulty:0, foundationStart=2+columns+cells;
    for(NSString *key in @[@"stock",@"waste",@"tableau",@"foundations"]) if (![s[key] isKindOfClass:[NSArray class]]) return NO;
    if([s[@"tableau"] count]!=(NSUInteger)columns || [s[@"foundations"] count]!=4) return NO;
    if(freeCell && (![s[@"cells"] isKindOfClass:[NSArray class]] || [s[@"cells"] count]!=(NSUInteger)cells || [s[@"stock"] count] || [s[@"waste"] count] || ![s[@"draw"] isEqual:@1])) return NO;
    if(!freeCell && s[@"cells"]) return NO;
    NSMutableArray *groups=[NSMutableArray arrayWithObjects:s[@"stock"],s[@"waste"],nil]; [groups addObjectsFromArray:s[@"tableau"]];
    if(freeCell) [groups addObjectsFromArray:s[@"cells"]];
    [groups addObjectsFromArray:s[@"foundations"]];
    NSMutableSet *seen=[NSMutableSet set]; NSInteger g=0;
    for(id p in groups) {
        if (![p isKindOfClass:[NSArray class]]) return NO; BOOL up=NO; NSInteger j=0;
        BOOL tableau=g>=2 && g<2+columns;
        if(freeCell && g>=2+columns && g<foundationStart && [p count]>1) return NO;
        for(id c in p) {
            if (![c isKindOfClass:[NSDictionary class]]) return NO;
            for(NSString *key in @[@"rank",@"suit",@"up"]) if (![c[key] isKindOfClass:[NSNumber class]]) return NO;
            NSInteger rank=[c[@"rank"] integerValue], suit=[c[@"suit"] integerValue];
            if(rank<1 || rank>13 || suit<0 || suit>3 || [c[@"rank"] doubleValue]!=rank || [c[@"suit"] doubleValue]!=suit || (![c[@"up"] isEqual:@NO] && ![c[@"up"] isEqual:@YES])) return NO;
            NSNumber *key=@(suit*13+rank); if ([seen containsObject:key]) return NO; [seen addObject:key];
            if ((g==0 && [c[@"up"] boolValue]) || (g==1 && ![c[@"up"] boolValue])) return NO;
            if(freeCell && ![c[@"up"] boolValue]) return NO;
            if(g>=foundationStart && (suit!=g-foundationStart || rank!=j+1 || ![c[@"up"] boolValue])) return NO;
            if(tableau) { if(!freeCell && up && (![c[@"up"] boolValue] || [p[j-1][@"rank"] integerValue]!=rank+1 || PFRed(p[j-1])==PFRed(c))) return NO; up=[c[@"up"] boolValue]; }
            j++;
        }
        if(tableau && [p count] && !up) return NO; g++;
    }
    return [seen count]==52;
}
- (NSData *)savedData {
    NSMutableDictionary *payload=[NSMutableDictionary dictionaryWithDictionary:@{@"state":self.state,@"records":[(PFHistory *)self.history encodedRecords]}];
    if(self.alternateTimeline) payload[@"alternate"]=self.alternateTimeline;
    return [NSPropertyListSerialization dataWithPropertyList:payload format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
}
- (void)save {
    NSData *data=[self savedData];
    if (data) [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"FortelNativeSaveV1"];
}
- (BOOL)load {
    return [self restoreSavedData:[[NSUserDefaults standardUserDefaults] objectForKey:@"FortelNativeSaveV1"]];
}
- (BOOL)restoreSavedData:(NSData *)data {
    if (![data isKindOfClass:[NSData class]] || data.length>8*1024*1024) return NO;
    id payload=[NSPropertyListSerialization propertyListWithData:data options:NSPropertyListMutableContainersAndLeaves format:NULL error:NULL];
    if(!payload) payload=[NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:NULL];
    if (![payload isKindOfClass:[NSDictionary class]] || ![PFGame validState:payload[@"state"]]) return NO;
    self.state=payload[@"state"]; if(!self.state[@"difficulty"]) self.state[@"difficulty"]=@([self.state[@"draw"] integerValue]==3?2:1); [self.history removeAllObjects];self.alternateTimeline=nil;
    if ([payload[@"history"] isKindOfClass:[NSArray class]]) for(id snapshot in [payload[@"history"] subarrayWithRange:NSMakeRange(MAX((NSInteger)[payload[@"history"] count]-100,0),MIN(100,[payload[@"history"] count]))])
        if([PFGame validState:snapshot] && [(snapshot[@"mode"]?:@"klondike") isEqual:(self.state[@"mode"]?:@"klondike")]) [self.history addObject:snapshot];
    if([payload[@"records"] isKindOfClass:[NSArray class]] && [payload[@"records"] count]<=100) {
        PFHistory *decoded=[[[PFHistory alloc] init] autorelease];BOOL valid=YES;
        for(id record in payload[@"records"]) if(![decoded appendEncodedRecord:record]) { valid=NO;break; }
        if(valid) for(NSDictionary *snapshot in decoded)
            if([PFGame validState:snapshot] && [(snapshot[@"mode"]?:@"klondike") isEqual:(self.state[@"mode"]?:@"klondike")]) [self.history addObject:snapshot];
    }
    if([payload[@"alternate"] isKindOfClass:[NSData class]] && [payload[@"alternate"] length]<=4*1024*1024)
        self.alternateTimeline=payload[@"alternate"];
    while([self.history count]>100) [self.history removeObjectAtIndex:0]; return YES;
}
- (NSData *)timelineData {
    return [NSPropertyListSerialization dataWithPropertyList:@{@"state":self.state,@"records":[(PFHistory *)self.history encodedRecords]} format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
}
- (BOOL)rewindToHistoryIndex:(NSUInteger)index {
    if(index>=self.history.count) return NO;
    NSMutableDictionary *position=[self.history objectAtIndex:index];if(![PFGame validState:position]) return NO;
    self.alternateTimeline=[self timelineData];position[@"elapsed"]=self.state[@"elapsed"];self.state=position;
    while(self.history.count>index) [self.history removeLastObject];return YES;
}
- (BOOL)switchTimeline {
    if(!self.alternateTimeline) return NO;
    NSData *current=[[self timelineData] retain],*alternate=[self.alternateTimeline retain];
    PFGame *check=[[[PFGame alloc] init] autorelease];BOOL valid=[check restoreSavedData:alternate];
    if(valid) { self.state=check.state;self.history=check.history;self.alternateTimeline=current; }
    [current release];[alternate release];return valid;
}
- (void)dealloc { [_state release]; [_history release];[_alternateTimeline release]; [super dealloc]; }
@end
