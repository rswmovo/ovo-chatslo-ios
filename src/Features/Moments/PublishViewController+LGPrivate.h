#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface PublishViewController (LGPrivate)
- (void)backTapped;
- (void)dealloc;
- (void)dismissKeyboard;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)keyboardWillChange:(NSNotification *)note;
- (void)keyboardWillHide:(NSNotification *)note;
- (void)pickImage;
- (void)pickVideo;
- (void)publishTapped;
- (void)textViewDidChange:(UITextView *)textView;
- (void)uploadSelectedVideo;
- (void)videoCardTapped;
- (void)viewDidLoad;
@end
