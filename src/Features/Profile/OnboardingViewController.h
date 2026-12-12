#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface OnboardingViewController : UIViewController <UITextFieldDelegate, UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, copy) NSDictionary *seedUser;
@property (nonatomic, copy) void (^onFinished)(BOOL completed);
- (instancetype)initWithUser:(NSDictionary *)user;
@end
