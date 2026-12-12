#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGLegalViewController : UIViewController
@property (nonatomic, assign) BOOL readOnly;
@property (nonatomic, copy) void (^onAgree)(void);
@property (nonatomic, copy) void (^onDecline)(void);
@end
