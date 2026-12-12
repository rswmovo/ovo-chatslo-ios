#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGAccountStore (LGPrivate)
+ (NSArray *)accounts;
+ (void)activateToken:(NSString *)token;
+ (void)rememberCurrent;
+ (void)removeToken:(NSString *)token;
+ (void)write:(NSArray *)list;
@end
