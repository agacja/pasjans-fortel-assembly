#import "TableView.h"
#import "MahjongDraw.h"

static NSColor *MC(CGFloat r,CGFloat g,CGFloat b) { return [NSColor colorWithCalibratedRed:r green:g blue:b alpha:1]; }
static void Label(NSString *s,NSRect box,CGFloat size,BOOL serif,NSColor *color) {
    NSFont *font=[NSFont fontWithName:serif?@"Georgia":@"Helvetica" size:size]?:[NSFont systemFontOfSize:size];
    NSDictionary *a=@{NSFontAttributeName:font,NSForegroundColorAttributeName:color};
    NSString *text=s?:@""; NSUInteger n=text.length;
    while(n>0 && [text sizeWithAttributes:a].width>box.size.width) text=[[s substringToIndex:--n] stringByAppendingString:@"…"];
    [text drawAtPoint:NSMakePoint(box.origin.x,NSMidY(box)-[text sizeWithAttributes:a].height/2) withAttributes:a];
}
static void Panel(NSRect box) {
    NSBezierPath *p=[NSBezierPath bezierPathWithRoundedRect:box xRadius:9 yRadius:9];
    [MC(.10,.27,.23) setFill];[p fill];[MC(.29,.43,.33) setStroke];[p stroke];
}
static NSString *ActionTitle(NSDictionary *a) {
    NSString *kind=a[@"kind"];NSInteger t=[a[@"tile"] integerValue];
    if([kind isEqual:@"win"]) return @"Mahjong!";
    if([kind isEqual:@"discard"]) return @"Odrzuć";
    if([kind isEqual:@"pass"]) return @"Pomiń";
    if([kind isEqual:@"chow"]) return [NSString stringWithFormat:@"Chow %ld–%ld",(long)(t%9+1),(long)(t%9+3)];
    if([kind isEqual:@"kong"]) return [NSString stringWithFormat:@"Kong %@",t<27?[@(t%9+1) stringValue]:@"◇"];
    return @"Pung";
}
static NSString *Clock(NSDictionary *s) { NSInteger t=[s[@"elapsed"] integerValue];return [NSString stringWithFormat:@"%ld:%02ld",(long)(t/60),(long)(t%60)]; }

@implementation PFTableView (MahjongView)
- (void)layoutMahjong {
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height,pad=w<900?24:36;
    PFBoardLayout layout={0};layout.compact=YES;layout.padding=pad;layout.stockY=142;layout.clockY=80;layout.statusY=h-54;layout.footerY=h-25;self.boardLayout=layout;
    CGFloat buttonWidth=w<900?91:112,newX=w-pad-110;
    self.dealButton.frame=NSMakeRect(newX,13,110,36);self.helpButton.frame=NSMakeRect(newX-43,13,30,36);
    self.hintButton.frame=NSMakeRect(newX-43-buttonWidth,13,buttonWidth,36);self.undoButton.frame=NSMakeRect(newX-43-buttonWidth-90,13,85,36);
    self.extrasButton.frame=NSMakeRect(self.undoButton.frame.origin.x-88,13,82,36);
    self.undoButton.enabled=self.game.history.count>0;self.hintButton.enabled=![self.game finished] && (![self.game isMahjongTable] || !PFMJNeedsComputer(self.game.state));self.dealButton.enabled=YES;
    self.finishButton.title=@"Potasuj płytki";self.finishButton.frame=NSMakeRect(w-pad-140,h-55,140,28);self.finishButton.hidden=![self.game isMahjongSolo] || [self.game finished];
    for(NSButton *button in self.mahjongButtons) button.hidden=YES;
    [self.hits removeAllObjects];
    if([self.game isMahjongSolo]) {
        NSArray *tiles=self.game.state[@"tiles"],*frames=PFMJSoloFrames(self.bounds.size,tiles);NSIndexSet *free=PFMJFreeTiles(self.game.state);
        for(NSUInteger i=0;i<tiles.count;i++) if(![tiles[i][@"removed"] boolValue]) {
            [self addHit:PFRef(@"mahjong",0,i) frame:[frames[i] rectValue] card:nil];
            NSMutableDictionary *hit=[self.hits lastObject];hit[@"type"]=tiles[i][@"type"];hit[@"free"]=@([free containsIndex:i]);
        }
    } else {
        NSArray *hand=self.game.state[@"hands"][0],*melds=self.game.state[@"melds"][0];NSUInteger exposed=0;for(NSDictionary *m in melds) exposed+=[m[@"tiles"] count];
        CGFloat width=MIN(52,(w-2*pad-5*(hand.count+exposed+melds.count))/(MAX(1,hand.count+exposed*.65)));
        CGFloat full=hand.count*(width+5)+exposed*(width*.65+5)+melds.count*5,x=(w-full)/2;
        for(NSUInteger i=0;i<hand.count;i++) { [self addHit:PFRef(@"hand",0,i) frame:NSMakeRect(x,h-136,width,width*1.4) card:nil];[self.hits lastObject][@"type"]=hand[i];x+=width+5; }
        self.cardWidth=width;self.cardHeight=width*1.4;self.tableBottom=x;
        self.mahjongOptions=PFMJHumanActions(self.game.state);
        CGFloat bw=MIN(138,(w-2*pad-8*MAX(0,(NSInteger)self.mahjongOptions.count-1))/MAX(1,self.mahjongOptions.count));
        CGFloat left=(w-(bw+8)*self.mahjongOptions.count+8)/2;
        for(NSUInteger i=0;i<MIN(self.mahjongOptions.count,self.mahjongButtons.count);i++) {
            NSButton *b=self.mahjongButtons[i];NSDictionary *a=self.mahjongOptions[i];b.hidden=NO;b.title=ActionTitle(a);b.toolTip=[a[@"tile"] integerValue]>=0?PFMJTileName([a[@"tile"] integerValue]):b.title;
            b.frame=NSMakeRect(left+i*(bw+8),h-178,bw,30);b.enabled=![a[@"kind"] isEqual:@"discard"] || self.selection!=nil;
        }
    }
}
- (void)drawMahjong:(NSRect)dirtyRect {
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height,pad=w<900?24:36;
    NSGradient *background=[[[NSGradient alloc] initWithStartingColor:MC(.13,.32,.27) endingColor:MC(.055,.20,.17)] autorelease];[background drawInRect:self.bounds angle:90];
    NSColor *cream=MC(.96,.94,.86),*muted=MC(.72,.82,.73),*gold=MC(.87,.74,.49);
    if(NSContainsRect(NSMakeRect(w-pad-292,78,96,43),dirtyRect)) { Label(Clock(self.game.state),NSMakeRect(w-pad-292,80,94,39),23,YES,cream);return; }
    [self layoutMahjong];BOOL solo=[self.game isMahjongSolo];
    Label(@"Pasjans Fortel.",NSMakeRect(pad,8,310,42),28,YES,cream);
    [MC(.30,.44,.35) setFill];NSRectFill(NSMakeRect(pad,62,w-2*pad,1));
    NSInteger level=[self.game.state[@"difficulty"] integerValue];
    Label(@[@"POZIOM: ŁATWY",@"POZIOM: STANDARDOWY",@"POZIOM: TRUDNY"][level],NSMakeRect(pad,72,260,17),10,NO,muted);
    Label(solo?@"Mahjong · solo":@"Mahjong · 4 graczy",NSMakeRect(pad,91,290,28),22,YES,cream);
    PFMJDrawPortrait(NSMakeRect(pad+310,76,43,48),self.cardPhoto,1);
    NSUInteger remaining=0;for(NSDictionary *tile in self.game.state[@"tiles"]) if(![tile[@"removed"] boolValue]) remaining++;
    NSString *count=solo?[NSString stringWithFormat:@"%lu / %lu",(unsigned long)([self.game.state[@"tiles"] count]-remaining)/2,(unsigned long)[self.game.state[@"tiles"] count]/2]:[NSString stringWithFormat:@"%lu",(unsigned long)[self.game.state[@"wall"] count]];
    NSArray *values=@[Clock(self.game.state),[self.game.state[@"moves"] stringValue],count],*labels=@[@"CZAS",@"RUCHY",solo?@"PARY":@"W MURZE"];
    for(NSUInteger i=0;i<3;i++) { CGFloat x=w-pad-292+i*100;Label(labels[i],NSMakeRect(x,63,92,16),10,NO,muted);Label(values[i],NSMakeRect(x,80,94,39),23,YES,cream); }
    if(solo) {
        for(NSDictionary *hit in self.hits) {
            NSNumber *i=hit[@"ref"][@"index"];BOOL selected=[self.selection[@"index"] isEqual:i] || [self.hintMove[@"a"] isEqual:i] || [self.hintMove[@"b"] isEqual:i];
            PFMJDrawTile([hit[@"type"] integerValue],[hit[@"frame"] rectValue],selected,[hit[@"free"] boolValue],self.cardPhoto);
        }
    } else {
        NSDictionary *s=self.game.state;CGFloat opponentWidth=(w-2*pad-112)/3;
        for(NSInteger k=0;k<3;k++) {
            NSInteger player=[@[@3,@2,@1][k] integerValue];NSRect box=NSMakeRect(pad+k*opponentWidth,144,opponentWidth-10,88);Panel(box);
            Label(PFMJPlayerName(player),NSMakeRect(box.origin.x+10,148,box.size.width-20,20),13,YES,[s[@"turn"] integerValue]==player?gold:cream);
            NSArray *hand=s[@"hands"][player],*melds=s[@"melds"][player];CGFloat x=box.origin.x+10,tw=MIN(16,(box.size.width-20)/MAX(1,hand.count));
            for(NSNumber *tile in hand) { (void)tile;PFMJDrawTile(-1,NSMakeRect(x,173,tw,tw*1.4),NO,YES,self.cardPhoto);x+=tw*.78; }
            x=box.origin.x+10;for(NSDictionary *meld in melds) { for(NSNumber *tile in meld[@"tiles"]) { PFMJDrawTile([meld[@"concealed"] boolValue]?-1:tile.integerValue,NSMakeRect(x,202,12,17),NO,YES,self.cardPhoto);x+=13; } x+=4; }
        }
        CGFloat lastX=w-pad-98;NSInteger last=[s[@"lastTile"] integerValue];
        Label(@"OSTATNI ODRZUT",NSMakeRect(lastX,141,102,18),9,NO,muted);
        if(last>=0) PFMJDrawTile(last,NSMakeRect(lastX+25,165,39,55),[s[@"phase"] isEqual:@"claim"],YES,self.cardPhoto);
        else PFMJDrawPortrait(NSMakeRect(lastX+20,164,49,58),self.cardPhoto,1);
        CGFloat poolWidth=(w-2*pad)/4,poolHeight=h-434;
        for(NSInteger player=0;player<4;player++) {
            CGFloat x=pad+player*poolWidth;NSArray *drops=s[@"discards"][player];
            Label([NSString stringWithFormat:@"%@ · %lu",player==0?@"TWOJE ODRZUTY":PFMJPlayerName(player),(unsigned long)drops.count],NSMakeRect(x+6,242,poolWidth-12,18),10,NO,muted);
            NSUInteger columns=MAX(1,(NSUInteger)((poolWidth-16)/25)),rows=MAX(1,(drops.count+columns-1)/columns);
            CGFloat tw=MIN(23,MIN((poolWidth-16)/columns-3,(poolHeight-6)/rows/1.4-2));
            for(NSUInteger i=0;i<drops.count;i++) PFMJDrawTile([drops[i] integerValue],NSMakeRect(x+8+(i%columns)*(tw+3),264+(i/columns)*(tw*1.4+3),tw,tw*1.4),NO,YES,self.cardPhoto);
        }
        for(NSDictionary *hit in self.hits) PFMJDrawTile([hit[@"type"] integerValue],[hit[@"frame"] rectValue],[hit[@"ref"] isEqual:self.selection],YES,self.cardPhoto);
        CGFloat x=self.tableBottom,tw=self.cardWidth*.65;for(NSDictionary *meld in s[@"melds"][0]) { x+=5;for(NSNumber *tile in meld[@"tiles"]) { PFMJDrawTile(tile.integerValue,NSMakeRect(x,h-125,tw,tw*1.4),NO,YES,self.cardPhoto);x+=tw+5; } }
    }
    Label(self.status,NSMakeRect(pad,h-54,w-2*pad-(self.finishButton.hidden?0:156),26),13,NO,muted);
    [MC(.30,.44,.35) setFill];NSRectFill(NSMakeRect(pad,h-25,w-2*pad,1));
    Label(solo?@"Wolny bok + odkryta góra. Znajdź dwie identyczne płytki.":@"Zasady domowe · 4 układy + para · Kliknij płytkę i Odrzuć albo kliknij dwukrotnie.",NSMakeRect(pad,h-22,w-2*pad,19),11,NO,muted);
}
- (void)mahjongClick:(NSDictionary *)hit doubleClick:(BOOL)doubleClick {
    if(!hit || [self.game finished]) return;NSInteger i=[hit[@"ref"][@"index"] integerValue];
    if([self.game isMahjongSolo]) {
        if(![PFMJFreeTiles(self.game.state) containsIndex:i]) { self.status=@"Ta płytka jest zasłonięta. Najpierw odsłoń górę i jeden bok.";[self setNeedsDisplay:YES];return; }
        if(self.selection && [self.selection[@"index"] integerValue]!=i) {
            NSDictionary *before=[PFGame snapshotOfState:self.game.state];
            if(PFMJRemovePair(self.game.state,[self.selection[@"index"] integerValue],i)) { [self.game rememberState:before];[self refresh:PFMJSoloHints(self.game.state).count?@"Dobra para. Szukaj kolejnej.":@"Brak wolnej pary. Cofnij ruch albo potasuj płytki."];return; }
        }
        self.selection=[self.selection isEqual:hit[@"ref"]]?nil:hit[@"ref"];self.hintMove=nil;self.status=self.selection?[NSString stringWithFormat:@"%@: znajdź drugą wolną płytkę.",PFMJTileName([hit[@"type"] integerValue])]:@"Wybierz wolną parę.";
    } else if([self.game.state[@"phase"] isEqual:@"discard"] && [self.game.state[@"turn"] integerValue]==0) {
        self.selection=hit[@"ref"];self.status=PFMJTileName([hit[@"type"] integerValue]);
        if(doubleClick) { NSDictionary *before=[PFGame snapshotOfState:self.game.state];if(PFMJTableAction(self.game.state,@{@"kind":@"discard",@"player":@0,@"tile":hit[@"type"]})) { [self.game rememberState:before];[self refresh:self.game.state[@"message"]];return; } }
    }
    [self setNeedsDisplay:YES];
}
- (void)mahjongAction:(NSButton *)sender {
    if(self.dialogOpen || ![self.game isMahjongTable] || sender.tag<0 || sender.tag>=(NSInteger)self.mahjongOptions.count) return;
    NSDictionary *a=self.mahjongOptions[sender.tag];
    if([a[@"kind"] isEqual:@"discard"]) { NSInteger i=[self.selection[@"index"] integerValue];NSArray *hand=self.game.state[@"hands"][0];if(!self.selection || i<0 || i>=(NSInteger)hand.count) return;a=@{@"kind":@"discard",@"player":@0,@"tile":hand[i]}; }
    NSDictionary *before=[PFGame snapshotOfState:self.game.state];if(PFMJTableAction(self.game.state,a)) { [self.game rememberState:before];[self refresh:self.game.state[@"message"]]; }
}
- (void)mahjongHint {
    if([self.game finished]) return;
    if([self.game isMahjongSolo]) {
        NSArray *pairs=PFMJSoloHints(self.game.state);self.selection=nil;
        if(pairs.count) { NSArray *pair=pairs[(NSUInteger)self.hintIndex++%pairs.count];self.hintMove=@{@"a":pair[0],@"b":pair[1]};self.status=@"Złota obwódka wskazuje wolną parę."; }
        else self.status=@"Brak wolnych par. Cofnij ruch lub potasuj płytki.";
    } else if(!PFMJNeedsComputer(self.game.state)) {
        NSArray *options=PFMJHumanActions(self.game.state);
        if([options count] && ![options[0][@"kind"] isEqual:@"discard"]) self.status=[NSString stringWithFormat:@"Możesz wybrać: %@.",ActionTitle(options[0])];
        else { NSInteger i=PFMJRecommendedDiscard(self.game.state,0,2);if(i>=0) { self.selection=PFRef(@"hand",0,i);self.status=[NSString stringWithFormat:@"Proponowany odrzut: %@.",PFMJTileName([self.game.state[@"hands"][0][i] integerValue])]; } }
    }
    [self setNeedsDisplay:YES];
}
- (void)mahjongShuffle {
    NSDictionary *before=[PFGame snapshotOfState:self.game.state];
    if(PFMJShuffle(self.game.state)) { [self.game rememberState:before];[self refresh:@"Płytki potasowane. Nowy układ ma rozwiązanie."]; }
    else { self.status=@"Nie udało się odblokować układu. Cofnij wcześniejszy ruch.";[self setNeedsDisplay:YES]; }
}
- (void)mahjongComputerStep:(NSTimer *)timer {
    self.computerTimer=nil;
    if(self.active && !self.dialogOpen && !self.window.miniaturized && [self.game isMahjongTable] && PFMJComputerStep(self.game.state)) [self refresh:self.game.state[@"message"]];
}
@end
