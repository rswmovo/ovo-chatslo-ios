#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGSession : NSObject
@property (class, nonatomic, readonly) NSString *token;
@property (class, nonatomic, readonly) NSDictionary *user;
+ (void)saveToken:(NSString *)token user:(NSDictionary *)user;
+ (void)clear;
@end
