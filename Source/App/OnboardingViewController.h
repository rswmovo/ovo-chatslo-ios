#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface OnboardingViewController : UIViewController <UITextFieldDelegate, UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, copy) NSDictionary *seedUser;
@property (nonatomic, copy) void (^onFinished)(BOOL completed);
- (instancetype)initWithUser:(NSDictionary *)user;
@end
