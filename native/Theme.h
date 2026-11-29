#import <Cocoa/Cocoa.h>

// Astro-inspired layout with Fortel's sage, forest-green and antique-gold palette.
// Reference: agacja/Astro, astro-charts/src/index.css and redesign/ui/.
static inline NSColor *PFHex(NSUInteger value) {
    return [NSColor colorWithCalibratedRed:((value>>16)&255)/255.0 green:((value>>8)&255)/255.0 blue:(value&255)/255.0 alpha:1];
}
static inline NSColor *PFPaper(void) { return PFHex(0xf0f4ed); }
static inline NSColor *PFVellum(void) { return PFHex(0xfbfdf7); }
static inline NSColor *PFInk(void) { return PFHex(0x173c2c); }
static inline NSColor *PFMuted(void) { return PFHex(0x587060); }
static inline NSColor *PFBrand(void) { return PFHex(0x2f6b4e); }
static inline NSColor *PFBrandSoft(void) { return PFHex(0xe2eddf); }
static inline NSColor *PFLine(void) { return PFHex(0xd6e2d0); }
static inline NSColor *PFNight(void) { return PFHex(0x102f25); }
static inline NSColor *PFNightInk(void) { return PFHex(0xf3f5e9); }
static inline NSColor *PFNightMuted(void) { return PFHex(0xa6bfa7); }
static inline NSColor *PFAccent(void) { return PFHex(0xd5bd7a); }
static inline NSColor *PFCardPaper(void) { return PFHex(0xf1f0df); }
static inline NSColor *PFCardGreen(void) { return PFHex(0x24523b); }
static inline NSColor *PFCardGold(void) { return PFHex(0xa48a51); }
static inline NSFont *PFDisplayFont(CGFloat size) {
    return [NSFont fontWithName:@"IowanOldStyle-Roman" size:size] ?: [NSFont fontWithName:@"Palatino-Roman" size:size] ?: [NSFont fontWithName:@"Georgia" size:size] ?: [NSFont systemFontOfSize:size];
}
static inline void PFRoundedPanel(NSRect rect, CGFloat radius, NSColor *fill, NSColor *stroke) {
    NSBezierPath *path=[NSBezierPath bezierPathWithRoundedRect:rect xRadius:radius yRadius:radius];
    [fill setFill]; [path fill];
    if(stroke) { [stroke setStroke]; [path setLineWidth:1]; [path stroke]; }
}
static inline void PFDrawTableSurface(NSRect bounds, CGFloat top, CGFloat bottom) {
    [PFPaper() setFill]; NSRectFill(bounds);
    NSRect table=NSMakeRect(12,top,bounds.size.width-24,MAX(0,bottom-top));
    PFRoundedPanel(table,24,PFNight(),nil);
}
