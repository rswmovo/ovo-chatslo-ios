#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPoller (LGPrivate)
+ (instancetype)shared;
- (void)start;
- (void)stop;
- (void)tick;
@end
