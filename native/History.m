#import "History.h"
#import "Kernels.h"
#include <zlib.h>
#include <string.h>

static const NSUInteger MaxFrameBytes=64*1024;
static NSData *Encode(NSData *raw,NSData *previous,BOOL checkpoint) {
    NSUInteger size=checkpoint?raw.length:MAX(raw.length,previous.length);
    if(size>MaxFrameBytes) return nil;
    NSMutableData *input=[NSMutableData dataWithLength:size];memcpy(input.mutableBytes,raw.bytes,raw.length);
    if(!checkpoint) PFXorBytes(input.mutableBytes,previous.bytes,previous.length);
    uLongf capacity=compressBound(size);NSMutableData *record=[NSMutableData dataWithLength:5+capacity];
    uint8_t *bytes=record.mutableBytes;bytes[0]=checkpoint?0:1;
    uint32_t length=CFSwapInt32HostToLittle((uint32_t)raw.length);memcpy(bytes+1,&length,4);
    if(compress2(bytes+5,&capacity,input.bytes,size,Z_BEST_SPEED)!=Z_OK) return nil;
    record.length=capacity+5;return record;
}
static NSData *Decode(NSData *record,NSData *previous) {
    if(![record isKindOfClass:[NSData class]] || record.length<6 || record.length>MaxFrameBytes+4096) return nil;
    const uint8_t *bytes=record.bytes;uint32_t length;memcpy(&length,bytes+1,4);length=CFSwapInt32LittleToHost(length);
    if(bytes[0]>1 || !length || length>MaxFrameBytes || (bytes[0] && !previous)) return nil;
    uLongf size=bytes[0]?MAX(length,previous.length):length;
    NSMutableData *raw=[NSMutableData dataWithLength:size];uLongf expected=size;
    if(uncompress(raw.mutableBytes,&size,bytes+5,record.length-5)!=Z_OK || size!=expected) return nil;
    if(bytes[0]) PFXorBytes(raw.mutableBytes,previous.bytes,previous.length);
    raw.length=length;return raw;
}
@implementation PFHistory
- (id)init { if((self=[super init])) _records=[[NSMutableArray alloc] init];return self; }
- (NSUInteger)count { return _records.count; }
- (NSData *)rawAt:(NSUInteger)index {
    if(index>=self.count) [NSException raise:NSRangeException format:@"History index out of range"];
    NSUInteger start=index;while(start && ((const uint8_t *)[_records[start] bytes])[0]) start--;
    NSData *raw=nil;for(NSUInteger i=start;i<=index;i++) { raw=Decode(_records[i],raw);if(!raw) return nil; }return raw;
}
- (id)objectAtIndex:(NSUInteger)index {
    NSData *raw=[self rawAt:index];
    return raw?[NSPropertyListSerialization propertyListWithData:raw options:NSPropertyListMutableContainersAndLeaves format:NULL error:NULL]:nil;
}
- (void)addObject:(id)object {
    NSData *raw=[NSPropertyListSerialization dataWithPropertyList:object format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
    NSData *record=raw?Encode(raw,_lastRaw,!self.count || _serial%16==0):nil;
    if(!record) [NSException raise:NSInvalidArgumentException format:@"Invalid history state"];
    [_records addObject:record];[_lastRaw release];_lastRaw=[raw retain];_serial++;
}
- (void)removeLastObject { if(self.count) [self removeObjectAtIndex:self.count-1]; }
- (void)removeObjectAtIndex:(NSUInteger)index {
    if(index>=self.count) [NSException raise:NSRangeException format:@"History index out of range"];
    if(index+1<self.count && ((const uint8_t *)[_records[index+1] bytes])[0])
        [_records replaceObjectAtIndex:index+1 withObject:Encode([self rawAt:index+1],nil,YES)];
    [_records removeObjectAtIndex:index];[_lastRaw release];_lastRaw=nil;
    if(self.count) _lastRaw=[[self rawAt:self.count-1] retain];
}
- (void)removeAllObjects { [_records removeAllObjects];[_lastRaw release];_lastRaw=nil;_serial=0; }
- (void)rebuild:(NSArray *)states { [self removeAllObjects];for(id state in states) [self addObject:state]; }
- (void)insertObject:(id)object atIndex:(NSUInteger)index {
    if(index==self.count) { [self addObject:object];return; }
    NSMutableArray *states=[NSMutableArray arrayWithArray:self];[states insertObject:object atIndex:index];[self rebuild:states];
}
- (void)replaceObjectAtIndex:(NSUInteger)index withObject:(id)object {
    NSMutableArray *states=[NSMutableArray arrayWithArray:self];[states replaceObjectAtIndex:index withObject:object];[self rebuild:states];
}
- (NSArray *)encodedRecords { return [[_records copy] autorelease]; }
- (NSUInteger)storageBytes { NSUInteger n=_lastRaw.length;for(NSData *r in _records) n+=r.length;return n; }
- (BOOL)appendEncodedRecord:(NSData *)record {
    NSData *raw=Decode(record,_lastRaw);if(!raw) return NO;
    id state=[NSPropertyListSerialization propertyListWithData:raw options:NSPropertyListMutableContainersAndLeaves format:NULL error:NULL];
    if(![state isKindOfClass:[NSDictionary class]]) return NO;
    [_records addObject:record];[_lastRaw release];_lastRaw=[raw retain];_serial++;return YES;
}
- (void)dealloc { [_records release];[_lastRaw release];[super dealloc]; }
@end
