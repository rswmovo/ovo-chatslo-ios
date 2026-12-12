#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ForumComposeViewController (LGPrivate)
- (void)addImageTapped;
- (void)addVideoTapped;
- (void)closeTapped;
- (void)dealloc;
- (void)dismissKeyboard;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey,id> *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)keyboardWillChange:(NSNotification *)note;
- (void)keyboardWillHide:(NSNotification *)note;
- (void)publishTapped;
- (void)refreshImageViews;
- (void)removeImage:(UITapGestureRecognizer *)tap;
- (void)textViewDidChange:(UITextView *)textView;
- (void)viewDidLoad;
- (void)viewWillDisappear:(BOOL)animated;
@end
