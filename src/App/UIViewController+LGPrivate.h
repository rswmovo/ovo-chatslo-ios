#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface UIViewController (LGPrivate)
+ (void)load;
- (void)lg_presentViewController:(UIViewController *)vc animated:(BOOL)animated completion:(void (^)(void))completion;
@end
