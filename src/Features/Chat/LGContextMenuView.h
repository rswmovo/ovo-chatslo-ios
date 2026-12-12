#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGContextMenuView : UIView
@property (nonatomic, copy) void (^onPick)(NSInteger index);
@end
