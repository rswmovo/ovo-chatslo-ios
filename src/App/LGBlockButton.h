#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGBlockButton : UIButton
@property (nonatomic, copy) void (^tapBlock)(void);
@end
