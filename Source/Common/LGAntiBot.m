#import "LGAntiBot.h"

@implementation LGAntiBot

+ (instancetype)shared {
    static LGAntiBot *bot = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ bot = [[LGAntiBot alloc] init]; bot.waiters = [NSMutableArray array]; });
    return bot;
}

+ (BOOL)isChallenge:(NSString *)text {
    if (!text.length) { return NO; }
    return [text rangeOfString:@"__test="].location != NSNotFound ||
           [text rangeOfString:@"slowAES"].location != NSNotFound ||
           [text rangeOfString:@"aes.js"].location != NSNotFound ||
           [text rangeOfString:@"__jsl"].location != NSNotFound;
}

+ (BOOL)hasCookie {
    for (NSHTTPCookie *cookie in [[NSHTTPCookieStorage sharedHTTPCookieStorage] cookies]) {
        if ([cookie.domain rangeOfString:@"chatluo.rf.gd"].location != NSNotFound &&
            [cookie.name rangeOfString:@"jsl"].location != NSNotFound) { return YES; }
    }
    return NO;
}

- (void)ensure:(void (^)(BOOL))completion {
    if ([LGAntiBot hasCookie] && !self.running) {
        completion(YES);
        return;
    }
    [self.waiters addObject:[completion copy]];
    if (self.running) { return; }
    self.running = YES;
    self.ticks = 0;

    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    config.websiteDataStore = [WKWebsiteDataStore defaultDataStore];
    self.webView = [[WKWebView alloc] initWithFrame:CGRectMake(0, 0, 320, 480) configuration:config];
    self.webView.navigationDelegate = self;
    self.webView.customUserAgent = nil;
    NSURLRequest *request = [NSURLRequest requestWithURL:[NSURL URLWithString:@"https://chatluo.rf.gd/"]
                                             cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                         timeoutInterval:20];
    [self.webView loadRequest:request];
    [self poll];
}

- (void)poll {
    self.ticks++;
    if (self.ticks > 24) { [self finish:NO]; return; }
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.55 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) self_ = weakSelf;
        if (!self_ || !self_.running) { return; }
        [self_.webView evaluateJavaScript:@"document.cookie" completionHandler:^(id result, NSError *error) {
            NSString *cookieText = [result isKindOfClass:[NSString class]] ? result : @"";
            BOOL gotJS = [cookieText rangeOfString:@"jsl"].location != NSNotFound;
            [self_ harvest:gotJS];
        }];
    });
}

- (void)harvest:(BOOL)gotJS {
    __weak typeof(self) weakSelf = self;
    [[WKWebsiteDataStore defaultDataStore].httpCookieStore getAllCookies:^(NSArray<NSHTTPCookie *> *cookies) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSHTTPCookieStorage *storage = [NSHTTPCookieStorage sharedHTTPCookieStorage];
        BOOL copied = NO;
        for (NSHTTPCookie *cookie in cookies) {
            if ([cookie.domain rangeOfString:@"chatluo.rf.gd"].location != NSNotFound) {
                [storage setCookie:cookie];
                if ([cookie.name rangeOfString:@"jsl"].location != NSNotFound) { copied = YES; }
            }
        }
        if (copied) { [self_ finish:YES]; return; }
        if (!self_.running) { return; }
        [self_ poll];
    }];
}

- (void)finish:(BOOL)ok {
    if (!self.running) { return; }
    self.running = NO;
    NSArray *waiters = [self.waiters copy];
    [self.waiters removeAllObjects];
    for (void (^block)(BOOL) in waiters) { block(ok); }
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    [self harvest:YES];
}

@end
