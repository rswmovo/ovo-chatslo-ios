#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface OnboardingViewController (LGPrivate)
- (BOOL)textFieldShouldReturn:(UITextField *)textField;
- (UIColor *)mintColor;
- (UIColor *)softWhite:(CGFloat)alpha;
- (instancetype)initWithUser:(NSDictionary *)user;
- (void)closeWithCompleted:(BOOL)completed;
- (void)dealloc;
- (void)finishTapped;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)interestTapped:(UIButton *)sender;
- (void)keyboardChanged:(NSNotification *)note;
- (void)markOnboarded;
- (void)pickAvatar;
- (void)skipTapped;
- (void)styleChip:(UIButton *)chip selected:(BOOL)selected;
- (void)textViewDidChange:(UITextView *)textView;
- (void)viewDidAppear:(BOOL)animated;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
@end
