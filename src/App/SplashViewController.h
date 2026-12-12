#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface SplashViewController : UIViewController
@property (nonatomic, copy) void (^onReady)(void);
@end
