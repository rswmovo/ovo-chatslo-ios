#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface MeViewController : UIViewController
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *idLabel;
@property (nonatomic, strong) UILabel *statLabel;
@property (nonatomic, strong) UILabel *vaccLabel;
@property (nonatomic, strong) UIButton *checkinButton;
@property (nonatomic, assign) BOOL checkedInToday;
@property (nonatomic, copy) void (^onLogout)(void);
@end
