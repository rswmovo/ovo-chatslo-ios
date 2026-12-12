#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGMiniProfileViewController : UIViewController
@property (nonatomic, assign) NSInteger uid;
@property (nonatomic, copy) NSString *fallbackName;
@property (nonatomic, copy) NSString *fallbackAvatar;
@end
