#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPoller : NSObject
@property (nonatomic, assign) NSInteger cursor;
@property (nonatomic, assign) BOOL running;
+ (instancetype)shared;
- (void)start;
- (void)stop;
@end
