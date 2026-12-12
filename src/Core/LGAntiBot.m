#import "LGUmbrella.h"

#pragma mark - 反爬挑战桥（/aes.js · 加速乐 __jsl_clearance）


/* 统一拼 Cookie：__test 解法 cookie + 加速乐 jsl 落地 cookie + 本地存储里的站内 cookie */
NSString *LGCookieHeader(void) {
    NSMutableArray *parts = [NSMutableArray array];
    if (kChallengeCookie.length) { [parts addObject:kChallengeCookie]; }
    for (NSHTTPCookie *cookie in [[NSHTTPCookieStorage sharedHTTPCookieStorage] cookies]) {
        if ([cookie.domain rangeOfString:@"a9dff57310a1c009a.app.workbuddy.host"].location == NSNotFound) { continue; }
        if (!cookie.name.length || !cookie.value.length) { continue; }
        [parts addObject:[NSString stringWithFormat:@"%@=%@", cookie.name, cookie.value]];
    }
    return [parts componentsJoinedByString:@"; "];
}

void LGSeedPreviewData(void);
void LGSetDeviceOrientation(UIInterfaceOrientation orientation) {
    @try {
        [[UIDevice currentDevice] setValue:@(orientation) forKey:@"orientation"];
        [UIViewController attemptRotationToDeviceOrientation];
    } @catch (__unused NSException *exception) { }
}
BOOL LGIsGuest(void) { return gGuestMode; }

NSData *LGHexToData(NSString *hex) {
    if (!hex.length || hex.length % 2) { return nil; }
    NSMutableData *data = [NSMutableData dataWithLength:hex.length / 2];
    unsigned char *bytes = data.mutableBytes;
    for (NSUInteger i = 0; i < hex.length / 2; i++) {
        unsigned int value = 0;
        [[NSScanner scannerWithString:[hex substringWithRange:NSMakeRange(i * 2, 2)]] scanHexInt:&value];
        bytes[i] = (unsigned char)value;
    }
    return data;
}

NSString *LGDataToHex(NSData *data) {
    NSMutableString *hex = [NSMutableString stringWithCapacity:data.length * 2];
    const unsigned char *bytes = data.bytes;
    for (NSUInteger i = 0; i < data.length; i++) {
        [hex appendFormat:@"%02x", bytes[i]];
    }
    return hex;
}

BOOL LGSolveChallenge(NSString *text) {
    NSRegularExpression *re = [NSRegularExpression
        regularExpressionWithPattern:@"toNumbers\\(\"([0-9a-fA-F]+)\"\\),b=toNumbers\\(\"([0-9a-fA-F]+)\"\\),c=toNumbers\\(\"([0-9a-fA-F]+)\"\\)"
                             options:0 error:nil];
    NSTextCheckingResult *match = [re firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!match || match.numberOfRanges < 4) { return NO; }
    NSData *key = LGHexToData([text substringWithRange:[match rangeAtIndex:1]]);
    NSData *iv  = LGHexToData([text substringWithRange:[match rangeAtIndex:2]]);
    NSData *cipher = LGHexToData([text substringWithRange:[match rangeAtIndex:3]]);
    if (key.length != 16 || iv.length != 16 || cipher.length == 0 || cipher.length % 16 != 0) { return NO; }

    NSMutableData *out = [NSMutableData dataWithLength:cipher.length];
    size_t moved = 0;
    CCCryptorStatus status = CCCrypt(kCCDecrypt, kCCAlgorithmAES128, 0,
                                     key.bytes, key.length, iv.bytes,
                                     cipher.bytes, cipher.length,
                                     out.mutableBytes, out.length, &moved);
    if (status != kCCSuccess || moved == 0) { return NO; }
    out.length = moved;
    kChallengeCookie = [@"__test=" stringByAppendingString:LGDataToHex(out)];
    return YES;
}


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
        if ([cookie.domain rangeOfString:@"a9dff57310a1c009a.app.workbuddy.host"].location == NSNotFound) { continue; }
        if (!cookie.name.length || !cookie.value.length) { continue; }
        if ([cookie.name rangeOfString:@"jsl"].location != NSNotFound ||
            [cookie.name rangeOfString:@"__test"].location != NSNotFound) { return YES; }
    }
    return NO;
}

+ (void)refresh:(void (^)(BOOL ok))completion {
    NSHTTPCookieStorage *storage = [NSHTTPCookieStorage sharedHTTPCookieStorage];
    for (NSHTTPCookie *cookie in [[storage cookies] copy]) {
        if ([cookie.domain rangeOfString:@"a9dff57310a1c009a.app.workbuddy.host"].location != NSNotFound) { [storage deleteCookie:cookie]; }
    }
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.jsl"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    kChallengeCookie = nil;
    LGAntiBot *bot = [LGAntiBot shared];
    bot.running = NO;
    [bot.waiters removeAllObjects];
    [bot ensure:completion ?: ^(BOOL ok) { }];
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
    NSURLRequest *request = [NSURLRequest requestWithURL:[NSURL URLWithString:@"https://a9dff57310a1c009a.app.workbuddy.host/"]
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
            if ([cookie.domain rangeOfString:@"a9dff57310a1c009a.app.workbuddy.host"].location != NSNotFound) {
                [storage setCookie:cookie];
                if ([cookie.name rangeOfString:@"jsl"].location != NSNotFound) { copied = YES; }
            }
        }
        if (copied) {
            for (NSHTTPCookie *cookie in cookies) {
                if ([cookie.name rangeOfString:@"jsl"].location != NSNotFound) {
                    [[NSUserDefaults standardUserDefaults] setObject:[NSString stringWithFormat:@"%@=%@", cookie.name, cookie.value]
                                                              forKey:@"lg.jsl"];
                    [[NSUserDefaults standardUserDefaults] setDouble:[[NSDate date] timeIntervalSince1970]
                                                               forKey:@"lg.jsl.time"];
                    [[NSUserDefaults standardUserDefaults] synchronize];
                    break;
                }
            }
            [self_ finish:YES];
            return;
        }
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

/* 启动时先恢复上次拿到的 jsl cookie，没有就用 WebView 过一遍挑战 */

/* 所有请求在第一次发出前先等反爬 cookie 就绪，最多等 9 秒，等不到就照旧发出去 */
void LGEnsureChallengeCookie(void (^then)(void)) {
    if (!then) { return; }
    if (gChallengeGateDone || [LGAntiBot hasCookie]) {
        dispatch_async(dispatch_get_main_queue(), ^{ then(); });
        return;
    }
    if (!gChallengeWaiters) { gChallengeWaiters = [NSMutableArray array]; }
    [gChallengeWaiters addObject:[then copy]];
    static BOOL started = NO;
    if (started) { return; }
    started = YES;
    __block BOOL finished = NO;
    void (^finish)(void) = ^{
        if (finished) { return; }
        finished = YES;
        gChallengeGateDone = YES;
        NSArray *waiters = [gChallengeWaiters copy];
        [gChallengeWaiters removeAllObjects];
        for (void (^block)(void) in waiters) { block(); }
    };
    [[LGAntiBot shared] ensure:^(BOOL ok) {
        dispatch_async(dispatch_get_main_queue(), ^{ finish(); });
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        finish();
    });
}

void LGChallengePreflight(void) {
    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.jsl"];
    if (saved.length) {
        NSRange eq = [saved rangeOfString:@"="];
        if (eq.location != NSNotFound) {
            NSString *name = [saved substringToIndex:eq.location];
            NSString *value = [saved substringFromIndex:eq.location + 1];
            NSHTTPCookie *cookie = [NSHTTPCookie cookieWithProperties:@{
                NSHTTPCookieName: name, NSHTTPCookieValue: value,
                NSHTTPCookieDomain: @".a9dff57310a1c009a.app.workbuddy.host", NSHTTPCookiePath: @"/",
                NSHTTPCookieSecure: @"TRUE"}];
            if (cookie) { [[NSHTTPCookieStorage sharedHTTPCookieStorage] setCookie:cookie]; }
        }
    }
    double savedAt = [[NSUserDefaults standardUserDefaults] doubleForKey:@"lg.jsl.time"];
    BOOL stale = (savedAt <= 0) || ([[NSDate date] timeIntervalSince1970] - savedAt > 6 * 3600);
    if (![LGAntiBot hasCookie] || stale) {
        [LGAntiBot refresh:^(BOOL ok) { }];
    }
}


/* 与源码 LSolveChallenge 完全一致的解法：
   抓 a,b,c 三段 hex → AES-128-CBC 解密（key=a, iv=b, 密文=c, 无填充）
   → 解密字节整体转 hex → cookie "__test=<hex>" */
