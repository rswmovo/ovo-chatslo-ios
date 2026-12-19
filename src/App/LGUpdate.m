#import "LGUmbrella.h"
#import <SystemConfiguration/SystemConfiguration.h>

#pragma mark - 自动更新（GitHub Release）

NSString *LGAppVersion(void) {
    NSString *v = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    return v.length ? v : @"1.0";
}

BOOL LGVersionNewer(NSString *remote, NSString *local) {
    if (!remote.length) { return NO; }
    NSArray *a = [remote componentsSeparatedByString:@"."];
    NSArray *b = [(local.length ? local : @"0") componentsSeparatedByString:@"."];
    NSUInteger n = MAX(a.count, b.count);
    for (NSUInteger i = 0; i < n; i++) {
        NSInteger x = i < a.count ? [a[i] integerValue] : 0;
        NSInteger y = i < b.count ? [b[i] integerValue] : 0;
        if (x != y) { return x > y; }
    }
    return NO;
}

/** 检查下载下来的安装包：大小、ZIP 文件头。返回 nil 表示没问题，否则返回原因 */
NSString *LGCheckDownloadedPackage(NSString *path, int64_t expectedBytes) {
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    long long size = [attrs[NSFileSize] longLongValue];
    if (size <= 0) { return @"文件是空的"; }
    if (expectedBytes > 0 && size != expectedBytes) {
        return [NSString stringWithFormat:@"只下到 %.0f KB / 共 %.0f KB", size / 1024.0, expectedBytes / 1024.0];
    }
    NSFileHandle *fh = [NSFileHandle fileHandleForReadingAtPath:path];
    NSData *head = [fh readDataOfLength:4];
    [fh closeFile];
    const unsigned char *b = head.bytes;
    if (head.length < 4 || b[0] != 'P' || b[1] != 'K' || b[2] != 3 || b[3] != 4) {
        return @"不是有效的安装包";
    }
    return nil;
}

/** 当前是不是在移动数据上（没连 Wi-Fi） */
BOOL LGOnCellularNetwork(void) {
    SCNetworkReachabilityRef ref = SCNetworkReachabilityCreateWithName(NULL, "www.apple.com");
    if (!ref) { return NO; }
    SCNetworkReachabilityFlags flags = 0;
    BOOL cell = NO;
    if (SCNetworkReachabilityGetFlags(ref, &flags)) {
        cell = (flags & kSCNetworkReachabilityFlagsIsWWAN) != 0;
    }
    CFRelease(ref);
    return cell;
}

#pragma mark - 炫彩进度条

@interface LGRainbowProgress : UIView
@property (nonatomic, assign) CGFloat progress;
@end

@implementation LGRainbowProgress {
    CAGradientLayer *_grad;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [M3High() colorWithAlphaComponent:0.7];
        self.layer.cornerRadius = frame.size.height / 2;
        self.clipsToBounds = YES;
        _grad = [CAGradientLayer layer];
        _grad.frame = CGRectMake(0, 0, 0, frame.size.height);
        _grad.startPoint = CGPointMake(0, 0.5);
        _grad.endPoint = CGPointMake(1, 0.5);
        _grad.colors = @[
            (id)[UIColor colorWithRed:1.00 green:0.37 blue:0.43 alpha:1].CGColor,
            (id)[UIColor colorWithRed:1.00 green:0.76 blue:0.44 alpha:1].CGColor,
            (id)[UIColor colorWithRed:1.00 green:0.94 blue:0.48 alpha:1].CGColor,
            (id)[UIColor colorWithRed:0.42 green:0.91 blue:0.65 alpha:1].CGColor,
            (id)[UIColor colorWithRed:0.31 green:0.76 blue:0.97 alpha:1].CGColor,
            (id)[UIColor colorWithRed:0.61 green:0.48 blue:1.00 alpha:1].CGColor
        ];
        _grad.cornerRadius = frame.size.height / 2;
        _grad.hidden = YES;
        [self.layer addSublayer:_grad];

        CABasicAnimation *flow = [CABasicAnimation animationWithKeyPath:@"startPoint"];
        flow.fromValue = [NSValue valueWithCGPoint:CGPointMake(0, 0.5)];
        flow.toValue = [NSValue valueWithCGPoint:CGPointMake(0.6, 0.5)];
        flow.duration = 1.6;
        flow.autoreverses = YES;
        flow.repeatCount = HUGE_VALF;
        [_grad addAnimation:flow forKey:@"flow"];
        CABasicAnimation *flow2 = [CABasicAnimation animationWithKeyPath:@"endPoint"];
        flow2.fromValue = [NSValue valueWithCGPoint:CGPointMake(0.6, 0.5)];
        flow2.toValue = [NSValue valueWithCGPoint:CGPointMake(1, 0.5)];
        flow2.duration = 1.6;
        flow2.autoreverses = YES;
        flow2.repeatCount = HUGE_VALF;
        [_grad addAnimation:flow2 forKey:@"flow2"];
    }
    return self;
}

- (void)setProgress:(CGFloat)progress {
    _progress = MAX(0, MIN(1, progress));
    CGRect r = self.bounds;
    CGFloat w = MAX(r.size.height, r.size.width * _progress);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _grad.frame = CGRectMake(0, 0, w, r.size.height);
    [CATransaction commit];
    _grad.hidden = (_progress <= 0.001);
}

@end

UIViewController *LGUpdateTopController(void) {
    UIWindow *window = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w.isKeyWindow) { window = w; break; }
    }
    if (!window) { window = [UIApplication sharedApplication].windows.firstObject; }
    UIViewController *top = window.rootViewController;
    while (top) {
        if (top.presentedViewController) { top = top.presentedViewController; }
        else if ([top isKindOfClass:[UINavigationController class]]) { top = ((UINavigationController *)top).topViewController; }
        else if ([top isKindOfClass:[UITabBarController class]]) { top = ((UITabBarController *)top).selectedViewController; }
        else { break; }
    }
    return top;
}

void LGUpdateCheck(void (^done)(NSString *tag, NSString *ipa, NSString *page, NSString *body, NSString *error)) {
    NSURL *url = [NSURL URLWithString:@"https://api.github.com/repos/rswmovo/ovo-chatslo-ios/releases/latest"];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    [req setTimeoutInterval:15];
    [req setValue:[NSString stringWithFormat:@"ovo-chatslo-ios/%@", LGAppVersion()] forHTTPHeaderField:@"User-Agent"];
    [req setValue:@"application/vnd.github+json" forHTTPHeaderField:@"Accept"];
    [[[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        if (err) { if (done) { done(nil, nil, nil, nil, err.localizedDescription ?: @"网络错误"); } return; }
        NSInteger code = [(NSHTTPURLResponse *)resp statusCode];
        if (code != 200) { if (done) { done(nil, nil, nil, nil, [NSString stringWithFormat:@"服务器返回 %ld", (long)code]); } return; }
        NSDictionary *json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        if (![json isKindOfClass:[NSDictionary class]]) { if (done) { done(nil, nil, nil, nil, @"数据解析失败"); } return; }
        NSString *tag = STR(json[@"tag_name"]);
        if ([tag hasPrefix:@"v"] || [tag hasPrefix:@"V"]) { tag = [tag substringFromIndex:1]; }
        NSString *ipa = @"";
        for (NSDictionary *asset in json[@"assets"]) {
            if (![asset isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *name = [STR(asset[@"name"]) lowercaseString];
            if ([name hasSuffix:@".ipa"]) { ipa = STR(asset[@"browser_download_url"]); break; }
        }
        if (done) { done(tag, ipa, STR(json[@"html_url"]), STR(json[@"body"]), nil); }
    }] resume];
}


@implementation LGBlockButton
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) { [self addTarget:self action:@selector(lgHandleTap) forControlEvents:UIControlEventTouchUpInside]; }
    return self;
}
- (void)lgHandleTap { if (self.tapBlock) { self.tapBlock(); } }
@end


#pragma mark - 应用内下载新版本



/* 下载镜像：直连在前，两个 GitHub 加速站跟在后面 */
static NSArray *LGDownloadMirrors(NSString *url) {
    NSMutableArray *list = [NSMutableArray arrayWithObject:url];
    if ([url containsString:@"github.com"] || [url containsString:@"githubusercontent.com"]) {
        [list addObject:[@"https://ghfast.top/" stringByAppendingString:url]];
        [list addObject:[@"https://gh-proxy.com/" stringByAppendingString:url]];
    }
    return list;
}

@implementation LGUpdateDownloader

+ (instancetype)shared {
    static LGUpdateDownloader *one = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ one = [[LGUpdateDownloader alloc] init]; });
    return one;
}

- (void)startURL:(NSString *)urlString title:(NSString *)title {
    self.retryURLString = urlString;
    if (!urlString.length) { LGToast(@"下载地址无效"); return; }
    UIViewController *top = LGUpdateTopController();
    if (!top) { return; }
    [self dismissUI];

    self.fileName = [NSString stringWithFormat:@"ovo-chatslo-%@.ipa", title.length ? title : @"latest"];

    UIView *overlay = [[UIView alloc] initWithFrame:top.view.bounds];
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    [top.view addSubview:overlay];
    self.overlay = overlay;

    CGFloat width = MIN(top.view.bounds.size.width - 80, 280);
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((top.view.bounds.size.width - width) / 2, 0, width, 158)];
    card.backgroundColor = M3Surface();
    card.layer.cornerRadius = 24;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.center = overlay.center;
    [overlay addSubview:card];

    /* 走移动数据时换彩虹条并开超音速 */
    BOOL onCellular = LGOnCellularNetwork();
    self.turbo = onCellular;
    NSString *headTitle = onCellular
        ? [NSString stringWithFormat:@"超音速下载 %@", title.length ? title : @"新版本"]
        : [NSString stringWithFormat:@"正在下载 %@", title.length ? title : @"新版本"];
    [card addSubview:LBL(CGRectMake(20, 20, width - 40, 24), headTitle, 15, UIFontWeightSemibold, M3OnSurface())];

    if (onCellular) {
        LGRainbowProgress *rainbow = [[LGRainbowProgress alloc] initWithFrame:CGRectMake(20, 60, width - 40, 10)];
        [card addSubview:rainbow];
        self.rainbow = rainbow;
        self.bar = nil;
    } else {
        UIProgressView *bar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        bar.frame = CGRectMake(20, 62, width - 40, 6);
        bar.progressTintColor = M3Primary();
        bar.trackTintColor = M3High();
        bar.layer.cornerRadius = 3;
        bar.clipsToBounds = YES;
        [card addSubview:bar];
        self.bar = bar;
    }

    UILabel *pct = LBL(CGRectMake(20, 76, width - 40, 18),
                       onCellular ? @"超音速模式 · 移动数据加速中" : @"0%",
                       11, UIFontWeightRegular, onCellular ? M3Primary() : M3Variant());
    [card addSubview:pct];
    self.progressLabel = pct;

    LGBlockButton *cancel = [LGBlockButton buttonWithType:UIButtonTypeSystem];
    cancel.frame = CGRectMake(width - 96, 104, 76, 34);
    cancel.backgroundColor = M3High();
    cancel.layer.cornerRadius = 17;
    cancel.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    [cancel setTitleColor:M3Variant() forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    cancel.tapBlock = ^{ [weakSelf cancel]; };
    [card addSubview:cancel];

    NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
    config.timeoutIntervalForRequest = 60;
    self.session = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:[NSOperationQueue mainQueue]];
    if (onCellular) {
        self.expectedBytes = 0;
        self.chunkDone = 0;
        self.chunkTotal = 0;
        [self beginTurboProbe:urlString];
    } else {
        self.task = [self.session downloadTaskWithURL:[NSURL URLWithString:urlString]];
        self.expectedBytes = 0;
    }
    /* 切到别的 App 签名时，别让系统把下载挂起，半截文件就是这里来的 */
    self.bgTask = [[UIApplication sharedApplication] beginBackgroundTaskWithExpirationHandler:^{
        if (self.bgTask != 0 && self.bgTask != UIBackgroundTaskInvalid) {
            [[UIApplication sharedApplication] endBackgroundTask:self.bgTask];
            self.bgTask = UIBackgroundTaskInvalid;
        }
    }];
    if (!onCellular) { [self.task resume]; }
}

#pragma mark - 超音速分段

- (void)beginTurboProbe:(NSString *)urlString {
    self.chunkTasks = [NSMutableArray array];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlString]];
    [req setTimeoutInterval:20];
    [req setValue:@"bytes=0-1" forHTTPHeaderField:@"Range"];
    __weak typeof(self) weakSelf = self;
    [[self.session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self2 = weakSelf;
            if (!self2) { return; }
            NSHTTPURLResponse *http = [resp isKindOfClass:[NSHTTPURLResponse class]] ? (NSHTTPURLResponse *)resp : nil;
            NSString *cr = http ? STR([http allHeaderFields][@"Content-Range"]) : @"";
            long long total = 0;
            NSRange slash = [cr rangeOfString:@"/" options:NSBackwardsSearch];
            if (slash.location != NSNotFound) {
                total = [[cr substringFromIndex:slash.location + 1] longLongValue];
            }
            if (total <= 0 || http.statusCode != 206) {
                /* 不支持分段就退回单任务，别卡住用户 */
                LGToast(@"已切回普通下载");
                self2.progressLabel.text = @"0%";
                self2.task = [self2.session downloadTaskWithURL:[NSURL URLWithString:urlString]];
                [self2.task resume];
                return;
            }
            [self2 startTurboSegments:urlString total:total];
        });
    }] resume];
}

- (void)startTurboSegments:(NSString *)urlString total:(long long)total {
    self.chunkTotal = total;
    self.chunkDone = 0;
    NSString *dest = [NSTemporaryDirectory() stringByAppendingPathComponent:self.fileName];
    [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
    [[NSFileManager defaultManager] createFileAtPath:dest contents:nil attributes:nil];
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:dest];
    [fh truncateFileAtOffset:(unsigned long long)total];
    [fh closeFile];
    self.turboPath = dest;

    /* 段数按大小自适应：约 256KB 一段，最少 4 段最多 12 段 */
    long long rawSegs = total / (256 * 1024);
    NSInteger segs = (NSInteger)MAX(4, MIN(12, rawSegs));
    long long each = (total + segs - 1) / segs;
    self.chunksLeft = 0;
    self.chunkMirrors = LGDownloadMirrors(urlString);
    self.chunkTries = [NSMutableDictionary dictionary];
    for (NSInteger i = 0; i < segs; i++) {
        long long start = i * each;
        long long end = MIN(total - 1, start + each - 1);
        if (start > end) { break; }
        /* 段与段之间轮转镜像，直连和代理同时出力 */
        [self startChunkFrom:start to:end urlIndex:i];
    }
}

- (void)startChunkFrom:(long long)start to:(long long)end urlIndex:(NSInteger)urlIndex {
    if (self.chunkMirrors.count == 0) { return; }
    NSString *urlString = self.chunkMirrors[urlIndex % self.chunkMirrors.count];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlString]];
    [req setTimeoutInterval:60];
    [req setCachePolicy:NSURLRequestReloadIgnoringLocalCacheData];
    [req setValue:[NSString stringWithFormat:@"bytes=%lld-%lld", start, end] forHTTPHeaderField:@"Range"];
    NSURLSessionDownloadTask *t = [self.session downloadTaskWithRequest:req];
    t.taskDescription = [NSString stringWithFormat:@"%lld|%lld|%ld", start, end, (long)(urlIndex % self.chunkMirrors.count)];
    [self.chunkTasks addObject:t];
    self.chunksLeft += 1;
    [t resume];
}

/* 同一段没下全：换下一个镜像重试，最多三次 */
- (void)retryChunkStart:(long long)start end:(long long)end urlIndex:(NSInteger)urlIndex {
    NSNumber *tried = self.chunkTries[@(start)];
    NSInteger tries = tried ? tried.integerValue : 0;
    if (tries >= 3) {
        [self failTurbo:@"网络不稳，下载失败"];
        return;
    }
    self.chunkTries[@(start)] = @(tries + 1);
    [self startChunkFrom:start to:end urlIndex:urlIndex + 1];
}

- (void)failTurbo:(NSString *)reason {
    for (NSURLSessionDownloadTask *t in [self.chunkTasks copy]) { [t cancel]; }
    [self.chunkTasks removeAllObjects];
    if (self.turboPath.length) { [[NSFileManager defaultManager] removeItemAtPath:self.turboPath error:nil]; }
    [self dismissUI];
    LGToast(reason.length ? reason : @"下载失败，请检查网络");
}

- (void)cancel {
    if (self.task) { [self.task cancel]; }
    [self dismissUI];
}

- (void)dismissUI {
    [self.overlay removeFromSuperview];
    self.overlay = nil;
    for (NSURLSessionDownloadTask *t in self.chunkTasks) { [t cancel]; }
    self.chunkTasks = nil;
    self.turbo = NO;
    self.session = nil;
    self.task = nil;
    if (self.bgTask != 0 && self.bgTask != UIBackgroundTaskInvalid) {
        [[UIApplication sharedApplication] endBackgroundTask:self.bgTask];
        self.bgTask = UIBackgroundTaskInvalid;
    }
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask
      didWriteData:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten
totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
    if (self.turbo) {
        self.chunkDone += bytesWritten;
        CGFloat p = self.chunkTotal > 0 ? MIN(1.0, (CGFloat)self.chunkDone / (CGFloat)self.chunkTotal) : 0;
        [(LGRainbowProgress *)self.rainbow setProgress:p];
        self.progressLabel.text = [NSString stringWithFormat:@"超音速 %.0f%%  ·  %.1f MB", p * 100, self.chunkDone / 1048576.0];
        return;
    }
    self.expectedBytes = totalBytesExpectedToWrite;
    if (totalBytesExpectedToWrite <= 0) { return; }
    CGFloat p = (CGFloat)totalBytesWritten / (CGFloat)totalBytesExpectedToWrite;
    self.bar.progress = p;
    self.progressLabel.text = [NSString stringWithFormat:@"%.0f%%  ·  %.1f MB", p * 100, totalBytesWritten / 1048576.0];
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask
didFinishDownloadingToURL:(NSURL *)location {
    if (self.turbo) {
        long long start = 0, end = 0;
        NSInteger urlIndex = 0;
        sscanf(downloadTask.taskDescription.UTF8String ?: "", "%lld|%lld|%ld", &start, &end, (long *)&urlIndex);
        NSData *data = [NSData dataWithContentsOfURL:location];
        long long needed = end - start + 1;
        if (data.length != needed) {
            [self.chunkTasks removeObject:downloadTask];
            self.chunksLeft = MAX(0, self.chunksLeft - 1);
            [self retryChunkStart:start end:end urlIndex:urlIndex];
            return;
        }
        NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:self.turboPath];
        if (fh) {
            [fh seekToFileOffset:(unsigned long long)start];
            [fh writeData:data];
            [fh closeFile];
        }
        [self.chunkTasks removeObject:downloadTask];
        self.chunksLeft -= 1;
        if (self.chunksLeft <= 0) {
            [(LGRainbowProgress *)self.rainbow setProgress:1.0];
            NSString *why = LGCheckDownloadedPackage(self.turboPath, self.chunkTotal);
            if (why.length) {
                [[NSFileManager defaultManager] removeItemAtPath:self.turboPath error:nil];
                [self dismissUI];
                LGToast([NSString stringWithFormat:@"下载不完整：%@", why]);
                return;
            }
            self.savedURL = [NSURL fileURLWithPath:self.turboPath];
            [self finish];
        }
        return;
    }
    NSString *dest = [NSTemporaryDirectory() stringByAppendingPathComponent:self.fileName];
    [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
    NSError *err = nil;
    BOOL ok = [[NSFileManager defaultManager] moveItemAtURL:location toURL:[NSURL fileURLWithPath:dest] error:&err];
    if (!ok) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self dismissUI];
            LGToast(@"保存失败，请重试");
        });
        return;
    }
    NSString *why = LGCheckDownloadedPackage(dest, self.expectedBytes);
    if (why.length) {
        [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
        NSString *url = self.fileName.length ? self.retryURLString : nil;
        if (url.length && self.retryCount < 1) {
            self.retryCount += 1;
            dispatch_async(dispatch_get_main_queue(), ^{
                [self dismissUI];
                LGToast([NSString stringWithFormat:@"下载不完整（%@），已重试", why]);
                [self startURL:url title:self.fileName];
            });
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [self dismissUI];
            LGToast([NSString stringWithFormat:@"下载不完整：%@。请重试，或用浏览器下载", why]);
        });
        return;
    }
    self.savedURL = [NSURL fileURLWithPath:dest];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self finish];
    });
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (error) {
        if (self.turbo) {
            if (error.code == NSURLErrorCancelled) { return; }
            long long start = 0, end = 0;
            NSInteger urlIndex = 0;
            sscanf(task.taskDescription.UTF8String ?: "", "%lld|%lld|%ld", &start, &end, (long *)&urlIndex);
            if (end > start) {
                [self.chunkTasks removeObject:task];
                self.chunksLeft = MAX(0, self.chunksLeft - 1);
                [self retryChunkStart:start end:end urlIndex:urlIndex];
                return;
            }
            [self failTurbo:@"下载失败，请检查网络"];
            return;
        }
        [self dismissUI];
        if (error.code != NSURLErrorCancelled) { LGToast(@"下载失败，请检查网络"); }
    }
}

- (void)finish {
    [self dismissUI];
    UIViewController *top = LGUpdateTopController();
    if (!top || !self.savedURL) { return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"下载完成"
                                                                  message:self.fileName
                                                           preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存到「文件」" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [weakSelf exportToFiles];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"用其他应用打开" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [weakSelf openInOtherApp];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    if (alert.popoverPresentationController) {
        alert.popoverPresentationController.sourceView = top.view;
        alert.popoverPresentationController.sourceRect = CGRectMake(top.view.bounds.size.width / 2, top.view.bounds.size.height, 1, 1);
    }
    [top presentViewController:alert animated:YES completion:nil];
}

- (void)exportToFiles {
    UIViewController *top = LGUpdateTopController();
    if (!top || !self.savedURL) { return; }
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForExportingURLs:@[self.savedURL] asCopy:YES];
    picker.delegate = self;
    [top presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    LGToast(@"已保存到「文件」");
}

- (void)openInOtherApp {
    UIViewController *top = LGUpdateTopController();
    if (!top || !self.savedURL) { return; }
    gLGShareDoc = [UIDocumentInteractionController interactionControllerWithURL:self.savedURL];
    gLGShareDoc.UTI = @"com.apple.itunes.ipa";
    BOOL shown = [gLGShareDoc presentOpenInMenuFromRect:CGRectMake(top.view.bounds.size.width / 2, top.view.bounds.size.height - 60, 1, 1)
                                                 inView:top.view animated:YES];
    if (!shown) { LGToast(@"没有可打开该文件的应用"); }
}

@end

void LGUpdateShowSheet(NSString *tag, NSString *target, NSString *body) {
    UIViewController *top = LGUpdateTopController();
    if (!top) { return; }
    UIView *overlay = [[UIView alloc] initWithFrame:top.view.bounds];
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    overlay.tag = 9911;
    overlay.alpha = 0;

    CGFloat width = MIN(top.view.bounds.size.width - 72, 330);
    UIFont *noteFont = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    CGFloat noteMaxH = MIN(320, top.view.bounds.size.height - 260);
    CGSize noteSize = body.length
        ? [body boundingRectWithSize:CGSizeMake(width - 44, noteMaxH)
                             options:(NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading)
                          attributes:@{NSFontAttributeName: noteFont} context:nil].size
        : CGSizeZero;
    CGFloat bodyH = body.length ? MAX(36, ceil(noteSize.height) + 4) : 0;
    CGFloat cardH = 118 + bodyH + 52 + 58;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((top.view.bounds.size.width - width) / 2, 0, width, cardH)];
    card.backgroundColor = M3Surface();
    card.layer.cornerRadius = 26;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.center = CGPointMake(overlay.center.x, overlay.center.y);
    [overlay addSubview:card];

    UILabel *title = LBL(CGRectMake(22, 20, width - 44, 26),
                         [NSString stringWithFormat:@"发现新版本 %@", tag], 18, UIFontWeightBold, M3OnSurface());
    [card addSubview:title];
    UILabel *desc = LBL(CGRectMake(22, 50, width - 44, 20),
                        [NSString stringWithFormat:@"当前版本 %@", LGAppVersion()],
                        12, UIFontWeightRegular, M3Variant());
    [card addSubview:desc];

    if (bodyH > 0) {
        UIView *notesBox = [[UIView alloc] initWithFrame:CGRectMake(22, 72, width - 44, bodyH)];
        notesBox.backgroundColor = M3High();
        notesBox.layer.cornerRadius = 12;
        notesBox.layer.cornerCurve = kCACornerCurveContinuous;
        notesBox.clipsToBounds = YES;
        [card addSubview:notesBox];

        UIScrollView *noteScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, width - 44, bodyH)];
        noteScroll.showsVerticalScrollIndicator = bodyH >= noteMaxH;
        [notesBox addSubview:noteScroll];

        UILabel *notes = [[UILabel alloc] initWithFrame:CGRectMake(12, 8, width - 68, bodyH - 16)];
        notes.text = body;
        notes.font = noteFont;
        notes.textColor = M3OnSurface();
        notes.numberOfLines = 0;
        [notes sizeToFit];
        notes.frame = CGRectMake(12, 8, width - 68, notes.frame.size.height);
        [noteScroll addSubview:notes];
        noteScroll.contentSize = CGSizeMake(width - 44, notes.frame.size.height + 16);
    }

    CGFloat buttonY = 76 + bodyH + 10;
    LGBlockButton *later = [LGBlockButton buttonWithType:UIButtonTypeSystem];
    later.frame = CGRectMake(22, buttonY + 52, 78, 42);
    later.backgroundColor = M3High();
    later.layer.cornerRadius = 21;
    later.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [later setTitle:@"稍后" forState:UIControlStateNormal];
    [later setTitleColor:M3Variant() forState:UIControlStateNormal];
    [card addSubview:later];

    LGBlockButton *browser = [LGBlockButton buttonWithType:UIButtonTypeSystem];
    browser.frame = CGRectMake(22, buttonY, width - 44, 42);
    browser.backgroundColor = [UIColor clearColor];
    browser.layer.cornerRadius = 21;
    browser.layer.borderWidth = 1;
    browser.layer.borderColor = [M3Primary() colorWithAlphaComponent:0.45].CGColor;
    browser.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [browser setTitle:@"用浏览器下载（系统安装）" forState:UIControlStateNormal];
    [browser setTitleColor:M3Primary() forState:UIControlStateNormal];
    [card addSubview:browser];

    LGBlockButton *go = [LGBlockButton buttonWithType:UIButtonTypeSystem];
    go.frame = CGRectMake(width - 128, buttonY + 52, 106, 42);
    go.backgroundColor = M3Primary();
    go.layer.cornerRadius = 21;
    go.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [go setTitle:@"应用内下载" forState:UIControlStateNormal];
    [go setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [card addSubview:go];

    [top.view addSubview:overlay];
    [UIView animateWithDuration:0.18 animations:^{ overlay.alpha = 1; }];

    void (^close)(void) = ^{
        [UIView animateWithDuration:0.15 animations:^{ overlay.alpha = 0; } completion:^(BOOL finished) { [overlay removeFromSuperview]; }];
    };
    later.tapBlock = close;
    browser.tapBlock = ^{
        close();
        if (target.length) {
            [[UIApplication sharedApplication] openURL:[NSURL URLWithString:target] options:@{} completionHandler:nil];
        }
    };
    go.tapBlock = ^{
        close();
        if (target.length) {
            [[LGUpdateDownloader shared] startURL:target title:tag];
        }
    };
}

void LGUpdateAutoCheck(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults objectForKey:@"lg.autoUpdate"] && ![defaults boolForKey:@"lg.autoUpdate"]) { return; }
    LGUpdateCheck(^(NSString *tag, NSString *ipa, NSString *page, NSString *body, NSString *error) {
        if (error.length || !LGVersionNewer(tag, LGAppVersion())) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *target = ipa.length ? ipa : page;
            LGUpdateShowSheet(tag, target, body);
        });
    });
}


@implementation LGUpdateViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"自动更新");
    CGFloat w = self.view.bounds.size.width;
    self.status = [NSString stringWithFormat:@"当前版本 %@", LGAppVersion()];
    [self.view addSubview:LBL(CGRectMake(16, 108, w - 32, 34), self.status, 12, UIFontWeightRegular, M3Variant())];
    self.table = LGAddTable(self, self, CGRectMake(0, 152, w, self.view.bounds.size.height - 152));
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"更新设置" : @"版本";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : 2;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"upd"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"upd"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    if (indexPath.section == 0) {
        cell.textLabel.text = @"自动检查更新";
        cell.detailTextLabel.text = @"启动时自动检测，发现新版本提示下载";
        UISwitch *sw = [[UISwitch alloc] init];
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        sw.on = [defaults objectForKey:@"lg.autoUpdate"] ? [defaults boolForKey:@"lg.autoUpdate"] : YES;
        sw.onTintColor = M3Primary();
        [sw addTarget:self action:@selector(autoChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    } else if (indexPath.row == 0) {
        cell.textLabel.text = @"立即检查";
        cell.detailTextLabel.text = self.status;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    } else {
        cell.textLabel.text = @"更新源";
        cell.detailTextLabel.text = @"github.com/rswmovo/ovo-chatslo-ios";
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    return cell;
}

- (void)autoChanged:(UISwitch *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:sender.on forKey:@"lg.autoUpdate"];
    [defaults synchronize];
    LGToast(sender.on ? @"已开启自动更新" : @"已关闭自动更新");
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1 && indexPath.row == 1) {
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:@"https://github.com/rswmovo/ovo-chatslo-ios/releases"]
                                           options:@{} completionHandler:nil];
        return;
    }
    if (indexPath.section == 1 && indexPath.row == 0) {
        self.status = @"正在检查…";
        [tableView reloadData];
        LGUpdateCheck(^(NSString *tag, NSString *ipa, NSString *page, NSString *body, NSString *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error.length) {
                    self.status = [NSString stringWithFormat:@"检查失败：%@", error];
                    [self.table reloadData];
                    LGToast(@"检查失败，请检查网络");
                    return;
                }
                if (!LGVersionNewer(tag, LGAppVersion())) {
                    self.status = [NSString stringWithFormat:@"已是最新版本 %@", LGAppVersion()];
                    [self.table reloadData];
                    LGToast(@"已是最新版本");
                    return;
                }
                self.status = [NSString stringWithFormat:@"发现新版本 %@", tag];
                [self.table reloadData];
                NSString *target = ipa.length ? ipa : page;
                UIAlertController *alert = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"新版本 %@", tag]
                                                                               message:(body.length ? body : @"是否下载安装包？")
                                                                        preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
                [alert addAction:[UIAlertAction actionWithTitle:@"应用内下载" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                    if (target.length) { [[LGUpdateDownloader shared] startURL:target title:tag]; }
                }]];
                [alert addAction:[UIAlertAction actionWithTitle:@"浏览器下载" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                    if (target.length) { [[UIApplication sharedApplication] openURL:[NSURL URLWithString:target] options:@{} completionHandler:nil]; }
                }]];
                [self presentViewController:alert animated:YES completion:nil];
            });
        });
    }
}

@end
