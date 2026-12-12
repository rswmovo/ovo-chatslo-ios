#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ChangePasswordViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *oldField;
@property (nonatomic, strong) UITextField *freshField;
@end
