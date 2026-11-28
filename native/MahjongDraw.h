#import <Cocoa/Cocoa.h>
void PFMJDrawTile(NSInteger type, NSRect rect, BOOL selected, BOOL available, NSImage *photo);
void PFMJDrawPortrait(NSRect rect, NSImage *photo, CGFloat opacity);
NSArray *PFMJSoloFrames(NSSize size, NSArray *tiles);
