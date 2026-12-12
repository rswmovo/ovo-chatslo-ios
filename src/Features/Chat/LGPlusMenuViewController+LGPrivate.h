#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPlusMenuViewController (LGPrivate)
- (instancetype)init;
- (void)dismissSelf;
- (void)rowTapped:(UIButton *)sender;
- (void)viewDidLoad;
@end
