#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface AccountViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UIButton *primary;
@property (nonatomic, strong) UIButton *switchMode;
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, assign) BOOL registerMode;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, strong) UIButton *legalCheck;
@property (nonatomic, assign) BOOL legalChecked;
@property (nonatomic, strong) UIButton *segLogin;
@property (nonatomic, strong) UIButton *segRegister;
@property (nonatomic, strong) UIView *segIndicator;
@property (nonatomic, strong) UILabel *fieldCard;
@end
