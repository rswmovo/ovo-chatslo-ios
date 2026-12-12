#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGCoinSheet : UIViewController
@property (nonatomic, copy) NSString *momentId;
@property (nonatomic, assign) NSInteger balance;
@property (nonatomic, assign) BOOL infinite;
@property (nonatomic, assign) NSInteger picked;
@property (nonatomic, strong) NSMutableArray *tiles;
@property (nonatomic, strong) UIButton *confirm;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UILabel *boxLabel;
@property (nonatomic, strong) UIView *coinWell;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, copy) NSString *hostAvatarURL;
@property (nonatomic, strong) UILabel *balanceLabel;
@property (nonatomic, copy) void (^onDone)(NSInteger total, NSInteger left);
@property (nonatomic, copy) void (^onAnimationDone)(void);
@end
