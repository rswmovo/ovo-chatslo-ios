#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ProfileEditViewController (LGPrivate)
- (void)backTapped;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)pickAvatar;
- (void)saveTapped;
- (void)viewDidLoad;
- (void)renderName:(NSString *)name sign:(NSString *)sign uid:(NSString *)uid;
- (void)nameEdited;
- (void)signEdited;
- (UITextField *)plainField:(CGRect)frame placeholder:(NSString *)placeholder;
@end
