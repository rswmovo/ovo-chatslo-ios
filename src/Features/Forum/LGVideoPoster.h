#import <UIKit/UIKit.h>

#pragma mark - 论坛视频封面（无 poster 时自动抽帧）

@interface LGVideoPoster : NSObject
+ (UIImage *)cachedPosterForURL:(NSString *)url;
+ (void)posterForURL:(NSString *)url completion:(void (^)(UIImage *image))completion;
@end
