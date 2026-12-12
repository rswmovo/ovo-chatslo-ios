#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface UserProfileViewController : UIViewController
@property (nonatomic, strong) NSDictionary *user;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *signLabel;
@property (nonatomic, strong) UILabel *idLabel;
- (instancetype)initWithUser:(NSDictionary *)user;
@end
