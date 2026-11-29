#import "TableView.h"
#import "MahjongDraw.h"
static NSColor *C(CGFloat r,CGFloat g,CGFloat b,CGFloat a) { return [NSColor colorWithCalibratedRed:r green:g blue:b alpha:a]; }
static NSColor *Gold(void) { return PFAccent(); }
static void Text(NSString *text, NSRect rect, CGFloat size, NSColor *color, BOOL serif, NSTextAlignment alignment) {
    NSFont *font=serif ? PFDisplayFont(size) : [NSFont systemFontOfSize:size];
    NSDictionary *attributes=@{NSFontAttributeName:font ?: [NSFont systemFontOfSize:size], NSForegroundColorAttributeName:color};
    NSString *visible=text;
    NSSize measured=[visible sizeWithAttributes:attributes];
    // Use font metrics to keep ascenders and descenders visible.
    if(measured.width>rect.size.width) {
        NSUInteger length=[text length];
        do { length--; visible=[[text substringToIndex:length] stringByAppendingString:@"…"]; measured=[visible sizeWithAttributes:attributes]; } while(length>0 && measured.width>rect.size.width);
    }
    CGFloat x=rect.origin.x;
    if(alignment==NSTextAlignmentCenter) x+=(rect.size.width-measured.width)/2;
    if(alignment==NSTextAlignmentRight) x+=rect.size.width-measured.width;
    CGFloat y=rect.origin.y+(rect.size.height-measured.height)/2;
    [visible drawAtPoint:NSMakePoint(x,y) withAttributes:attributes];
}
static void Line(NSPoint a, NSPoint b, NSColor *color, CGFloat width) {
    NSBezierPath *path=[NSBezierPath bezierPath]; [path moveToPoint:a]; [path lineToPoint:b]; [path setLineWidth:width]; [color setStroke]; [path stroke];
}
static void PFPolygon(NSArray *points, NSColor *fill, NSColor *stroke, CGFloat width) {
    NSBezierPath *p=[NSBezierPath bezierPath]; BOOL first=YES;
    for(NSValue *value in points) { if(first) [p moveToPoint:[value pointValue]]; else [p lineToPoint:[value pointValue]]; first=NO; } [p closePath];
    if(fill) { [fill setFill]; [p fill]; } if(stroke) { [stroke setStroke]; [p setLineWidth:width]; [p stroke]; }
}
#define P(x,y) [NSValue valueWithPoint:NSMakePoint(x,y)]
static void Suit(NSInteger suit, NSPoint center, CGFloat size, NSColor *ink) {
    [NSGraphicsContext saveGraphicsState];
    NSAffineTransform *transform=[NSAffineTransform transform]; [transform translateXBy:center.x yBy:center.y]; [transform scaleBy:size/24]; [transform concat];
    [ink setFill]; NSBezierPath *p=[NSBezierPath bezierPath];
    if(suit==2) PFPolygon(@[P(0,-13),P(9,0),P(0,13),P(-9,0)],ink,nil,0);
    if(suit==1) {
        [p moveToPoint:NSMakePoint(0,11)];
        [p curveToPoint:NSMakePoint(-11,-5) controlPoint1:NSMakePoint(-4,6) controlPoint2:NSMakePoint(-11,1)];
        [p curveToPoint:NSMakePoint(0,-8) controlPoint1:NSMakePoint(-11,-13) controlPoint2:NSMakePoint(-3,-14)];
        [p curveToPoint:NSMakePoint(11,-5) controlPoint1:NSMakePoint(3,-14) controlPoint2:NSMakePoint(11,-13)];
        [p curveToPoint:NSMakePoint(0,11) controlPoint1:NSMakePoint(11,1) controlPoint2:NSMakePoint(4,6)]; [p closePath]; [p fill];
    }
    if(suit==0) {
        [p moveToPoint:NSMakePoint(0,-12)]; [p curveToPoint:NSMakePoint(-10,3) controlPoint1:NSMakePoint(-3,-7) controlPoint2:NSMakePoint(-10,-2)];
        [p curveToPoint:NSMakePoint(0,5) controlPoint1:NSMakePoint(-10,10) controlPoint2:NSMakePoint(-3,11)];
        [p curveToPoint:NSMakePoint(10,3) controlPoint1:NSMakePoint(3,11) controlPoint2:NSMakePoint(10,10)];
        [p curveToPoint:NSMakePoint(0,-12) controlPoint1:NSMakePoint(10,-2) controlPoint2:NSMakePoint(3,-7)]; [p closePath]; [p fill];
        PFPolygon(@[P(-1,3),P(-4,12),P(4,12),P(1,3)],ink,nil,0);
    }
    if(suit==3) {
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(-5.5,-12,11,11)] fill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(-11,-3,12,12)] fill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(-1,-3,12,12)] fill];
        PFPolygon(@[P(-1,2),P(-4,12),P(4,12),P(1,2)],ink,nil,0);
    }
    [NSGraphicsContext restoreGraphicsState];
}
// Small engraved flourishes are native paths, so the deck stays sharp at any size.
static void CardFlourish(NSPoint point, CGFloat scale, NSColor *ink) {
    [NSGraphicsContext saveGraphicsState];
    NSAffineTransform *t=[NSAffineTransform transform];[t translateXBy:point.x yBy:point.y];[t scaleBy:scale];[t concat];
    NSBezierPath *scroll=[NSBezierPath bezierPath];
    [scroll moveToPoint:NSMakePoint(-18,0)];
    [scroll curveToPoint:NSMakePoint(-4,0) controlPoint1:NSMakePoint(-17,-8) controlPoint2:NSMakePoint(-5,-7)];
    [scroll curveToPoint:NSMakePoint(-12,1) controlPoint1:NSMakePoint(-5,5) controlPoint2:NSMakePoint(-13,5)];
    [scroll moveToPoint:NSMakePoint(18,0)];
    [scroll curveToPoint:NSMakePoint(4,0) controlPoint1:NSMakePoint(17,-8) controlPoint2:NSMakePoint(5,-7)];
    [scroll curveToPoint:NSMakePoint(12,1) controlPoint1:NSMakePoint(5,5) controlPoint2:NSMakePoint(13,5)];
    [ink setStroke];[scroll setLineWidth:.65];[scroll stroke];
    PFPolygon(@[P(0,-4),P(2,0),P(0,4),P(-2,0)],nil,ink,.55);
    [NSGraphicsContext restoreGraphicsState];
}
static void CardFrame(NSRect box, NSColor *ink, CGFloat width) {
    NSBezierPath *p=[NSBezierPath bezierPathWithRoundedRect:box xRadius:3 yRadius:3];
    [ink setStroke];[p setLineWidth:width];[p stroke];
}
static void CardLaurel(NSRect box, NSColor *ink) {
    [NSGraphicsContext saveGraphicsState];
    NSAffineTransform *t=[NSAffineTransform transform];[t translateXBy:NSMidX(box) yBy:NSMidY(box)];[t scaleXBy:box.size.width/64 yBy:box.size.height/78];[t concat];
    [ink setStroke];
    for(NSInteger side=-1;side<=1;side+=2) {
        NSBezierPath *stem=[NSBezierPath bezierPath];[stem moveToPoint:NSMakePoint(0,38)];
        [stem curveToPoint:NSMakePoint(side*21,-32) controlPoint1:NSMakePoint(side*41,28) controlPoint2:NSMakePoint(side*40,-13)];
        [stem setLineWidth:.6];[stem stroke];
        for(NSInteger i=0;i<9;i++) {
            CGFloat a=(-57+i*14)*M_PI/180, x=side*(29*cos(a)),y=29*sin(a);
            NSBezierPath *leaf=[NSBezierPath bezierPath];[leaf moveToPoint:NSMakePoint(x,y)];
            [leaf curveToPoint:NSMakePoint(x+side*7,y-6) controlPoint1:NSMakePoint(x+side*1,y-7) controlPoint2:NSMakePoint(x+side*6,y-9)];
            [leaf curveToPoint:NSMakePoint(x,y) controlPoint1:NSMakePoint(x+side*8,y-1) controlPoint2:NSMakePoint(x+side*3,y+1)];
            [leaf setLineWidth:.5];[leaf stroke];
        }
    }
    [NSGraphicsContext restoreGraphicsState];
}
static void CourtEmblem(NSInteger rank, NSInteger suit, NSColor *ink) {
    NSColor *green=PFCardGreen(),*gold=PFCardGold();
    NSRect seal=NSMakeRect(30,39,52,77);
    NSBezierPath *oval=[NSBezierPath bezierPathWithOvalInRect:seal];
    [PFHex(0xe3e9d9) setFill];[oval fill];[green setStroke];[oval setLineWidth:.65];[oval stroke];
    [gold setStroke];[[NSBezierPath bezierPathWithOvalInRect:NSInsetRect(seal,3,3)] stroke];
    CardLaurel(NSMakeRect(22,38,68,80),green);
    // An engraved crown and serif monogram replace the blocky court illustration.
    PFPolygon(@[P(43,51),P(41,43),P(49,47),P(56,39),P(63,47),P(71,43),P(69,51)],nil,gold,1);
    Line(NSMakePoint(44,54),NSMakePoint(68,54),gold,.8);
    NSString *name=rank==13?@"K":rank==12?@"Q":@"J";
    Text(name,NSMakeRect(33,54,46,43),35,green,YES,NSTextAlignmentCenter);
    Suit(suit,NSMakePoint(56,102),16,ink);
}
static void DrawCardBack(NSImage *photo) {
    NSColor *green=PFCardGreen(),*gold=PFCardGold();
    PFRoundedPanel(NSMakeRect(3,3,106,150),4,green,nil);
    // A quiet lattice, like the engraved reverse of an old playing-card deck.
    [NSGraphicsContext saveGraphicsState];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(9,9,94,138) xRadius:2 yRadius:2] addClip];
    NSBezierPath *lattice=[NSBezierPath bezierPath];
    for(NSInteger x=-144;x<=256;x+=12) {
        [lattice moveToPoint:NSMakePoint(x,9)];[lattice lineToPoint:NSMakePoint(x+138,147)];
        [lattice moveToPoint:NSMakePoint(x,9)];[lattice lineToPoint:NSMakePoint(x-138,147)];
    }
    [[PFHex(0xa5bb8e) colorWithAlphaComponent:.23] setStroke];[lattice setLineWidth:.35];[lattice stroke];
    [NSGraphicsContext restoreGraphicsState];
    CardFrame(NSMakeRect(6,6,100,144),gold,.8);
    CardFrame(NSMakeRect(9,9,94,138),gold,.35);
    CardFlourish(NSMakePoint(56,20),1.25,gold);
    CardFlourish(NSMakePoint(56,137),1.25,gold);
    NSRect oval=NSMakeRect(23,36,66,84);
    NSBezierPath *mount=[NSBezierPath bezierPathWithOvalInRect:NSInsetRect(oval,-6,-6)];
    [green setFill];[mount fill];[gold setStroke];[mount setLineWidth:.65];[mount stroke];
    CardLaurel(NSMakeRect(18,31,76,94),gold);
    if(photo) PFMJDrawPortrait(oval,photo,1);
    else Suit(0,NSMakePoint(56,78),32,gold);
    [gold setStroke];[[NSBezierPath bezierPathWithOvalInRect:NSInsetRect(oval,-2,-2)] stroke];
    PFRoundedPanel(NSMakeRect(34,120,44,10),3,green,nil);
    Text(@"F O R T E L",NSMakeRect(34,120,44,10),6.5,PFHex(0xe0d2a1),YES,NSTextAlignmentCenter);
}
static void DrawCard(NSDictionary *card, NSRect rect, BOOL selected, CGFloat alpha, NSImage *cardBack, NSImage *cardPhoto) {
    // Keep the existing renderer signature for the animation/sprite callers.
    (void)cardBack;
    [NSGraphicsContext saveGraphicsState];
    CGContextRef context=(CGContextRef)[[NSGraphicsContext currentContext] graphicsPort];CGContextSetAlpha(context,alpha);
    NSBezierPath *outline=[NSBezierPath bezierPathWithRoundedRect:rect xRadius:5 yRadius:5];
    NSShadow *shadow=[[[NSShadow alloc] init] autorelease];[shadow setShadowColor:C(0,0,0,.26)];[shadow setShadowOffset:NSMakeSize(0,-2)];[shadow setShadowBlurRadius:3];[shadow set];
    [PFCardPaper() setFill];[outline fill];[shadow setShadowColor:[NSColor clearColor]];[shadow set];
    [PFCardGold() setStroke];[outline setLineWidth:.6];[outline stroke];
    [NSGraphicsContext saveGraphicsState];[outline addClip];
    NSAffineTransform *transform=[NSAffineTransform transform];[transform translateXBy:rect.origin.x yBy:rect.origin.y];[transform scaleXBy:rect.size.width/112 yBy:rect.size.height/156];[transform concat];
    if(![card[@"up"] boolValue]) DrawCardBack(cardPhoto);
    else {
        NSColor *green=PFCardGreen(),*gold=PFCardGold();
        PFRoundedPanel(NSMakeRect(2.5,2.5,107,151),3.5,green,nil);
        PFRoundedPanel(NSMakeRect(5,5,102,146),2,PFCardPaper(),nil);
        CardFrame(NSMakeRect(7,7,98,142),gold,.4);
        // Keep the full forty-point index band clear for overlapping FreeCell cards.
        CardFrame(NSMakeRect(22,38,68,80),[green colorWithAlphaComponent:.38],.45);
        CardFlourish(NSMakePoint(98,17),.35,gold);
        CardFlourish(NSMakePoint(14,139),.35,gold);
        NSInteger rank=[card[@"rank"] integerValue],suit=[card[@"suit"] integerValue];
        // Burgundy preserves the red-suit grouping used by the game rules.
        NSColor *ink=PFRed(card)?PFHex(0x8b3034):green;
        NSString *r=rank==1?@"A":rank==11?@"J":rank==12?@"Q":rank==13?@"K":[NSString stringWithFormat:@"%ld",(long)rank];
        if(rank>10) CourtEmblem(rank,suit,ink);
        else if(rank==1) {
            CardLaurel(NSMakeRect(25,43,62,69),green);
            Suit(suit,NSMakePoint(56,78),35,ink);
            CardFlourish(NSMakePoint(56,42),.65,gold);
            CardFlourish(NSMakePoint(56,114),.65,gold);
        } else {
            NSMutableArray *points=[NSMutableArray array];
            if(rank==2) [points addObjectsFromArray:@[P(56,50),P(56,106)]];
            if(rank==3) [points addObjectsFromArray:@[P(56,48),P(56,78),P(56,108)]];
            if(rank>=4) [points addObjectsFromArray:@[P(36,50),P(76,50),P(36,106),P(76,106)]];
            if(rank==5) [points addObject:P(56,78)];
            if(rank>=6 && rank<=8) [points addObjectsFromArray:@[P(36,78),P(76,78)]];
            if(rank==7 || rank==8) [points addObject:P(56,60)];if(rank==8) [points addObject:P(56,96)];
            if(rank>=9) [points addObjectsFromArray:@[P(36,69),P(76,69),P(36,87),P(76,87),P(56,rank==9?78:60)]];
            if(rank==10) [points addObject:P(56,96)];
            for(NSValue *point in points) {
                NSPoint p=point.pointValue;[NSGraphicsContext saveGraphicsState];
                if(p.y>78) { NSAffineTransform *t=[NSAffineTransform transform];[t translateXBy:p.x yBy:p.y];[t rotateByDegrees:180];[t concat];Suit(suit,NSZeroPoint,rank>=8?16:18,ink); }
                else Suit(suit,p,rank>=8?16:18,ink);
                [NSGraphicsContext restoreGraphicsState];
            }
        }
        NSFont *rankFont=[NSFont fontWithName:@"Baskerville-SemiBold" size:PFCardRankSize]?:[NSFont fontWithName:@"Georgia-Bold" size:PFCardRankSize]?:[NSFont boldSystemFontOfSize:PFCardRankSize];
        NSDictionary *rankAttributes=@{NSFontAttributeName:rankFont,NSForegroundColorAttributeName:ink};NSSize rankSize=[r sizeWithAttributes:rankAttributes];
        for(NSInteger flip=0;flip<2;flip++) {
            [NSGraphicsContext saveGraphicsState];
            if(flip) { NSAffineTransform *t=[NSAffineTransform transform];[t translateXBy:112 yBy:156];[t rotateByDegrees:180];[t concat]; }
            // Cover the fine border underneath indices; never sacrifice legibility for ornament.
            [PFCardPaper() setFill];NSRectFill(NSMakeRect(7,5,rankSize.width+23,31));
            [r drawAtPoint:NSMakePoint(9,(PFCardIndexHeight-rankSize.height)/2) withAttributes:rankAttributes];
            Suit(suit,NSMakePoint(9+rankSize.width+10,19),14,ink);
            [NSGraphicsContext restoreGraphicsState];
        }
    }
    [NSGraphicsContext restoreGraphicsState];
    // Paint selection last, so the new deck border cannot cover the hint ring.
    if(selected) { [Gold() setStroke];[outline setLineWidth:3];[outline stroke]; }
    [NSGraphicsContext restoreGraphicsState];
}
void PFDrawCelebrationCard(NSInteger rank,NSInteger suit,NSRect rect,NSImage *back,NSImage *photo) {
    DrawCard(@{@"rank":@(rank),@"suit":@(suit),@"up":@(rank>0)},rect,NO,1,back,photo);
}
@interface PFButton : NSButton
@property BOOL primary;
@end
@implementation PFButton
- (BOOL)acceptsFirstResponder { return self.enabled; }
- (void)drawRect:(NSRect)rect {
    NSRect box=NSInsetRect(self.bounds,2,2);
    NSColor *fill=self.primary?PFInk():PFBrandSoft();
    NSColor *ink=self.primary?PFVellum():PFHex(0x245c3e);
    if(self.highlighted) fill=self.primary?PFHex(0x28583f):PFHex(0xd2e2cc);
    if(!self.enabled) { fill=PFHex(0xe5ecdf); ink=PFMuted(); }
    PFRoundedPanel(box,12,fill,nil);
    Text(self.title,NSInsetRect(box,7,0),14,ink,NO,NSTextAlignmentCenter);
    if(self.window.firstResponder==self) {
        NSBezierPath *focus=[NSBezierPath bezierPathWithRoundedRect:box xRadius:12 yRadius:12];
        [PFBrand() setStroke]; [focus setLineWidth:3]; [focus stroke];
    }
}
@end

@interface PFTileButton : NSButton
@property(copy) NSString *detail;
@property(copy) NSString *secondLine;
@property NSInteger artwork; // 0: level; 1...4: games
@property(retain) NSImage *cardBack;
@property(retain) NSImage *cardPhoto;
@end
@implementation PFTileButton
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return self.enabled; }
- (void)drawRect:(NSRect)dirtyRect {
    BOOL selected=self.state==NSOnState;
    NSRect box=NSInsetRect(self.bounds,2,2);
    NSBezierPath *outline=[NSBezierPath bezierPathWithRoundedRect:box xRadius:18 yRadius:18];
    [(selected?PFBrandSoft():PFVellum()) setFill]; [outline fill];
    [(selected?PFBrand():PFLine()) setStroke]; [outline setLineWidth:selected?2:1]; [outline stroke];
    if(self.highlighted) { [[PFBrand() colorWithAlphaComponent:.06] setFill]; [outline fill]; }
    CGFloat width=self.bounds.size.width, height=self.bounds.size.height;
    BOOL compact=height<105; CGFloat artWidth=compact?78:100;
    CGFloat textWidth=width-(self.artwork?artWidth+28:56);
    Text(self.title,NSMakeRect(18,self.artwork?(compact?8:17):8,textWidth,29),self.artwork?21:18,PFInk(),YES,NSTextAlignmentLeft);
    Text(self.detail?:@"",NSMakeRect(18,self.artwork?(compact?37:53):37,textWidth,20),14,PFMuted(),NO,NSTextAlignmentLeft);
    if(self.artwork) {
        if(!compact) Text(self.secondLine?:@"",NSMakeRect(18,75,textWidth,20),14,PFMuted(),NO,NSTextAlignmentLeft);
        CGFloat cardWidth=compact?31:42,cardHeight=cardWidth*1.4,cardY=(height-cardHeight-10)/2;
        NSRect a=NSMakeRect(width-artWidth-5,cardY,cardWidth,cardHeight),b=NSMakeRect(width-artWidth-5+cardWidth*.65,cardY+10,cardWidth,cardHeight);
        if(self.artwork>=3) { PFMJDrawTile(self.artwork==3?0:27,a,NO,YES,self.cardPhoto);PFMJDrawTile(35,b,NO,YES,self.cardPhoto); }
        else {
            DrawCard(self.artwork==1?@{@"up":@NO}:@{@"up":@YES,@"rank":@7,@"suit":@0},a,NO,1,self.cardBack,self.cardPhoto);
            DrawCard(@{@"up":@YES,@"rank":self.artwork==1?@1:@6,@"suit":@1},b,NO,1,self.cardBack,self.cardPhoto);
        }
    }
    // A checkmark makes selection recognizable without relying on colour.
    if(selected) {
        NSRect mark=NSMakeRect(width-27,10,17,17);
        PFRoundedPanel(mark,8.5,PFBrand(),nil);
        Text(@"✓",mark,12,PFVellum(),NO,NSTextAlignmentCenter);
    }
    if(self.window.firstResponder==self) { [PFBrand() setStroke]; [outline setLineWidth:3]; [outline stroke]; }
}
- (void)dealloc { [_detail release]; [_secondLine release]; [_cardBack release]; [_cardPhoto release]; [super dealloc]; }
@end

@implementation PFTableView
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)performKeyEquivalent:(NSEvent *)event {
    NSUInteger required=NSCommandKeyMask|NSAlternateKeyMask;
    if((event.modifierFlags & required)==required && [[event.charactersIgnoringModifiers lowercaseString] isEqual:@"r"]) { [self cpuRace:nil];return YES; }
    return [super performKeyEquivalent:event];
}
- (BOOL)isOpaque { return YES; }
- (PFButton *)button:(NSString *)title action:(SEL)action primary:(BOOL)primary {
    PFButton *button=[[[PFButton alloc] initWithFrame:NSZeroRect] autorelease]; button.title=title; button.primary=primary; [button setBordered:NO]; [button setButtonType:NSMomentaryPushInButton]; [button setTarget:self]; [button setAction:action]; [self addSubview:button]; return button;
}
- (PFTileButton *)tile:(NSString *)title tag:(NSInteger)tag action:(SEL)action {
    PFTileButton *button=[[[PFTileButton alloc] initWithFrame:NSZeroRect] autorelease];
    button.title=title; button.tag=tag; [button setBordered:NO]; [button setButtonType:NSOnOffButton];
    [button setTarget:self]; [button setAction:action]; [self addSubview:button]; return button;
}
- (id)initWithFrame:(NSRect)frame {
    if((self=[super initWithFrame:frame])) {
        self.cardBack=[[[NSImage alloc] initWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"card-back" ofType:@"png"]] autorelease];
        self.cardPhoto=[[[NSImage alloc] initWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"card-photo" ofType:@"png"]] autorelease];
        self.game=[[[PFGame alloc] init] autorelease]; BOOL restored=[self.game load];
        self.hits=[NSMutableArray array]; self.status=restored?@"Witaj ponownie. Twoje rozdanie już czeka.":@"Nowe rozdanie. Masz czas.";
        self.undoButton=[self button:@"Cofnij" action:@selector(undo:) primary:NO]; self.hintButton=[self button:@"Podpowiedź" action:@selector(hint:) primary:NO]; self.helpButton=[self button:@"Jak grać" action:@selector(help:) primary:NO]; self.dealButton=[self button:@"Wybierz grę" action:@selector(newGame:) primary:YES]; self.finishButton=[self button:@"Dokończ grę" action:@selector(finish:) primary:YES];
        [self.undoButton setToolTip:@"Cofnij ruch (⌘Z lub U)"]; [self.hintButton setToolTip:@"Podpowiedź (H)"]; [self.helpButton setToolTip:@"Jak grać"]; [self.dealButton setToolTip:@"Wybierz pasjans, FreeCell lub Mahjong"];
        PFTileButton *classic=[self tile:@"Klasyczny pasjans" tag:0 action:@selector(chooseMode:)];
        classic.artwork=1; classic.detail=@"Odkrywaj karty."; classic.secondLine=@"Układaj kolory."; classic.cardBack=self.cardBack; classic.cardPhoto=self.cardPhoto;
        PFTileButton *freeCell=[self tile:@"FreeCell" tag:1 action:@selector(chooseMode:)];
        freeCell.artwork=2; freeCell.detail=@"Każda karta widoczna."; freeCell.secondLine=@"Zaplanuj kolejny ruch.";
        PFTileButton *solo=[self tile:@"Mahjong · solo" tag:2 action:@selector(chooseMode:)]; solo.artwork=3;solo.detail=@"Łącz wolne pary.";solo.secondLine=@"Ogród, pawilon i pałac.";solo.cardPhoto=self.cardPhoto;
        PFTileButton *table=[self tile:@"Mahjong · 4 graczy" tag:3 action:@selector(chooseMode:)]; table.artwork=4;table.detail=@"Ty i trzech rywali.";table.secondLine=@"Chow, Pung i Kong.";table.cardPhoto=self.cardPhoto;
        self.gameChoices=@[classic,freeCell,solo,table];
        self.difficultyChoices=@[[self tile:@"Łatwy" tag:0 action:@selector(chooseDifficulty:)],[self tile:@"Standardowy" tag:1 action:@selector(chooseDifficulty:)],[self tile:@"Trudny" tag:2 action:@selector(chooseDifficulty:)]];
        self.startButton=[self button:@"Rozpocznij grę" action:@selector(startChosenGame:) primary:YES];
        self.resumeButton=[self button:@"Wróć do rozdania" action:@selector(resumeGame:) primary:NO];
        NSMutableArray *actions=[NSMutableArray array];for(NSInteger i=0;i<8;i++) { NSButton *button=[self button:@"" action:@selector(mahjongAction:) primary:NO];button.tag=i;button.hidden=YES;[actions addObject:button]; } self.mahjongButtons=actions;self.mahjongOptions=@[];
        self.chosenMode=[self.game gameKind]; self.chosenDifficulty=[self.game.state[@"difficulty"] integerValue];
        self.choosingGame=!restored; self.dialogOpen=self.choosingGame; [self updateChoices];
        self.extrasButton=[self button:@"Dodatki" action:@selector(showExtras:) primary:NO];self.extrasButton.toolTip=@"Pokazy na pulpicie, wehikuł czasu i wyścigi CPU";
        self.active=YES; self.hintButton.title=@"Podpowiedź";self.hintButton.action=@selector(nose:);self.hintButton.toolTip=@"Nos Fortela — podpowiedź (H lub ⌘J)";
    }
    return self;
}
- (BOOL)matches:(NSDictionary *)ref other:(NSDictionary *)other sequence:(BOOL)sequence {
    return ref && other && [ref[@"kind"] isEqual:other[@"kind"]] && [ref[@"pile"] isEqual:other[@"pile"]] && (sequence ? [ref[@"index"] integerValue]>=[other[@"index"] integerValue] : [ref[@"index"] isEqual:other[@"index"]]);
}
- (void)addHit:(NSDictionary *)ref frame:(NSRect)frame card:(NSDictionary *)card {
    NSMutableDictionary *hit=[NSMutableDictionary dictionaryWithDictionary:@{@"ref":ref,@"frame":[NSValue valueWithRect:frame]}]; if(card) hit[@"card"]=card; [self.hits addObject:hit];
}
- (void)layoutTable {
    if([self.game gameKind]>=2) { [self layoutMahjong];return; }
    BOOL freeCell=[self.game isFreeCell]; NSInteger cellCount=[self.game.state[@"cells"] count];
    NSUInteger topSlots=freeCell?MAX(8,cellCount+4):7;
    PFBoardLayout layout=PFLayoutForTableau(self.bounds.size,self.game.state[@"tableau"],topSlots);
    self.boardLayout=layout;
    CGFloat width=self.bounds.size.width, pad=layout.boardLeft, gap=layout.columnGap;
    self.cardWidth=layout.cardWidth; self.cardHeight=layout.cardHeight;
    CGFloat top=layout.stockY, start=layout.tableauY, up=layout.faceUpStep, down=layout.faceDownStep, bottom=start+self.cardHeight;
    [self.hits removeAllObjects];
    CGFloat step=self.cardWidth+gap, x=pad+step; NSArray *cards;
    if(freeCell) {
        for(NSInteger i=0;i<cellCount;i++) { cards=self.game.state[@"cells"][i]; [self addHit:PFRef(@"cell",i,[cards count]?0:-1) frame:NSMakeRect(layout.topLeft+i*step,top,self.cardWidth,self.cardHeight) card:[cards lastObject]]; }
    } else {
        [self addHit:PFRef(@"stock",0,-1) frame:NSMakeRect(pad,top,self.cardWidth,self.cardHeight) card:[self.game.state[@"stock"] count]?@{@"up":@NO}:nil];
        [self addHit:PFRef(@"waste",0,-1) frame:NSMakeRect(x,top,self.cardWidth,self.cardHeight) card:nil];
        cards=self.game.state[@"waste"]; NSInteger visible=MIN([self.game.state[@"draw"] integerValue],(NSInteger)[cards count]);
        for(NSInteger i=(NSInteger)[cards count]-visible;i<(NSInteger)[cards count];i++) [self addHit:PFRef(@"waste",0,i) frame:NSMakeRect(x+(i-(NSInteger)[cards count]+1)*MIN(13,gap/2),top,self.cardWidth,self.cardHeight) card:cards[i]];
    }
    for(NSInteger i=0;i<4;i++) { cards=self.game.state[@"foundations"][i]; [self addHit:PFRef(@"foundation",i,[cards count]?(NSInteger)[cards count]-1:-1) frame:NSMakeRect(layout.topLeft+(i+topSlots-4)*step,top,self.cardWidth,self.cardHeight) card:[cards lastObject]]; }
    for(NSInteger i=0;i<(NSInteger)[self.game.state[@"tableau"] count];i++) {
        cards=self.game.state[@"tableau"][i]; x=pad+i*step; CGFloat y=start;
        [self addHit:PFRef(@"tableau",i,-1) frame:NSMakeRect(x,y,self.cardWidth,self.cardHeight) card:nil];
        for(NSInteger j=0;j<(NSInteger)[cards count];j++) { [self addHit:PFRef(@"tableau",i,j) frame:NSMakeRect(x,y,self.cardWidth,self.cardHeight) card:cards[j]]; bottom=MAX(bottom,y+self.cardHeight); y+=[cards[j][@"up"] boolValue]?up:down; }
    }
    self.tableBottom=bottom;
    [self layoutToolbarCompact:layout.compact];
    [self.undoButton setEnabled:[self.game.history count]>0 && !self.finishTimer]; [self.hintButton setEnabled:!self.finishTimer]; [self.dealButton setEnabled:!self.finishTimer];
    [self.finishButton setTitle:@"Dokończ grę"];[self.finishButton setFrame:NSMakeRect(width/2-65,layout.statusY-3,130,34)]; [self.finishButton setHidden:![self.game canFinish] || self.finishTimer!=nil];
}
- (void)setFrameSize:(NSSize)size { [super setFrameSize:size]; [self setNeedsDisplay:YES]; }
- (NSString *)timeText { NSInteger t=[self.game.state[@"elapsed"] integerValue]; return [NSString stringWithFormat:@"%ld:%02ld",(long)(t/60),(long)(t%60)]; }
- (void)updateChoices {
    NSArray *details=@[@[@"Mniej zakrytych kart",@"Dobieranie po jednej",@"Dobieranie po trzy"],@[@"6 wolnych komórek",@"4 wolne komórki",@"2 wolne komórki"],@[@"Ogród · 48 płytek",@"Pawilon · 96 płytek",@"Pałac · 144 płytki"],@[@"Spokojni rywale",@"Uważni rywale",@"Silni rywale"]][self.chosenMode];
    for(PFTileButton *tile in self.gameChoices) { [tile setAccessibilityLabel:[NSString stringWithFormat:@"%@. %@ %@",tile.title,tile.detail,tile.secondLine]]; [tile setState:tile.tag==self.chosenMode?NSOnState:NSOffState]; [tile setNeedsDisplay:YES]; }
    for(PFTileButton *tile in self.difficultyChoices) { tile.detail=details[tile.tag]; [tile setToolTip:tile.detail]; [tile setAccessibilityLabel:[NSString stringWithFormat:@"%@. %@",tile.title,tile.detail]]; [tile setState:tile.tag==self.chosenDifficulty?NSOnState:NSOffState]; [tile setNeedsDisplay:YES]; }
    [self setNeedsDisplay:YES];
}
- (void)chooseMode:(NSButton *)sender { self.chosenMode=sender.tag; [self updateChoices]; }
- (void)chooseDifficulty:(NSButton *)sender { self.chosenDifficulty=sender.tag; [self updateChoices]; }
- (void)pickerControls:(BOOL)visible {
    for(NSButton *button in @[self.undoButton,self.hintButton,self.helpButton,self.dealButton]) [button setHidden:visible];
    if(visible) [self.finishButton setHidden:YES];
    if(visible || ![self.game isMahjongTable]) for(NSButton *button in self.mahjongButtons) button.hidden=YES;
    for(NSButton *button in self.gameChoices) [button setHidden:!visible];
    for(NSButton *button in self.difficultyChoices) [button setHidden:!visible];
    [self.startButton setHidden:!visible]; [self.resumeButton setHidden:!visible];
}
- (void)layoutToolbarCompact:(BOOL)compact {
    CGFloat w=self.bounds.size.width,pad=w<900?24:36,x=w-pad;
    NSArray *buttons=@[self.dealButton,self.helpButton,self.hintButton,self.undoButton,self.extrasButton];
    NSArray *widths=w<1000?@[@120,@84,@110,@80,@76]:@[@132,@86,@122,@90,@86];
    for(NSUInteger i=0;i<buttons.count;i++) {
        CGFloat bw=[widths[i] doubleValue]; x-=bw;
        [buttons[i] setFrame:NSMakeRect(x,compact?12:24,bw,40)]; x-=6;
    }
}
- (void)drawBrandCompact:(BOOL)compact {
    CGFloat w=self.bounds.size.width,pad=w<900?24:36,y=compact?14:26;
    [PFVellum() setFill]; NSRectFill(NSMakeRect(0,0,w,compact?62:88));
    PFMJDrawPortrait(NSMakeRect(pad,y,34,34),self.cardPhoto,1);
    CGFloat available=self.choosingGame?w-2*pad-46:self.extrasButton.frame.origin.x-pad-54;
    Text(w<1000&&!self.choosingGame?@"Fortel":@"Pasjans Fortel",NSMakeRect(pad+46,y-1,available,36),24,PFInk(),YES,NSTextAlignmentLeft);
}
- (void)drawChooser {
    [self pickerControls:YES];
    CGFloat width=self.bounds.size.width, height=self.bounds.size.height;
    CGFloat contentWidth=MIN(980,width-64), left=(width-contentWidth)/2;
    [PFPaper() setFill]; NSRectFill(self.bounds); [self drawBrandCompact:YES];
    Text(@"Karty, płytki i dobra chwila.",NSMakeRect(width-left-270,19,270,28),14,PFMuted(),NO,NSTextAlignmentRight);
    CGFloat heroHeight=height>=700?132:92;
    NSRect welcome=NSMakeRect(left,78,contentWidth,heroHeight);
    PFRoundedPanel(welcome,24,PFNight(),nil);
    Text(@"W co dziś gramy?",NSMakeRect(left+24,NSMidY(welcome)-36,contentWidth-180,42),32,PFNightInk(),YES,NSTextAlignmentLeft);
    Text(@"Wybierz grę i poziom. Fortel dotrzyma Ci towarzystwa.",NSMakeRect(left+24,NSMidY(welcome)+7,contentWidth-180,24),15,PFHex(0xcfddc8),NO,NSTextAlignmentLeft);
    PFMJDrawPortrait(NSMakeRect(width-left-heroHeight+2,90,heroHeight-24,heroHeight-24),self.cardPhoto,1);
    CGFloat gameY=78+heroHeight+14,gameHeight=MIN(136,MAX(66,(height-414-(heroHeight-92))/2)),gap=12,gameWidth=(contentWidth-gap)/2;
    for(NSButton *button in self.gameChoices) [button setFrame:NSMakeRect(left+(button.tag%2)*(gameWidth+gap),gameY+(button.tag/2)*(gameHeight+gap),gameWidth,gameHeight)];
    CGFloat levelY=gameY+2*gameHeight+gap+12,levelWidth=(contentWidth-2*gap)/3;
    Text(@"Poziom trudności",NSMakeRect(left,levelY,contentWidth,22),15,PFInk(),NO,NSTextAlignmentLeft);
    for(NSButton *button in self.difficultyChoices) [button setFrame:NSMakeRect(left+button.tag*(levelWidth+gap),levelY+27,levelWidth,66)];
    BOOL inProgress=[self.game.state[@"moves"] integerValue]>0 || [self.game.state[@"elapsed"] integerValue]>0;
    Text(inProgress?@"Nowa gra zastąpi bieżące rozdanie. Możesz też do niego wrócić.":@"Bez pośpiechu. Postęp zapisuje się automatycznie.",NSMakeRect(left,height-94,contentWidth,23),13,PFMuted(),NO,NSTextAlignmentLeft);
    [self.resumeButton setFrame:NSMakeRect(left,height-62,166,42)];
    [self.startButton setFrame:NSMakeRect(width-left-188,height-62,188,42)];
    self.extrasButton.frame=NSMakeRect(width/2-50,height-62,100,42);
}
- (void)drawRect:(NSRect)dirtyRect {
    if(self.choosingGame) { [self drawChooser]; return; }
    [self pickerControls:NO];
    if([self.game gameKind]>=2) { [self drawMahjong:dirtyRect];return; }
    CGFloat width=self.bounds.size.width;
    PFBoardLayout layout=self.boardLayout;
    NSRect clockRect=NSMakeRect(width-layout.padding-292,layout.clockY-2,96,43);
    if(layout.cardWidth>0 && NSContainsRect(clockRect,dirtyRect)) {
        [PFPaper() setFill]; NSRectFill(clockRect);
        Text([self timeText],NSMakeRect(width-layout.padding-292,layout.clockY,94,39),23,PFInk(),YES,NSTextAlignmentLeft);
        return;
    }
    [self layoutTable]; layout=self.boardLayout;
    CGFloat pad=layout.padding, left=layout.topLeft, step=self.cardWidth+layout.columnGap;
    BOOL freeCell=[self.game isFreeCell];
    NSInteger cellCount=[self.game.state[@"cells"] count];
    PFDrawTableSurface(self.bounds,layout.stockY-20,layout.statusY-8);
    NSColor *muted=PFMuted();
    if(NSIntersectsRect(dirtyRect,NSMakeRect(0,0,width,layout.stockY))) {
        [self drawBrandCompact:layout.compact];
        Text([@[@"Poziom: łatwy",@"Poziom: standardowy",@"Poziom: trudny"] objectAtIndex:self.game.state[@"difficulty"]?[self.game.state[@"difficulty"] integerValue]:1],NSMakeRect(pad,layout.compact?69:111,290,19),13,muted,NO,NSTextAlignmentLeft);
        Text(freeCell?@"FreeCell":@"Klasyczny pasjans",NSMakeRect(pad,layout.compact?89:132,300,30),24,PFInk(),YES,NSTextAlignmentLeft);
        NSInteger collected=0; for(NSArray *p in self.game.state[@"foundations"]) collected+=[p count];
        NSArray *labels=@[@"CZAS",@"RUCHY",@"ZEBRANE"], *values=@[[self timeText],[self.game.state[@"moves"] stringValue],[NSString stringWithFormat:@"%ld / 52",(long)collected]];
        for(NSInteger i=0;i<3;i++) {
            CGFloat x=width-pad-292+i*100;
            Line(NSMakePoint(x-17,layout.clockY-15),NSMakePoint(x-17,layout.clockY+26),PFLine(),1);
            Text(labels[i],NSMakeRect(x,layout.clockY-17,92,16),12,muted,NO,NSTextAlignmentLeft);
            Text(values[i],NSMakeRect(x,layout.clockY,94,39),23,PFInk(),YES,NSTextAlignmentLeft);
        }
    }
    CGFloat labelY=layout.stockY-19;
    NSColor *boardMuted=PFNightMuted();
    if(freeCell) {
        NSInteger empty=0; for(NSArray *cell in self.game.state[@"cells"]) if(![cell count]) empty++;
        Text([NSString stringWithFormat:@"WOLNE KOMÓRKI · %ld / %ld",(long)empty,(long)cellCount],NSMakeRect(left,labelY,(cellCount-1)*step+self.cardWidth,17),12,boardMuted,NO,NSTextAlignmentCenter);
    } else {
        Text([NSString stringWithFormat:@"TALIA · %lu",(unsigned long)[self.game.state[@"stock"] count]],NSMakeRect(left,labelY,self.cardWidth,17),12,boardMuted,NO,NSTextAlignmentCenter);
        Text(@"ODKRYTE",NSMakeRect(left+step,labelY,self.cardWidth,17),12,boardMuted,NO,NSTextAlignmentCenter);
    }
    Text(@"OD ASA DO KRÓLA",NSMakeRect(left+(freeCell?MAX(4,cellCount):3)*step,labelY,3*step+self.cardWidth,17),12,boardMuted,NO,NSTextAlignmentCenter);
    for(NSDictionary *hit in self.hits) {
        NSRect rect=[hit[@"frame"] rectValue]; if(!NSIntersectsRect(NSInsetRect(rect,-5,-5),dirtyRect)) continue;
        NSDictionary *ref=hit[@"ref"], *card=hit[@"card"];
        BOOL selected=[self matches:ref other:self.selection sequence:YES];
        BOOL hinted=[self matches:ref other:self.hintMove[@"source"] sequence:NO] || (self.hintMove && [ref[@"kind"] isEqual:self.hintMove[@"destination"][@"kind"]] && [ref[@"pile"] isEqual:self.hintMove[@"destination"][@"pile"]]);
        if(card) { DrawCard(card,rect,selected||hinted,self.dragging && [self matches:ref other:self.pressed[@"ref"] sequence:YES]?.25:1,self.cardBack,self.cardPhoto); }
        else {
            NSBezierPath *slot=[NSBezierPath bezierPathWithRoundedRect:rect xRadius:6 yRadius:6]; [PFHex(0x1c4032) setFill]; [slot fill]; [(hinted?Gold():PFHex(0x466b52)) setStroke]; [slot setLineWidth:hinted?3:1];
            if([ref[@"kind"] isEqualToString:@"tableau"] || [ref[@"kind"] isEqual:@"cell"]) { CGFloat dash[]={4,4}; [slot setLineDash:dash count:2 phase:0]; } [slot stroke];
            if([ref[@"kind"] isEqualToString:@"foundation"]) Suit([ref[@"pile"] integerValue],NSMakePoint(NSMidX(rect),NSMidY(rect)),38,PFHex(0x819e83));
            if([ref[@"kind"] isEqualToString:@"tableau"]) Text(freeCell?@"◇":@"K",NSMakeRect(rect.origin.x,NSMidY(rect)-18,rect.size.width,40),28,PFHex(0x819e83),YES,NSTextAlignmentCenter);
            if([ref[@"kind"] isEqual:@"cell"]) Text(@"1 karta",NSMakeRect(rect.origin.x,NSMidY(rect)-12,rect.size.width,24),11,PFNightMuted(),NO,NSTextAlignmentCenter);
            if([ref[@"kind"] isEqualToString:@"stock"] && [self.game.state[@"waste"] count]) { Text(@"↻",NSMakeRect(rect.origin.x,NSMidY(rect)-32,rect.size.width,40),35,boardMuted,NO,NSTextAlignmentCenter); Text(@"PRZEŁÓŻ",NSMakeRect(rect.origin.x,NSMidY(rect)+13,rect.size.width,18),12,boardMuted,NO,NSTextAlignmentCenter); }
        }
    }
    if(self.dragging) {
        CGFloat dx=self.dragPoint.x-self.dragStart.x,dy=self.dragPoint.y-self.dragStart.y;
        for(NSDictionary *hit in self.hits) if(hit[@"card"] && [self matches:hit[@"ref"] other:self.pressed[@"ref"] sequence:YES]) { NSRect rect=[hit[@"frame"] rectValue]; rect.origin.x+=dx; rect.origin.y+=dy; DrawCard(hit[@"card"],rect,YES,.95,self.cardBack,self.cardPhoto); }
    }
    if(self.finishButton.hidden) Text(self.status,NSMakeRect(pad,layout.statusY,width-2*pad,26),14,PFInk(),NO,NSTextAlignmentCenter);
    CGFloat footer=layout.footerY;
    Line(NSMakePoint(pad,footer),NSMakePoint(width-pad,footer),PFLine(),1);
    CGFloat footerWidth=(width-2*pad)/2;
    Text(freeCell?[NSString stringWithFormat:@"%ld wolne komórki · 8 kolumn",(long)cellCount]:[self.game.state[@"draw"] integerValue]==3?@"Dobieranie po trzy · Przekładaj talię bez limitu":@"Dobieranie po jednej · Przekładaj talię bez limitu",NSMakeRect(pad,footer+5,footerWidth,17),12,muted,NO,NSTextAlignmentLeft);
    Text(@"Kliknij kartę i miejsce docelowe lub przeciągnij.",NSMakeRect(width-pad-footerWidth,footer+4,footerWidth,20),12,muted,NO,NSTextAlignmentRight);
}
- (NSDictionary *)hitAt:(NSPoint)point {
    for(NSDictionary *hit in [self.hits reverseObjectEnumerator]) if(NSPointInRect(point,[hit[@"frame"] rectValue])) return hit;
    return nil;
}
- (void)refresh:(NSString *)message {
    self.selection=nil; self.hintMove=nil; self.hintIndex=0; self.status=message; [self.game save]; [self syncTimer]; [self setNeedsDisplay:YES];
    if([self.game finished]) [self performSelector:@selector(showWin) withObject:nil afterDelay:.1];
}
- (BOOL)move:(NSDictionary *)from to:(NSDictionary *)to {
    if(![self.game canMove:from to:to]) return NO;
    NSDictionary *c=[self.game pile:from][[from[@"index"] integerValue]]; NSString *name=[PFGame cardName:c];
    [self.game remember]; [self.game move:from to:to]; [self refresh:[NSString stringWithFormat:@"%@ — karta przeniesiona.",name]]; return YES;
}
- (void)drawStock {
    if(self.dialogOpen || self.finishTimer || [self.game gameKind]!=0 || (![self.game.state[@"stock"] count] && ![self.game.state[@"waste"] count])) return;
    BOOL redeal=![self.game.state[@"stock"] count]; [self.game remember]; [self.game draw];
    [self refresh:redeal?@"Talia przełożona. Kolejna szansa.":[NSString stringWithFormat:@"%@ na stosie odkrytym.",[PFGame cardName:[self.game.state[@"waste"] lastObject]]]];
}
- (void)mouseDown:(NSEvent *)event {
    if(self.finishTimer || self.dialogOpen) return;
    [[self window] makeFirstResponder:self];
    NSPoint p=[self convertPoint:event.locationInWindow fromView:nil];CGFloat pad=self.bounds.size.width<900?24:36;
    if([self.game gameKind]>=2 && NSPointInRect(p,NSMakeRect(pad+310,76,43,48))) { [self nose:nil];return; }
    self.dragStart=[self convertPoint:event.locationInWindow fromView:nil]; self.dragPoint=self.dragStart; self.pressed=[self hitAt:self.dragStart]; self.dragging=NO;
}
- (void)mouseDragged:(NSEvent *)event {
    if([self.game gameKind]>=2) return;
    if(!self.pressed[@"card"] || ![self.game canSelect:self.pressed[@"ref"]]) return;
    NSDictionary *ref=self.pressed[@"ref"]; if(![ref[@"kind"] isEqualToString:@"tableau"] && [ref[@"index"] integerValue]!=(NSInteger)[[self.game pile:ref] count]-1) return;
    self.dragPoint=[self convertPoint:event.locationInWindow fromView:nil]; if(fabs(self.dragPoint.x-self.dragStart.x)+fabs(self.dragPoint.y-self.dragStart.y)>6) { self.dragging=YES; [self setNeedsDisplay:YES]; }
}
- (void)mouseUp:(NSEvent *)event {
    if(!self.pressed || self.finishTimer || self.dialogOpen) return;
    NSPoint point=[self convertPoint:event.locationInWindow fromView:nil]; NSDictionary *target=[self hitAt:point], *ref=self.pressed[@"ref"];
    if([self.game gameKind]>=2) { if([self matches:ref other:target[@"ref"] sequence:NO]) [self mahjongClick:target doubleClick:event.clickCount>=2];self.pressed=nil;return; }
    if(self.dragging) { self.dragging=NO; if(![self move:ref to:target[@"ref"]]) { self.status=[self.game isFreeCell]?@"Układaj naprzemiennie. Dłuższy ciąg wymaga wolnych komórek lub kolumn.":@"Układaj malejąco, na przemian czerwone i zielone."; [self setNeedsDisplay:YES]; } self.pressed=nil; return; }
    if(!target || ![self matches:ref other:target[@"ref"] sequence:NO]) { self.pressed=nil; return; }
    if([ref[@"kind"] isEqualToString:@"stock"]) { [self drawStock]; self.pressed=nil; return; }
    NSDictionary *card=self.pressed[@"card"];
    if([event clickCount]>=2 && card && [card[@"up"] boolValue] && [self move:ref to:PFRef(@"foundation",[card[@"suit"] integerValue],-1)]) { self.pressed=nil; return; }
    if(self.selection && [self move:self.selection to:ref]) { self.pressed=nil; return; }
    self.hintMove=nil;
    if([self matches:ref other:self.selection sequence:NO]) { self.selection=nil; self.status=@"Wybór anulowany."; }
    else if(card && [self.game canSelect:ref]) {
        if(![ref[@"kind"] isEqualToString:@"tableau"] && [ref[@"index"] integerValue]!=(NSInteger)[[self.game pile:ref] count]-1) { self.pressed=nil; return; }
        self.selection=ref; self.status=[NSString stringWithFormat:@"%@ — wybierz miejsce docelowe.",[PFGame cardName:card]];
    } else { self.selection=nil; self.status=[self.game isFreeCell]?@"Przenoś pojedynczą kartę lub malejący ciąg w naprzemiennych kolorach.":@"Pustą kolumnę może rozpocząć tylko król."; }
    self.pressed=nil; [self setNeedsDisplay:YES];
}
- (void)keyDown:(NSEvent *)event {
    if(self.choosingGame) { if([event keyCode]==53) [self resumeGame:nil]; else [super keyDown:event]; return; }
    NSString *key=[[event charactersIgnoringModifiers] lowercaseString];
    if([key isEqual:@"d"]) [self drawStock]; else if([key isEqual:@"u"]) [self undo:nil]; else if([key isEqual:@"h"]) [self nose:nil];
    else if([event keyCode]==53) { self.selection=nil; self.hintMove=nil; self.status=@"Wybór anulowany."; [self setNeedsDisplay:YES]; }
    else [super keyDown:event];
}
- (void)undo:(id)sender { if(!self.dialogOpen && !self.finishTimer && [self.game undo]) { [self.computerTimer invalidate];self.computerTimer=nil;[self refresh:@"Ostatni ruch cofnięty."]; } }
- (void)hint:(id)sender {
    if(self.dialogOpen || self.finishTimer) return; self.selection=nil;
    if([self.game gameKind]>=2) { [self mahjongHint];return; }
    NSArray *hints=[self.game hints];
    if([hints count]) { self.hintMove=hints[self.hintIndex++%[hints count]]; NSDictionary *s=self.hintMove[@"source"], *d=self.hintMove[@"destination"]; NSString *name=[PFGame cardName:[self.game pile:s][[s[@"index"] integerValue]]]; self.status=[d[@"kind"] isEqualToString:@"foundation"]?[NSString stringWithFormat:@"Spróbuj przenieść: %@ na stos końcowy.",name]:[d[@"kind"] isEqual:@"cell"]?[NSString stringWithFormat:@"Spróbuj przenieść: %@ do wolnej komórki %ld.",name,(long)[d[@"pile"] integerValue]+1]:[NSString stringWithFormat:@"Spróbuj przenieść: %@ do kolumny %ld.",name,(long)[d[@"pile"] integerValue]+1]; }
    else { self.hintMove=nil; self.status=[self.game isFreeCell]?@"Brak podpowiedzi. Cofnij ruch lub rozpocznij nowe rozdanie.":[self.game.state[@"stock"] count]?@"Dobierz karty z talii — może pojawi się nowy ruch.":@"Przełóż talię, cofnij ruch lub rozpocznij nowe rozdanie."; }
    [self setNeedsDisplay:YES];
}
- (NSInteger)runAlert:(NSAlert *)alert { self.dialogOpen=YES; [self syncTimer]; NSInteger result=[alert runModal]; self.dialogOpen=self.choosingGame; [self syncTimer]; return result; }
- (BOOL)extraIsOpen { return self.timeMachineView || self.bendView || self.secretView || self.asmParadeActive; }
- (void)newGame:(id)sender {
    if(self.finishTimer || [self extraIsOpen]) return;
    self.chosenMode=[self.game gameKind]; self.chosenDifficulty=[self.game.state[@"difficulty"] integerValue];
    self.choosingGame=YES; self.dialogOpen=YES; self.selection=nil; self.hintMove=nil; self.pressed=nil; self.dragging=NO;
    [self.game save]; [self syncTimer]; [self updateChoices]; [[self window] makeFirstResponder:self];
}
- (void)resumeGame:(id)sender {
    self.choosingGame=NO; self.dialogOpen=NO; [self syncTimer]; [self setNeedsDisplay:YES]; [[self window] makeFirstResponder:self];
}
- (void)startChosenGame:(id)sender {
    if(!self.choosingGame) return;
    if(self.chosenMode==3) [self.game newMahjongTableDifficulty:self.chosenDifficulty];
    else if(self.chosenMode==2) [self.game newMahjongSoloDifficulty:self.chosenDifficulty];
    else if(self.chosenMode==1) [self.game newFreeCellDifficulty:self.chosenDifficulty]; else [self.game newGameDifficulty:self.chosenDifficulty];
    [self resumeGame:nil];
    [self refresh:[self.game isMahjongTable]?self.game.state[@"message"]:[self.game isMahjongSolo]?@"Znajdź dwie takie same, wolne płytki.":[self.game isFreeCell]?@"FreeCell. Wolne komórki pomogą Ci uporządkować karty.":@"Nowe rozdanie. Masz czas."];
}
- (void)help:(id)sender {
    if([self extraIsOpen]) return;
    NSAlert *alert=[[[NSAlert alloc] init] autorelease]; [alert setMessageText:@"Pasjans Fortel — jak grać"];
    if([self.game gameKind]>=2) {
        [alert setMessageText:[self.game isMahjongSolo]?@"Mahjong solo — jak grać":@"Mahjong dla 4 graczy — zasady domowe"];
        [alert setInformativeText:[self.game isMahjongSolo]?@"Usuń wszystkie płytki, dobierając identyczne pary. Płytka jest wolna, gdy nic jej nie przykrywa i ma odsłonięty lewy albo prawy bok.\n\nŁatwy: Ogród, 48 płytek i jedna warstwa.\nStandardowy: Pawilon, 96 płytek i dwie warstwy.\nTrudny: Pałac, 144 płytki i trzy warstwy.\n\nKażde nowe rozdanie ma rozwiązanie. Własny wybór par może je zablokować. Użyj Cofnij, Podpowiedź lub Potasuj płytki. Tasowanie zachowuje pozostałe płytki; jeśli układu nie da się odblokować, cofnij ruch.\n\nPortret Fortela jest jedną z par. H — podpowiedź, U lub ⌘Z — cofnij, Esc — anuluj wybór.":@"Grasz przeciw trzem komputerowym rywalom. Zestaw zawiera 136 płytek. Wygrywa ręka z 4 układami i parą.\n\nChow: 3 kolejne liczby jednego rodzaju.\nPung: 3 identyczne płytki.\nKong: 4 identyczne płytki + dobranie zastępcze.\n\nW swojej turze dobierasz, potem odrzucasz płytkę. Kliknij ją i Odrzuć lub kliknij dwukrotnie. Odrzut możesz przejąć na Pung, Kong lub wygraną; Chow tylko od poprzedniego gracza.\n\nPierwszeństwo: Mahjong, Pung/Kong, Chow. Remis rozstrzyga kolejność tur. Wariant domowy: bez kwiatów, punktów fan, specjalnych rąk i dokładania do odkrytego Punga. Kong dobiera z końca zwykłego muru.\n\nPoziom zmienia siłę rywali. Gdy mur się skończy, jest remis. H podpowiada odrzut; Cofnij wraca przed Twój ostatni ruch, razem z ruchami rywali."];
        [alert addButtonWithTitle:@"Zagrajmy"];[alert addButtonWithTitle:@"Przywróć Wi-Fi"];
        if([self runAlert:alert]==NSAlertSecondButtonReturn) [self routerRecovery:nil];return;
    }
    if([self.game isFreeCell]) {
        [alert setMessageText:@"FreeCell — jak grać"];
        [alert setInformativeText:@"Zbieraj kolory po prawej od asa do króla. Wszystkie karty są odkryte w ośmiu kolumnach.\n\nUkładaj malejąco, na przemian czerwone i zielone. Pustą kolumnę może rozpocząć dowolna karta. Każda wolna komórka mieści jedną kartę.\n\nPoziomy: Łatwy — 6 komórek, Standardowy — 4, Trudny — 2. Dłuższy ciąg wymaga wolnych komórek lub pustych kolumn pomocniczych.\n\nKliknij kartę i cel lub przeciągnij. Dwukrotne kliknięcie zbiera kartę na stos końcowy.\n\nA — as, J — walet, Q — dama, K — król.\nH — podpowiedź, U lub ⌘Z — cofnij, Esc — anuluj.\n\nWybierz grę pozwala zmienić pasjans i poziom. Postęp zapisuje się automatycznie."];
        [alert addButtonWithTitle:@"Zagrajmy"];[alert addButtonWithTitle:@"Przywróć Wi-Fi"];
        if([self runAlert:alert]==NSAlertSecondButtonReturn) [self routerRecovery:nil];return;
    }
    [alert setInformativeText:@"Zbierz cztery kolory na górnych stosach, od asa do króla.\n\nW siedmiu kolumnach układaj karty malejąco, na przemian czerwone i zielone. Na przykład czerwona 6 pasuje na zieloną 7. Pustą kolumnę zaczynaj królem.\n\nKliknij kartę i miejsce docelowe lub przeciągnij kartę albo cały ciąg. Dwukrotne kliknięcie przenosi kartę na stos końcowy, jeśli to możliwe. Klikaj talię, by dobierać karty. Gdy się skończy, przełóż ją.\n\nPoziomy: Łatwy ma mniej zakrytych kart. Standardowy to klasyczne rozdanie po jednej karcie. Trudny: dobieranie po trzy.\n\nA — as, J — walet, Q — dama, K — król.\nD — dobierz, H — podpowiedź, U lub ⌘Z — cofnij. Esc — anuluj wybór.\n\nGra zapisuje się automatycznie. Cofanie pamięta ostatnie 100 ruchów. Nie każde rozdanie można wygrać."]; [alert addButtonWithTitle:@"Zagrajmy"];[alert addButtonWithTitle:@"Przywróć Wi-Fi"];
    if([self runAlert:alert]==NSAlertSecondButtonReturn) [self routerRecovery:nil];
}
- (void)showWin {
    if(self.dialogOpen || ![self.game finished]) return;
    if([self.game won]) [self playSecret:NO desktop:[[NSUserDefaults standardUserDefaults] boolForKey:@"FortelDesktopParade"]];
    else [self showWinResult];
}
- (void)showWinResult {
    if(![self.game finished] || self.dialogOpen) return;
    NSString *summary=[self.game isMahjongTable]?self.game.state[@"message"]:[self.game isMahjongSolo]?@"Wszystkie pary zostały zebrane.":@"Wszystkie 52 karty są na swoim miejscu.";
    NSAlert *alert=[[[NSAlert alloc] init] autorelease]; [alert setMessageText:[self.game won]?@"Piękna wygrana!":@"Koniec rozdania"]; [alert setInformativeText:[NSString stringWithFormat:@"%@\nRuchy: %@     Czas: %@",summary,self.game.state[@"moves"],[self timeText]]]; [alert addButtonWithTitle:@"Zagraj jeszcze raz"]; [alert addButtonWithTitle:@"Obejrzyj stół"]; if([self runAlert:alert]==NSAlertFirstButtonReturn) [self newGame:nil];
}
- (void)finish:(id)sender {
    if([self.game isMahjongSolo] && !self.dialogOpen) { [self mahjongShuffle];return; }
    if(self.dialogOpen || self.finishTimer || ![self.game canFinish]) return; [self.game remember]; self.selection=nil;
    self.finishTimer=[NSTimer scheduledTimerWithTimeInterval:.09 target:self selector:@selector(finishStep:) userInfo:nil repeats:YES]; [self syncTimer]; [self setNeedsDisplay:YES];
}
- (void)finishStep:(NSTimer *)timer {
    BOOL moved=NO; for(NSDictionary *h in [self.game hints]) if([h[@"destination"][@"kind"] isEqualToString:@"foundation"]) { [self.game move:h[@"source"] to:h[@"destination"]]; moved=YES; break; }
    if(!moved || [self.game won]) { [self.finishTimer invalidate]; self.finishTimer=nil; [self refresh:[self.game won]?@"Każda karta na swoim miejscu.":@"Pozostałe karty wymagają jeszcze ułożenia."]; }
    else { [self.game save]; [self setNeedsDisplay:YES]; }
}
- (void)tick:(NSTimer *)timer {
    self.game.state[@"elapsed"]=@([self.game.state[@"elapsed"] integerValue]+1);
    // Invalidate only the clock.
    PFBoardLayout layout=self.boardLayout;
    [self setNeedsDisplayInRect:NSMakeRect(self.bounds.size.width-layout.padding-292,layout.clockY-2,96,43)];
    if([self.game.state[@"elapsed"] integerValue]%10==0) [self.game save];
}
- (void)syncTimer {
    if(self.bendView && (!self.active || self.window.miniaturized)) [self cancelBend];
    if((self.secretView || self.asmParadeActive) && (!self.active || self.window.miniaturized)) [self cancelSecret];
    BOOL foreground=self.active && !self.dialogOpen && !self.window.miniaturized;
    BOOL run=foreground && [self.game.state[@"started"] boolValue] && ![self.game finished];
    if(run && !self.clockTimer) { self.clockTimer=[NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(tick:) userInfo:nil repeats:YES]; [self.clockTimer setTolerance:.2]; }
    else if(!run && self.clockTimer) { [self.clockTimer invalidate]; self.clockTimer=nil; }
    BOOL computer=foreground && [self.game isMahjongTable] && PFMJNeedsComputer(self.game.state);
    if(computer && !self.computerTimer) self.computerTimer=[NSTimer scheduledTimerWithTimeInterval:.5 target:self selector:@selector(mahjongComputerStep:) userInfo:nil repeats:NO];
    else if(!computer && self.computerTimer) { [self.computerTimer invalidate];self.computerTimer=nil; }
}
- (void)shutdown { self.assemblyClosed=YES;[self closeTimeMachine];[self cancelBend];[self cancelSecret]; [self.clockTimer invalidate]; self.clockTimer=nil; [self.finishTimer invalidate]; self.finishTimer=nil; [self.computerTimer invalidate];self.computerTimer=nil;[NSObject cancelPreviousPerformRequestsWithTarget:self]; [self.game save]; }
- (void)dealloc { [self shutdown]; [_game release]; [_cardBack release]; [_cardPhoto release]; [_hits release]; [_selection release]; [_hintMove release]; [_pressed release]; [_status release]; [_undoButton release]; [_hintButton release]; [_dealButton release]; [_helpButton release];[_extrasButton release]; [_finishButton release]; [_gameChoices release]; [_difficultyChoices release]; [_startButton release]; [_resumeButton release];[_mahjongButtons release];[_mahjongOptions release]; [super dealloc]; }
@end
