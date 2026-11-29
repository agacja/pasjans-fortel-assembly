#import "MahjongDraw.h"
#import "Theme.h"
#include <math.h>
static NSColor *Ink(CGFloat r,CGFloat g,CGFloat b) { return [NSColor colorWithCalibratedRed:r green:g blue:b alpha:1]; }
static void Glyph(NSString *s, NSRect box, CGFloat size, NSColor *ink, BOOL eastAsian) {
    NSFont *font=[NSFont fontWithName:eastAsian?@"HiraMinProN-W6":@"Georgia-Bold" size:size]?:[NSFont boldSystemFontOfSize:size];
    NSDictionary *a=@{NSFontAttributeName:font,NSForegroundColorAttributeName:ink};NSSize m=[s sizeWithAttributes:a];
    [s drawAtPoint:NSMakePoint(NSMidX(box)-m.width/2,NSMidY(box)-m.height/2) withAttributes:a];
}
void PFMJDrawPortrait(NSRect box, NSImage *photo, CGFloat opacity) {
    if(!photo) return;
    [NSGraphicsContext saveGraphicsState]; NSBezierPath *oval=[NSBezierPath bezierPathWithOvalInRect:box]; [oval addClip];
    NSSize size=photo.size;CGFloat scale=MAX(box.size.width/size.width,box.size.height/size.height);
    NSRect rect=NSMakeRect(NSMidX(box)-size.width*scale/2,NSMidY(box)-size.height*scale/2,size.width*scale,size.height*scale);
    [photo drawInRect:rect fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:opacity respectFlipped:YES hints:@{NSImageHintInterpolation:@(NSImageInterpolationHigh)}];
    [NSGraphicsContext restoreGraphicsState]; [Ink(.70,.53,.30) setStroke]; [oval setLineWidth:1.4]; [oval stroke];
}
void PFMJDrawTile(NSInteger type, NSRect rect, BOOL selected, BOOL available, NSImage *photo) {
    [NSGraphicsContext saveGraphicsState]; NSAffineTransform *t=[NSAffineTransform transform]; [t translateXBy:rect.origin.x yBy:rect.origin.y]; [t scaleXBy:rect.size.width/72 yBy:rect.size.height/100];[t concat];
    NSRect face=NSMakeRect(0,0,72,100),side=NSMakeRect(2,4,72,100);
    NSBezierPath *edge=[NSBezierPath bezierPathWithRoundedRect:side xRadius:5 yRadius:5];[Ink(.58,.48,.31) setFill];[edge fill];
    NSBezierPath *p=[NSBezierPath bezierPathWithRoundedRect:face xRadius:5 yRadius:5];[Ink(.98,.96,.89) setFill];[p fill];[Ink(.78,.67,.47) setStroke];[p setLineWidth:.8];[p stroke];
    NSColor *red=Ink(.60,.18,.23), *green=Ink(.13,.36,.27), *blue=Ink(.16,.28,.40),*gold=Ink(.70,.53,.30);
    if(type<0) {
        [PFHex(0x31285a) setFill]; [[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(face,4,4) xRadius:3 yRadius:3] fill];
        [gold setStroke]; NSBezierPath *border=[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(face,9,9) xRadius:2 yRadius:2]; [border setLineWidth:1];[border stroke]; Glyph(@"✦",NSInsetRect(face,12,12),29,gold,NO);
    } else if(type<27) {
        NSInteger rank=type%9+1,family=type/9;NSColor *color=family==0?blue:family==1?green:red;
        Glyph([NSString stringWithFormat:@"%ld",(long)rank],NSMakeRect(4,3,18,19),16,color,NO);
        if(family==2) {
            Glyph(@[@"一",@"二",@"三",@"四",@"五",@"六",@"七",@"八",@"九"][rank-1],NSMakeRect(12,21,48,33),29,blue,YES);
            Glyph(@"萬",NSMakeRect(12,51,48,38),32,red,YES);
        } else {
            NSInteger columns=rank<=3?1:rank<=6?2:3, rows=(rank+columns-1)/columns;
            for(NSInteger i=0;i<rank;i++) {
                CGFloat x=36+(i%columns-(columns-1)/2.0)*17, y=54+(i/columns-(rows-1)/2.0)*22;
                if(family==0) {
                    NSBezierPath *circle=[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(x-6,y-6,12,12)];[(i==rank/2?red:blue) setStroke];[circle setLineWidth:2.1];[circle stroke];
                    [(i==rank/2?red:blue) setFill];[[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(x-2,y-2,4,4)] fill];
                } else {
                    [green setFill];[[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x-2.3,y-8,4.6,16) xRadius:2 yRadius:2] fill];
                    [gold setStroke];NSBezierPath *joint=[NSBezierPath bezierPath];[joint moveToPoint:NSMakePoint(x-3,y)];[joint lineToPoint:NSMakePoint(x+3,y)];[joint setLineWidth:1.4];[joint stroke];
                }
            }
        }
    } else if(type<33) {
        Glyph(@[@"東",@"南",@"西",@"北",@"中",@"發"][type-27],NSMakeRect(6,17,60,59),44,type==31?red:type==32?green:blue,YES);
        Glyph(@[@"E",@"S",@"W",@"N",@"R",@"G"][type-27],NSMakeRect(4,77,64,16),11,gold,NO);
    } else if(type==33) {
        [blue setStroke];NSBezierPath *frame=[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(18,23,36,53) xRadius:3 yRadius:3];[frame setLineWidth:3];[frame stroke];
        [gold setStroke];NSFrameRect(NSMakeRect(23,28,26,43));
    } else if(type==34) {
        [red setFill];for(NSInteger i=0;i<5;i++) { CGFloat a=i*M_PI*2/5-M_PI/2; [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(27+15*cos(a),39+15*sin(a),18,18)] fill]; }
        [gold setFill];[[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(31,43,10,10)] fill];Glyph(@"ŚLIWA",NSMakeRect(4,78,64,16),10,gold,NO);
    } else {
        PFMJDrawPortrait(NSMakeRect(10,12,52,66),photo,1);Glyph(@"FORTEL",NSMakeRect(2,80,68,15),10,gold,NO);
    }
    if(!available && type>=0) { [[NSColor colorWithCalibratedWhite:0 alpha:.12] setFill];[p fill]; }
    if(selected) { [PFAccent() setStroke];[p setLineWidth:3.5];[p stroke]; }
    [NSGraphicsContext restoreGraphicsState];
}
NSArray *PFMJSoloFrames(NSSize size, NSArray *tiles) {
    NSRect bounds=NSZeroRect; BOOL first=YES;
    for(NSDictionary *tile in tiles) {
        CGFloat z=[tile[@"z"] doubleValue];NSRect r=NSMakeRect([tile[@"x"] doubleValue]/2*1.04-z*.08,[tile[@"y"] doubleValue]/2*1.44-z*.10,1.04,1.46);
        bounds=first?r:NSUnionRect(bounds,r);first=NO;
    }
    CGFloat pad=size.width<900?24:36;NSRect area=NSMakeRect(pad,156,size.width-2*pad,size.height-156-82);
    CGFloat scale=floor(MIN(64,MIN(area.size.width/bounds.size.width,area.size.height/bounds.size.height)));
    CGFloat left=NSMidX(area)-bounds.size.width*scale/2-bounds.origin.x*scale,top=NSMidY(area)-bounds.size.height*scale/2-bounds.origin.y*scale;
    NSMutableArray *frames=[NSMutableArray array];
    for(NSDictionary *tile in tiles) {
        CGFloat z=[tile[@"z"] doubleValue];[frames addObject:[NSValue valueWithRect:NSMakeRect(left+([tile[@"x"] doubleValue]/2*1.04-z*.08)*scale,top+([tile[@"y"] doubleValue]/2*1.44-z*.10)*scale,scale,scale*1.4)]];
    }
    return frames;
}
