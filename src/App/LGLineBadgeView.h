#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGLineBadgeView : UIView
@property (nonatomic, assign) BOOL atIcon;
- (instancetype)initWithFrame:(CGRect)frame atIcon:(BOOL)atIcon;
@end
