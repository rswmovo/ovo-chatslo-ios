#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGQRCodeViewController (LGPrivate)
- (void)closeTapped;
- (void)reloadQR;
- (void)viewDidLoad;
- (void)viewWillAppear:(BOOL)animated;
@end
