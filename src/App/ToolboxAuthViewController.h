#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ToolboxAuthViewController : UIViewController
@property (nonatomic, copy) NSString *userName;
@property (nonatomic, copy) NSString *avatarURL;
@property (nonatomic, assign) BOOL guest;
@property (nonatomic, copy) void (^onDecision)(BOOL allow);
@property (nonatomic, strong) UIView *actions;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *stateLabel;
@end
