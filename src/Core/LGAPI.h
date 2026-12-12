#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGAPI : NSObject
+ (void)get:(NSString *)path completion:(void (^)(NSDictionary *json, NSError *error))completion;
+ (void)getRetry:(NSString *)path tries:(NSInteger)tries completion:(void (^)(NSDictionary *json, NSError *error))completion;
+ (void)post:(NSString *)path body:(NSDictionary *)body completion:(void (^)(NSDictionary *json, NSError *error))completion;
+ (void)postRetry:(NSString *)path body:(NSDictionary *)body tries:(NSInteger)tries completion:(void (^)(NSDictionary *json, NSError *error))completion;
@end
