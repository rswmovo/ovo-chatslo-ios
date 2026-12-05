#import "LGMedia.h"

@implementation LGMedia

+ (NSString *)dir {
    NSString *base = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dir = [base stringByAppendingPathComponent:@"LGMedia"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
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
    static NSCache *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [[NSCache alloc] init]; cache.countLimit = 200; });
    UIImage *cached = [cache objectForKey:url];
    if (cached) { completion(cached); return; }
    NSString *path = [[self dir] stringByAppendingPathComponent:[self keyFor:url]];
    if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
        UIImage *image = [UIImage imageWithContentsOfFile:path];
        if (image) { [cache setObject:image forKey:url]; completion(image); return; }
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    request.timeoutInterval = 20;
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
    [request setValue:@"*/*" forHTTPHeaderField:@"Accept"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (!data.length) { return; }
            UIImage *image = [UIImage imageWithData:data];
            if (image) {
                [data writeToFile:path atomically:YES];
                [cache setObject:image forKey:url];
                completion(image);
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
                    completion(img2);
                }] resume];
            }
        }];
    [task resume];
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
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    NSURLSessionDownloadTask *task = [[LGDownloader shared].session downloadTaskWithRequest:request];
    NSMutableDictionary *handler = [NSMutableDictionary dictionary];
    handler[@"dest"] = path;
    if (progress) { handler[@"p"] = [progress copy]; }
    handler[@"c"] = [completion copy];
    [LGDownloader shared].handlers[@(task.taskIdentifier)] = handler;
    [task resume];
}

@end
