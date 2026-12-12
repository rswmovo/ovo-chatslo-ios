#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

/** 论坛投币面板：底部弹出，选 1 颗或 2 颗，确认后回调 */
@interface LGForumCoinSheet : UIViewController
+ (void)presentFrom:(UIViewController *)host
          totalCoins:(NSInteger)total
             myCoins:(NSInteger)mine
              onPick:(void (^)(NSInteger count))onPick;
@end
