#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGAPI (LGPrivate)
+ (NSDictionary *)normalize:(NSDictionary *)json;
+ (void)attempt:(NSString *)method urls:(NSMutableArray *)urls body:(NSDictionary *)body index:(NSUInteger)index completion:(void (^)(NSDictionary *, NSError *))completion lastStatus:(NSInteger)lastStatus lastSnippet:(NSString *)lastSnippet;
+ (void)attempt:(NSString *)method urls:(NSMutableArray *)urls body:(NSDictionary *)body index:(NSUInteger)index completion:(void (^)(NSDictionary *, NSError *))completion lastStatus:(NSInteger)lastStatus lastSnippet:(NSString *)lastSnippet botTries:(NSInteger)botTries;
+ (void)get:(NSString *)path completion:(void (^)(NSDictionary *, NSError *))completion;
+ (void)getRetry:(NSString *)path tries:(NSInteger)tries completion:(void (^)(NSDictionary *, NSError *))completion;
+ (void)post:(NSString *)path body:(NSDictionary *)body completion:(void (^)(NSDictionary *, NSError *))completion;
+ (void)postRetry:(NSString *)path body:(NSDictionary *)body tries:(NSInteger)tries completion:(void (^)(NSDictionary *, NSError *))completion;
+ (void)request:(NSString *)method path:(NSString *)path body:(NSDictionary *)body completion:(void (^)(NSDictionary *, NSError *))completion;
@end
