#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGKeyboardKeeper : NSObject
@property (nonatomic, weak) UIView *target;
@property (nonatomic, assign) CGFloat gap;
+ (instancetype)keep:(UIView *)target gap:(CGFloat)gap;
@end
