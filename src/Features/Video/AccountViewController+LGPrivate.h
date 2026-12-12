#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface AccountViewController (LGPrivate)
- (BOOL)textFieldShouldReturn:(UITextField *)textField;
- (UIStatusBarStyle)preferredStatusBarStyle;
- (UITextField *)darkField:(NSString *)hint frame:(CGRect)frame secure:(BOOL)secure atIcon:(BOOL)atIcon;
- (void)continueAfterAuth;
- (void)enterMain;
- (void)forgotTapped;
- (void)guestTapped;
- (void)legalOpen;
- (void)legalToggle;
- (void)legalToggleForHint;
- (void)lgEndEditing;
- (void)primaryTapped;
- (void)primaryTappedInner;
- (void)refreshLegalCheck;
- (void)registerTapped;
- (void)segLoginTapped;
- (void)segRegisterTapped;
- (void)setRegisterMode:(BOOL)registerMode;
- (void)showOnboarding;
- (void)toggleMode;
- (void)viewDidLoad;
@end
