#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGUploadHUD (LGPrivate)
+ (instancetype)showInView:(UIView *)view totalBytes:(NSUInteger)total;
- (instancetype)initWithFrame:(CGRect)frame;
- (void)finishSuccess:(BOOL)success message:(NSString *)message;
- (void)updateProgress:(double)progress;
@end
