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
@end
