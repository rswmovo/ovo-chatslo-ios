#import "LGDownloader.h"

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
