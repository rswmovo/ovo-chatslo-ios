#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGUploadHUD : UIView
+ (instancetype)showInView:(UIView *)view totalBytes:(NSUInteger)total;
- (void)updateProgress:(double)progress;
- (void)finishSuccess:(BOOL)success message:(NSString *)message;
@end
