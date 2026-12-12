#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGRegisterViewController (LGPrivate)
- (UIStatusBarStyle)preferredStatusBarStyle;
- (void)closeTapped;
- (void)lgEndEditing;
- (void)registerTapped;
- (void)sendCode;
- (void)tick;
- (void)viewDidLoad;
@end
