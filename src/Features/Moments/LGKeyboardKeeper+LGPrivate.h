#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGKeyboardKeeper (LGPrivate)
+ (instancetype)keep:(UIView *)target gap:(CGFloat)gap;
- (void)keyboard:(NSNotification *)note;
@end
