#import "LGUmbrella.h"

/* 文件级辅助函数（原在类体内） */
NSInteger LGLineCount(NSString *text) {
    if (!text.length) { return 0; }
    NSInteger lines = 1;
    for (NSUInteger i = 0; i < text.length; i++) {
        if ([text characterAtIndex:i] == '\n') { lines++; }
    }
    return lines;
}

BOOL LGTextIsLong(NSString *text) {
    return text.length > 100;
}

NSString *LGFoldText(NSString *text) {
    if (!text.length) { return @""; }
    NSUInteger limit = MIN((NSUInteger)100, text.length);
    return [[text substringToIndex:limit] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

NSURLSession *LGSendSession(void) {
    static NSURLSession *session = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration ephemeralSessionConfiguration];
        cfg.timeoutIntervalForRequest = 45;
        cfg.timeoutIntervalForResource = 90;
        cfg.HTTPMaximumConnectionsPerHost = 8;
        cfg.HTTPShouldUsePipelining = NO;
        cfg.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        session = [NSURLSession sessionWithConfiguration:cfg];
    });
    return session;
}

BOOL LGIsLatencySensitivePath(NSString *path) {
    return [path isEqualToString:@"/typing"] ||
           [path isEqualToString:@"/ack"] || [path isEqualToString:@"/read"] ||
           [path hasPrefix:@"/stream"] || [path hasPrefix:@"/comment"];
}

NSArray *Candidates(NSString *path) {
    NSString *api = @"https://a9dff57310a1c009a.app.workbuddy.host/api";
    NSString *root = @"https://a9dff57310a1c009a.app.workbuddy.host";
    NSMutableArray *list = [NSMutableArray array];
    if (gGoodPrefix && [gGoodPrefix isEqualToString:root]) {
        [list addObject:[root stringByAppendingString:path]];
        [list addObject:[api stringByAppendingString:path]];
    } else {
        [list addObject:[api stringByAppendingString:path]];
        [list addObject:[root stringByAppendingString:path]];
    }
    return list;
}

#pragma mark - 网络


@implementation LGAPI

/* 超长消息折叠：几千字的消息直接排版会把聊天页拖死 */

/* 发送单独一条连接池：长轮询/图片请求排队时不会把 /send 堵到超时 */


+ (NSDictionary *)normalize:(NSDictionary *)json {
    NSMutableDictionary *out = [json mutableCopy];
    if (!out[@"ok"]) {
        id code = out[@"code"] ?: out[@"status"];
        if ([code respondsToSelector:@selector(integerValue)]) {
            out[@"ok"] = @([code integerValue] == 0);
        } else if (out[@"success"]) {
            out[@"ok"] = out[@"success"];
        }
    }
    if (!out[@"token"] && [out[@"data"] isKindOfClass:[NSDictionary class]]) {
        NSDictionary *data = out[@"data"];
        if (data[@"token"]) { out[@"token"] = data[@"token"]; }
        if (!out[@"user"] && [data[@"user"] isKindOfClass:[NSDictionary class]]) { out[@"user"] = data[@"user"]; }
    }
    return out;
}

+ (void)request:(NSString *)method path:(NSString *)path body:(NSDictionary *)body
     completion:(void (^)(NSDictionary *, NSError *))completion {
    if (gGuestMode) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil, [NSError errorWithDomain:@"lg.guest" code:-1
                                            userInfo:@{NSLocalizedDescriptionKey: @"游客模式：请登录账号后使用该功能"}]);
        });
        return;
    }
    /* 发消息不进等待门：没拿到挑战 cookie 也直接发，服务端回挑战再兜底刷新，
       否则首次发消息会被 gate 卡住最多 9 秒 */
    if ([path hasPrefix:@"/send"]) {
        NSArray *urls = Candidates(path);
        [self attempt:method urls:[urls mutableCopy] body:body index:0
             completion:completion lastStatus:0 lastSnippet:@""];
        return;
    }
    LGEnsureChallengeCookie(^{
        NSArray *urls = Candidates(path);
        [self attempt:method urls:[urls mutableCopy] body:body index:0
             completion:completion lastStatus:0 lastSnippet:@""];
    });
}

+ (void)attempt:(NSString *)method urls:(NSMutableArray *)urls body:(NSDictionary *)body index:(NSUInteger)index
      completion:(void (^)(NSDictionary *, NSError *))completion lastStatus:(NSInteger)lastStatus lastSnippet:(NSString *)lastSnippet {
    [self attempt:method urls:urls body:body index:index completion:completion
        lastStatus:lastStatus lastSnippet:lastSnippet botTries:0];
}

+ (void)attempt:(NSString *)method urls:(NSMutableArray *)urls body:(NSDictionary *)body index:(NSUInteger)index
      completion:(void (^)(NSDictionary *, NSError *))completion lastStatus:(NSInteger)lastStatus
     lastSnippet:(NSString *)lastSnippet botTries:(NSInteger)botTries {
    if (index >= urls.count) {
        NSString *message = [NSString stringWithFormat:@"服务器返回异常 (HTTP %ld) %@\n%@", (long)lastStatus, lastSnippet,
                             urls.count ? urls.lastObject : @""];
        completion(nil, [NSError errorWithDomain:@"lg" code:lastStatus
                                         userInfo:@{NSLocalizedDescriptionKey: message}]);
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL(urls[index])]];
    request.HTTPMethod = method;
    BOOL isVaccCreate = [urls[index] rangeOfString:@"/vacc"].location != NSNotFound &&
                        [urls[index] rangeOfString:@"/vacc_of"].location == NSNotFound;
    BOOL isSend = [urls[index] rangeOfString:@"/send"].location != NSNotFound;
    BOOL isComment = [urls[index] rangeOfString:@"/comment"].location != NSNotFound;
    BOOL isStream = [urls[index] rangeOfString:@"/stream"].location != NSNotFound;
    BOOL isDanmaku = [urls[index] rangeOfString:@"/danmaku"].location != NSNotFound;
    BOOL isForum = [urls[index] rangeOfString:@"/forum_"].location != NSNotFound;
    BOOL isMoment = [urls[index] rangeOfString:@"/moment"].location != NSNotFound;
    BOOL isAI = [urls[index] rangeOfString:@"/ai"].location != NSNotFound;
    if (isAI) { request.timeoutInterval = 120; }
    else if (isVaccCreate) { request.timeoutInterval = 30; }
    else if (isStream) { request.timeoutInterval = 9; }
    else if (isSend) { request.timeoutInterval = 45; }
    else if (isForum || isMoment || isDanmaku || isComment) { request.timeoutInterval = 60; }
    else { request.timeoutInterval = 45; }
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://a9dff57310a1c009a.app.workbuddy.host/" forHTTPHeaderField:@"Referer"];
    NSString *token = [LGSession token];
    if (token.length) { [request setValue:token forHTTPHeaderField:@"X-Token"]; }
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    NSString *lgCookie = LGCookieHeader(); if (lgCookie.length) { [request setValue:lgCookie forHTTPHeaderField:@"Cookie"]; }
    if (body) {
        [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        /* 公钥上传不走那层传输加密：服务端只按字段解 content/text，加了就变乱码 */
        if ([urls[index] rangeOfString:@"/e2e_pub"].location != NSNotFound) {
            NSData *plain = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
            if (plain) { request.HTTPBody = plain; }
        } else {
            LGEncryptBody(request, body);
        }
    }
    NSURLSession *lgSession = isSend ? LGSendSession() : [NSURLSession sharedSession];
    NSURLSessionDataTask *task = [lgSession dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                NSHTTPURLResponse *http = [response isKindOfClass:[NSHTTPURLResponse class]] ? (NSHTTPURLResponse *)response : nil;
                NSInteger status = http ? http.statusCode : 0;
                NSString *text = data.length ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"";
                if (!text.length && data.length) {
                    text = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding] ?: @"";
                }
                NSString *snippet = text.length > 90 ? [[text substringToIndex:90] stringByReplacingOccurrencesOfString:@"\n" withString:@" "] : [text stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
                id json = nil;
                if (data.length) { json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil]; }
                if ([json isKindOfClass:[NSDictionary class]]) {
                    NSString *full = urls[index];
                    for (NSString *prefix in @[@"https://a9dff57310a1c009a.app.workbuddy.host/api", @"https://a9dff57310a1c009a.app.workbuddy.host"]) {
                        if ([full hasPrefix:prefix]) { gGoodPrefix = prefix; break; }
                    }
                    completion([self normalize:LGDecryptJSON(json)], nil);
                    return;
                }
                if (error && status == 0) {
                    completion(nil, error);
                    return;
                }
                BOOL htmlBlocked = (status == 403 || status == 404 || status == 503) &&
                    [text rangeOfString:@"<html" options:NSCaseInsensitiveSearch].location != NSNotFound;
                if (htmlBlocked && botTries < 2) {
                    [LGAntiBot refresh:^(BOOL ok) {
                        [self attempt:method urls:urls body:body index:index completion:completion
                            lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries + 1];
                    }];
                    return;
                }
                if ([LGAntiBot isChallenge:text] && botTries < 3) {
                    if (LGSolveChallenge(text)) {
                        [self attempt:method urls:urls body:body index:index completion:completion
                            lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries + 1];
                        return;
                    }
                    if (botTries < 1) {
                        [[LGAntiBot shared] ensure:^(BOOL ok) {
                            [self attempt:method urls:urls body:body index:index completion:completion
                                lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries + 1];
                        }];
                    } else {
                        [self attempt:method urls:urls body:body index:index completion:completion
                            lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries + 1];
                    }
                    return;
                }
                [self attempt:method urls:urls body:body index:index + 1
                     completion:completion lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries];
            });
        }];
    [task resume];
}

+ (void)postRetry:(NSString *)path body:(NSDictionary *)body tries:(NSInteger)tries completion:(void (^)(NSDictionary *, NSError *))completion {
    if (LGIsLatencySensitivePath(path)) { tries = 1; }
    [self post:path body:body completion:^(NSDictionary *json, NSError *error) {
        BOOL transient = error && (error.code == NSURLErrorTimedOut || error.code == NSURLErrorNetworkConnectionLost ||
                                   error.code == NSURLErrorCannotConnectToHost || [error.localizedDescription rangeOfString:@"超时"].location != NSNotFound);
        if (transient && tries > 1) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self postRetry:path body:body tries:tries - 1 completion:completion];
            });
            return;
        }
        completion(json, error);
    }];
}

+ (void)get:(NSString *)path completion:(void (^)(NSDictionary *, NSError *))completion {
    [self request:@"GET" path:path body:nil completion:completion];
}

+ (void)getRetry:(NSString *)path tries:(NSInteger)tries completion:(void (^)(NSDictionary *, NSError *))completion {
    [self get:path completion:^(NSDictionary *json, NSError *error) {
        BOOL transient = error && (error.code == NSURLErrorTimedOut || error.code == NSURLErrorNetworkConnectionLost ||
                                   error.code == NSURLErrorCannotConnectToHost || error.code == NSURLErrorNotConnectedToInternet ||
                                   [error.localizedDescription rangeOfString:@"超时"].location != NSNotFound);
        if (transient && tries > 1) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self getRetry:path tries:tries - 1 completion:completion];
            });
            return;
        }
        completion(json, error);
    }];
}

+ (void)post:(NSString *)path body:(NSDictionary *)body completion:(void (^)(NSDictionary *, NSError *))completion {
    [self request:@"POST" path:path body:body ?: @{} completion:completion];
}

@end

/* 好友关系解析：不要看到谁都摆「加好友」，已经是好友就换成「发消息」 */
void LGResolveFriendState(NSInteger uid, void (^done)(BOOL isFriend)) {
    if (!done) { return; }
    if (uid <= 0) { done(NO); return; }
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        if (error || ![json isKindOfClass:[NSDictionary class]]) { dispatch_async(dispatch_get_main_queue(), ^{ done(NO); }); return; }
        NSArray *list = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        BOOL hit = NO;
        for (NSDictionary *one in list) {
            if (![one isKindOfClass:[NSDictionary class]]) { continue; }
            if ([STR(one[@"id"]) integerValue] == uid) { hit = YES; break; }
        }
        dispatch_async(dispatch_get_main_queue(), ^{ done(hit); });
    }];
}
