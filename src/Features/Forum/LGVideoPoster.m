#import "LGUmbrella.h"

@implementation LGVideoPoster

+ (NSCache *)cache {
    static NSCache *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        cache = [[NSCache alloc] init];
        cache.countLimit = 120;
    });
    return cache;
}

+ (NSMutableSet *)pending {
    static NSMutableSet *pending;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ pending = [NSMutableSet set]; });
    return pending;
}

+ (NSString *)keyForURL:(NSString *)url {
    unsigned long long h = 5381;
    const char *s = url.UTF8String ?: "";
    while (*s) { h = h * 33 + (unsigned char)(*s++); }
    return [NSString stringWithFormat:@"%llx_%lu", h, (unsigned long)url.length];
}

+ (NSString *)diskPath:(NSString *)url {
    NSArray *dirs = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES);
    NSString *dir = [[dirs.firstObject stringByAppendingPathComponent:@"forum_posters"] copy];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    return [dir stringByAppendingPathComponent:[self keyForURL:url]];
}

+ (UIImage *)cachedPosterForURL:(NSString *)url {
    if (!url.length) { return nil; }
    UIImage *memory = [[self cache] objectForKey:url];
    if (memory) { return memory; }
    NSString *path = [self diskPath:url];
    UIImage *disk = [UIImage imageWithContentsOfFile:path];
    if (disk) { [[self cache] setObject:disk forKey:url]; }
    return disk;
}

+ (void)posterForURL:(NSString *)url completion:(void (^)(UIImage *image))completion {
    if (!url.length) { return; }
    UIImage *cached = [self cachedPosterForURL:url];
    if (cached) {
        dispatch_async(dispatch_get_main_queue(), ^{ if (completion) { completion(cached); } });
        return;
    }
    NSMutableSet *pending = [self pending];
    @synchronized (pending) {
        if ([pending containsObject:url]) { return; }
        [pending addObject:url];
    }
    NSString *path = [self diskPath:url];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        UIImage *shot = nil;
        AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL URLWithString:url] options:nil];
        AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
        gen.appliesPreferredTrackTransform = YES;
        gen.maximumSize = CGSizeMake(720, 720);
        gen.requestedTimeToleranceBefore = CMTimeMakeWithSeconds(1.0, 600);
        gen.requestedTimeToleranceAfter = CMTimeMakeWithSeconds(1.0, 600);
        double duration = CMTimeGetSeconds(asset.duration);
        if (!(duration > 0)) { duration = 3; }
        double target = MIN(1.0, MAX(0.1, duration * 0.25));
        CGImageRef image = [gen copyCGImageAtTime:CMTimeMakeWithSeconds(target, 600) actualTime:NULL error:NULL];
        if (image) {
            shot = [UIImage imageWithCGImage:image];
            CGImageRelease(image);
        }
        if (!shot) {
            CGImageRef first = [gen copyCGImageAtTime:kCMTimeZero actualTime:NULL error:NULL];
            if (first) {
                shot = [UIImage imageWithCGImage:first];
                CGImageRelease(first);
            }
        }
        if (shot) {
            NSData *data = UIImageJPEGRepresentation(shot, 0.82);
            [data writeToFile:path atomically:YES];
            [[LGVideoPoster cache] setObject:shot forKey:url];
        }
        NSMutableSet *pend = [LGVideoPoster pending];
        @synchronized (pend) { [pend removeObject:url]; }
        dispatch_async(dispatch_get_main_queue(), ^{ if (completion) { completion(shot); } });
    });
}

@end
