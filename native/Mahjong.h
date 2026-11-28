#import <Foundation/Foundation.h>

// Bounded, event-driven engines. No renderer, timers, threads or dependencies.
NSMutableDictionary *PFMJNewSolo(NSInteger difficulty);
NSArray *PFMJLayout(NSInteger difficulty);
NSIndexSet *PFMJFreeTiles(NSDictionary *state);
NSArray *PFMJSoloHints(NSDictionary *state);
BOOL PFMJRemovePair(NSMutableDictionary *state, NSInteger a, NSInteger b);
BOOL PFMJShuffle(NSMutableDictionary *state);
BOOL PFMJValidSolo(id state);

NSMutableDictionary *PFMJNewTable(NSInteger difficulty);
BOOL PFMJWinningHand(NSArray *hand, NSUInteger exposedMelds);
NSArray *PFMJHumanActions(NSDictionary *state);
BOOL PFMJTableAction(NSMutableDictionary *state, NSDictionary *action);
BOOL PFMJNeedsComputer(NSDictionary *state);
BOOL PFMJComputerStep(NSMutableDictionary *state);
NSInteger PFMJRecommendedDiscard(NSDictionary *state, NSInteger player, NSInteger difficulty);
BOOL PFMJValidTable(id state);
NSString *PFMJTileName(NSInteger type);
NSString *PFMJPlayerName(NSInteger player);
