#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGForgotViewController (LGPrivate)
- (UIStatusBarStyle)preferredStatusBarStyle;
- (void)closeTapped;
- (void)lgEndEditing;
- (void)resetTapped;
- (void)sendCode;
- (void)tick;
- (void)viewDidLoad;
@end
