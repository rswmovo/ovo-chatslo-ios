#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface NotifReaderController (LGPrivate)
- (UIStatusBarStyle)preferredStatusBarStyle;
- (void)closeTapped;
- (void)copyTapped;
- (void)nextTapped;
- (void)prevTapped;
- (void)render;
- (void)swipedLeft;
- (void)swipedRight;
- (void)viewDidLoad;
@end
