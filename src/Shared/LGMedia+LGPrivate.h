#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGMedia (LGPrivate)
+ (NSString *)dir;
+ (NSString *)keyFor:(NSString *)string;
+ (void)imageFor:(NSString *)url completion:(void (^)(UIImage *))completion;
+ (void)prefetch:(NSArray *)urls limit:(NSInteger)limit;
+ (void)videoFor:(NSString *)url progress:(void (^)(double))progress completion:(void (^)(NSString *, NSString *))completion;
@end
