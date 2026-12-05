#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface ChangePasswordViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *oldField;
@property (nonatomic, strong) UITextField *freshField;
@end
