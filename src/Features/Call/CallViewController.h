#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface CallViewController : UIViewController
- (instancetype)initWithPeer:(NSInteger)peer name:(NSString *)name kind:(NSString *)kind
                        room:(NSString *)room incoming:(BOOL)incoming;
+ (CallViewController *)current;
@property (nonatomic, copy) void (^onFinish)(void);
@end
