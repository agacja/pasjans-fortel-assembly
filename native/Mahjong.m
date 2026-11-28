#import "Mahjong.h"
#import "Nose.h"
#import "Kernels.h"
#include <mach/mach_time.h>
#include <stdint.h>
#include <string.h>
#include <math.h>

static BOOL Integer(id n, NSInteger low, NSInteger high) {
    return [n isKindOfClass:[NSNumber class]] && isfinite([n doubleValue]) && [n doubleValue]==[n integerValue] && [n integerValue]>=low && [n integerValue]<=high;
}
static void Shuffle(NSMutableArray *a) {
    for(NSUInteger i=a.count;i>1;i--) [a exchangeObjectAtIndex:i-1 withObjectAtIndex:arc4random_uniform((uint32_t)i)];
}
static NSInteger Level(NSInteger n) { return n>=0 && n<=2?n:1; }
static NSMutableDictionary *Base(NSString *mode, NSInteger level) {
    return [NSMutableDictionary dictionaryWithDictionary:@{@"version":@1,@"mode":mode,@"difficulty":@(Level(level)),@"moves":@0,@"elapsed":@0,@"started":@NO}];
}
static void Moved(NSMutableDictionary *s) { s[@"moves"]=@([s[@"moves"] integerValue]+1); s[@"started"]=@YES; }
NSString *PFMJPlayerName(NSInteger p) { return p>=0 && p<4?@[@"Ty · Wschód",@"Południe",@"Zachód",@"Północ"][p]:@"Remis"; }
NSString *PFMJTileName(NSInteger t) {
    if(t<0 || t>35) return @"";
    if(t<27) return [NSString stringWithFormat:@"%ld · %@",(long)(t%9+1),@[@"kręgi",@"bambusy",@"znaki"][t/9]];
    return @[@"Wschód",@"Południe",@"Zachód",@"Północ",@"Czerwony smok",@"Zielony smok",@"Biały smok",@"Kwiat śliwy",@"Fortel"][t-27];
}

// Coordinates use half-tile units, allowing staggered layers without floats.
NSArray *PFMJLayout(NSInteger level) {
    level=Level(level); NSMutableArray *tiles=[NSMutableArray array];
    NSInteger widths[3]={12,12,16}, heights[3]={4,6,6};
    for(NSInteger z=0;z<=level;z++) {
        NSInteger w=widths[level], h=heights[level], x0=0,y0=0;
        if(level==1 && z==1) { w=8;h=3;x0=4;y0=3; }
        if(level==2 && z==1) { w=10;h=4;x0=6;y0=2; }
        if(level==2 && z==2) { w=4;h=2;x0=12;y0=4; }
        for(NSInteger y=0;y<h;y++) for(NSInteger x=0;x<w;x++)
            [tiles addObject:@{@"x":@(x0+x*2),@"y":@(y0+y*2),@"z":@(z)}];
    }
    return tiles;
}
typedef PFMask Mask;
typedef struct { NSUInteger count; Mask present,above[144],left[144],right[144]; } SoloBoard;
static void Put(Mask *m, NSUInteger i) { m->word[i/64]|=UINT64_C(1)<<(i%64); }
static void Take(Mask *m, NSUInteger i) { m->word[i/64]&=~(UINT64_C(1)<<(i%64)); }
static BOOL Has(Mask m, NSUInteger i) { return (m.word[i/64]>>(i%64))&1; }
static BOOL Intersects(Mask a, Mask b) { return (a.word[0]&b.word[0]) || (a.word[1]&b.word[1]) || (a.word[2]&b.word[2]); }
static SoloBoard Board(NSArray *tiles) {
    SoloBoard b={0}; b.count=MIN(144,tiles.count);
    for(NSUInteger i=0;i<b.count;i++) {
        NSDictionary *a=tiles[i]; if(![a[@"removed"] boolValue]) Put(&b.present,i);
        NSInteger x=[a[@"x"] integerValue], y=[a[@"y"] integerValue], z=[a[@"z"] integerValue];
        for(NSUInteger j=0;j<b.count;j++) if(i!=j) {
            NSDictionary *c=tiles[j]; NSInteger dx=[c[@"x"] integerValue]-x,dy=[c[@"y"] integerValue]-y,dz=[c[@"z"] integerValue]-z;
            if(dz>0 && labs(dx)<2 && labs(dy)<2) Put(&b.above[i],j);
            if(dz==0 && labs(dy)<2) { if(dx==-2) Put(&b.left[i],j); if(dx==2) Put(&b.right[i],j); }
        }
    }
    return b;
}
static BOOL Free(const SoloBoard *b, NSUInteger i, Mask present) {
    return i<b->count && Has(present,i) && PFCanRemove(&b->above[i],&b->left[i],&b->right[i],&present);
}
NSIndexSet *PFMJFreeTiles(NSDictionary *s) {
    SoloBoard b=Board(s[@"tiles"]); NSMutableIndexSet *free=[NSMutableIndexSet indexSet];
    for(NSUInteger i=0;i<b.count;i++) if(Free(&b,i,b.present)) [free addIndex:i]; return free;
}
NSMutableDictionary *PFMJNewSolo(NSInteger level) {
    level=Level(level); NSMutableDictionary *s=Base(@"mahjong-solo",level);
    NSMutableArray *tiles=[NSMutableArray array];
    for(NSDictionary *position in PFMJLayout(level)) { NSMutableDictionary *t=[NSMutableDictionary dictionaryWithDictionary:position]; t[@"type"]=@0; t[@"removed"]=@NO; [tiles addObject:t]; }
    s[@"tiles"]=tiles; s[@"shuffles"]=@0;
    NSArray *types=level==0?@[@0,@1,@2,@9,@10,@11,@18,@19,@20,@27,@34,@35]:level==1?@[@0,@1,@2,@3,@4,@5,@6,@7,@8,@9,@10,@11,@12,@13,@14,@15,@16,@17,@18,@19,@20,@27,@34,@35]:nil;
    NSMutableArray *faces=[NSMutableArray array];
    for(NSInteger i=0;i<(level==0?12:level==1?24:36);i++) { NSNumber *n=types?types[i]:@(i); [faces addObject:n]; [faces addObject:n]; } Shuffle(faces);
    // Pair symmetric, simultaneously free positions. This constructs a full
    // solution directly, without a solver or potentially unbounded retries.
    SoloBoard b=Board(tiles); Mask remaining=b.present; NSMutableArray *solution=[NSMutableArray array];
    NSInteger mirror=level==2?30:22;
    while(solution.count<faces.count) {
        NSMutableArray *pairs=[NSMutableArray array];
        for(NSUInteger i=0;i<b.count;i++) if(Free(&b,i,remaining)) {
            NSDictionary *a=tiles[i];
            if([a[@"x"] integerValue]*2>=mirror) continue;
            for(NSUInteger j=i+1;j<b.count;j++) if([tiles[j][@"x"] integerValue]==mirror-[a[@"x"] integerValue] && [tiles[j][@"y"] isEqual:a[@"y"]] && [tiles[j][@"z"] isEqual:a[@"z"]] && Free(&b,j,remaining)) [pairs addObject:@[@(i),@(j)]];
        }
        NSCAssert(pairs.count>0,@"Symmetric layout must have a removable pair");
        NSArray *pair=pairs[arc4random_uniform((uint32_t)pairs.count)]; [solution addObject:pair]; Take(&remaining,[pair[0] unsignedIntegerValue]); Take(&remaining,[pair[1] unsignedIntegerValue]);
    }
    // A photo pair is visible at the start, while all four copies are retained.
    NSUInteger photo=[faces indexOfObject:@35]; [faces exchangeObjectAtIndex:0 withObjectAtIndex:photo];
    for(NSUInteger i=0;i<solution.count;i++) for(NSNumber *index in solution[i]) tiles[index.unsignedIntegerValue][@"type"]=faces[i];
    s[@"solution"]=solution; return s;
}
NSArray *PFMJSoloHints(NSDictionary *s) {
    NSArray *tiles=s[@"tiles"]; NSIndexSet *free=PFMJFreeTiles(s); NSMutableArray *pairs=[NSMutableArray array];
    for(NSUInteger a=free.firstIndex;a!=NSNotFound;a=[free indexGreaterThanIndex:a])
        for(NSUInteger b=[free indexGreaterThanIndex:a];b!=NSNotFound;b=[free indexGreaterThanIndex:b])
            if([tiles[a][@"type"] isEqual:tiles[b][@"type"]]) [pairs addObject:@[@(a),@(b)]];
    return pairs;
}
BOOL PFMJRemovePair(NSMutableDictionary *s, NSInteger a, NSInteger c) {
    NSArray *tiles=s[@"tiles"]; if(a<0 || c<0 || a==c || a>=(NSInteger)tiles.count || c>=(NSInteger)tiles.count) return NO;
    SoloBoard b=Board(tiles); if(!Free(&b,a,b.present) || !Free(&b,c,b.present) || ![tiles[a][@"type"] isEqual:tiles[c][@"type"]]) return NO;
    tiles[a][@"removed"]=@YES; tiles[c][@"removed"]=@YES; Moved(s); return YES;
}
BOOL PFMJShuffle(NSMutableDictionary *s) {
    NSArray *tiles=s[@"tiles"]; SoloBoard b=Board(tiles); NSUInteger counts[36]={0}, total=0;
    for(NSDictionary *tile in tiles) if(![tile[@"removed"] boolValue]) { counts[[tile[@"type"] unsignedIntegerValue]]++; total++; }
    if(!total) return NO;
    NSMutableArray *faces=[NSMutableArray array];
    for(NSUInteger t=0;t<36;t++) for(NSUInteger n=0;n<counts[t]/2;n++) [faces addObject:@(t)];
    // Strictly bounded attempts, all work on temporary state. Failure leaves the
    // board untouched and the player can undo instead.
    for(NSUInteger attempt=0;attempt<48;attempt++) {
        @autoreleasepool {
            Mask remaining=b.present; NSMutableArray *plan=[NSMutableArray array];
            while(plan.count<faces.count) {
                NSUInteger free[144], n=0;
                for(NSUInteger i=0;i<b.count;i++) if(Free(&b,i,remaining)) free[n++]=i;
                if(n<2) break;
                NSUInteger k=arc4random_uniform((uint32_t)n), a=free[k]; free[k]=free[--n]; NSUInteger c=free[arc4random_uniform((uint32_t)n)];
                [plan addObject:@[@(a),@(c)]]; Take(&remaining,a); Take(&remaining,c);
            }
            if(plan.count==faces.count) {
                Shuffle(faces); for(NSUInteger i=0;i<plan.count;i++) for(NSNumber *index in plan[i]) tiles[index.unsignedIntegerValue][@"type"]=faces[i];
                s[@"solution"]=[NSMutableArray arrayWithArray:plan]; s[@"shuffles"]=@([s[@"shuffles"] integerValue]+1); Moved(s); return YES;
            }
        }
    }
    return NO;
}
BOOL PFMJValidSolo(id s) {
    if(![s isKindOfClass:[NSDictionary class]] || !Integer(s[@"difficulty"],0,2)) return NO;
    NSArray *layout=PFMJLayout([s[@"difficulty"] integerValue]), *tiles=s[@"tiles"];
    if(![tiles isKindOfClass:[NSArray class]] || tiles.count!=layout.count || !Integer(s[@"shuffles"],0,NSIntegerMax)) return NO;
    NSUInteger counts[36]={0};
    for(NSUInteger i=0;i<tiles.count;i++) {
        id t=tiles[i]; if(![t isKindOfClass:[NSDictionary class]] || !Integer(t[@"type"],0,35) || !Integer(t[@"removed"],0,1)) return NO;
        for(NSString *key in @[@"x",@"y",@"z"]) if(![t[key] isEqual:layout[i][key]]) return NO;
        if(![t[@"removed"] boolValue]) counts[[t[@"type"] unsignedIntegerValue]]++;
    }
    for(NSUInteger i=0;i<36;i++) if(counts[i]%2 || counts[i]>4) return NO;
    // Solution is only a generation witness, never trusted for actual moves.
    id plan=s[@"solution"]; if(![plan isKindOfClass:[NSArray class]] || [plan count]>72) return NO;
    for(id pair in plan) if(![pair isKindOfClass:[NSArray class]] || [pair count]!=2 || !Integer(pair[0],0,tiles.count-1) || !Integer(pair[1],0,tiles.count-1) || [pair[0] isEqual:pair[1]]) return NO;
    return YES;
}

// Four-player house rules: 136 tiles, four melds and one pair, no fan minimum,
// no flowers or special hands. Chow is restricted to the next player. Win >
// pung/kong > chow, ties go to the nearest player in turn order. Concealed and
// discard kongs draw a replacement; adding to an exposed pung is not offered.
static void Counts(NSArray *hand, unsigned char c[34]) { memset(c,0,34); for(NSNumber *n in hand) if(n.integerValue>=0 && n.integerValue<34) c[n.integerValue]++; }
static BOOL Melds(unsigned char c[34], NSUInteger needed) {
    NSInteger t=0; while(t<34 && !c[t]) t++;
    if(t==34) return needed==0; if(!needed) return NO;
    if(c[t]>=3) { c[t]-=3; BOOL ok=Melds(c,needed-1); c[t]+=3; if(ok) return YES; }
    if(t<27 && t%9<=6 && c[t+1] && c[t+2]) { c[t]--;c[t+1]--;c[t+2]--; BOOL ok=Melds(c,needed-1);c[t]++;c[t+1]++;c[t+2]++; if(ok) return YES; }
    return NO;
}
static BOOL Winning(unsigned char original[34], NSUInteger exposed) {
    if(exposed>4) return NO; NSUInteger n=0; for(NSUInteger i=0;i<34;i++) n+=original[i];
    if(n!=14-3*exposed) return NO;
    unsigned char c[34];memcpy(c,original,34);
    for(NSUInteger p=0;p<34;p++) if(c[p]>=2) { c[p]-=2; BOOL ok=Melds(c,4-exposed); c[p]+=2; if(ok) return YES; } return NO;
}
BOOL PFMJWinningHand(NSArray *hand, NSUInteger exposed) { unsigned char c[34]; Counts(hand,c); return Winning(c,exposed); }
static void SortHand(NSMutableArray *hand) { [hand sortUsingSelector:@selector(compare:)]; }
NSMutableDictionary *PFMJNewTable(NSInteger difficulty) {
    NSMutableDictionary *s=Base(@"mahjong-table",difficulty); NSMutableArray *wall=[NSMutableArray array],*hands=[NSMutableArray array],*melds=[NSMutableArray array],*discards=[NSMutableArray array];
    for(NSInteger t=0;t<34;t++) for(NSInteger n=0;n<4;n++) [wall addObject:@(t)]; Shuffle(wall);
    for(NSInteger p=0;p<4;p++) { NSMutableArray *hand=[NSMutableArray array]; for(NSInteger n=0;n<(p==0?14:13);n++) { [hand addObject:wall.lastObject]; [wall removeLastObject]; } SortHand(hand); [hands addObject:hand]; [melds addObject:[NSMutableArray array]]; [discards addObject:[NSMutableArray array]]; }
    [s addEntriesFromDictionary:@{@"wall":wall,@"hands":hands,@"melds":melds,@"discards":discards,@"turn":@0,@"phase":@"discard",@"winner":@(-1),@"lastTile":@(-1),@"lastPlayer":@(-1),@"botClaims":[NSMutableArray array],@"message":@"Twoja kolej. Wybierz płytkę do odrzucenia."}]; return s;
}
static NSInteger Shape(unsigned char c[34]) {
    NSInteger value=0;
    for(NSInteger t=0;t<34;t++) {
        if(c[t]>=3) value+=30; else if(c[t]==2) value+=12;
        if(t<27 && c[t]) {
            if(t%9<8 && c[t+1]) value+=5;
            if(t%9<7 && c[t+2]) value+=3;
            if(t%9<7 && c[t+1] && c[t+2]) value+=13;
        }
    }
    return value;
}
NSInteger PFMJRecommendedDiscard(NSDictionary *s, NSInteger player, NSInteger difficulty) {
    NSArray *hand=s[@"hands"][player]; if(!hand.count) return -1;
    if(difficulty==0) return arc4random_uniform((uint32_t)hand.count);
    unsigned char counts[34],visible[34]={0}; Counts(hand,counts);
    for(NSArray *pile in s[@"discards"]) for(NSNumber *t in pile) visible[t.integerValue]++;
    for(NSArray *groups in s[@"melds"]) for(NSDictionary *meld in groups) for(NSNumber *t in meld[@"tiles"]) visible[t.integerValue]++;
    NSInteger best=NSIntegerMin, chosen=0, prior=-1; NSUInteger exposed=[s[@"melds"][player] count];
    for(NSUInteger i=0;i<hand.count;i++) {
        NSInteger t=[hand[i] integerValue]; if(t==prior) continue; prior=t; counts[t]--;
        NSInteger score=Shape(counts)*10;
        if(difficulty==2) {
            NSInteger improving=0,outs=0,baseline=Shape(counts);
            for(NSInteger draw=0;draw<34;draw++) if(counts[draw]+visible[draw]<4) {
                NSInteger available=4-counts[draw]-visible[draw]; counts[draw]++;
                if(Winning(counts,exposed)) outs+=available;
                improving+=MAX(0,Shape(counts)-baseline)*available; counts[draw]--;
            }
            score+=outs*10000+improving;
            // Public information only: never inspect the other concealed hands
            // or wall to choose a discard.
            score+=visible[t]*3;
        }
        counts[t]++; if(score>best) { best=score;chosen=i; }
    }
    return chosen;
}
static NSDictionary *Action(NSString *kind, NSInteger player, NSInteger tile) { return @{@"kind":kind,@"player":@(player),@"tile":@(tile)}; }
static NSInteger Priority(NSDictionary *a) { return [a[@"kind"] isEqual:@"win"]?3:([a[@"kind"] isEqual:@"pung"] || [a[@"kind"] isEqual:@"kong"])?2:[a[@"kind"] isEqual:@"chow"]?1:0; }
static NSInteger Distance(NSInteger player, NSInteger from) { return (player-from+4)%4; }
static BOOL Beats(NSDictionary *a, NSDictionary *b, NSInteger from) {
    return !b || Priority(a)>Priority(b) || (Priority(a)==Priority(b) && Distance([a[@"player"] integerValue],from)<Distance([b[@"player"] integerValue],from));
}
static NSArray *Claims(NSDictionary *s, NSInteger player) {
    NSInteger from=[s[@"lastPlayer"] integerValue], tile=[s[@"lastTile"] integerValue];
    if(player==from || tile<0 || tile>=34) return @[];
    unsigned char c[34]; Counts(s[@"hands"][player],c); NSMutableArray *a=[NSMutableArray array];
    c[tile]++; if(Winning(c,[s[@"melds"][player] count])) [a addObject:Action(@"win",player,tile)]; c[tile]--;
    if([s[@"melds"][player] count]>=4) return a;
    if(c[tile]>=3 && [s[@"wall"] count]) [a addObject:Action(@"kong",player,tile)];
    if(c[tile]>=2) [a addObject:Action(@"pung",player,tile)];
    if(player==(from+1)%4 && tile<27) for(NSInteger start=MAX((tile/9)*9,tile-2);start<=MIN((tile/9)*9+6,tile);start++) {
        BOOL ok=YES; for(NSInteger n=start;n<start+3;n++) if(n!=tile && !c[n]) ok=NO;
        if(ok) [a addObject:Action(@"chow",player,start)];
    }
    return a;
}
static NSDictionary *BestBotClaim(NSDictionary *s) {
    NSDictionary *best=nil; for(NSDictionary *a in s[@"botClaims"]) if(Beats(a,best,[s[@"lastPlayer"] integerValue])) best=a; return best;
}
NSArray *PFMJHumanActions(NSDictionary *s) {
    if([s[@"winner"] integerValue]!=-1) return @[];
    NSMutableArray *actions=[NSMutableArray array];
    if([s[@"phase"] isEqual:@"claim"]) {
        NSDictionary *bot=BestBotClaim(s);
        for(NSDictionary *a in Claims(s,0)) if(Beats(a,bot,[s[@"lastPlayer"] integerValue])) [actions addObject:a];
        if(actions.count) [actions addObject:Action(@"pass",0,-1)];
    } else if([s[@"turn"] integerValue]==0) {
        NSArray *hand=s[@"hands"][0]; unsigned char c[34];Counts(hand,c);
        if(Winning(c,[s[@"melds"][0] count])) [actions addObject:Action(@"win",0,-1)];
        if([s[@"wall"] count] && [s[@"melds"][0] count]<4) for(NSInteger t=0;t<34;t++) if(c[t]==4) [actions addObject:Action(@"kong",0,t)];
        [actions addObject:Action(@"discard",0,-1)];
    }
    return actions;
}
static void End(NSMutableDictionary *s, NSInteger winner) {
    s[@"winner"]=@(winner);s[@"phase"]=@"finished";s[@"botClaims"]=[NSMutableArray array];
    s[@"message"]=winner==4?@"Mur jest pusty. Rozdanie kończy się remisem.":[NSString stringWithFormat:@"Mahjong! Wygrywa: %@.",PFMJPlayerName(winner)];
}
static void Draw(NSMutableDictionary *s, NSInteger player) {
    NSMutableArray *wall=s[@"wall"],*hand=s[@"hands"][player]; s[@"turn"]=@(player);s[@"phase"]=@"discard";s[@"botClaims"]=[NSMutableArray array];
    if(!wall.count) { End(s,4); return; }
    [hand addObject:wall.lastObject];[wall removeLastObject];SortHand(hand);
    s[@"message"]=player==0?@"Twoja kolej. Wybierz płytkę i kliknij Odrzuć.":[NSString stringWithFormat:@"%@ dobiera płytkę.",PFMJPlayerName(player)];
}
static void RemoveOne(NSMutableArray *hand, NSInteger tile) { NSUInteger i=[hand indexOfObject:@(tile)]; if(i!=NSNotFound) [hand removeObjectAtIndex:i]; }
static void Claim(NSMutableDictionary *s, NSDictionary *action) {
    NSInteger player=[action[@"player"] integerValue],tile=[action[@"tile"] integerValue],last=[s[@"lastTile"] integerValue];
    NSString *kind=action[@"kind"]; if([kind isEqual:@"win"]) { End(s,player);return; }
    BOOL fromDiscard=[s[@"phase"] isEqual:@"claim"]; NSMutableArray *hand=s[@"hands"][player],*meld=[NSMutableArray array];
    if([kind isEqual:@"chow"]) for(NSInteger t=tile;t<tile+3;t++) { [meld addObject:@(t)]; if(t!=last) RemoveOne(hand,t); }
    else for(NSInteger i=0;i<([kind isEqual:@"kong"]?4:3);i++) { [meld addObject:@(tile)]; if(i>0 || !fromDiscard) RemoveOne(hand,tile); }
    if(fromDiscard) [s[@"discards"][[s[@"lastPlayer"] integerValue]] removeLastObject];
    [s[@"melds"][player] addObject:[NSMutableDictionary dictionaryWithDictionary:@{@"kind":kind,@"tiles":meld,@"concealed":@(!fromDiscard)}]];
    s[@"botClaims"]=[NSMutableArray array];s[@"turn"]=@(player);s[@"phase"]=@"discard";
    if([kind isEqual:@"kong"]) Draw(s,player);
    s[@"message"]=[NSString stringWithFormat:@"%@: %@. %@",PFMJPlayerName(player),[kind uppercaseString],player==0?@"Wybierz płytkę do odrzucenia.":@""];
}
static void PrepareClaims(NSMutableDictionary *s) {
    NSMutableArray *bots=[NSMutableArray array]; NSInteger level=[s[@"difficulty"] integerValue];
    for(NSInteger p=1;p<4;p++) {
        NSArray *options=Claims(s,p); NSDictionary *choice=nil;
        for(NSDictionary *a in options) if([a[@"kind"] isEqual:@"win"]) { choice=a;break; }
        if(!choice && options.count && (level>0 || arc4random_uniform(4)==0)) {
            NSInteger best=NSIntegerMin; unsigned char c[34];Counts(s[@"hands"][p],c);
            for(NSDictionary *a in options) {
                unsigned char after[34];memcpy(after,c,34);NSInteger t=[a[@"tile"] integerValue];
                if([a[@"kind"] isEqual:@"chow"]) { for(NSInteger n=t;n<t+3;n++) if(n!=[s[@"lastTile"] integerValue]) after[n]--; }
                else after[t]-=[a[@"kind"] isEqual:@"kong"]?3:2;
                NSInteger score=Shape(after)+30;
                if(score>=Shape(c) && score>best) { best=score;choice=a; }
            }
        }
        if(choice) [bots addObject:choice];
    }
    s[@"botClaims"]=bots;
}
static BOOL Discard(NSMutableDictionary *s, NSInteger player, NSInteger tile) {
    NSMutableArray *hand=s[@"hands"][player]; if(![s[@"phase"] isEqual:@"discard"] || [s[@"turn"] integerValue]!=player || ![hand containsObject:@(tile)]) return NO;
    RemoveOne(hand,tile); [s[@"discards"][player] addObject:@(tile)];s[@"lastTile"]=@(tile);s[@"lastPlayer"]=@(player);s[@"phase"]=@"claim";
    s[@"message"]=[NSString stringWithFormat:@"%@ odrzuca: %@.",PFMJPlayerName(player),PFMJTileName(tile)]; PrepareClaims(s); return YES;
}
static void Resolve(NSMutableDictionary *s, NSDictionary *human) {
    NSDictionary *bot=BestBotClaim(s), *choice=human;
    if(bot && Beats(bot,choice,[s[@"lastPlayer"] integerValue])) choice=bot;
    if(choice) Claim(s,choice); else Draw(s,([s[@"lastPlayer"] integerValue]+1)%4);
}
BOOL PFMJTableAction(NSMutableDictionary *s, NSDictionary *action) {
    if([s[@"winner"] integerValue]!=-1 || ![action isKindOfClass:[NSDictionary class]] || ![action[@"player"] isEqual:@0]) return NO;
    NSString *kind=action[@"kind"];
    if([kind isEqual:@"discard"]) {
        if(!Integer(action[@"tile"],0,33) || !Discard(s,0,[action[@"tile"] integerValue])) return NO;
    } else {
        BOOL legal=NO; for(NSDictionary *a in PFMJHumanActions(s)) if([a[@"kind"] isEqual:kind] && [a[@"tile"] isEqual:action[@"tile"]]) legal=YES;
        if(!legal) return NO;
        if([s[@"phase"] isEqual:@"claim"]) Resolve(s,[kind isEqual:@"pass"]?nil:action);
        else Claim(s,action);
    }
    Moved(s); return YES;
}
BOOL PFMJNeedsComputer(NSDictionary *s) {
    if([s[@"winner"] integerValue]!=-1) return NO;
    if([s[@"phase"] isEqual:@"claim"]) return PFMJHumanActions(s).count==0;
    return [s[@"turn"] integerValue]!=0;
}
BOOL PFMJComputerStep(NSMutableDictionary *s) {
    if(!PFMJNeedsComputer(s)) return NO;
    if([s[@"phase"] isEqual:@"claim"]) { Resolve(s,nil);return YES; }
    NSInteger p=[s[@"turn"] integerValue]; NSArray *hand=s[@"hands"][p];
    if(PFMJWinningHand(hand,[s[@"melds"][p] count])) { End(s,p);return YES; }
    if([s[@"difficulty"] integerValue]>0 && [s[@"wall"] count] && [s[@"melds"][p] count]<4) {
        unsigned char c[34];Counts(hand,c); for(NSInteger t=0;t<34;t++) if(c[t]==4) { Claim(s,Action(@"kong",p,t));return YES; }
    }
    NSInteger index=PFMJRecommendedDiscard(s,p,[s[@"difficulty"] integerValue]); return index>=0 && Discard(s,p,[hand[index] integerValue]);
}
BOOL PFMJValidTable(id s) {
    if(![s isKindOfClass:[NSDictionary class]] || !Integer(s[@"difficulty"],0,2) || !Integer(s[@"turn"],0,3) || !Integer(s[@"winner"],-1,4) || !Integer(s[@"lastTile"],-1,33) || !Integer(s[@"lastPlayer"],-1,3)) return NO;
    NSString *phase=s[@"phase"]; if(![@[@"discard",@"claim",@"finished"] containsObject:phase] || ([phase isEqual:@"finished"]!=([s[@"winner"] integerValue]!=-1))) return NO;
    if(![s[@"message"] isKindOfClass:[NSString class]] || ![s[@"wall"] isKindOfClass:[NSArray class]] || [s[@"wall"] count]>136) return NO;
    for(NSString *key in @[@"hands",@"melds",@"discards"]) if(![s[key] isKindOfClass:[NSArray class]] || [s[key] count]!=4) return NO;
    NSMutableArray *all=[NSMutableArray arrayWithArray:s[@"wall"]];
    for(NSInteger p=0;p<4;p++) {
        NSArray *hand=s[@"hands"][p], *melds=s[@"melds"][p], *drops=s[@"discards"][p];
        if(![hand isKindOfClass:[NSArray class]] || hand.count>14 || ![melds isKindOfClass:[NSArray class]] || melds.count>4 || ![drops isKindOfClass:[NSArray class]] || drops.count>136) return NO;
        [all addObjectsFromArray:hand];[all addObjectsFromArray:drops];
        for(id m in melds) {
            if(![m isKindOfClass:[NSDictionary class]] || ![m[@"tiles"] isKindOfClass:[NSArray class]] || !Integer(m[@"concealed"],0,1)) return NO;
            NSArray *t=m[@"tiles"];NSString *kind=m[@"kind"];
            if(![@[@"pung",@"chow",@"kong"] containsObject:kind] || t.count!=([kind isEqual:@"kong"]?4:3)) return NO;
            for(id tile in t) if(!Integer(tile,0,33)) return NO;
            if([kind isEqual:@"chow"]) { if([t[0] integerValue]>=27 || [t[0] integerValue]/9!=[t[2] integerValue]/9 || [t[1] integerValue]!=[t[0] integerValue]+1 || [t[2] integerValue]!=[t[1] integerValue]+1) return NO; }
            else for(id tile in t) if(![tile isEqual:t[0]]) return NO;
            [all addObjectsFromArray:t];
        }
        if(![phase isEqual:@"finished"]) { NSUInteger expected=13-3*melds.count+([phase isEqual:@"discard"] && [s[@"turn"] integerValue]==p?1:0); if(hand.count!=expected) return NO; }
    }
    if(all.count!=136) return NO; NSUInteger counts[34]={0};
    for(id tile in all) { if(!Integer(tile,0,33)) return NO; counts[[tile unsignedIntegerValue]]++; }
    for(NSUInteger i=0;i<34;i++) if(counts[i]!=4) return NO;
    if([phase isEqual:@"claim"]) {
        NSInteger from=[s[@"lastPlayer"] integerValue];if(from<0 || ![s[@"discards"][from] count] || ![[s[@"discards"][from] lastObject] isEqual:s[@"lastTile"]]) return NO;
    }
    if(![s[@"botClaims"] isKindOfClass:[NSArray class]] || [s[@"botClaims"] count]>3) return NO;
    NSMutableIndexSet *seen=[NSMutableIndexSet indexSet];
    for(id action in s[@"botClaims"]) {
        if(![phase isEqual:@"claim"] || ![action isKindOfClass:[NSDictionary class]] || !Integer(action[@"player"],1,3)) return NO;
        NSUInteger p=[action[@"player"] unsignedIntegerValue]; if([seen containsIndex:p] || ![Claims(s,p) containsObject:action]) return NO; [seen addIndex:p];
    }
    return YES;
}

// On-demand assistant: bounded search over compact masks, without mutating a deal.
typedef struct { const SoloBoard *board; unsigned char types[144]; NSUInteger nodes; uint64_t deadline; } NoseSearch;
static NSInteger NoseScore(NoseSearch *s,Mask present,NSUInteger depth) {
    s->nodes++;NSUInteger free[144],n=0,remaining=0,pairs=0;
    for(NSUInteger i=0;i<s->board->count;i++) { if(Has(present,i)) remaining++;if(Free(s->board,i,present)) free[n++]=i; }
    if(!remaining) return 100000;
    NSInteger best=-100000;NSUInteger explored=0;
    for(NSUInteger a=0;a<n;a++) for(NSUInteger b=a+1;b<n;b++) if(s->types[free[a]]==s->types[free[b]]) {
        pairs++;
        if(depth && explored<16 && s->nodes<12000 && mach_absolute_time()<s->deadline) {
            Mask next=present;Take(&next,free[a]);Take(&next,free[b]);best=MAX(best,NoseScore(s,next,depth-1));explored++;
        }
    }
    if(!pairs) return -100000;
    return explored?best+100:(NSInteger)(pairs*10+n);
}
NSDictionary *PFNoseSolo(NSDictionary *state) {
    if(!PFMJValidSolo(state)) return nil;
    NSArray *tiles=state[@"tiles"];SoloBoard board=Board(tiles);NoseSearch search={0};search.board=&board;
    mach_timebase_info_data_t timebase;mach_timebase_info(&timebase);search.deadline=mach_absolute_time()+(uint64_t)(80000000.0*timebase.denom/timebase.numer);
    for(NSUInteger i=0;i<board.count;i++) search.types[i]=[tiles[i][@"type"] unsignedCharValue];
    NSArray *bestPair=nil;BOOL proven=YES;Mask witness=board.present;
    // A saved generation witness is rechecked against every remaining tile.
    for(NSArray *pair in state[@"solution"]) {
        NSUInteger a=[pair[0] unsignedIntegerValue],b=[pair[1] unsignedIntegerValue];
        if(!Has(witness,a) && !Has(witness,b)) continue;
        if(search.types[a]!=search.types[b] || !Free(&board,a,witness) || !Free(&board,b,witness)) { proven=NO;break; }
        if(!bestPair) bestPair=pair;Take(&witness,a);Take(&witness,b);
    }
    if(witness.word[0] || witness.word[1] || witness.word[2]) proven=NO;
    if(!proven) {
        bestPair=nil;NSInteger best=NSIntegerMin;NSArray *pairs=PFMJSoloHints(state);
        for(NSArray *pair in pairs) {
            Mask next=board.present;Take(&next,[pair[0] unsignedIntegerValue]);Take(&next,[pair[1] unsignedIntegerValue]);
            NSInteger score=NoseScore(&search,next,2);if(score>best) { best=score;bestPair=pair; }
            if(search.nodes>=12000 || mach_absolute_time()>=search.deadline) break;
        }
    }
    if(!bestPair) return nil;
    Mask next=board.present;Take(&next,[bestPair[0] unsignedIntegerValue]);Take(&next,[bestPair[1] unsignedIntegerValue]);NSUInteger unlocked=0;
    for(NSUInteger i=0;i<board.count;i++) if(Free(&board,i,next) && !Free(&board,i,board.present)) unlocked++;
    return @{@"a":bestPair[0],@"b":bestPair[1],@"proven":@(proven),@"unlocked":@(unlocked),@"nodes":@(search.nodes)};
}

// Identical corpus, external function calls, same optimization flags and no LTO.
// Corpus generation and result checking are outside the timing region.
typedef struct { Mask above,left,right,present; } RaceCase;
static volatile uint64_t RaceSink;
static double RaceTime(PFCheck check,const RaceCase *cases,NSUInteger count) {
    uint64_t sum=0,start=mach_absolute_time();
    for(NSUInteger repeat=0;repeat<1024;repeat++) for(NSUInteger i=0;i<count;i++) sum+=check(&cases[i].above,&cases[i].left,&cases[i].right,&cases[i].present);
    uint64_t end=mach_absolute_time();RaceSink=sum;mach_timebase_info_data_t t;mach_timebase_info(&t);return (double)(end-start)*t.numer/t.denom/1000000.0;
}
NSString *PFCPURace(void) {
#if !defined(__x86_64__)
    return @"Ten proces działa jako ARM64. Używa zgodnej wersji C. Wyścig Intel wymaga uruchomienia wersji x86_64; na Apple Silicon wynik pod Rosettą opisuje emulację, nie starego Maca.";
#else
    RaceCase cases[288];NSUInteger count=0;
    for(NSInteger level=0;level<3;level++) { NSDictionary *s=PFMJNewSolo(level);SoloBoard b=Board(s[@"tiles"]);for(NSUInteger i=0;i<b.count;i++) { RaceCase c={b.above[i],b.left[i],b.right[i],b.present};cases[count++]=c; } }
    for(NSUInteger i=0;i<count;i++) if(PFCanRemoveC(&cases[i].above,&cases[i].left,&cases[i].right,&cases[i].present)!=PFCanRemoveAsm(&cases[i].above,&cases[i].left,&cases[i].right,&cases[i].present)) return @"Niezgodne wyniki. Wyścig został przerwany.";
    RaceTime(PFCanRemoveC,cases,count);RaceTime(PFCanRemoveAsm,cases,count);
    NSMutableArray *c=[NSMutableArray array],*a=[NSMutableArray array];
    for(NSUInteger round=0;round<7;round++) { if(round%2) { [a addObject:@(RaceTime(PFCanRemoveAsm,cases,count))];[c addObject:@(RaceTime(PFCanRemoveC,cases,count))]; } else { [c addObject:@(RaceTime(PFCanRemoveC,cases,count))];[a addObject:@(RaceTime(PFCanRemoveAsm,cases,count))]; } }
    [a sortUsingSelector:@selector(compare:)];[c sortUsingSelector:@selector(compare:)];double cm=[c[3] doubleValue],am=[a[3] doubleValue];
    return [NSString stringWithFormat:@"Wyniki zgodne: %lu układów blokad.\n\nKod C → kompilator: %.3f ms\nRęczny assembler SSE2: %.3f ms\nStosunek C / ASM: %.2f×\n\nMediana 7 prób po %lu sprawdzeń; rozgrzewka, naprzemienna kolejność. Więcej niż 1× oznacza przewagę ASM. Mniej niż 1× — kompilatora.\n\nTo czas całego małego zadania, nie liczba cykli zegara. Wynik zależy od procesora i obciążenia. Pod Rosettą mierzymy tłumaczony kod; miarodajny wynik dla starego Maca uzyskasz na nim.",(unsigned long)count,cm,am,cm/MAX(am,.000001),(unsigned long)count*1024];
#endif
}
NSDictionary *PFCPUSnapshot(NSDictionary *state,NSUInteger index) {
    if(!PFMJValidSolo(state) || index>=[state[@"tiles"] count]) return nil;
    SoloBoard b=Board(state[@"tiles"]);NSMutableArray *stages=[NSMutableArray array];Mask dependencies[3]={b.above[index],b.left[index],b.right[index]};
    for(NSUInteger stage=0;stage<3;stage++) {
        uint64_t out[3];PFIntersection(&dependencies[stage],&b.present,out);
        NSMutableArray *registers=[NSMutableArray array],*blockers=[NSMutableArray array],*present=[NSMutableArray array];
        for(NSUInteger word=0;word<3;word++) { [registers addObject:@(out[word])];[blockers addObject:@(dependencies[stage].word[word])];[present addObject:@(b.present.word[word])]; }
        [stages addObject:@{@"registers":registers,@"blockers":blockers,@"present":present}];
    }
    return @{@"stages":stages,@"free":@(Free(&b,index,b.present)),@"present":@(Has(b.present,index)),@"index":@(index),@"type":state[@"tiles"][index][@"type"]};
}
