#import <Cocoa/Cocoa.h>
#import "TableView.h"
@interface PFDelegate : NSObject <NSApplicationDelegate, NSWindowDelegate>
@property(retain) NSWindow *window;
@property(retain) PFTableView *table;
@end
@implementation PFDelegate
- (NSMenuItem *)item:(NSString *)title action:(SEL)action key:(NSString *)key target:(id)target {
    NSMenuItem *item=[[[NSMenuItem alloc] initWithTitle:title action:action keyEquivalent:key] autorelease]; [item setTarget:target]; return item;
}
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    NSRect screen=[[NSScreen mainScreen] visibleFrame]; CGFloat width=MIN(1140,screen.size.width-50), height=MIN(820,screen.size.height-50);
    self.window=[[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,width,height) styleMask:(NSTitledWindowMask|NSClosableWindowMask|NSMiniaturizableWindowMask|NSResizableWindowMask) backing:NSBackingStoreBuffered defer:NO] autorelease];
    [self.window setTitle:@"Pasjans Fortel Assembly"]; [self.window setContentMinSize:NSMakeSize(760,540)]; [self.window setCollectionBehavior:NSWindowCollectionBehaviorFullScreenPrimary]; [self.window setFrameAutosaveName:@"FortelNativeWindow"]; [self.window setDelegate:self]; [self.window center]; [self.window setReleasedWhenClosed:NO];
    self.table=[[[PFTableView alloc] initWithFrame:[[self.window contentView] bounds]] autorelease];
    [self.table setAutoresizingMask:NSViewWidthSizable|NSViewHeightSizable];
    [[self.window contentView] addSubview:self.table];
    NSMenu *bar=[[[NSMenu alloc] init] autorelease];
    NSMenuItem *appItem=[[[NSMenuItem alloc] init] autorelease]; [bar addItem:appItem]; NSMenu *appMenu=[[[NSMenu alloc] initWithTitle:@"Pasjans Fortel"] autorelease];
    [appMenu addItem:[self item:@"O grze Pasjans Fortel" action:@selector(about:) key:@"" target:self]]; [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItem:[self item:@"Ukryj Pasjans Fortel" action:@selector(hide:) key:@"h" target:NSApp]]; [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItem:[self item:@"Zakończ Pasjans Fortel" action:@selector(terminate:) key:@"q" target:NSApp]]; [appItem setSubmenu:appMenu];
    NSMenuItem *gameItem=[[[NSMenuItem alloc] init] autorelease]; [bar addItem:gameItem]; NSMenu *gameMenu=[[[NSMenu alloc] initWithTitle:@"Gra"] autorelease];
    [gameMenu addItem:[self item:@"Wybierz grę…" action:@selector(newGame:) key:@"n" target:self.table]]; [gameMenu addItem:[self item:@"Cofnij ruch" action:@selector(undo:) key:@"z" target:self.table]]; [gameMenu addItem:[self item:@"Podpowiedź" action:@selector(nose:) key:@"j" target:self.table]]; [gameMenu addItem:[self item:@"Jak grać" action:@selector(help:) key:@"?" target:self.table]]; [gameMenu addItem:[NSMenuItem separatorItem]];
    NSMenuItem *race=[self item:@"Wyścig CPU…" action:@selector(cpuRace:) key:@"r" target:self.table];[race setKeyEquivalentModifierMask:NSCommandKeyMask|NSAlternateKeyMask];[gameMenu addItem:race];
    [gameMenu addItem:[self item:@"Wnętrze CPU Fortela…" action:@selector(cpuMicroscope:) key:@"i" target:self.table]];
    [gameMenu addItem:[self item:@"Sekret Fortela — podgląd" action:@selector(secretPreview:) key:@"" target:self.table]];
    [gameMenu addItem:[self item:@"Ucieczka Fortela — ustawienia…" action:@selector(escapeSettings:) key:@"" target:self.table]];
    [gameMenu addItem:[self item:@"Fortel wygina pulpit…" action:@selector(bendDesktop:) key:@"" target:self.table]];
    [gameMenu addItem:[self item:@"Wehikuł czasu…" action:@selector(timeMachine:) key:@"t" target:self.table]];
    [gameMenu addItem:[self item:@"Przywróć Wi-Fi — pomoc…" action:@selector(routerRecovery:) key:@"" target:self.table]];
    [gameItem setSubmenu:gameMenu];
    NSMenuItem *windowItem=[[[NSMenuItem alloc] init] autorelease]; [bar addItem:windowItem]; NSMenu *windowMenu=[[[NSMenu alloc] initWithTitle:@"Okno"] autorelease];
    [windowMenu addItemWithTitle:@"Minimalizuj" action:@selector(performMiniaturize:) keyEquivalent:@"m"]; [windowMenu addItemWithTitle:@"Powiększ" action:@selector(performZoom:) keyEquivalent:@""]; [windowItem setSubmenu:windowMenu]; [NSApp setWindowsMenu:windowMenu]; [NSApp setMainMenu:bar];
    [self.window makeKeyAndOrderFront:nil]; [self.window makeFirstResponder:self.table]; [NSApp activateIgnoringOtherApps:YES]; [self.table syncTimer];
}
- (void)about:(id)sender {
    [NSApp orderFrontStandardAboutPanelWithOptions:@{@"ApplicationName":@"Pasjans Fortel",@"ApplicationVersion":@"1.6 Assembly",@"Copyright":@"Pasjans, FreeCell i dwa warianty Mahjong dla OS X Yosemite 10.10 i nowszych.\nDziała bez internetu. Objective-C + AppKit."}];
}
- (void)applicationDidBecomeActive:(NSNotification *)notification { self.table.active=YES; [self.table syncTimer]; }
- (void)applicationDidResignActive:(NSNotification *)notification { self.table.active=NO; [self.table syncTimer]; [self.table.game save]; }
- (void)windowDidMiniaturize:(NSNotification *)notification { [self.table syncTimer]; [self.table.game save]; }
- (void)windowDidDeminiaturize:(NSNotification *)notification { [self.table syncTimer]; }
- (void)applicationWillTerminate:(NSNotification *)notification { [self.table shutdown]; }
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender { return YES; }
- (void)dealloc { [_table release]; [_window release]; [super dealloc]; }
@end
int main(int argc,const char *argv[]) {
    @autoreleasepool {
        NSApplication *app=[NSApplication sharedApplication]; [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        PFDelegate *delegate=[[PFDelegate alloc] init]; [app setDelegate:delegate]; [app run]; [app setDelegate:nil]; [delegate release];
    }
    return 0;
}
