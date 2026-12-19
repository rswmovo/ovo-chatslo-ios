#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface MeViewController : UIViewController
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *idLabel;
@property (nonatomic, strong) LGCoinBar *coinBar;
@property (nonatomic, strong) UILabel *statLabel;
@property (nonatomic, strong) UILabel *vaccLabel;
@property (nonatomic, strong) UILabel *signLabel;
@property (nonatomic, strong) UIButton *checkinButton;
@property (nonatomic, assign) BOOL checkedInToday;
@property (nonatomic, copy) void (^onLogout)(void);
@property (nonatomic, strong) UIView *meBackdrop;
@property (nonatomic, strong) UIImageView *meBackdropImage;
@property (nonatomic, strong) UIView *meFade;
/* 三宫格数值 */
@property (nonatomic, strong) UILabel *coinsValueLabel;
@property (nonatomic, strong) UILabel *streakValueLabel;
@property (nonatomic, strong) UILabel *totalValueLabel;
@end
