#import <Foundation/Foundation.h>
#import "Mahjong.h"
@interface PFGame : NSObject
@property(retain) NSMutableDictionary *state;
@property(retain) NSMutableArray *history;
@property(retain) NSData *alternateTimeline;
- (BOOL)rewindToHistoryIndex:(NSUInteger)index;
- (BOOL)switchTimeline;
- (void)newGame:(NSInteger)draw;
- (void)newGameDifficulty:(NSInteger)difficulty;
- (void)newFreeCell;
- (void)newFreeCellDifficulty:(NSInteger)difficulty;
- (BOOL)isFreeCell;
- (BOOL)isMahjongSolo;
- (BOOL)isMahjongTable;
- (NSInteger)gameKind;
- (void)newMahjongSoloDifficulty:(NSInteger)difficulty;
- (void)newMahjongTableDifficulty:(NSInteger)difficulty;
- (NSMutableArray *)pile:(NSDictionary *)ref;
- (BOOL)canSelect:(NSDictionary *)source;
- (NSUInteger)sequenceCapacityTo:(NSDictionary *)dest;
- (BOOL)canMove:(NSDictionary *)from to:(NSDictionary *)to;
- (BOOL)move:(NSDictionary *)from to:(NSDictionary *)to;
- (BOOL)draw;
- (BOOL)undo;
- (NSArray *)hints;
- (BOOL)won;
- (BOOL)finished;
- (BOOL)canFinish;
- (void)remember;
- (void)rememberState:(NSDictionary *)state;
- (void)save;
- (BOOL)load;
- (NSData *)savedData;
- (BOOL)restoreSavedData:(NSData *)data;
+ (BOOL)validState:(id)state;
+ (NSMutableDictionary *)snapshotOfState:(NSDictionary *)state;
+ (NSString *)cardName:(NSDictionary *)card;
@end
NSDictionary *PFRef(NSString *kind, NSInteger pile, NSInteger index);
BOOL PFRed(NSDictionary *card);
