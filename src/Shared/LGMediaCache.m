#import "LGUmbrella.h"

#pragma mark - 媒体缓存

#import <CommonCrypto/CommonDigest.h>


@implementation LGDownloader

+ (instancetype)shared {
    static LGDownloader *d = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        d = [[LGDownloader alloc] init];
        d.handlers = [NSMutableDictionary dictionary];
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 30;
        cfg.timeoutIntervalForResource = 180;
        d.session = [NSURLSession sessionWithConfiguration:cfg delegate:d delegateQueue:[NSOperationQueue mainQueue]];
    });
    return d;
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)task
                        didWriteData:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten
              totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
    NSDictionary *h = self.handlers[@(task.taskIdentifier)];
    void (^progress)(double) = h[@"p"];
    if (progress) { progress(totalBytesExpectedToWrite > 0 ? (double)totalBytesWritten / (double)totalBytesExpectedToWrite : 0); }
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)task
                     didFinishDownloadingToURL:(NSURL *)location {
    NSDictionary *h = self.handlers[@(task.taskIdentifier)];
    NSString *dest = h[@"dest"];
    NSString *err = nil;
    if (dest.length) {
        [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
        NSError *moveErr = nil;
        if (![[NSFileManager defaultManager] moveItemAtURL:location toURL:[NSURL fileURLWithPath:dest] error:&moveErr]) {
            err = moveErr.localizedDescription ?: @"保存失败";
        }
    }
    void (^done)(NSString *, NSString *) = h[@"c"];
    [self.handlers removeObjectForKey:@(task.taskIdentifier)];
    if (done) { done(err ? nil : dest, err); }
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    NSDictionary *h = self.handlers[@(task.taskIdentifier)];
    if (!h) { return; }
    void (^done)(NSString *, NSString *) = h[@"c"];
    [self.handlers removeObjectForKey:@(task.taskIdentifier)];
    if (done) { done(nil, error.localizedDescription ?: @"下载失败"); }
}

@end


/** 图片内存缓存提到文件级：清理缓存要能整块清掉 */
static NSCache *LGMediaImageCache(void) {
    static NSCache *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        cache = [[NSCache alloc] init];
        cache.countLimit = 240;
        cache.totalCostLimit = 48 * 1024 * 1024;
    });
    return cache;
}

@implementation LGMedia

+ (NSString *)dir {
    /* 以前每取一张图都要查一次目录、建一次目录，几十个头像就是几十次同步磁盘调用 */
    static NSString *dir = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *base = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
        dir = [base stringByAppendingPathComponent:@"LGMedia"];
        [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    });
    return dir;
}

+ (NSString *)keyFor:(NSString *)string {
    const char *c = [string UTF8String];
    unsigned char digest[CC_MD5_DIGEST_LENGTH];
    CC_MD5(c, (CC_LONG)strlen(c), digest);
    NSMutableString *hex = [NSMutableString string];
    for (int i = 0; i < CC_MD5_DIGEST_LENGTH; i++) { [hex appendFormat:@"%02x", digest[i]]; }
    return hex;
}

+ (void)prefetch:(NSArray *)urls limit:(NSInteger)limit {
    NSInteger count = 0;
    for (id raw in urls) {
        if (count >= limit) { break; }
        NSString *url = AbsoluteURL(STR(raw));
        if (!url.length) { continue; }
        count++;
        [self imageFor:url completion:^(UIImage *image) { }];
    }
}

+ (void)imageFor:(NSString *)url completion:(void (^)(UIImage *))completion {
    if (!url.length) { return; }
    NSCache *cache = LGMediaImageCache();
    UIImage *cached = [cache objectForKey:url];
    if (cached) { completion(cached); return; }
    NSString *path = [[self dir] stringByAppendingPathComponent:[self keyFor:url]];
    /* 磁盘查文件和解码不能在主线程做：列表滚动时几十个头像一起读盘就是卡顿源 */
    if (![NSThread isMainThread]) {
        if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
            UIImage *image = [UIImage imageWithContentsOfFile:path];
            if (image) { [cache setObject:image forKey:url]; completion(image); return; }
        }
    } else {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            UIImage *diskImage = nil;
            if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
                diskImage = [UIImage imageWithContentsOfFile:path];
            }
            if (diskImage) {
                [cache setObject:diskImage forKey:url];
                dispatch_async(dispatch_get_main_queue(), ^{ completion(diskImage); });
            }
        });
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL(url)]];
    request.timeoutInterval = 20;
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://a9dff57310a1c009a.app.workbuddy.host/" forHTTPHeaderField:@"Referer"];
    [request setValue:@"*/*" forHTTPHeaderField:@"Accept"];
    NSString *lgCookie = LGCookieHeader(); if (lgCookie.length) { [request setValue:lgCookie forHTTPHeaderField:@"Cookie"]; }
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (!data.length) { return; }
            UIImage *image = [UIImage imageWithData:data];
            if (image) {
                [data writeToFile:path atomically:YES];
                [cache setObject:image forKey:url];
                dispatch_async(dispatch_get_main_queue(), ^{ completion(image); });
                return;
            }
            NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
            if ([LGAntiBot isChallenge:text] && LGSolveChallenge(text) && kChallengeCookie.length) {
                NSMutableURLRequest *retry = [request mutableCopy];
                [retry setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"];
                [[[NSURLSession sharedSession] dataTaskWithRequest:retry completionHandler:^(NSData *d2, NSURLResponse *r2, NSError *e2) {
                    if (!d2.length) { return; }
                    UIImage *img2 = [UIImage imageWithData:d2];
                    if (!img2) { return; }
                    [d2 writeToFile:path atomically:YES];
                    [cache setObject:img2 forKey:url];
                    dispatch_async(dispatch_get_main_queue(), ^{ completion(img2); });
                }] resume];
            }
        }];
    [task resume];
}

/**
 * 头文件一直声明着这个方法，实现却漏了；设置页清缓存时一调就是 unrecognized selector，必崩。
 * url 为空表示整块清掉。
 */
+ (void)cancelFor:(NSString *)url {
    if (!url.length) {
        [LGMediaImageCache() removeAllObjects];
        return;
    }
    [LGMediaImageCache() removeObjectForKey:url];
    [[NSFileManager defaultManager] removeItemAtPath:[[self dir] stringByAppendingPathComponent:[self keyFor:url]] error:nil];
}

+ (void)videoFor:(NSString *)url progress:(void (^)(double))progress completion:(void (^)(NSString *, NSString *))completion {
    if (!url.length) { completion(nil, @"没有视频地址"); return; }
    NSString *dir = [[self dir] stringByAppendingPathComponent:@"videos"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *path = [dir stringByAppendingPathComponent:[[self keyFor:url] stringByAppendingString:@".mp4"]];
    if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
        completion(path, nil);
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL(url)]];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    NSString *lgCookie = LGCookieHeader(); if (lgCookie.length) { [request setValue:lgCookie forHTTPHeaderField:@"Cookie"]; }
    NSURLSessionDownloadTask *task = [[LGDownloader shared].session downloadTaskWithRequest:request];
    NSMutableDictionary *handler = [NSMutableDictionary dictionary];
    handler[@"dest"] = path;
    if (progress) { handler[@"p"] = [progress copy]; }
    handler[@"c"] = [completion copy];
    [LGDownloader shared].handlers[@(task.taskIdentifier)] = handler;
    [task resume];
}

@end
