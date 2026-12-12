#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGRecorder (LGPrivate)
+ (instancetype)shared;
- (BOOL)start;
- (NSData *)stopWithDuration:(double *)duration;
- (double)currentSeconds;
- (void)cancel;
@end
