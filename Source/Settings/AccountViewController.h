#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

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
@end
