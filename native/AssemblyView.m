#import "TableView.h"
#import "MahjongDraw.h"
#import "Nose.h"
#import "Kernels.h"
#import "Parade.h"
#include <math.h>
#include <string.h>

static NSColor *AGold(void) { return [NSColor colorWithCalibratedRed:.86 green:.73 blue:.48 alpha:1]; }
static void AText(NSString *text,NSRect box,CGFloat size,BOOL mono) {
    NSFont *font=[NSFont fontWithName:mono?@"Menlo":@"Georgia" size:size]?:[NSFont systemFontOfSize:size];
    [text drawInRect:box withAttributes:@{NSFontAttributeName:font,NSForegroundColorAttributeName:[NSColor colorWithCalibratedWhite:.93 alpha:1]}];
}
@interface PFSecretView : NSView
@property(assign) PFTableView *owner;
@property(retain) NSTimer *timer;
@property(retain) NSBitmapImageRep *source;
@property(retain) NSBitmapImageRep *pixels;
@property NSUInteger frameIndex;
@property NSUInteger cachedBlock;
@property NSTimeInterval startedAt;
@property BOOL preview;
- (void)stop;
- (void)start;
@end
@implementation PFSecretView
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }
- (id)initWithFrame:(NSRect)frame {
    if((self=[super initWithFrame:frame])) {
        self.source=[[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:256 pixelsHigh:256 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:1024 bitsPerPixel:32] autorelease];
        self.pixels=[[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:256 pixelsHigh:256 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:1024 bitsPerPixel:32] autorelease];
        NSButton *stop=[[[NSButton alloc] initWithFrame:NSMakeRect(16,14,170,28)] autorelease];stop.title=@"Zakończ animację · Esc";stop.target=self;stop.action=@selector(finish:);[self addSubview:stop];
    } return self;
}
- (void)start {
    [NSGraphicsContext saveGraphicsState];[NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:self.source]];
    [self.owner.cardPhoto drawInRect:NSMakeRect(0,0,256,256) fromRect:NSZeroRect operation:NSCompositeCopy fraction:1];
    [NSGraphicsContext restoreGraphicsState];self.frameIndex=0;self.cachedBlock=0;self.startedAt=[NSProcessInfo processInfo].systemUptime;
    [self updatePixels];self.timer=[NSTimer scheduledTimerWithTimeInterval:1.0/24 target:self selector:@selector(step:) userInfo:nil repeats:YES];self.timer.tolerance=.008;
}
- (void)updatePixels {
    NSUInteger blocks[]={32,16,8,4,2,1},block=blocks[MIN(5,self.frameIndex/10)];
    if(block==self.cachedBlock) return;self.cachedBlock=block;
    uint32_t *src=(uint32_t *)self.source.bitmapData,*dst=(uint32_t *)self.pixels.bitmapData;
    if(block==1) memcpy(dst,src,256*256*4);
    else for(NSUInteger y=0;y<256;y+=block) for(NSUInteger x=0;x<256;x+=block) {
        uint32_t color=src[(y+block/2)*256+x+block/2];
        for(NSUInteger row=0;row<block;row++) PFFillPixels(dst+(y+row)*256+x,color,block);
    }
}
- (NSPoint)positionAt:(CGFloat)t { return NSMakePoint(self.bounds.size.width/2,self.bounds.size.height/2+24); }
- (NSPoint)tilePosition:(NSInteger)i time:(CGFloat)t {
    NSPoint p=[self positionAt:t];CGFloat angle=i*M_PI/4+t*M_PI*2,radius=MIN(185,self.bounds.size.height*.34);return NSMakePoint(p.x+cos(angle)*radius,p.y+sin(angle)*radius);
}
- (NSRect)sceneBounds {
    CGFloat t=self.frameIndex/239.0;NSPoint p=[self positionAt:t];NSRect r=NSMakeRect(p.x-115,p.y-135,230,275);
    for(NSInteger i=0;i<8;i++) { NSPoint tile=[self tilePosition:i time:t];r=NSUnionRect(r,NSMakeRect(tile.x-30,tile.y-39,60,78)); }
    return NSInsetRect(r,-12,-12);
}
- (void)advanceToFrame:(NSUInteger)frame {
    NSRect old=[self sceneBounds];self.frameIndex=frame;
    if(frame>=240) { [self finish:nil];return; }
    [self updatePixels];[self setNeedsDisplayInRect:NSUnionRect(old,[self sceneBounds])];
}
- (void)step:(NSTimer *)timer {
    NSTimeInterval elapsed=[NSProcessInfo processInfo].systemUptime-self.startedAt;
    [self advanceToFrame:(NSUInteger)MAX(0,floor(elapsed*24))];
}
- (void)stop { [self.timer invalidate];self.timer=nil; }
- (void)finish:(id)sender { [self retain];[self stop];[self.owner secretEnded:self];[self release]; }
- (void)keyDown:(NSEvent *)event { if(event.keyCode==53) [self finish:nil]; }
- (void)drawRect:(NSRect)rect {
    CGFloat t=self.frameIndex/239.0,w=self.bounds.size.width,h=self.bounds.size.height;
    [[NSColor colorWithCalibratedRed:.06 green:.20 blue:.17 alpha:1] setFill];NSRectFill(self.bounds);
    NSPoint center=[self positionAt:t];CGFloat width=MIN(210,h*.38),height=width*1.15;
    [NSGraphicsContext saveGraphicsState];
    CGFloat alpha=MIN(1,MIN(t/.035,(1-t)/.045));CGContextSetAlpha((CGContextRef)[NSGraphicsContext currentContext].graphicsPort,MAX(0,alpha));
    for(NSInteger i=7;i>=0;i--) {
        NSPoint p=[self tilePosition:i time:t];[NSGraphicsContext saveGraphicsState];NSAffineTransform *tr=[NSAffineTransform transform];[tr translateXBy:p.x yBy:p.y];[tr rotateByDegrees:sin(i+t*7)*12];[tr concat];
        if([self.owner.game gameKind]<2) PFDrawCelebrationCard(i%3==0?0:(i*2)%13+1,i%4,NSMakeRect(-19,-27,38,53),self.owner.cardBack,self.owner.cardPhoto);
        else PFMJDrawTile(i==0?35:(i*4)%34,NSMakeRect(-19,-27,38,53),NO,YES,self.owner.cardPhoto);
        [NSGraphicsContext restoreGraphicsState];
    }
    NSRect photo=NSMakeRect(center.x-width/2,center.y-height/2,width,height);
    NSBezierPath *frame=[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(photo,-9,-9) xRadius:21 yRadius:21];
    NSShadow *shadow=[[[NSShadow alloc] init] autorelease];shadow.shadowColor=[NSColor colorWithCalibratedWhite:0 alpha:.30];shadow.shadowBlurRadius=12;shadow.shadowOffset=NSMakeSize(0,-4);[shadow set];
    [[NSColor colorWithCalibratedRed:.97 green:.94 blue:.85 alpha:1] setFill];[frame fill];shadow.shadowColor=[NSColor clearColor];[shadow set];
    [AGold() setStroke];[frame setLineWidth:2];[frame stroke];
    [NSGraphicsContext saveGraphicsState];NSBezierPath *outline=[NSBezierPath bezierPathWithRoundedRect:photo xRadius:13 yRadius:13];[outline addClip];[self.pixels drawInRect:photo fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1 respectFlipped:YES hints:@{NSImageHintInterpolation:@(NSImageInterpolationNone)}];[NSGraphicsContext restoreGraphicsState];[AGold() setStroke];[outline setLineWidth:1];[outline stroke];
    NSRect plaque=NSMakeRect(center.x-55,NSMaxY(photo)-8,110,28);NSBezierPath *badge=[NSBezierPath bezierPathWithRoundedRect:plaque xRadius:14 yRadius:14];[[NSColor colorWithCalibratedRed:.07 green:.24 blue:.19 alpha:1] setFill];[badge fill];[AGold() setStroke];[badge stroke];
    NSDictionary *type=@{NSFontAttributeName:[NSFont fontWithName:@"Georgia-Bold" size:13]?:[NSFont boldSystemFontOfSize:13],NSForegroundColorAttributeName:AGold()};NSSize text=[@"F O R T E L" sizeWithAttributes:type];[@"F O R T E L" drawAtPoint:NSMakePoint(NSMidX(plaque)-text.width/2,NSMidY(plaque)-text.height/2) withAttributes:type];
    [NSGraphicsContext restoreGraphicsState];
    AText(@"Sekret Fortela",NSMakeRect(28,52,w-56,34),26,NO);
}
- (void)dealloc { [self stop];[_source release];[_pixels release];[super dealloc]; }
@end

@interface PFCPUView : NSView
@property(retain) NSDictionary *state;
@property NSUInteger tile;
@property NSUInteger step;
@property(retain) NSDictionary *trace;
@end
@implementation PFCPUView
- (BOOL)isFlipped { return YES; }
- (id)initWithFrame:(NSRect)rect {
    if((self=[super initWithFrame:rect])) {
        NSButton *next=[[[NSButton alloc] initWithFrame:NSMakeRect(12,362,144,28)] autorelease];next.title=@"Następny krok →";next.target=self;next.action=@selector(next:);[self addSubview:next];
        NSButton *tile=[[[NSButton alloc] initWithFrame:NSMakeRect(170,362,144,28)] autorelease];tile.title=@"Następna płytka";tile.target=self;tile.action=@selector(other:);[self addSubview:tile];
    }return self;
}
- (void)next:(id)sender { self.step=(self.step+1)%4;[self setNeedsDisplay:YES]; }
- (void)other:(id)sender { self.tile=(self.tile+1)%[self.state[@"tiles"] count];self.step=0;self.trace=PFCPUSnapshot(self.state,self.tile);[self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)rect {
    [[NSColor colorWithCalibratedRed:.06 green:.18 blue:.15 alpha:1] setFill];NSRectFill(self.bounds);
    if(!self.trace) self.trace=PFCPUSnapshot(self.state,self.tile);
    AText([NSString stringWithFormat:@"Płytka %lu · %@",(unsigned long)self.tile+1,PFMJTileName([self.trace[@"type"] integerValue])],NSMakeRect(12,12,570,26),17,NO);
    AText(@[@"1 / 4 · Co przykrywa płytkę?",@"2 / 4 · Co blokuje lewy bok?",@"3 / 4 · Co blokuje prawy bok?",@"4 / 4 · Czy można ją wybrać?"][self.step],NSMakeRect(12,47,570,26),18,NO);
    if(self.step<3) {
        NSDictionary *stage=self.trace[@"stages"][self.step];NSArray *regs=stage[@"registers"],*blocks=stage[@"blockers"],*present=stage[@"present"];
        AText(@"Każdy bit = jedna pozycja płytki. AND wykrywa blokady.",NSMakeRect(12,82,570,25),12,YES);
        for(NSUInteger i=0;i<3;i++) {
            CGFloat y=114+i*70;NSString *registerName=@[@"RAX",@"RCX",@"R8 "][i];
            AText([NSString stringWithFormat:@"%@  blokady %016llX  AND  stół %016llX",registerName,[blocks[i] unsignedLongLongValue],[present[i] unsignedLongLongValue]],NSMakeRect(12,y,580,22),11,YES);
            AText([NSString stringWithFormat:@"     wynik %016llX",[regs[i] unsignedLongLongValue]],NSMakeRect(12,y+23,580,22),14,YES);
            uint64_t bits=[regs[i] unsignedLongLongValue],occupied=[present[i] unsignedLongLongValue];
            for(NSUInteger bit=0;bit<64;bit++) {
                NSColor *color=(bits&(UINT64_C(1)<<bit))?AGold():(occupied&(UINT64_C(1)<<bit))?[NSColor colorWithCalibratedRed:.27 green:.58 blue:.44 alpha:1]:[NSColor colorWithCalibratedWhite:.18 alpha:1];
                [color setFill];NSRectFill(NSMakeRect(12+bit*8.4,y+49,6.8,7));
            }

        }
    } else {
        AText(@"Wolna = obecna AND brak płytki na górze\n        AND (wolny lewy bok OR wolny prawy bok)",NSMakeRect(12,104,570,64),13,YES);
        AText([self.trace[@"free"] boolValue]?@"WYNIK: można wybrać tę płytkę.":@"WYNIK: ta płytka nie jest wolna.",NSMakeRect(12,190,570,34),21,NO);
        AText(@"Para wymaga jeszcze drugiej wolnej płytki tego samego typu.",NSMakeRect(12,244,570,45),12,YES);
    }
#if defined(__x86_64__)
    AText(@"Wartości zapisane przez instrukcje naszej funkcji PFIntersectionAsm.",NSMakeRect(12,333,580,22),10,YES);
#else
    AText(@"ARM64: zgodny model C; rejestry opisują wariant Intel.",NSMakeRect(12,333,580,22),10,YES);
#endif
}
- (void)dealloc { [_state release];[_trace release];[super dealloc]; }
@end

@implementation PFTableView (AssemblyView)
- (void)routerRecovery:(id)sender {
    if([self extraIsOpen] || self.assemblyBusy) return;
    NSAlert *alert=[[[NSAlert alloc] init] autorelease];
    alert.messageText=@"Przywróć Wi-Fi · Archer MR200";
    alert.informativeText=@"Na routerze\nNaciśnij przycisk opisany Wi-Fi ON/OFF z tyłu routera. Zaczekaj, aż zapali się kontrolka Wi-Fi, i połącz Maca z siecią. Nie używaj WPS/RESET — ten przycisk może przywrócić ustawienia fabryczne.\n\nPrzez panel routera\nPodłącz Maca kablem Ethernet do portu LAN routera (może być potrzebna przejściówka). Otwórz panel, zaloguj się i przejdź do Basic / Podstawowe → Wireless / Sieć bezprzewodowa. Włącz sieci 2,4 GHz i 5 GHz, potem zapisz.\n\nPrzez wyłączoną sieć Wi-Fi gra nie wyśle polecenia włączenia. Ta pomoc działa bez internetu. Jeśli wcześniej ustawiono harmonogram w routerze, Wi-Fi wróci po zakończeniu przerwy.";
    [alert addButtonWithTitle:@"Gotowe"];
    [alert addButtonWithTitle:@"Otwórz panel routera"];
    if([self runAlert:alert]==NSAlertSecondButtonReturn)
        [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"http://192.168.1.1/"]];
}
- (void)showExtras:(id)sender {
    if([self extraIsOpen]) return;
    if((self.dialogOpen && !self.choosingGame) || self.assemblyBusy) return;
    NSAlert *a=[[[NSAlert alloc] init] autorelease];a.messageText=@"Dodatki Fortela";a.informativeText=@"Wybierz pokaz na pulpicie albo zajrzyj do środka procesora.";
    [a addButtonWithTitle:@"Ucieczka Fortela"];[a addButtonWithTitle:@"Fortel wygina pulpit"];[a addButtonWithTitle:@"Wehikuł czasu"];
    [a addButtonWithTitle:@"Wyścig CPU"];[a addButtonWithTitle:@"Wnętrze CPU"];[a addButtonWithTitle:@"Zamknij"];
    NSInteger result=[self runAlert:a]-NSAlertFirstButtonReturn;
    switch(result) {
        case 0:[self escapeSettings:nil];break;
        case 1:[self bendDesktop:nil];break;
        case 2:[self timeMachine:nil];break;
        case 3:[self cpuRace:nil];break;
        case 4:[self cpuMicroscope:nil];break;
    }
}
- (void)nose:(id)sender {
    if(self.dialogOpen || self.assemblyBusy || [self.game finished]) return;
    if(![self.game isMahjongSolo]) { [self hint:sender];return; }
    self.assemblyBusy=YES;self.status=@"Fortel szuka drogi…";[self setNeedsDisplay:YES];
    NSDictionary *snapshot=[PFGame snapshotOfState:self.game.state];NSInteger moves=[self.game.state[@"moves"] integerValue];id original=self.game.state;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW,0),^{ @autoreleasepool {
        NSDictionary *result=PFNoseSolo(snapshot);
        dispatch_async(dispatch_get_main_queue(),^{ self.assemblyBusy=NO;
            if(self.assemblyClosed || self.game.state!=original || [self.game.state[@"moves"] integerValue]!=moves) return;
            self.selection=nil;self.hintMove=result;
            self.status=result?[NSString stringWithFormat:@"Nos Fortela: ta para uwolni %lu płytek. %@",(unsigned long)[result[@"unlocked"] unsignedIntegerValue],[result[@"proven"] boolValue]?@"Dalsza droga do wygranej sprawdzona.":@"Obiecujący ruch; wygrana nie jest pewna."]:@"Fortel nie znalazł wolnej pary. Spróbuj Cofnij lub Potasuj.";
            [self setNeedsDisplay:YES];
        });
    }});
}
- (void)cpuRace:(id)sender {
    if([self extraIsOpen]) return;
    if((self.dialogOpen && !self.choosingGame) || self.assemblyBusy) return;
    NSAlert *choose=[[[NSAlert alloc] init] autorelease];choose.messageText=@"Wyścig CPU · wybierz zadanie";
    choose.informativeText=@"C i assembler sprawdzą te same zasady. Mniejszy czas wygrywa. To krótki test procesora — nie rozgrywka. Twoje rozdanie pozostanie bez zmian.";
    [choose addButtonWithTitle:@"Klasyczny pasjans"];[choose addButtonWithTitle:@"FreeCell"];[choose addButtonWithTitle:@"Mahjong solo"];[choose addButtonWithTitle:@"Anuluj"];
    NSInteger choice=[self runAlert:choose]-NSAlertFirstButtonReturn;if(choice<0 || choice>2) return;
    NSInteger difficulty=self.choosingGame?self.chosenDifficulty:[self.game.state[@"difficulty"] integerValue];
    self.assemblyBusy=YES;self.dialogOpen=YES;[self syncTimer];self.status=@"Wyścig CPU: te same dane, dwa wykonania…";[self setNeedsDisplay:YES];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW,0),^{ @autoreleasepool {
        NSString *result=choice==2?PFCPURace():PFCardCPURace(choice==1,difficulty);dispatch_async(dispatch_get_main_queue(),^{
            self.assemblyBusy=NO;self.dialogOpen=self.choosingGame;if(self.assemblyClosed) return;self.status=@"Wyścig CPU zakończony.";[self setNeedsDisplay:YES];
            NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.messageText=@"Wyścig CPU Fortela";alert.informativeText=result;[alert addButtonWithTitle:@"Gotowe"];[self runAlert:alert];[self syncTimer];
        });
    }});
}
- (void)cpuMicroscope:(id)sender {
    if([self extraIsOpen]) return;
    if((self.dialogOpen && !self.choosingGame) || self.assemblyBusy) return;
    PFCPUView *view=[[[PFCPUView alloc] initWithFrame:NSMakeRect(0,0,600,400)] autorelease];
    view.state=[self.game isMahjongSolo]?[PFGame snapshotOfState:self.game.state]:PFMJNewSolo(1);view.tile=[self.game isMahjongSolo] && self.selection?[self.selection[@"index"] unsignedIntegerValue]:0;
    NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.messageText=@"Wnętrze CPU Fortela";alert.informativeText=[self.game isMahjongSolo]?@"Migawka bieżącego układu. Przejdź przez cztery kroki.":@"Przykładowy układ Mahjong solo. Przejdź przez cztery kroki.";alert.accessoryView=view;
    [alert addButtonWithTitle:@"Zamknij"];[alert addButtonWithTitle:@"Wyścig CPU"];if([self runAlert:alert]==NSAlertSecondButtonReturn) [self cpuRace:nil];
}
- (void)secretPreview:(id)sender { if(![self extraIsOpen] && (!self.dialogOpen || self.choosingGame) && !self.assemblyBusy) [self playSecret:YES desktop:NO]; }
- (void)escapeSettings:(id)sender {
    if([self extraIsOpen]) return;
    if((self.dialogOpen && !self.choosingGame) || self.assemblyBusy) return;
    NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.messageText=@"Ucieczka Fortela";alert.informativeText=@"Po wygranej mozaika psa i płytki przejdą przez pulpit przez około 10 sekund, potem wrócą do gry. Esc kończy pokaz. Nie zmienia plików, tapety ani ustawień innych aplikacji. Nie wymaga uprawnień administratora.";
    NSButton *check=[[[NSButton alloc] initWithFrame:NSMakeRect(0,0,440,28)] autorelease];[check setButtonType:NSSwitchButton];check.title=@"Włącz paradę na pulpicie po wygranej";check.state=[[NSUserDefaults standardUserDefaults] boolForKey:@"FortelDesktopParade"]?NSOnState:NSOffState;alert.accessoryView=check;
    [alert addButtonWithTitle:@"Zapisz"];[alert addButtonWithTitle:@"Podgląd na pulpicie"];[alert addButtonWithTitle:@"Anuluj"];
    NSInteger result=[self runAlert:alert];if(result==NSAlertFirstButtonReturn) [[NSUserDefaults standardUserDefaults] setBool:check.state==NSOnState forKey:@"FortelDesktopParade"];
    if(result==NSAlertSecondButtonReturn) [self playSecret:YES desktop:YES];
}
- (void)playSecret:(BOOL)preview desktop:(BOOL)desktop {
    if(self.secretView || self.asmParadeActive || self.assemblyClosed) return;
    self.dialogOpen=YES;[self syncTimer];self.paradePreview=preview;
    if(desktop) {
#if defined(__x86_64__)
        self.asmParadeActive=YES;
        if(!PFParadeStart(self.window,self.cardPhoto,[self.game gameKind]>=2,self)) {
            self.asmParadeActive=NO;self.dialogOpen=self.choosingGame;self.status=@"Nie udało się uruchomić pokazu. Sprawdź kompletność aplikacji.";[self syncTimer];[self setNeedsDisplay:YES];
        }
#else
        self.dialogOpen=self.choosingGame;self.status=@"Parada wymaga wersji Intel x86-64.";[self syncTimer];[self setNeedsDisplay:YES];
#endif
        return;
    }
    PFSecretView *view=[[[PFSecretView alloc] initWithFrame:self.bounds] autorelease];view.owner=self;view.preview=preview;self.secretView=view;
    view.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;[self addSubview:view];[self.window makeFirstResponder:view];[view start];
}
- (void)assemblyParadeFinished {
    self.asmParadeActive=NO;self.dialogOpen=self.choosingGame;[self.window makeKeyAndOrderFront:nil];[self.window makeFirstResponder:self];[self syncTimer];[self setNeedsDisplay:YES];
    if(!self.paradePreview && self.active && !self.assemblyClosed) [self showWinResult];
}
- (void)cancelSecret {
#if defined(__x86_64__)
    if(self.asmParadeActive) { self.asmParadeActive=NO;PFParadeCancel();self.dialogOpen=self.choosingGame; }
#endif
    PFSecretView *view=(PFSecretView *)self.secretView;if(!view) return;[view stop];view.owner=nil;[view removeFromSuperview];self.secretView=nil;
    self.dialogOpen=self.choosingGame;
}
- (void)secretEnded:(NSView *)view {
    BOOL preview=[(PFSecretView *)view preview];[self cancelSecret];[self.window makeKeyAndOrderFront:nil];[self.window makeFirstResponder:self];[self syncTimer];[self setNeedsDisplay:YES];
    if(!preview && self.active && !self.assemblyClosed) [self showWinResult];
}
@end
