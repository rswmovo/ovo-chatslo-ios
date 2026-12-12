#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGCoinSheet (LGPrivate)
- (NSInteger)limit;
- (void)applyBalance:(NSInteger)balance infinite:(BOOL)infinite;
- (void)applyBalanceInfo:(NSArray *)info;
- (void)closeTapped;
- (void)confirmTapped;
- (void)dropCoin;
- (void)flyCoin;
- (void)playSuccessAnimation;
- (void)refreshTiles;
- (void)viewDidLoad;
@end
