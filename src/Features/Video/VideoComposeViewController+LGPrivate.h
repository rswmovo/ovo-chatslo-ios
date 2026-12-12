#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface VideoComposeViewController (LGPrivate)
- (void)chooseVideo;
- (void)closeTapped;
- (void)dismissKeyboard;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)publishTapped;
- (void)textViewDidChange:(UITextView *)textView;
- (void)viewDidLoad;
@end
