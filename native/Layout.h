#import <Foundation/Foundation.h>
#include <math.h>

enum { PFCardIndexHeight = 40, PFCardRankSize = 30 };

// Geometry depends on the visible window and the current stacks, never on a
// scrollable document height. All dimensions are Cocoa points (not Retina pixels).
typedef struct {
    BOOL compact;
    CGFloat padding, columnGap, boardLeft, topLeft, stockY, tableauY;
    CGFloat cardWidth, cardHeight, faceUpStep, faceDownStep;
    CGFloat statusY, footerY, clockY;
} PFBoardLayout;

static inline PFBoardLayout PFLayoutForTableau(NSSize size, NSArray *tableau, NSUInteger topSlots) {
    PFBoardLayout layout={0};
    layout.compact=size.height<800;
    NSUInteger columns=[tableau count];
    if(columns!=8) columns=7;
    layout.padding=size.width<900?24:36;
    layout.columnGap=MIN(24,MAX(12,(size.width-2*layout.padding)*.018));
    topSlots=MAX(columns,topSlots);
    CGFloat width=floor(MIN(144,(size.width-2*layout.padding-(topSlots-1)*layout.columnGap)/topSlots));
    CGFloat largestAtFullWidth=0;
    for(NSArray *pile in tableau) {
        CGFloat extra=0;
        for(NSUInteger i=0;i+1<[pile count];i++) extra+=[pile[i][@"up"] boolValue]?ceil(width*PFCardIndexHeight/112):MAX(4,floor(width*.07));
        largestAtFullWidth=MAX(largestAtFullWidth,extra);
    }
    // Prefer compact chrome before reducing card size. Enlarging the window
    // must never make the cards smaller because a taller header appeared.
    if(190+44+2*round(width*156/112)+largestAtFullWidth>size.height-86) layout.compact=YES;
    layout.stockY=layout.compact?142:190;
    layout.statusY=size.height-(layout.compact?54:78);
    layout.footerY=size.height-(layout.compact?25:41);
    layout.clockY=layout.compact?80:128;
    CGFloat rowGap=layout.compact?28:44;
    CGFloat limit=layout.statusY-8;
    // Tighten covered cards first; keep every exposed rank/suit fully visible.
    for(;width>1;width--) {
        CGFloat cardHeight=round(width*156/112), up=ceil(width*PFCardIndexHeight/112), down=MAX(4,floor(width*.07));
        CGFloat largest=0;
        for(NSArray *pile in tableau) {
            CGFloat extra=0;
            for(NSUInteger i=0;i+1<[pile count];i++) extra+=[pile[i][@"up"] boolValue]?up:down;
            largest=MAX(largest,extra);
        }
        if(layout.stockY+rowGap+2*cardHeight+largest<=limit) break;
    }
    layout.cardWidth=width;
    layout.cardHeight=round(width*156/112);
    layout.faceUpStep=ceil(width*PFCardIndexHeight/112);
    layout.faceDownStep=MAX(4,floor(width*.07));
    layout.tableauY=layout.stockY+layout.cardHeight+rowGap;
    layout.boardLeft=floor((size.width-(columns*width+(columns-1)*layout.columnGap))/2);
    layout.topLeft=floor((size.width-(topSlots*width+(topSlots-1)*layout.columnGap))/2);
    return layout;
}
