// Build-time artwork export only; not linked into the game executable.
#import <Cocoa/Cocoa.h>
#import "TableView.h"
#import "MahjongDraw.h"
int main(int argc,const char *argv[]) {
    @autoreleasepool {
        if(argc!=3) return 2;
        [NSApplication sharedApplication];
        NSString *assets=[NSString stringWithUTF8String:argv[1]],*out=[NSString stringWithUTF8String:argv[2]];
        NSImage *back=[[NSImage alloc] initWithContentsOfFile:[assets stringByAppendingPathComponent:@"card-back.png"]];
        NSImage *photo=[[NSImage alloc] initWithContentsOfFile:[assets stringByAppendingPathComponent:@"card-photo.png"]];
        if(!back || !photo) return 3;
        PFSetCardArtDirectory([assets stringByAppendingPathComponent:@"beagle-deck"]);
        for(NSInteger family=0;family<2;family++) for(NSInteger i=0;i<8;i++) {
            NSImage *image=[[NSImage alloc] initWithSize:NSMakeSize(120,168)];[image lockFocusFlipped:YES];
            if(family==0) PFDrawCelebrationCard(i%3==0?0:(i*2)%13+1,i%4,NSMakeRect(4,4,112,156),back,photo);
            else PFMJDrawTile(i==0?35:(i*4)%34,NSMakeRect(4,4,108,150),NO,YES,photo);
            [image unlockFocus];NSBitmapImageRep *rep=[NSBitmapImageRep imageRepWithData:[image TIFFRepresentation]];
            NSString *name=[NSString stringWithFormat:@"parade-%@-%ld.png",family?@"tile":@"card",(long)i];
            BOOL written=[[rep representationUsingType:NSPNGFileType properties:@{}] writeToFile:[out stringByAppendingPathComponent:name] atomically:YES];[image release];if(!written) return 4;
        }
        [back release];[photo release];
    }return 0;
}
