#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGAccountStore : NSObject
+ (NSArray *)accounts;
+ (void)rememberCurrent;
+ (void)activateToken:(NSString *)token;
+ (void)removeToken:(NSString *)token;
@end
