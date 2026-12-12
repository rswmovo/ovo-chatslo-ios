#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGSession (LGPrivate)
+ (NSDictionary *)user;
+ (NSString *)token;
+ (void)clear;
+ (void)saveToken:(NSString *)token user:(NSDictionary *)user;
@end
