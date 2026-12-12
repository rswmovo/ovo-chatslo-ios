#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ProfileEditViewController : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *signField;
@property (nonatomic, strong) UITextField *avatarField;
@property (nonatomic, strong) UIImageView *avatarPreview;
@property (nonatomic, strong) UILabel *avatarHintLabel;
@end
