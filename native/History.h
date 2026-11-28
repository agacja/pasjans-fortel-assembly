#import <Foundation/Foundation.h>
@interface PFHistory : NSMutableArray {
    NSMutableArray *_records;
    NSData *_lastRaw;
    NSUInteger _serial;
}
- (NSArray *)encodedRecords;
- (NSUInteger)storageBytes;
- (BOOL)appendEncodedRecord:(NSData *)record;
@end
