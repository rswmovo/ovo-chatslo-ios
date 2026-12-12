#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGArcLoader (LGPrivate)
- (instancetype)initWithFrame:(CGRect)frame;
- (void)addArcTo:(CGContextRef)ctx radius:(CGFloat)r from:(CGFloat)fromDeg sweep:(CGFloat)sweepDeg amp:(CGFloat)amp phase:(CGFloat)phase steps:(int)steps;
- (void)buildOnce;
- (void)layoutSubviews;
@end
