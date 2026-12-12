#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface VaccViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *bioField;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, copy) void (^onDone)(void);
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *actionButton;
@property (nonatomic, assign) BOOL existing;
@end
