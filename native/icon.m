#import <Cocoa/Cocoa.h>
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(1024,1024)];
        [image lockFocus];
        NSBezierPath *base = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(42,42,940,940) xRadius:205 yRadius:205];
        NSGradient *gradient = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithCalibratedRed:.08 green:.24 blue:.20 alpha:1] endingColor:[NSColor colorWithCalibratedRed:.17 green:.38 blue:.31 alpha:1]];
        [gradient drawInBezierPath:base angle:75];
        [[NSColor colorWithCalibratedRed:.74 green:.62 blue:.39 alpha:.6] setStroke];
        NSBezierPath *border = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(72,72,880,880) xRadius:180 yRadius:180];
        [border setLineWidth:5]; [border stroke];
        for (int i=0; i<3; i++) {
            [NSGraphicsContext saveGraphicsState];
            NSAffineTransform *t = [NSAffineTransform transform]; [t translateXBy:512 yBy:465]; [t rotateByDegrees:(i-1)*-14]; [t translateXBy:-512 yBy:-465]; [t concat];
            NSShadow *shadow = [[NSShadow alloc] init]; [shadow setShadowColor:[NSColor colorWithCalibratedWhite:0 alpha:.3]]; [shadow setShadowBlurRadius:18]; [shadow setShadowOffset:NSMakeSize(2,-8)]; [shadow set];
            NSRect card = NSMakeRect(300 + i*8,230 + i*22,400,564);
            [[NSColor colorWithCalibratedRed:1 green:.98 blue:.92 alpha:1] setFill]; [[NSBezierPath bezierPathWithRoundedRect:card xRadius:28 yRadius:28] fill];
            [shadow setShadowColor:[NSColor clearColor]]; [shadow set];
            NSColor *ink = i==1 ? [NSColor colorWithCalibratedRed:.68 green:.22 blue:.2 alpha:1] : [NSColor colorWithCalibratedRed:.14 green:.24 blue:.26 alpha:1];
            [@"A" drawAtPoint:NSMakePoint(card.origin.x+27,card.origin.y+450) withAttributes:@{NSFontAttributeName:[NSFont fontWithName:@"Georgia" size:78],NSForegroundColorAttributeName:ink}];
            NSString *suit = i==1 ? @"♥" : @"♠";
            [suit drawAtPoint:NSMakePoint(card.origin.x+99,card.origin.y+160) withAttributes:@{NSFontAttributeName:[NSFont fontWithName:@"Georgia" size:280],NSForegroundColorAttributeName:ink}];
            [NSGraphicsContext restoreGraphicsState];
        }
        [image unlockFocus];
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithData:[image TIFFRepresentation]];
        NSData *png = [rep representationUsingType:NSPNGFileType properties:@{}];
        [png writeToFile:[NSString stringWithUTF8String:argv[1]] atomically:YES];
    }
    return 0;
}
