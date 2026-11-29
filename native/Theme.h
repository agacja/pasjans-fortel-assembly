#import <Cocoa/Cocoa.h>

// Astro's paper / violet / night palette, drawn natively and available offline.
// Reference: agacja/Astro, astro-charts/src/index.css and redesign/ui/.
static inline NSColor *PFHex(NSUInteger value) {
    return [NSColor colorWithCalibratedRed:((value>>16)&255)/255.0 green:((value>>8)&255)/255.0 blue:(value&255)/255.0 alpha:1];
}
static inline NSColor *PFPaper(void) { return PFHex(0xf4f2fb); }
static inline NSColor *PFVellum(void) { return PFHex(0xfdfcff); }
static inline NSColor *PFInk(void) { return PFHex(0x1f1a3d); }
static inline NSColor *PFMuted(void) { return PFHex(0x6a6490); }
static inline NSColor *PFViolet(void) { return PFHex(0x5646d1); }
static inline NSColor *PFVioletSoft(void) { return PFHex(0xece8fd); }
static inline NSColor *PFLine(void) { return PFHex(0xe6e0f5); }
static inline NSColor *PFNight(void) { return PFHex(0x1b1533); }
static inline NSColor *PFNightInk(void) { return PFHex(0xf3effc); }
static inline NSColor *PFNightMuted(void) { return PFHex(0xa99fd0); }
static inline NSColor *PFAccent(void) { return PFHex(0xf2c14e); }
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
