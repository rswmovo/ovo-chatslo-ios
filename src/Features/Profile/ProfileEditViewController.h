#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ProfileEditViewController : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *signField;
@property (nonatomic, strong) UITextField *avatarField;
@property (nonatomic, strong) UIImageView *avatarPreview;
@property (nonatomic, strong) UILabel *avatarHintLabel;
/* 顶部个人卡 */
@property (nonatomic, strong) UILabel *heroNameLabel;
@property (nonatomic, strong) UILabel *heroSignLabel;
@property (nonatomic, strong) UILabel *uidChip;
@end
