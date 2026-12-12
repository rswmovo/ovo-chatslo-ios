#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGMedia : NSObject
+ (void)imageFor:(NSString *)url completion:(void (^)(UIImage *image))completion;
+ (void)videoFor:(NSString *)url progress:(void (^)(double value))progress
       completion:(void (^)(NSString *path, NSString *error))completion;
+ (void)cancelFor:(NSString *)url;
@end
