#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface SplashViewController : UIViewController
@property (nonatomic, copy) void (^onReady)(void);
@end
