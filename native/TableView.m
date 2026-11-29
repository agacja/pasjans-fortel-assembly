#import "TableView.h"
#import "MahjongDraw.h"
static NSColor *C(CGFloat r,CGFloat g,CGFloat b,CGFloat a) { return [NSColor colorWithCalibratedRed:r green:g blue:b alpha:a]; }
static NSColor *Cream(void) { return C(.96,.94,.86,1); }
static NSColor *Gold(void) { return C(.88,.76,.52,1); }
static void Text(NSString *text, NSRect rect, CGFloat size, NSColor *color, BOOL serif, NSTextAlignment alignment) {
    NSFont *font=serif ? [NSFont fontWithName:@"Georgia" size:size] : [NSFont systemFontOfSize:size];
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
static void CourtHalf(NSInteger rank, NSColor *ink) {
    NSColor *gold=C(.74,.58,.35,1), *face=C(.95,.87,.71,1);
    PFPolygon(@[P(24,79),P(29,65),P(41,59),P(55,59),P(67,66),P(72,79)],ink,nil,0);
    Line(NSMakePoint(33,64),NSMakePoint(48,78),gold,3); Line(NSMakePoint(48,78),NSMakePoint(62,64),gold,3);
    Line(NSMakePoint(24,77),NSMakePoint(40,67),gold,2); Line(NSMakePoint(56,67),NSMakePoint(72,77),gold,2);
    PFPolygon(@[P(37,41),P(38,54),P(48,62),P(58,54),P(59,41)],face,gold,1);
    if(rank==13) PFPolygon(@[P(36,43),P(31,24),P(42,31),P(48,21),P(54,31),P(65,24),P(60,43)],gold,ink,1.2);
    else if(rank==12) { PFPolygon(@[P(34,43),P(32,29),P(41,34),P(48,24),P(55,34),P(64,29),P(62,43)],gold,nil,0); [ink setFill]; [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(45,23,6,6)] fill]; }
    else { PFPolygon(@[P(32,42),P(32,31),P(46,28),P(58,24),P(65,35),P(61,43)],ink,nil,0); PFPolygon(@[P(48,29),P(57,18),P(66,19),P(57,32)],gold,nil,0); }
    Line(NSMakePoint(40,46),NSMakePoint(44,46),ink,1.2); Line(NSMakePoint(52,46),NSMakePoint(56,46),ink,1.2);
    Line(NSMakePoint(48,46),NSMakePoint(46,53),ink,1); Line(NSMakePoint(46,53),NSMakePoint(50,53),ink,1); Line(NSMakePoint(44,57),NSMakePoint(52,57),ink,1);
}
// Beagle Deck faces: one PNG per card in Resources/beagle-deck (or a folder set by
// the sprite exporter). Missing art falls back to the vector faces below.
static NSString *PFCardArtDirectory=nil;
void PFSetCardArtDirectory(NSString *path) { [PFCardArtDirectory release]; PFCardArtDirectory=[path copy]; }
static NSImage *PFCardFaceImage(NSInteger rank, NSInteger suit) {
    static NSMutableDictionary *cache=nil;
    if(rank<1 || rank>13 || suit<0 || suit>3) return nil;
    if(!cache) cache=[[NSMutableDictionary alloc] init];
    NSArray *ranks=@[@"A",@"2",@"3",@"4",@"5",@"6",@"7",@"8",@"9",@"10",@"J",@"Q",@"K"], *suits=@[@"spades",@"hearts",@"diamonds",@"clubs"];
    NSString *folder=PFCardArtDirectory ?: [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"beagle-deck"];
    NSString *path=[folder stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@.png",ranks[rank-1],suits[suit]]];
    id image=cache[path];
    if(!image) { image=[[[NSImage alloc] initWithContentsOfFile:path] autorelease] ?: (id)[NSNull null]; cache[path]=image; }
    return image==[NSNull null] ? nil : image;
}
static void DrawCard(NSDictionary *card, NSRect rect, BOOL selected, CGFloat alpha, NSImage *cardBack, NSImage *cardPhoto) {
    [NSGraphicsContext saveGraphicsState]; CGContextRef context=(CGContextRef)[[NSGraphicsContext currentContext] graphicsPort]; CGContextSetAlpha(context,alpha);
    NSBezierPath *outline=[NSBezierPath bezierPathWithRoundedRect:rect xRadius:6 yRadius:6];
    NSShadow *shadow=[[[NSShadow alloc] init] autorelease]; [shadow setShadowColor:C(0,0,0,.24)]; [shadow setShadowOffset:NSMakeSize(0,-2)]; [shadow setShadowBlurRadius:3]; [shadow set];
    [C(.976,.953,.910,1) setFill]; [outline fill]; [shadow setShadowColor:[NSColor clearColor]]; [shadow set];
    [C(.85,.84,.77,1) setStroke]; [outline setLineWidth:.7]; [outline stroke];
    NSImage *faceArt=[card[@"up"] boolValue] ? PFCardFaceImage([card[@"rank"] integerValue],[card[@"suit"] integerValue]) : nil;
    if(faceArt) {
        [NSGraphicsContext saveGraphicsState]; [outline addClip];
        [faceArt drawInRect:rect fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1 respectFlipped:YES hints:@{NSImageHintInterpolation:@(NSImageInterpolationHigh)}];
        [NSGraphicsContext restoreGraphicsState];
        if(selected) { [Gold() setStroke]; [outline setLineWidth:3]; [outline stroke]; }
        [NSGraphicsContext restoreGraphicsState];
        return;
    }
    if(selected) { [Gold() setStroke]; [outline setLineWidth:3]; [outline stroke]; }
    if(![card[@"up"] boolValue]) [outline addClip];
    NSAffineTransform *transform=[NSAffineTransform transform]; [transform translateXBy:rect.origin.x yBy:rect.origin.y]; [transform scaleXBy:rect.size.width/112 yBy:rect.size.height/156]; [transform concat];
    if(![card[@"up"] boolValue]) {
        if(cardBack) {
            // The back artwork already carries the framed photograph.
            [cardBack drawInRect:NSMakeRect(0,0,112,156) fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1 respectFlipped:YES hints:@{NSImageHintInterpolation:@(NSImageInterpolationHigh)}];
        }
        else if(cardPhoto) {
            // Crop the shared photograph at draw time.
            NSRect oval=NSMakeRect(20.16,28.97,71.68,98.06);
            [NSGraphicsContext saveGraphicsState];
            [[NSBezierPath bezierPathWithOvalInRect:oval] addClip];
            NSSize size=cardPhoto.size;
            CGFloat scale=MAX(oval.size.width/size.width,oval.size.height/size.height);
            NSRect imageRect=NSMakeRect(NSMidX(oval)-size.width*scale/2,NSMidY(oval)-size.height*scale/2,size.width*scale,size.height*scale);
            [cardPhoto drawInRect:imageRect fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1 respectFlipped:YES hints:@{NSImageHintInterpolation:@(NSImageInterpolationHigh)}];
            [NSGraphicsContext restoreGraphicsState];
            [C(.69,.55,.34,1) setStroke]; NSBezierPath *ring=[NSBezierPath bezierPathWithOvalInRect:oval]; [ring setLineWidth:.45]; [ring stroke];
        }
    } else {
        NSInteger rank=[card[@"rank"] integerValue], suit=[card[@"suit"] integerValue]; NSColor *ink=PFRed(card)?C(.620,.200,.255,1):C(.227,.165,.125,1);
        NSString *r=rank==1?@"A":rank==11?@"J":rank==12?@"Q":rank==13?@"K":[NSString stringWithFormat:@"%ld",(long)rank];
        if(rank>10) {
            NSRect face=NSMakeRect(25,39,62,78); [C(.96,.93,.85,1) setFill]; NSRectFill(face); [C(.74,.58,.35,1) setStroke]; NSFrameRect(face);
            [NSGraphicsContext saveGraphicsState]; NSAffineTransform *t=[NSAffineTransform transform]; [t translateXBy:8 yBy:26]; [t scaleXBy:1 yBy:.65]; [t concat]; CourtHalf(rank,ink); [NSGraphicsContext restoreGraphicsState];
            [NSGraphicsContext saveGraphicsState]; t=[NSAffineTransform transform]; [t translateXBy:104 yBy:130]; [t rotateByDegrees:180]; [t scaleXBy:1 yBy:.65]; [t concat]; CourtHalf(rank,ink); [NSGraphicsContext restoreGraphicsState];
            Line(NSMakePoint(26,78),NSMakePoint(86,78),Gold(),1); Suit(suit,NSMakePoint(56,78),19,Gold());
        } else if(rank==1) {
            Line(NSMakePoint(40,47),NSMakePoint(56,35),Gold(),1); Line(NSMakePoint(56,35),NSMakePoint(72,47),Gold(),1);
            Line(NSMakePoint(40,109),NSMakePoint(56,121),Gold(),1); Line(NSMakePoint(56,121),NSMakePoint(72,109),Gold(),1); Suit(suit,NSMakePoint(56,78),45,ink);
        } else {
            NSMutableArray *points=[NSMutableArray array];
            if(rank==2) [points addObjectsFromArray:@[P(56,50),P(56,106)]];
            if(rank==3) [points addObjectsFromArray:@[P(56,48),P(56,78),P(56,108)]];
            if(rank>=4) [points addObjectsFromArray:@[P(36,50),P(76,50),P(36,106),P(76,106)]];
            if(rank==5) [points addObject:P(56,78)];
            if(rank>=6 && rank<=8) [points addObjectsFromArray:@[P(36,78),P(76,78)]];
            if(rank==7 || rank==8) [points addObject:P(56,60)]; if(rank==8) [points addObject:P(56,96)];
            if(rank>=9) [points addObjectsFromArray:@[P(36,69),P(76,69),P(36,87),P(76,87),P(56,rank==9?78:60)]];
            if(rank==10) [points addObject:P(56,96)];
            for(NSValue *point in points) { NSPoint p=[point pointValue]; [NSGraphicsContext saveGraphicsState]; if(p.y>78) { NSAffineTransform *t=[NSAffineTransform transform]; [t translateXBy:p.x yBy:p.y]; [t rotateByDegrees:180]; [t concat]; Suit(suit,NSZeroPoint,rank>=8?18:20,ink); } else Suit(suit,p,rank>=8?18:20,ink); [NSGraphicsContext restoreGraphicsState]; }
        }
        // Draw indices over the artwork.
        NSFont *rankFont=[NSFont fontWithName:@"Georgia-Bold" size:PFCardRankSize]?:[NSFont boldSystemFontOfSize:PFCardRankSize];
        NSDictionary *rankAttributes=@{NSFontAttributeName:rankFont,NSForegroundColorAttributeName:ink};
        NSSize rankSize=[r sizeWithAttributes:rankAttributes];
        for(NSInteger flip=0;flip<2;flip++) {
            [NSGraphicsContext saveGraphicsState];
            if(flip) { NSAffineTransform *t=[NSAffineTransform transform]; [t translateXBy:112 yBy:156]; [t rotateByDegrees:180]; [t concat]; }
            [r drawAtPoint:NSMakePoint(7,(PFCardIndexHeight-rankSize.height)/2) withAttributes:rankAttributes];
            Suit(suit,NSMakePoint(7+rankSize.width+10,18),15,ink);
            [NSGraphicsContext restoreGraphicsState];
        }
    }
    [NSGraphicsContext restoreGraphicsState];
}
void PFDrawCelebrationCard(NSInteger rank,NSInteger suit,NSRect rect,NSImage *back,NSImage *photo) {
    DrawCard(@{@"rank":@(rank),@"suit":@(suit),@"up":@(rank>0)},rect,NO,1,back,photo);
}
@interface PFButton : NSButton
@property BOOL primary;
@end
@implementation PFButton
- (void)drawRect:(NSRect)rect {
    // Astro Button: 12-point filled corners, 10-point text-button corners.
    NSRect box=NSInsetRect([self bounds],1,1); CGFloat radius=self.primary?12:10;
    NSBezierPath *path=[NSBezierPath bezierPathWithRoundedRect:box xRadius:radius yRadius:radius];
    if(self.primary) { [(self.highlighted?C(.98,.91,.75,1):C(.92,.84,.65,1)) setFill]; [path fill]; }
    else if(self.highlighted) { [C(1,1,1,.08) setFill]; [path fill]; }
    NSColor *color=self.primary?C(.09,.24,.19,1):C(.88,.92,.85,self.enabled?1:.35);
    Text(self.title,NSMakeRect(2,([self bounds].size.height-20)/2,[self bounds].size.width-4,22),14,color,NO,NSTextAlignmentCenter);
    if(self.window.firstResponder==self) { [Gold() setStroke]; [path setLineWidth:2]; [path stroke]; }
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
- (void)drawRect:(NSRect)dirtyRect {
    BOOL selected=self.state==NSOnState;
    NSRect box=NSInsetRect(self.bounds,2,2);
    CGFloat radius=self.artwork?12:10;
    NSBezierPath *outline=[NSBezierPath bezierPathWithRoundedRect:box xRadius:radius yRadius:radius];
    [(selected?C(.30,.44,.34,1):C(.12,.29,.25,1)) setFill]; [outline fill];
    [(selected?Gold():C(.65,.77,.66,.35)) setStroke]; [outline setLineWidth:selected?2:1]; [outline stroke];
    if(self.highlighted) { [C(1,1,1,.07) setFill]; [outline fill]; }
    CGFloat width=self.bounds.size.width, height=self.bounds.size.height;
    BOOL compact=height<105; CGFloat artWidth=compact?92:112, textWidth=width-(self.artwork?artWidth+18:36);
    Text(self.title,NSMakeRect(18,self.artwork?(compact?8:14):10,textWidth,30),self.artwork?(compact?19:21):18,Cream(),YES,NSTextAlignmentLeft);
    Text(self.detail?:@"",NSMakeRect(18,self.artwork?(compact?38:49):39,textWidth,19),12,C(.75,.83,.74,1),NO,NSTextAlignmentLeft);
    if(self.artwork) {
        Text(self.secondLine?:@"",NSMakeRect(18,compact?56:68,textWidth,19),12,C(.75,.83,.74,1),NO,NSTextAlignmentLeft);
        CGFloat cardWidth=compact?35:43,cardHeight=cardWidth*1.4,cardY=(height-cardHeight-12)/2;
        NSRect a=NSMakeRect(width-artWidth,cardY,cardWidth,cardHeight),b=NSMakeRect(width-artWidth+cardWidth*.65,cardY+12,cardWidth,cardHeight);
        if(self.artwork>=3) { PFMJDrawTile(self.artwork==3?0:27,a,NO,YES,self.cardPhoto);PFMJDrawTile(35,b,NO,YES,self.cardPhoto); }
        else {
            DrawCard(self.artwork==1?@{@"up":@NO}:@{@"up":@YES,@"rank":@7,@"suit":@0},a,NO,1,self.cardBack,self.cardPhoto);
            DrawCard(@{@"up":@YES,@"rank":self.artwork==1?@1:@6,@"suit":@1},b,NO,1,self.cardBack,self.cardPhoto);
        }
    }
    if(self.window.firstResponder==self) { [Gold() setStroke]; [outline setLineWidth:3]; [outline stroke]; }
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
        self.undoButton=[self button:@"↶  Cofnij" action:@selector(undo:) primary:NO]; self.hintButton=[self button:@"◇ Podpowiedź" action:@selector(hint:) primary:NO]; self.helpButton=[self button:@"?" action:@selector(help:) primary:NO]; self.dealButton=[self button:@"Wybierz grę" action:@selector(newGame:) primary:YES]; self.finishButton=[self button:@"Dokończ grę" action:@selector(finish:) primary:YES];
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
        self.active=YES; self.hintButton.title=@"Nos Fortela";self.hintButton.action=@selector(nose:);self.hintButton.toolTip=@"Nos Fortela — szuka obiecującego ruchu";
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
    CGFloat controlWidth=width<900?91:112, newX=width-layout.padding-110;
    // Preserve control centres; visible heights match Astro small (36) / medium (44).
    CGFloat controlY=layout.compact?12:22, controlHeight=layout.compact?38:46;
    [self.dealButton setFrame:NSMakeRect(newX,controlY,110,controlHeight)];
    [self.helpButton setFrame:NSMakeRect(newX-43,controlY,30,controlHeight)];
    [self.hintButton setFrame:NSMakeRect(newX-43-controlWidth,controlY,controlWidth,controlHeight)];
    [self.undoButton setFrame:NSMakeRect(newX-43-controlWidth-90,controlY,85,controlHeight)];
    [self.extrasButton setFrame:NSMakeRect(self.undoButton.frame.origin.x-88,controlY,82,controlHeight)];
    [self.undoButton setEnabled:[self.game.history count]>0 && !self.finishTimer]; [self.hintButton setEnabled:!self.finishTimer]; [self.dealButton setEnabled:!self.finishTimer];
    [self.finishButton setTitle:@"Dokończ grę"];[self.finishButton setFrame:NSMakeRect(width/2-65,layout.statusY-1,130,28)]; [self.finishButton setHidden:![self.game canFinish] || self.finishTimer!=nil];
}
- (void)setFrameSize:(NSSize)size { [super setFrameSize:size]; [self setNeedsDisplay:YES]; }
- (NSString *)timeText { NSInteger t=[self.game.state[@"elapsed"] integerValue]; return [NSString stringWithFormat:@"%ld:%02ld",(long)(t/60),(long)(t%60)]; }
- (void)updateChoices {
    NSArray *details=@[@[@"Mniej zakrytych kart",@"Dobieranie po jednej",@"Dobieranie po trzy"],@[@"6 wolnych komórek",@"4 wolne komórki",@"2 wolne komórki"],@[@"Ogród · 48 płytek",@"Pawilon · 96 płytek",@"Pałac · 144 płytki"],@[@"Spokojni rywale",@"Uważni rywale",@"Silni rywale"]][self.chosenMode];
    for(PFTileButton *tile in self.gameChoices) { [tile setState:tile.tag==self.chosenMode?NSOnState:NSOffState]; [tile setNeedsDisplay:YES]; }
    for(PFTileButton *tile in self.difficultyChoices) { tile.detail=details[tile.tag]; [tile setToolTip:tile.detail]; [tile setState:tile.tag==self.chosenDifficulty?NSOnState:NSOffState]; [tile setNeedsDisplay:YES]; }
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
- (void)drawChooser {
    [self pickerControls:YES];
    CGFloat width=self.bounds.size.width, height=self.bounds.size.height;
    CGFloat contentWidth=MIN(980,width-64), left=(width-contentWidth)/2, titleY=54;
    NSGradient *background=[[[NSGradient alloc] initWithStartingColor:C(.13,.32,.27,1) endingColor:C(.055,.20,.17,1)] autorelease]; [background drawInRect:self.bounds angle:90];
    Suit(0,NSMakePoint(left+12,32),23,Gold());
    Text(@"Pasjans Fortel",NSMakeRect(left+34,16,320,32),23,Cream(),YES,NSTextAlignmentLeft);
    Text(@"Wybierz grę",NSMakeRect(left,titleY,contentWidth,36),30,Cream(),YES,NSTextAlignmentLeft);
    Text(@"Dobra chwila. Karty i płytki z charakterem.",NSMakeRect(left,titleY+38,contentWidth,22),13,C(.74,.83,.74,1),NO,NSTextAlignmentLeft);
    CGFloat gameY=126, gameHeight=MIN(116,MAX(72,(height-390)/2)), gap=12, gameWidth=(contentWidth-gap)/2;
    for(NSButton *button in self.gameChoices) [button setFrame:NSMakeRect(left+(button.tag%2)*(gameWidth+gap),gameY+(button.tag/2)*(gameHeight+gap),gameWidth,gameHeight)];
    CGFloat levelY=gameY+2*gameHeight+gap+12, levelWidth=(contentWidth-2*gap)/3;
    Text(@"POZIOM TRUDNOŚCI",NSMakeRect(left,levelY,contentWidth,20),10,C(.74,.83,.74,1),NO,NSTextAlignmentLeft);
    for(NSButton *button in self.difficultyChoices) [button setFrame:NSMakeRect(left+button.tag*(levelWidth+gap),levelY+25,levelWidth,64)];
    Text(@"Rozpoczęcie nowej gry zastąpi bieżące rozdanie.",NSMakeRect(left,height-112,contentWidth,22),12,C(.74,.83,.74,1),NO,NSTextAlignmentLeft);
    Line(NSMakePoint(left,height-82),NSMakePoint(width-left,height-82),C(.8,.88,.76,.16),1);
    [self.resumeButton setFrame:NSMakeRect(left,height-71,155,46)];
    [self.startButton setFrame:NSMakeRect(width-left-174,height-71,174,46)];
    self.extrasButton.frame=NSMakeRect(width/2-58,height-71,116,46);
}
- (void)drawRect:(NSRect)dirtyRect {
    if(self.choosingGame) { [self drawChooser]; return; }
    [self pickerControls:NO];
    if([self.game gameKind]>=2) { [self drawMahjong:dirtyRect];return; }
    CGFloat width=self.bounds.size.width;
    PFBoardLayout layout=self.boardLayout;
    NSRect clockRect=NSMakeRect(width-layout.padding-292,layout.clockY-2,96,43);
    if(layout.cardWidth>0 && NSContainsRect(clockRect,dirtyRect)) {
        NSGradient *background=[[[NSGradient alloc] initWithStartingColor:C(.13,.32,.27,1) endingColor:C(.055,.20,.17,1)] autorelease];
        [background drawInRect:self.bounds angle:90];
        Text([self timeText],NSMakeRect(width-layout.padding-292,layout.clockY,94,39),23,Cream(),YES,NSTextAlignmentLeft);
        return;
    }
    [self layoutTable]; layout=self.boardLayout;
    CGFloat pad=layout.padding, left=layout.topLeft, step=self.cardWidth+layout.columnGap;
    BOOL freeCell=[self.game isFreeCell];
    NSInteger cellCount=[self.game.state[@"cells"] count];
    NSGradient *gradient=[[[NSGradient alloc] initWithStartingColor:C(.13,.32,.27,1) endingColor:C(.055,.20,.17,1)] autorelease]; [gradient drawInRect:self.bounds angle:90];
    NSColor *muted=C(.68,.78,.69,1);
    if(NSIntersectsRect(dirtyRect,NSMakeRect(0,0,width,layout.stockY))) {
        CGFloat brandY=layout.compact?8:21, lineY=layout.compact?62:91;
        Suit(0,NSMakePoint(pad+16,layout.compact?31:45),layout.compact?26:30,Gold());
        Text(@"Pasjans Fortel.",NSMakeRect(pad+44,brandY,300,42),layout.compact||width<900?28:34,Cream(),YES,NSTextAlignmentLeft);
        if(!layout.compact) Text(@"D O B R A  C H W I L A .  D O B R E  K A R T Y .",NSMakeRect(pad+46,62,290,14),8,muted,NO,NSTextAlignmentLeft);
        Line(NSMakePoint(pad,lineY),NSMakePoint(width-pad,lineY),C(.8,.88,.76,.16),1);
        Text([@[@"POZIOM: ŁATWY",@"POZIOM: STANDARDOWY",@"POZIOM: TRUDNY"] objectAtIndex:self.game.state[@"difficulty"]?[self.game.state[@"difficulty"] integerValue]:1],NSMakeRect(pad,layout.compact?72:112,260,17),10,muted,NO,NSTextAlignmentLeft);
        Text(freeCell?@"FreeCell — wolne komórki":@"Klasyczny pasjans",NSMakeRect(pad,layout.compact?91:133,300,layout.compact?26:31),layout.compact?20:23,Cream(),YES,NSTextAlignmentLeft);
        NSInteger collected=0; for(NSArray *p in self.game.state[@"foundations"]) collected+=[p count];
        NSArray *labels=@[@"CZAS",@"RUCHY",@"ZEBRANE"], *values=@[[self timeText],[self.game.state[@"moves"] stringValue],[NSString stringWithFormat:@"%ld / 52",(long)collected]];
        for(NSInteger i=0;i<3;i++) {
            CGFloat x=width-pad-292+i*100;
            Line(NSMakePoint(x-17,layout.clockY-15),NSMakePoint(x-17,layout.clockY+26),C(.8,.88,.76,.16),1);
            Text(labels[i],NSMakeRect(x,layout.clockY-17,92,16),10,muted,NO,NSTextAlignmentLeft);
            Text(values[i],NSMakeRect(x,layout.clockY,94,39),23,Cream(),YES,NSTextAlignmentLeft);
        }
    }
    CGFloat labelY=layout.stockY-22;
    if(freeCell) {
        NSInteger empty=0; for(NSArray *cell in self.game.state[@"cells"]) if(![cell count]) empty++;
        Text([NSString stringWithFormat:@"WOLNE KOMÓRKI · %ld / %ld",(long)empty,(long)cellCount],NSMakeRect(left,labelY,(cellCount-1)*step+self.cardWidth,17),10,muted,NO,NSTextAlignmentCenter);
    } else {
        Text([NSString stringWithFormat:@"TALIA · %lu",(unsigned long)[self.game.state[@"stock"] count]],NSMakeRect(left,labelY,self.cardWidth,17),10,muted,NO,NSTextAlignmentCenter);
        Text(@"ODKRYTE",NSMakeRect(left+step,labelY,self.cardWidth,17),10,muted,NO,NSTextAlignmentCenter);
    }
    Text(@"OD ASA DO KRÓLA",NSMakeRect(left+(freeCell?MAX(4,cellCount):3)*step,labelY,3*step+self.cardWidth,17),10,muted,NO,NSTextAlignmentCenter);
    for(NSDictionary *hit in self.hits) {
        NSRect rect=[hit[@"frame"] rectValue]; if(!NSIntersectsRect(NSInsetRect(rect,-5,-5),dirtyRect)) continue;
        NSDictionary *ref=hit[@"ref"], *card=hit[@"card"];
        BOOL selected=[self matches:ref other:self.selection sequence:YES];
        BOOL hinted=[self matches:ref other:self.hintMove[@"source"] sequence:NO] || (self.hintMove && [ref[@"kind"] isEqual:self.hintMove[@"destination"][@"kind"]] && [ref[@"pile"] isEqual:self.hintMove[@"destination"][@"pile"]]);
        if(card) { DrawCard(card,rect,selected||hinted,self.dragging && [self matches:ref other:self.pressed[@"ref"] sequence:YES]?.25:1,self.cardBack,self.cardPhoto); }
        else {
            NSBezierPath *slot=[NSBezierPath bezierPathWithRoundedRect:rect xRadius:6 yRadius:6]; [C(0,0,0,.025) setFill]; [slot fill]; [(hinted?Gold():C(.75,.84,.73,.25)) setStroke]; [slot setLineWidth:hinted?3:1];
            if([ref[@"kind"] isEqualToString:@"tableau"] || [ref[@"kind"] isEqual:@"cell"]) { CGFloat dash[]={4,4}; [slot setLineDash:dash count:2 phase:0]; } [slot stroke];
            if([ref[@"kind"] isEqualToString:@"foundation"]) Suit([ref[@"pile"] integerValue],NSMakePoint(NSMidX(rect),NSMidY(rect)),38,C(.8,.88,.76,.2));
            if([ref[@"kind"] isEqualToString:@"tableau"]) Text(freeCell?@"◇":@"K",NSMakeRect(rect.origin.x,NSMidY(rect)-18,rect.size.width,40),28,C(.8,.88,.76,.18),YES,NSTextAlignmentCenter);
            if([ref[@"kind"] isEqual:@"cell"]) Text(@"1 karta",NSMakeRect(rect.origin.x,NSMidY(rect)-12,rect.size.width,24),11,C(.8,.88,.76,.35),NO,NSTextAlignmentCenter);
            if([ref[@"kind"] isEqualToString:@"stock"] && [self.game.state[@"waste"] count]) { Text(@"↻",NSMakeRect(rect.origin.x,NSMidY(rect)-32,rect.size.width,40),35,muted,NO,NSTextAlignmentCenter); Text(@"PRZEŁÓŻ",NSMakeRect(rect.origin.x,NSMidY(rect)+13,rect.size.width,18),10,muted,NO,NSTextAlignmentCenter); }
        }
    }
    if(self.dragging) {
        CGFloat dx=self.dragPoint.x-self.dragStart.x,dy=self.dragPoint.y-self.dragStart.y;
        for(NSDictionary *hit in self.hits) if(hit[@"card"] && [self matches:hit[@"ref"] other:self.pressed[@"ref"] sequence:YES]) { NSRect rect=[hit[@"frame"] rectValue]; rect.origin.x+=dx; rect.origin.y+=dy; DrawCard(hit[@"card"],rect,YES,.95,self.cardBack,self.cardPhoto); }
    }
    if(self.finishButton.hidden) Text(self.status,NSMakeRect(pad,layout.statusY,width-2*pad,26),14,C(.77,.83,.73,1),NO,NSTextAlignmentCenter);
    CGFloat footer=layout.footerY;
    Line(NSMakePoint(pad,footer),NSMakePoint(width-pad,footer),C(.8,.88,.76,.16),1);
    CGFloat footerWidth=(width-2*pad)/2;
    Text(freeCell?[NSString stringWithFormat:@"WOLNE KOMÓRKI: %ld   /   8 KOLUMN",(long)cellCount]:[self.game.state[@"draw"] integerValue]==3?@"PO TRZY KARTY   /   DOWOLNA LICZBA PRZEŁOŻEŃ":@"PO JEDNEJ KARCIE   /   DOWOLNA LICZBA PRZEŁOŻEŃ",NSMakeRect(pad,footer+5,footerWidth,17),9,muted,NO,NSTextAlignmentLeft);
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
    if(self.dragging) { self.dragging=NO; if(![self move:ref to:target[@"ref"]]) { self.status=[self.game isFreeCell]?@"Układaj naprzemiennie. Dłuższy ciąg wymaga wolnych komórek lub kolumn.":@"Układaj malejąco, na przemian czerwone i czarne."; [self setNeedsDisplay:YES]; } self.pressed=nil; return; }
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
        [alert setInformativeText:@"Zbieraj kolory po prawej od asa do króla. Wszystkie karty są odkryte w ośmiu kolumnach.\n\nUkładaj malejąco, na przemian czerwone i czarne. Pustą kolumnę może rozpocząć dowolna karta. Każda wolna komórka mieści jedną kartę.\n\nPoziomy: Łatwy — 6 komórek, Standardowy — 4, Trudny — 2. Dłuższy ciąg wymaga wolnych komórek lub pustych kolumn pomocniczych.\n\nKliknij kartę i cel lub przeciągnij. Dwukrotne kliknięcie zbiera kartę na stos końcowy.\n\nA — as, J — walet, Q — dama, K — król.\nH — podpowiedź, U lub ⌘Z — cofnij, Esc — anuluj.\n\nWybierz grę pozwala zmienić pasjans i poziom. Postęp zapisuje się automatycznie."];
        [alert addButtonWithTitle:@"Zagrajmy"];[alert addButtonWithTitle:@"Przywróć Wi-Fi"];
        if([self runAlert:alert]==NSAlertSecondButtonReturn) [self routerRecovery:nil];return;
    }
    [alert setInformativeText:@"Zbierz cztery kolory na górnych stosach, od asa do króla.\n\nW siedmiu kolumnach układaj karty malejąco, na przemian czerwone i czarne. Na przykład czerwona 6 pasuje na czarną 7. Pustą kolumnę zaczynaj królem.\n\nKliknij kartę i miejsce docelowe lub przeciągnij kartę albo cały ciąg. Dwukrotne kliknięcie przenosi kartę na stos końcowy, jeśli to możliwe. Klikaj talię, by dobierać karty. Gdy się skończy, przełóż ją.\n\nPoziomy: Łatwy ma mniej zakrytych kart. Standardowy to klasyczne rozdanie po jednej karcie. Trudny: dobieranie po trzy.\n\nA — as, J — walet, Q — dama, K — król.\nD — dobierz, H — podpowiedź, U lub ⌘Z — cofnij. Esc — anuluj wybór.\n\nGra zapisuje się automatycznie. Cofanie pamięta ostatnie 100 ruchów. Nie każde rozdanie można wygrać."]; [alert addButtonWithTitle:@"Zagrajmy"];[alert addButtonWithTitle:@"Przywróć Wi-Fi"];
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
