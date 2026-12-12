#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface FriendRequestViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *uidField;
@property (nonatomic, strong) UITextField *msgField;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, strong) UIView *sendButton;
@property (nonatomic, strong) LGKeyboardKeeper *keeper;
@end
