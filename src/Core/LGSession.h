#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGSession : NSObject
@property (class, nonatomic, readonly) NSString *token;
@property (class, nonatomic, readonly) NSDictionary *user;
+ (void)saveToken:(NSString *)token user:(NSDictionary *)user;
+ (void)clear;
@end
