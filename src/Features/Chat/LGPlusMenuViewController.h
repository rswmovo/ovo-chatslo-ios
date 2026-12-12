#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPlusMenuViewController : UIViewController
@property (nonatomic, assign) CGRect anchorRect;
@property (nonatomic, copy) void (^onPick)(NSInteger index);
@end
