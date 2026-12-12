#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface BuddyFormViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *taglineField;
@property (nonatomic, strong) UITextField *tagsField;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UILabel *taglineCount;
@property (nonatomic, strong) UILabel *tagPreview;
@property (nonatomic, strong) UIView *submitButton;
@property (nonatomic, strong) LGKeyboardKeeper *keeper;
@property (nonatomic, copy) void (^onDone)(void);
@end
