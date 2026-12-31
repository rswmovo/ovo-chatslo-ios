#import "ACore.h"
#import <AVFoundation/AVFoundation.h>
#import <Photos/Photos.h>
#import <zlib.h>
#import <libxml/HTMLparser.h>
#import <libxml/xpath.h>
#import <WebKit/WebKit.h>

/* AAgent 在 AAgent.m 里提供这两个口子 */

#pragma mark - 网页交互（识别点击 / 填表 / 询问用户）

static void ASPinUntil(BOOL (^until)(void), double timeout) {
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:timeout];
    while (until && !until() && [end timeIntervalSinceNow] > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                                 beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.03]];
    }
}

static WKWebView *AUIWeb(void) {
    static WKWebView *w = nil;
    if (w) return w;
    WKWebViewConfiguration *c = [[WKWebViewConfiguration alloc] init];
    c.allowsInlineMediaPlayback = YES;
    w = [[WKWebView alloc] initWithFrame:CGRectMake(0, 0, 400, 780) configuration:c];
    w.opaque = NO;
    w.backgroundColor = [UIColor clearColor];
    w.alpha = 0.01;
    w.userInteractionEnabled = NO;
    UIWindow *win = UIApplication.sharedApplication.keyWindow;
    if (!win) win = UIApplication.sharedApplication.windows.firstObject;
    if (win) [win addSubview:w];
    return w;
}

static NSString *ASJS(WKWebView *w, NSString *js, double timeout) {
    if (!w || !js.length) return @"（没有页面）";
    __block NSString *out = nil;
    __block BOOL done = NO;
    [w evaluateJavaScript:js completionHandler:^(id r, NSError *e) {
        if (e) out = [NSString stringWithFormat:@"JS 出错：%@", e.localizedDescription ?: @"未知"];
        else if (r) out = [NSString stringWithFormat:@"%@", r];
        else out = @"";
        done = YES;
    }];
    ASPinUntil(^BOOL{ return done; }, timeout);
    return out ?: @"（JS 没回结果）";
}

static NSString *ASJSQuote(NSString *s) {
    NSString *q = s ?: @"";
    q = [q stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"];
    q = [q stringByReplacingOccurrencesOfString:@"'" withString:@"\\'"];
    q = [q stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
    q = [q stringByReplacingOccurrencesOfString:@"\r" withString:@" "];
    return q;
}

static UIViewController *ASTopVC(void) {
    UIWindow *win = UIApplication.sharedApplication.keyWindow;
    if (!win) win = UIApplication.sharedApplication.windows.firstObject;
    UIViewController *vc = win.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

@interface AAgent (OpsBridge)
- (void)opSay:(NSString *)text;      // 直接把结果交给模型
- (void)opPending;                   // 标记异步，等 opSay
- (void)run:(NSString *)body;        // 触发另一个动作
- (void)emit:(NSString *)line;
@property (nonatomic, strong) NSString *lastFile;
@property (nonatomic, strong) NSString *lastFileLabel;
@property (nonatomic, assign) long long lastFileSize;
@end

@interface AAgent (Ops)
- (BOOL)opsHandled:(NSString *)name arg:(NSString *)arg;
@end

#pragma mark - 路径

static NSString *OPDocs(void) {
    return [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
}

static NSString *OPResolve(NSString *p) {
    NSString *s = [p stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!s.length) return nil;
    if ([s isEqualToString:@"~"]) s = OPDocs();
    if ([s hasPrefix:@"~/"]) s = [OPDocs() stringByAppendingPathComponent:[s substringFromIndex:2]];
    if (![s hasPrefix:@"/"]) s = [OPDocs() stringByAppendingPathComponent:s];
    return [s stringByStandardizingPath];
}

static NSString *OPHuman(long long bytes) {
    if (bytes > 1073741824) return [NSString stringWithFormat:@"%.2f GB", bytes / 1073741824.0];
    if (bytes > 1048576) return [NSString stringWithFormat:@"%.2f MB", bytes / 1048576.0];
    if (bytes > 1024) return [NSString stringWithFormat:@"%.1f KB", bytes / 1024.0];
    return [NSString stringWithFormat:@"%lld B", bytes];
}

static NSData *OPHttpGet(NSString *urlStr, NSInteger *codeOut) {
    if (![urlStr hasPrefix:@"http"]) urlStr = [@"https://" stringByAppendingString:urlStr ?: @""];
    NSURL *u = [NSURL URLWithString:[urlStr stringByAddingPercentEncodingWithAllowedCharacters:
                                    [NSCharacterSet URLQueryAllowedCharacterSet]]];
    if (!u.host.length) return nil;
    NSMutableURLRequest *rq = [NSMutableURLRequest requestWithURL:u];
    rq.timeoutInterval = 20;
    [rq setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 "
                  @"(KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
        forHTTPHeaderField:@"User-Agent"];
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    __block NSData *out = nil;
    __block NSInteger code = 0;
    [[[NSURLSession sharedSession] dataTaskWithRequest:rq
        completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        code = [(NSHTTPURLResponse *)r statusCode];
        out = d;
        dispatch_semaphore_signal(sem);
    }] resume];
    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(22.0 * NSEC_PER_SEC)));
    if (codeOut) *codeOut = code;
    return out;
}

#pragma mark - ZIP（store 写 / deflate 读）

static void OPZipPut16(NSMutableData *d, uint16_t v) { [d appendBytes:&v length:2]; }
static void OPZipPut32(NSMutableData *d, uint32_t v) { [d appendBytes:&v length:4]; }

static BOOL OPZipCreate(NSArray<NSString *> *paths, NSString *outPath, NSString **err) {
    NSMutableData *out = [NSMutableData data];
    NSMutableData *central = [NSMutableData data];
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *p in paths) {
        BOOL isDir = NO;
        if (![fm fileExistsAtPath:p isDirectory:&isDir]) { if (err) *err = [NSString stringWithFormat:@"找不到 %@", p.lastPathComponent]; return NO; }
        if (isDir) { if (err) *err = @"暂时只压文件，不压文件夹"; return NO; }
        NSData *data = [NSData dataWithContentsOfFile:p];
        NSString *name = p.lastPathComponent;
        NSData *nameData = [name dataUsingEncoding:NSUTF8StringEncoding];
        uint32_t crc = (uint32_t)crc32(0, data.bytes, (uInt)data.length);
        uint32_t offset = (uint32_t)out.length;
        OPZipPut32(out, 0x04034b50);
        OPZipPut16(out, 20); OPZipPut16(out, 0); OPZipPut16(out, 0);
        OPZipPut16(out, 0); OPZipPut16(out, 0);
        OPZipPut32(out, crc);
        OPZipPut32(out, (uint32_t)data.length);
        OPZipPut32(out, (uint32_t)data.length);
        OPZipPut16(out, (uint16_t)nameData.length); OPZipPut16(out, 0);
        [out appendData:nameData];
        [out appendData:data];

        OPZipPut32(central, 0x02014b50);
        OPZipPut16(central, 20); OPZipPut16(central, 20);
        OPZipPut16(central, 0); OPZipPut16(central, 0);
        OPZipPut16(central, 0); OPZipPut16(central, 0);
        OPZipPut32(central, crc);
        OPZipPut32(central, (uint32_t)data.length);
        OPZipPut32(central, (uint32_t)data.length);
        OPZipPut16(central, (uint16_t)nameData.length);
        OPZipPut16(central, 0); OPZipPut16(central, 0);
        OPZipPut16(central, 0); OPZipPut16(central, 0);
        OPZipPut32(central, 0);
        OPZipPut32(central, offset);
        [central appendData:nameData];
    }
    uint32_t cdOffset = (uint32_t)out.length;
    [out appendData:central];
    OPZipPut32(out, 0x06054b50);
    OPZipPut16(out, 0); OPZipPut16(out, 0);
    OPZipPut16(out, (uint16_t)paths.count); OPZipPut16(out, (uint16_t)paths.count);
    OPZipPut32(out, (uint32_t)central.length);
    OPZipPut32(out, cdOffset);
    OPZipPut16(out, 0);
    return [out writeToFile:outPath atomically:YES];
}

static uint32_t OPRead32(const uint8_t *b) { return (uint32_t)b[0] | ((uint32_t)b[1] << 8) | ((uint32_t)b[2] << 16) | ((uint32_t)b[3] << 24); }
static uint16_t OPRead16(const uint8_t *b) { return (uint16_t)(b[0] | (b[1] << 8)); }

static NSInteger OPZipExtract(NSString *zipPath, NSString *destDir, NSMutableArray *names, NSString **err) {
    NSData *z = [NSData dataWithContentsOfFile:zipPath];
    if (!z.length) { if (err) *err = @"读不到这个 zip"; return 0; }
    const uint8_t *b = z.bytes;
    NSUInteger len = z.length;
    if (len < 22) { if (err) *err = @"不是有效的 zip"; return 0; }
    NSInteger eocd = -1;
    for (NSInteger i = (NSInteger)len - 22; i >= 0 && i > (NSInteger)len - 66000; i--) {
        if (OPRead32(b + i) == 0x06054b50) { eocd = i; break; }
    }
    if (eocd < 0) { if (err) *err = @"找不到 zip 目录"; return 0; }
    uint16_t count = OPRead16(b + eocd + 10);
    uint32_t cdOff = OPRead32(b + eocd + 16);
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:destDir withIntermediateDirectories:YES attributes:nil error:nil];
    NSInteger ok = 0;
    NSUInteger p = cdOff;
    for (uint16_t i = 0; i < count; i++) {
        if (p + 46 > len || OPRead32(b + p) != 0x02014b50) break;
        uint16_t method = OPRead16(b + p + 10);
        uint32_t csize = OPRead32(b + p + 20);
        uint16_t nlen = OPRead16(b + p + 28);
        uint16_t elen = OPRead16(b + p + 30);
        uint16_t clen = OPRead16(b + p + 32);
        uint32_t lho = OPRead32(b + p + 42);
        if (p + 46 + nlen + elen + clen > len) break;
        NSString *name = [[NSString alloc] initWithBytes:b + p + 46 length:nlen encoding:NSUTF8StringEncoding];
        p += 46 + nlen + elen + clen;
        if (!name.length) continue;
        if ([name hasSuffix:@"/"]) continue;
        if ((NSUInteger)lho + 30 > len) continue;
        uint16_t lnlen = OPRead16(b + lho + 26);
        uint16_t lelen = OPRead16(b + lho + 28);
        if ((NSUInteger)lho + 30 + lnlen + lelen > len) continue;
        NSUInteger dstart = lho + 30 + lnlen + lelen;
        if (dstart + csize > len) continue;
        NSString *outPath = [destDir stringByAppendingPathComponent:name];
        [[NSFileManager defaultManager] createDirectoryAtPath:[outPath stringByDeletingLastPathComponent]
                                 withIntermediateDirectories:YES attributes:nil error:nil];
        if (method == 0) {
            [z subdataWithRange:NSMakeRange(dstart, csize)] ;
            [[z subdataWithRange:NSMakeRange(dstart, csize)] writeToFile:outPath atomically:YES];
            [names addObject:name];
            ok++;
        } else if (method == 8) {
            NSMutableData *outData = [NSMutableData data];
            int g = AFCrashGuardBegin();
            int rc = Z_DATA_ERROR;
            if (g == 0) {
                z_stream zs; memset(&zs, 0, sizeof(zs));
                if (inflateInit2(&zs, -MAX_WBITS) == Z_OK) {
                    zs.next_in = (Bytef *)(b + dstart);
                    zs.avail_in = (uInt)csize;
                    unsigned char chunk[65536];
                    rc = Z_OK;
                    while (rc == Z_OK) {
                        zs.next_out = chunk;
                        zs.avail_out = (uInt)sizeof chunk;
                        rc = inflate(&zs, Z_NO_FLUSH);
                        NSUInteger got = sizeof chunk - zs.avail_out;
                        if (got) [outData appendBytes:chunk length:got];
                        if (outData.length > 200 * 1024 * 1024) { rc = Z_DATA_ERROR; break; }
                    }
                    inflateEnd(&zs);
                }
                AFCrashGuardEnd();
            } else {
                if (err) *err = [NSString stringWithFormat:@"解压时踩内存崩了（信号 %d），已拦下", g];
            }
            if (rc == Z_STREAM_END) {
                [outData writeToFile:outPath atomically:YES];
                [names addObject:name];
                ok++;
            }
        }
    }
    return ok;
}

#pragma mark - 实现

@implementation AAgent (Ops)

- (BOOL)opsHandled:(NSString *)name arg:(NSString *)arg {
    NSFileManager *fm = [NSFileManager defaultManager];

    /* ---------- 等待 ---------- */
    if ([name isEqualToString:@"wait"] || [name isEqualToString:@"sleep"] || [name isEqualToString:@"delay"]) {
        double sec = arg.doubleValue;
        if (sec <= 0) sec = 5;
        if (sec > 600) sec = 600;
        [self emit:[NSString stringWithFormat:@"等待 %.0f 秒（期间不会中断）", sec]];
        [self opPending];
        [UIApplication sharedApplication].idleTimerDisabled = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(sec * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [UIApplication sharedApplication].idleTimerDisabled = NO;
            [self opSay:[NSString stringWithFormat:@"已经等了 %.0f 秒", sec]];
        });
        return YES;
    }

    if ([name isEqualToString:@"wait_download"] || [name isEqualToString:@"wait_file"]) {
        if (!self.lastFile.length) { [self emit:@"现在没有在下载"]; return YES; }
        [self emit:@"等下载落盘…"];
        [self opPending];
        __block NSInteger ticks = 0;
        __block void (^poll)(void);
        poll = ^{
            ticks++;
            NSString *f = self.lastFile;
            BOOL still = ([fm fileExistsAtPath:f] == NO) && ticks < 600;
            if (still) { dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                                        dispatch_get_main_queue(), poll); return; }
            NSDictionary *at = [fm attributesOfItemAtPath:f error:nil];
            [self opSay:[NSString stringWithFormat:@"文件已就绪：%@ · %@ · %@",
                         f.lastPathComponent, OPHuman([at[NSFileSize] longLongValue]), f]];
        };
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), poll);
        return YES;
    }

    /* ---------- 定时任务 ---------- */
    if ([name isEqualToString:@"schedule"] || [name isEqualToString:@"later"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        double sec = p.count ? p[0].doubleValue : 0;
        NSString *act = p.count > 1 ? p[1] : @"";
        NSString *a2 = p.count > 2 ? [[p subarrayWithRange:NSMakeRange(2, p.count - 2)] componentsJoinedByString:@"|"] : @"";
        if (sec <= 0 || !act.length) { [self emit:@"定时任务 · 需要「秒数|动作|参数」"]; return YES; }
        NSMutableArray *jobs = [[[AStore shared] get:@"agent.jobs"] mutableCopy] ?: [NSMutableArray array];
        NSDictionary *job = @{ @"at": @([[NSDate date] timeIntervalSince1970] + sec),
                               @"act": act, @"arg": a2 };
        [jobs addObject:job];
        [[AStore shared] set:jobs for:@"agent.jobs"];
        [[AStore shared] save];
        [self emit:[NSString stringWithFormat:@"已排定 %.0f 秒后执行 %@", sec, act]];
        [[AKeepAlive shared] begin:@"job"];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(sec * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            NSMutableArray *cur = [[[AStore shared] get:@"agent.jobs"] mutableCopy] ?: [NSMutableArray array];
            for (NSDictionary *j in [cur copy]) {
                if ([j[@"at"] doubleValue] == [job[@"at"] doubleValue]) { [cur removeObject:j]; break; }
            }
            [[AStore shared] set:cur for:@"agent.jobs"];
            [[AStore shared] save];
            NSString *body = a2.length ? [NSString stringWithFormat:@"%@|%@", act, a2] : act;
            [self emit:[NSString stringWithFormat:@"定时到点，开始 %@", act]];
            [self run:body];
            [[AKeepAlive shared] end];
        });
        return YES;
    }

    if ([name isEqualToString:@"jobs"]) {
        NSArray *jobs = [[AStore shared] get:@"agent.jobs"];
        if (!jobs.count) { [self emit:@"现在没有排定的任务"]; return YES; }
        NSMutableString *t = [NSMutableString stringWithFormat:@"排定中的任务 %ld 个：\n", (long)jobs.count];
        for (NSDictionary *j in jobs) {
            double left = [j[@"at"] doubleValue] - [[NSDate date] timeIntervalSince1970];
            [t appendFormat:@"· %@（还有 %.0f 秒）参数 %@\n", j[@"act"], MAX(0, left), j[@"arg"]];
        }
        [self opSay:t];
        return YES;
    }

    if ([name isEqualToString:@"job_cancel"]) {
        [[AStore shared] set:@[] for:@"agent.jobs"];
        [[AStore shared] save];
        [self emit:@"已清空排定任务（已进队的定时仍会触发）"];
        return YES;
    }

    /* ---------- 内网部署 ---------- */
    if ([name isEqualToString:@"serve"] || [name isEqualToString:@"serve_start"] || [name isEqualToString:@"web"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        NSInteger port = p.count ? p[0].integerValue : 0;
        if (port <= 0) port = 8080;
        NSString *root = p.count > 1 && p[1].length ? OPResolve(p[1]) : nil;
        NSString *err = nil;
        AWebServer *w = [AWebServer shared];
        if (![w start:port root:root error:&err]) {
            [self emit:[NSString stringWithFormat:@"起服务失败 · %@", err ?: @"未知"]];
            return YES;
        }
        [[AKeepAlive shared] begin:@"web"];
        [self opSay:[NSString stringWithFormat:
            @"网站已经在内网跑起来了。\n手机地址：%@\n同一 WiFi 下的电脑/手机打开这个地址就能看。\n"
             "根目录：%@\n放 index.php 或 index.html 就是首页；.php 会真的被执行（PHP 常用语法子集）。",
            [w lanURL], root ?: [@"~/Sites/default" stringByExpandingTildeInPath]]];
        return YES;
    }

    if ([name isEqualToString:@"serve_stop"] || [name isEqualToString:@"web_stop"]) {
        [[AWebServer shared] stop];
        [[AKeepAlive shared] end];
        [self emit:@"网站已停"];
        return YES;
    }

    if ([name isEqualToString:@"serve_status"] || [name isEqualToString:@"web_status"]) {
        [self opSay:[[AWebServer shared] statusText]];
        return YES;
    }

    /* ---------- 崩溃日志 ---------- */
    if ([name isEqualToString:@"crashlog"] || [name isEqualToString:@"crash"]) {
        NSString *path = [OPDocs() stringByAppendingPathComponent:@"crash.log"];
        NSString *txt = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        if (!txt.length) { [self emit:@"没有崩溃记录"]; return YES; }
        if (txt.length > 5000) txt = [txt substringToIndex:5000];
        [self opSay:txt];
        return YES;
    }

    if ([name isEqualToString:@"crashlog_clear"]) {
        [[NSFileManager defaultManager] removeItemAtPath:[OPDocs() stringByAppendingPathComponent:@"crash.log"]
                                                   error:nil];
        [self emit:@"崩溃日志已清掉"];
        return YES;
    }

    /* ---------- 文件系统 ---------- */
    if ([name isEqualToString:@"fs_mv"] || [name isEqualToString:@"fs_move"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (p.count < 2) { [self emit:@"移动 · 需要「源|目标」"]; return YES; }
        NSString *src = OPResolve(p[0]);
        NSArray *rest = [p subarrayWithRange:NSMakeRange(1, p.count - 1)];
        NSString *dst = OPResolve([rest componentsJoinedByString:@"|"]);
        NSError *e = nil;
        if (![fm fileExistsAtPath:src]) { [self emit:[NSString stringWithFormat:@"找不到 %@", src.lastPathComponent]]; return YES; }
        [fm createDirectoryAtPath:[dst stringByDeletingLastPathComponent] withIntermediateDirectories:YES attributes:nil error:nil];
        if ([fm moveItemAtPath:src toPath:dst error:&e]) {
            [self opSay:[NSString stringWithFormat:@"已移动 → %@", dst]];
        } else {
            [self emit:[NSString stringWithFormat:@"移动失败 · %@", e.localizedDescription ?: @"未知"]]; 
        }
        return YES;
    }

    if ([name isEqualToString:@"fs_rename"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (p.count < 2) { [self emit:@"改名 · 需要「路径|新名字」"]; return YES; }
        NSString *src = OPResolve(p[0]);
        NSString *nn = [[p subarrayWithRange:NSMakeRange(1, p.count - 1)] componentsJoinedByString:@"|"];
        if (!nn.length) { [self emit:@"新名字是空的"]; return YES; }
        if ([nn containsString:@"/"]) nn = nn.lastPathComponent;
        NSString *dst = [[src stringByDeletingLastPathComponent] stringByAppendingPathComponent:nn];
        if ([dst isEqualToString:src]) { [self opSay:@"名字没变"]; return YES; }
        if ([fm fileExistsAtPath:dst]) { [self emit:@"同目录已经有同名文件，换一个名字"]; return YES; }
        NSError *e = nil;
        if ([fm moveItemAtPath:src toPath:dst error:&e]) [self opSay:[NSString stringWithFormat:@"已改名 → %@", dst.lastPathComponent]];
        else [self emit:[NSString stringWithFormat:@"改名失败 · %@", e.localizedDescription ?: @"未知"]];
        return YES;
    }

    if ([name isEqualToString:@"fs_mkdir"]) {
        NSString *d = OPResolve(arg);
        NSError *e = nil;
        if ([fm createDirectoryAtPath:d withIntermediateDirectories:YES attributes:nil error:&e]) [self opSay:[NSString stringWithFormat:@"已建目录 %@", d]];
        else [self emit:[NSString stringWithFormat:@"建目录失败 · %@", e.localizedDescription ?: @"未知"]];
        return YES;
    }

    if ([name isEqualToString:@"fs_rm"]) {
        NSString *d = OPResolve(arg);
        if (!d.length) { [self emit:@"删除 · 没给路径"]; return YES; }
        NSError *e = nil;
        if ([fm removeItemAtPath:d error:&e]) [self opSay:[NSString stringWithFormat:@"已删除 %@", d.lastPathComponent]];
        else [self emit:[NSString stringWithFormat:@"删除失败 · %@", e.localizedDescription ?: @"未知"]];
        return YES;
    }

    if ([name isEqualToString:@"fs_write"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (p.count < 2) { [self emit:@"写文件 · 需要「路径|内容」"]; return YES; }
        NSString *path = OPResolve(p[0]);
        NSString *body = [[p subarrayWithRange:NSMakeRange(1, p.count - 1)] componentsJoinedByString:@"|"];
        if (!path.length) { [self emit:@"路径不对"]; return YES; }
        if (body.length > 2000000) body = [body substringToIndex:2000000];
        [[NSFileManager defaultManager] createDirectoryAtPath:[path stringByDeletingLastPathComponent]
                                 withIntermediateDirectories:YES attributes:nil error:nil];
        NSData *d = [body dataUsingEncoding:NSUTF8StringEncoding] ?: [NSData data];
        NSString *tmp = [path stringByAppendingString:@".ovo-tmp"];
        NSError *e = nil;
        BOOL ok = [d writeToFile:tmp options:NSDataWritingAtomic error:&e];
        if (ok) {
            [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
            ok = [[NSFileManager defaultManager] moveItemAtPath:tmp toPath:path error:&e];
            if (!ok) [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
        }
        if (ok) [self opSay:[NSString stringWithFormat:@"已写入 %@ · %lu 字", path, (unsigned long)body.length]];
        else [self emit:[NSString stringWithFormat:@"写入失败 · %@", e.localizedDescription ?: @"未知"]];
        return YES;
    }

    if ([name isEqualToString:@"fs_append"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (p.count < 2) { [self emit:@"追加 · 需要「路径|内容」"]; return YES; }
        NSString *path = OPResolve(p[0]);
        NSString *add = [[p subarrayWithRange:NSMakeRange(1, p.count - 1)] componentsJoinedByString:@"|"];
        NSString *old = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] ?: @"";
        [[NSFileManager defaultManager] createDirectoryAtPath:[path stringByDeletingLastPathComponent]
                                 withIntermediateDirectories:YES attributes:nil error:nil];
        NSError *e = nil;
        if ([[old stringByAppendingString:add] writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&e])
            [self opSay:[NSString stringWithFormat:@"已追加到 %@ · 现在 %lu 字", path.lastPathComponent,
                         (unsigned long)(old.length + add.length)]];
        else [self emit:[NSString stringWithFormat:@"追加失败 · %@", e.localizedDescription ?: @"未知"]];
        return YES;
    }

    if ([name isEqualToString:@"fs_edit"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (p.count < 3) { [self emit:@"改内容 · 需要「路径|原文|新文」"]; return YES; }
        NSString *path = OPResolve(p[0]);
        NSString *find = p[1];
        NSString *rep = [[p subarrayWithRange:NSMakeRange(2, p.count - 2)] componentsJoinedByString:@"|"];
        NSError *e = nil;
        NSString *old = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&e];
        if (!old.length) { [self emit:@"读不到这个文件（或不是文本）"]; return YES; }
        if (!find.length) { [self emit:@"要替换的原文是空的"]; return YES; }
        NSInteger hits = 0;
        NSMutableString *out = [NSMutableString string];
        NSRange rest = NSMakeRange(0, old.length);
        while (rest.length) {
            NSRange r = [old rangeOfString:find options:0 range:rest];
            if (r.location == NSNotFound) { [out appendString:[old substringWithRange:rest]]; break; }
            [out appendString:[old substringWithRange:NSMakeRange(rest.location, r.location - rest.location)]];
            [out appendString:rep];
            hits++;
            NSUInteger next = r.location + r.length;
            rest = NSMakeRange(next, old.length - next);
        }
        if (!hits) { [self emit:@"文件里没找到这段原文，没改"]; return YES; }
        NSError *e2 = nil;
        if ([out writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&e2])
            [self opSay:[NSString stringWithFormat:@"已改 %@ · 替换 %ld 处", path.lastPathComponent, (long)hits]];
        else [self emit:[NSString stringWithFormat:@"改失败 · %@", e2.localizedDescription ?: @"未知"]];
        return YES;
    }

    if ([name isEqualToString:@"fs_read"]) {
        NSString *path = OPResolve(arg);
        NSString *txt = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        if (!txt.length) { [self emit:@"读不到这个文件（或不是文本）"]; return YES; }
        if (txt.length > 6000) txt = [txt substringToIndex:6000];
        [self opSay:txt];
        return YES;
    }

    if ([name isEqualToString:@"fs_info"]) {
        NSString *p = OPResolve(arg);
        BOOL isDir = NO;
        if (![fm fileExistsAtPath:p isDirectory:&isDir]) { [self emit:@"这个路径不存在"]; return YES; }
        if (isDir) {
            NSArray *items = [fm contentsOfDirectoryAtPath:p error:nil];
            [self opSay:[NSString stringWithFormat:@"%@ 是目录，里面 %ld 项：%@", p, (long)items.count,
                         [[items componentsJoinedByString:@", "] substringToIndex:MIN(600, [items componentsJoinedByString:@", "].length)]]];
        } else {
            NSDictionary *at = [fm attributesOfItemAtPath:p error:nil];
            [self opSay:[NSString stringWithFormat:@"%@ · %@ · 修改于 %@", p.lastPathComponent,
                         OPHuman([at[NSFileSize] longLongValue]), at[NSFileModificationDate]]];
        }
        return YES;
    }

    if ([name isEqualToString:@"fs_zip"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (p.count < 2) { [self emit:@"压缩 · 需要「文件1,文件2|输出.zip」"]; return YES; }
        NSMutableArray *files = [NSMutableArray array];
        for (NSString *one in [p[0] componentsSeparatedByString:@","]) {
            NSString *r = OPResolve(one);
            if (r.length) [files addObject:r];
        }
        NSString *out = OPResolve(p[1]);
        NSString *err = nil;
        if (OPZipCreate(files, out, &err)) {
            NSDictionary *at = [fm attributesOfItemAtPath:out error:nil];
            [self opSay:[NSString stringWithFormat:@"已压缩 → %@ · %@", out, OPHuman([at[NSFileSize] longLongValue])]];
        } else {
            [self emit:[NSString stringWithFormat:@"压缩失败 · %@", err ?: @"未知"]];
        }
        return YES;
    }

    if ([name isEqualToString:@"fs_unzip"] || [name isEqualToString:@"unzip"]) {
        NSString *z = OPResolve(arg);
        if (![fm fileExistsAtPath:z]) { [self emit:@"找不到这个 zip"]; return YES; }
        NSString *dest = [z stringByDeletingPathExtension];
        if ([fm fileExistsAtPath:dest]) dest = [dest stringByAppendingString:@"_解压"];
        NSMutableArray *names = [NSMutableArray array];
        NSString *err = nil;
        NSInteger n = OPZipExtract(z, dest, names, &err);
        if (n > 0) {
            NSString *list = [[names componentsJoinedByString:@", "] substringToIndex:MIN(500, [names componentsJoinedByString:@", "].length)];
            [self opSay:[NSString stringWithFormat:@"解出 %ld 个文件到 %@：%@", (long)n, dest, list]];
        } else {
            [self emit:[NSString stringWithFormat:@"解压失败 · %@", err ?: @"里面没有可解的文件"]];
        }
        return YES;
    }

    if ([name isEqualToString:@"fs_organize"]) {
        NSString *d = OPResolve(arg.length ? arg : @"Downloads");
        NSArray *items = [fm contentsOfDirectoryAtPath:d error:nil];
        if (!items.count) { [self emit:@"这个目录是空的"]; return YES; }
        NSMutableDictionary *byExt = [NSMutableDictionary dictionary];
        for (NSString *it in items) {
            NSString *full = [d stringByAppendingPathComponent:it];
            BOOL isDir = NO;
            if (![fm fileExistsAtPath:full isDirectory:&isDir] || isDir) continue;
            NSString *ext = it.pathExtension.lowercaseString;
            if (!ext.length) ext = @"其他";
            NSMutableArray *bucket = byExt[ext];
            if (!bucket) { bucket = [NSMutableArray array]; byExt[ext] = bucket; }
            [bucket addObject:it];
        }
        NSMutableString *log = [NSMutableString string];
        for (NSString *ext in byExt) {
            NSString *sub = [d stringByAppendingPathComponent:ext];
            [fm createDirectoryAtPath:sub withIntermediateDirectories:YES attributes:nil error:nil];
            for (NSString *it in byExt[ext]) {
                [fm moveItemAtPath:[d stringByAppendingPathComponent:it]
                            toPath:[sub stringByAppendingPathComponent:it] error:nil];
            }
            [log appendFormat:@"%@/ %ld 个\n", ext, (long)[byExt[ext] count]];
        }
        [self opSay:[NSString stringWithFormat:@"整理完成，按类型分了 %ld 类：\n%@", (long)byExt.count, log]];
        return YES;
    }

    /* ---------- 自动找直链 ---------- */
    if ([name isEqualToString:@"sniff"] || [name isEqualToString:@"find_links"]) {
        NSMutableString *targets = [NSMutableString string];
        if (arg.length) [targets appendString:arg];
        NSArray *extra = [[AStore shared] get:@"agent.sniffExtra"];
        if ([extra isKindOfClass:[NSArray class]] && extra.count) {
            for (NSString *e in extra) [targets appendFormat:@"|%@", e];
        }
        NSString *url = [arg componentsSeparatedByString:@"|"].firstObject;
        if (!url.length) { [self emit:@"找直链 · 没给网址"]; return YES; }
        NSString *u0 = url;
        if (![u0 hasPrefix:@"http"]) u0 = [@"https://" stringByAppendingString:u0];
        [self emit:[NSString stringWithFormat:@"抓页面找直链 · %@", [NSURL URLWithString:u0].host ?: u0]];
        [self opPending];
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            NSInteger code = 0;
            NSData *d = OPHttpGet(url, &code);
            NSString *html = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
            if (!html) html = [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding];
            NSMutableArray *hits = [NSMutableArray array];
            if (html.length) {
                NSURL *base = [NSURL URLWithString:url];
                NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:
                    @"(?:href|src|data-src|data-url)\\s*=\\s*[\"'\\s]([^\"'>\\s]+)" options:NSRegularExpressionCaseInsensitive error:nil];
                NSMutableOrderedSet *seen = [NSMutableOrderedSet orderedSet];
                NSArray *exts = @[ @"mp3", @"m4a", @"aac", @"flac", @"wav", @"mp4", @"m4v", @"mov", @"pdf",
                                    @"zip", @"rar", @"7z", @"apk", @"ipa", @"dmg", @"exe", @"dll",
                                    @"jpg", @"png", @"gif", @"webp", @"epub", @"txt", @"csv", @"json" ];
                for (NSTextCheckingResult *m in [re matchesInString:html options:0 range:NSMakeRange(0, html.length)]) {
                    NSString *raw = [html substringWithRange:[m rangeAtIndex:1]];
                    if ([raw hasPrefix:@"javascript:"] || [raw hasPrefix:@"#"] || [raw hasPrefix:@"data:"]) continue;
                    NSURL *u = [NSURL URLWithString:raw relativeToURL:base];
                    if (!u.absoluteString.length) continue;
                    NSString *abs = u.absoluteString;
                    NSString *ext = u.pathExtension.lowercaseString;
                    BOOL keep = [u.scheme hasPrefix:@"http"] &&
                                ([exts containsObject:ext] ||
                                 [abs.lowercaseString rangeOfString:@"download"].length ||
                                 [abs.lowercaseString rangeOfString:@"/dl"].length);
                    if (!keep) continue;
                    if ([seen containsObject:abs]) continue;
                    [seen addObject:abs];
                    [hits addObject:abs];
                    if (hits.count >= 30) break;
                }
            }
            NSString *body = hits.count ? [hits componentsJoinedByString:@"\n"]
                                        : @"这页没有明显的直链，可能靠 JS 生成，试试 render 再分析。";
            NSString *res = [NSString stringWithFormat:@"HTTP %ld · %@\n找到 %ld 条候选直链：\n%@",
                             (long)code, url, (long)hits.count, body];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self emit:[NSString stringWithFormat:@"共 %ld 条候选直链", (long)hits.count]];
                [self opSay:res];
            });
        });
        return YES;
    }

    /* ---------- 其它脚本语言 ---------- */
    if ([name isEqualToString:@"xpath"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (p.count < 2) { [self emit:@"XPath · 需要「网址或 html|表达式」"]; return YES; }
        NSString *src = p[0];
        NSString *expr = [[p subarrayWithRange:NSMakeRange(1, p.count - 1)] componentsJoinedByString:@"|"];
        [self emit:@"跑 XPath…"];
        [self opPending];
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            NSString *html = nil;
            if ([src hasPrefix:@"http"]) {
                NSData *d = OPHttpGet(src, nil);
                html = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
                if (!html) html = [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding];
            } else {
                html = src;
            }
            NSMutableString *out = [NSMutableString string];
            NSInteger n = 0;
            if (html.length) {
                NSData *hd = [html dataUsingEncoding:NSUTF8StringEncoding];
                htmlDocPtr doc = htmlReadMemory(hd.bytes, (int)hd.length, "x", NULL,
                                                HTML_PARSE_NOERROR | HTML_PARSE_NOWARNING | HTML_PARSE_RECOVER);
                if (doc) {
                    xmlXPathContextPtr ctx = xmlXPathNewContext(doc);
                    xmlXPathObjectPtr o = xmlXPathEvalExpression((const xmlChar *)expr.UTF8String, ctx);
                    if (o) {
                        if (o->type == XPATH_NODESET && o->nodesetval) {
                            for (int i = 0; i < o->nodesetval->nodeNr && n < 40; i++) {
                                xmlNodePtr nd = o->nodesetval->nodeTab[i];
                                xmlChar *c = xmlNodeGetContent(nd);
                                if (c) {
                                    NSString *t = [NSString stringWithUTF8String:(const char *)c];
                                    if (t.length) { [out appendFormat:@"%@\n", t]; n++; }
                                    xmlFree(c);
                                }
                            }
                        } else if (o->type == XPATH_STRING && o->stringval) {
                            [out appendFormat:@"%s\n", o->stringval];
                            n = 1;
                        }
                        xmlXPathFreeObject(o);
                    } else {
                        [out appendString:@"表达式没匹配到\n"];
                    }
                    xmlXPathFreeContext(ctx);
                    xmlFreeDoc(doc);
                } else {
                    [out appendString:@"html 解析失败\n"];
                }
            } else {
                [out appendString:@"没取到内容\n"];
            }
            NSString *res = [NSString stringWithFormat:@"XPath 命中 %ld 条：\n%@", (long)n, out];
            dispatch_async(dispatch_get_main_queue(), ^{ [self opSay:res]; });
        });
        return YES;
    }

    if ([name isEqualToString:@"regex"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (p.count < 2) { [self emit:@"正则 · 需要「pattern|文本|(替换)」"]; return YES; }
        NSString *pat = p[0];
        NSString *text = p[1];
        NSString *rep = p.count > 2 ? [[p subarrayWithRange:NSMakeRange(2, p.count - 2)] componentsJoinedByString:@"|"] : nil;
        NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:pat options:0 error:nil];
        if (!re) { [self emit:@"正则写错了"]; return YES; }
        if (rep != nil) {
            NSString *out = [re stringByReplacingMatchesInString:text options:0 range:NSMakeRange(0, text.length)
                                                    withTemplate:rep];
            [self opSay:out];
        } else {
            NSMutableString *out = [NSMutableString string];
            NSArray *ms = [re matchesInString:text options:0 range:NSMakeRange(0, text.length)];
            for (NSTextCheckingResult *m in ms) {
                if (out.length > 5000) break;
                [out appendFormat:@"%@\n", [text substringWithRange:m.range]];
            }
            [self opSay:[NSString stringWithFormat:@"命中 %ld 条：\n%@", (long)ms.count, out]];
        }
        return YES;
    }

    if ([name isEqualToString:@"json"] || [name isEqualToString:@"jsonpath"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        if (!p.count) return YES;
        NSString *src = p[0];
        NSString *path = p.count > 1 ? p[1] : @"";
        NSString *text = src;
        if ([src hasPrefix:@"http"]) {
            NSData *d = OPHttpGet(src, nil);
            text = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
        }
        id obj = text.length ? [NSJSONSerialization JSONObjectWithData:[text dataUsingEncoding:NSUTF8StringEncoding]
                                                               options:0 error:nil] : nil;
        if (!obj) { [self emit:@"这不是合法 JSON"]; return YES; }
        id cur = obj;
        if (path.length) {
            for (NSString *k in [path componentsSeparatedByString:@"."]) {
                if (!k.length) continue;
                if ([cur isKindOfClass:[NSArray class]]) {
                    NSInteger idx = k.integerValue;
                    if (idx < 0 || idx >= (NSInteger)[cur count]) return YES;
                    cur = cur[idx];
                } else if ([cur isKindOfClass:[NSDictionary class]]) {
                    id nx = cur[k];
                    if (!nx) { [self emit:[NSString stringWithFormat:@"JSON 里没有 %@", k]]; return YES; }
                    cur = nx;
                } else {
                    break;
                }
            }
        }
        NSString *out = [cur isKindOfClass:[NSString class]] ? cur :
                        [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:cur options:NSJSONWritingPrettyPrinted error:nil]
                                              encoding:NSUTF8StringEncoding];
        if (out.length > 6000) out = [out substringToIndex:6000];
        [self opSay:out];
        return YES;
    }

    /* ---------- 图片 / 视频 ---------- */
    if ([name isEqualToString:@"img_screenshot"] || [name isEqualToString:@"screenshot"]) {
        UIWindow *win = UIApplication.sharedApplication.keyWindow ?: UIApplication.sharedApplication.windows.firstObject;
        if (!win) { [self emit:@"截不到屏"]; return YES; }
        UIGraphicsImageRenderer *rd = [[UIGraphicsImageRenderer alloc] initWithSize:win.bounds.size];
        UIImage *img = [rd imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            [win drawViewHierarchyInRect:win.bounds afterScreenUpdates:YES];
        }];
        NSString *dir = [OPDocs() stringByAppendingPathComponent:@"Shots"];
        [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *path = [dir stringByAppendingPathComponent:
                          [NSString stringWithFormat:@"shot-%ld.png", (long)[[NSDate date] timeIntervalSince1970]]];
        [UIImagePNGRepresentation(img) writeToFile:path atomically:YES];
        [self opSay:[NSString stringWithFormat:@"已截图 → %@", path]];
        return YES;
    }

    if ([name isEqualToString:@"img_compress"] || [name isEqualToString:@"img_resize"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        NSString *path = OPResolve(p.count ? p[0] : @"");
        UIImage *img = [UIImage imageWithContentsOfFile:path];
        if (!img) { [self emit:@"读不到这张图"]; return YES; }
        double q = p.count > 1 ? p[1].doubleValue : 0.6;
        if (q > 1) q = 0.6;
        if (q <= 0) q = 0.6;
        NSInteger maxSide = p.count > 2 ? p[2].integerValue : 0;
        if (maxSide > 0 && MAX(img.size.width, img.size.height) > maxSide) {
            CGFloat r = maxSide / MAX(img.size.width, img.size.height);
            CGSize ns = CGSizeMake(floor(img.size.width * r), floor(img.size.height * r));
            UIGraphicsImageRenderer *rd = [[UIGraphicsImageRenderer alloc] initWithSize:ns];
            img = [rd imageWithActions:^(UIGraphicsImageRendererContext *c) {
                [img drawInRect:CGRectMake(0, 0, ns.width, ns.height)];
            }];
        }
        NSData *d = UIImageJPEGRepresentation(img, q);
        NSString *out = [[path stringByDeletingPathExtension] stringByAppendingString:@"-min.jpg"];
        [d writeToFile:out atomically:YES];
        NSDictionary *at0 = [fm attributesOfItemAtPath:path error:nil];
        [self opSay:[NSString stringWithFormat:@"已压缩 → %@ · %@ → %@", out,
                     OPHuman([at0[NSFileSize] longLongValue]), OPHuman((long long)d.length)]];
        return YES;
    }

    if ([name isEqualToString:@"img_convert"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        NSString *path = OPResolve(p.count ? p[0] : @"");
        NSString *fmt = p.count > 1 ? p[1].lowercaseString : @"jpg";
        UIImage *img = [UIImage imageWithContentsOfFile:path];
        if (!img) { [self emit:@"读不到这张图"]; return YES; }
        NSData *d = [fmt isEqualToString:@"png"] ? UIImagePNGRepresentation(img) : UIImageJPEGRepresentation(img, 0.9);
        NSString *out = [[path stringByDeletingPathExtension] stringByAppendingPathExtension:fmt];
        [d writeToFile:out atomically:YES];
        [self opSay:[NSString stringWithFormat:@"已转格式 → %@", out]];
        return YES;
    }

    if ([name isEqualToString:@"vid_convert"]) {
        NSArray<NSString *> *p = [arg componentsSeparatedByString:@"|"];
        NSString *path = OPResolve(p.count ? p[0] : @"");
        if (![fm fileExistsAtPath:path]) { [self emit:@"找不到这个视频"]; return YES; }
        NSString *out = [[path stringByDeletingPathExtension] stringByAppendingString:@"-out.mp4"];
        [fm removeItemAtPath:out error:nil];
        AVAsset *asset = [AVAsset assetWithURL:[NSURL fileURLWithPath:path]];
        AVAssetExportSession *ex = [[AVAssetExportSession alloc] initWithAsset:asset
                                                                  presetName:AVAssetExportPresetHighestQuality];
        ex.outputURL = [NSURL fileURLWithPath:out];
        ex.outputFileType = AVFileTypeMPEG4;
        ex.shouldOptimizeForNetworkUse = YES;
        [self emit:@"转码中…"];
        [self opPending];
        [ex exportAsynchronouslyWithCompletionHandler:^{
            dispatch_async(dispatch_get_main_queue(), ^{
                if (ex.status == AVAssetExportSessionStatusCompleted) {
                    NSDictionary *at = [fm attributesOfItemAtPath:out error:nil];
                    [self opSay:[NSString stringWithFormat:@"已转码 → %@ · %@", out,
                                 OPHuman([at[NSFileSize] longLongValue])]];
                } else {
                    [self emit:[NSString stringWithFormat:@"转码失败 · %@", ex.error.localizedDescription ?: @"未知"]];
                }
            });
        }];
        return YES;
    }


    /* ---------- 网页交互：识别点击 / 填表 / 询问用户 ---------- */
    if ([name isEqualToString:@"ui_open"] || [name isEqualToString:@"ui_dump"] ||
        [name isEqualToString:@"ui_tap"] || [name isEqualToString:@"ui_type"] ||
        [name isEqualToString:@"ui_scroll"] || [name isEqualToString:@"ui_back"] ||
        [name isEqualToString:@"ui_wait_text"] || [name isEqualToString:@"ask_user"]) {
        WKWebView *w = AUIWeb();

        if ([name isEqualToString:@"ask_user"]) {
            if (!arg.length) { [self emit:@"要问用户什么？把问题写进参数"]; return YES; }
            [self emit:[NSString stringWithFormat:@"问用户：%@", arg]];
            __block NSString *ans = nil;
            __block BOOL ok = NO;
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"AI 问你一句"
                                                                       message:arg
                                                                preferredStyle:UIAlertControllerStyleAlert];
            [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
                tf.placeholder = @"在这里回答（验证码、手机号都行）";
                tf.keyboardType = UIKeyboardTypeDefault;
            }];
            [ac addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                ans = ac.textFields.firstObject.text ?: @"";
                ok = YES;
            }]];
            [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a) {
                ans = @"（用户取消了）";
                ok = YES;
            }]];
            UIViewController *top = ASTopVC();
            if ([top isKindOfClass:[UIAlertController class]]) top = top.presentingViewController;
            if (!top) { [self emit:@"现在没有能弹窗的界面"]; return YES; }
            [top presentViewController:ac animated:YES completion:nil];
            ASPinUntil(^BOOL{ return ok; }, 300);
            if (!ok) { [self emit:@"用户一直没回答（等了 5 分钟）"]; return YES; }
            [self opSay:[NSString stringWithFormat:@"用户回答：%@", ans.length ? ans : @"（空的）"]];
            return YES;
        }

        if ([name isEqualToString:@"ui_open"]) {
            if (!arg.length) { [self emit:@"要打开哪个网址？"] ; return YES; }
            NSString *u = arg;
            if (![u hasPrefix:@"http"]) u = [@"https://" stringByAppendingString:u];
            NSURL *nu = [NSURL URLWithString:u];
            if (!nu) { [self emit:[NSString stringWithFormat:@"网址看不懂：%@", arg]]; return YES; }
            [self emit:[NSString stringWithFormat:@"在互动页面里打开 %@", nu.host ?: u]];
            [w loadRequest:[NSURLRequest requestWithURL:nu cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                         timeoutInterval:30]];
            NSDate *end = [NSDate dateWithTimeIntervalSinceNow:30];
            while (w.loading && [end timeIntervalSinceNow] > 0) {
                [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                                         beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
            }
            [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                                     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.8]];
            NSString *info = ASJS(w,
                @"(function(){var b=document.body?document.body.innerText:'';"
                @"b=b.replace(/\\s+/g,' ').trim().slice(0,900);"
                @"var n=document.querySelectorAll('a,button,input,[onclick],[role=button]').length;"
                @"return '标题: '+document.title+'\\n地址: '+location.href+'\\n可点元素: '+n+'\\n正文: '+b;})()", 8);
            [self opSay:[NSString stringWithFormat:@"页面已打开（可以接着 ui_dump 看能点哪儿）\n%@", info]];
            return YES;
        }

        if ([name isEqualToString:@"ui_dump"]) {
            NSString *info = ASJS(w,
                @"(function(){var out=[],els=document.querySelectorAll('a,button,input,select,textarea,[onclick],[role=button]');"
                @"for(var i=0;i<els.length&&out.length<45;i++){var e=els[i],r=e.getBoundingClientRect();"
                @"if(r.width<4||r.height<4)continue;"
                @"var t=(e.innerText||e.value||e.getAttribute('placeholder')||e.getAttribute('aria-label')||'')+' ';"
                @"t=t.replace(/\\s+/g,' ').trim().slice(0,40);"
                @"if(!t&&e.tagName!=='INPUT')continue;"
                @"out.push((out.length+1)+'. <'+e.tagName.toLowerCase()+'> '+t+(e.href?(' -> '+e.href):'')+' @'+Math.round(r.left)+','+Math.round(r.top));}"
                @"return '页面: '+document.title+'\\n地址: '+location.href+'\\n能点/能填的东西 '+out.length+' 个：\\n'+out.join('\\n');})()", 8);
            [self opSay:info.length ? info : @"（这个页面没读出东西，可能还没加载完，先 ui_open 或等一下）"];
            return YES;
        }

        if ([name isEqualToString:@"ui_tap"]) {
            if (!arg.length) { [self emit:@"要点哪个？把按钮上的字写进参数，比如「获取验证码」"]; return YES; }
            NSString *js = [NSString stringWithFormat:
                @"(function(){var k='%@';var els=document.querySelectorAll('a,button,input,span,div,[onclick],[role=button]');"
                @"var hit=null,hitTxt='';"
                @"for(var i=0;i<els.length;i++){var e=els[i];var t=((e.innerText||e.value||e.getAttribute('aria-label')||'')+'').replace(/\\s+/g,' ').trim();"
                @"if(!t||t.length>40)continue;if(t===k){hit=e;hitTxt=t;break;}}"
                @"if(!hit){for(var j=0;j<els.length;j++){var e2=els[j];var t2=((e2.innerText||e2.value||e2.getAttribute('aria-label')||'')+'').replace(/\\s+/g,' ').trim();"
                @"if(!t2||t2.length>60)continue;if(t2.indexOf(k)>=0){hit=e2;hitTxt=t2;break;}}}"
                @"if(!hit)return 'NOMATCH';"
                @"hit.scrollIntoView({block:'center'});"
                @"try{hit.click();}catch(e){var ev=document.createEvent('MouseEvents');ev.initEvent('click',true,true);hit.dispatchEvent(ev);}"
                @"return 'OK|'+hitTxt.slice(0,30);})()", ASJSQuote(arg)];
            NSString *r = ASJS(w, js, 8);
            if ([r hasPrefix:@"NOMATCH"]) {
                [self opSay:[NSString stringWithFormat:@"页面上没找到「%@」。先 ui_dump 看看真实按钮文字（可能是「获取验证码」以外的写法），或者按钮在 iframe 里", arg]];
                return YES;
            }
            if (![r hasPrefix:@"OK"]) { [self opSay:[NSString stringWithFormat:@"点击没成功：%@", r]]; return YES; }
            [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                                     beforeDate:[NSDate dateWithTimeIntervalSinceNow:1.5]];
            NSString *after = ASJS(w,
                @"(function(){var b=document.body?document.body.innerText:'';b=b.replace(/\\s+/g,' ').trim();"
                @"return '地址: '+location.href+'\\n标题: '+document.title+'\\n正文前段: '+b.slice(0,400);})()", 8);
            [self opSay:[NSString stringWithFormat:@"点了 %@\n%@", [r substringFromIndex:3], after]];
            return YES;
        }

        if ([name isEqualToString:@"ui_type"]) {
            NSRange sp = [arg rangeOfString:@"|||"];
            if (sp.location == NSNotFound) {
                [self emit:@"格式：输入框线索|||要填的内容，例如「手机号|||13800000000」"];
                return YES;
            }
            NSString *key = [arg substringToIndex:sp.location];
            NSString *val = [arg substringFromIndex:sp.location + 3];
            NSString *js = [NSString stringWithFormat:
                @"(function(){var k='%@',v='%@';var els=document.querySelectorAll('input,textarea');var hit=null;"
                @"for(var i=0;i<els.length;i++){var e=els[i];var t=((e.placeholder||'')+(e.name||'')+(e.id||'')+(e.type||'')+(e.getAttribute('aria-label')||''));"
                @"if(k&&t.indexOf(k)>=0){hit=e;break;}}"
                @"if(!hit){for(var j=0;j<els.length;j++){var e2=els[j];if((e2.type||'text')!=='hidden'){hit=e2;break;}}}"
                @"if(!hit)return 'NOINPUT';"
                @"var p=(hit.tagName==='TEXTAREA')?window.HTMLTextAreaElement.prototype:window.HTMLInputElement.prototype;"
                @"var setter=Object.getOwnPropertyDescriptor(p,'value').set;"
                @"setter.call(hit,v);"
                @"hit.dispatchEvent(new Event('input',{bubbles:true}));"
                @"hit.dispatchEvent(new Event('change',{bubbles:true}));"
                @"hit.focus();"
                @"return 'OK|'+(hit.placeholder||hit.name||hit.id||'输入框');})()", ASJSQuote(key), ASJSQuote(val)];
            NSString *r = ASJS(w, js, 8);
            if ([r hasPrefix:@"NOINPUT"]) { [self opSay:@"页面上没有输入框，先 ui_dump 看看"]; return YES; }
            if (![r hasPrefix:@"OK"]) { [self opSay:[NSString stringWithFormat:@"填不进去：%@", r]]; return YES; }
            [self opSay:[NSString stringWithFormat:@"已经往「%@」填好了", [r substringFromIndex:3]]];
            return YES;
        }

        if ([name isEqualToString:@"ui_scroll"]) {
            double px = arg.doubleValue;
            if (px == 0) px = 600;
            NSString *r = ASJS(w, [NSString stringWithFormat:
                @"(function(){window.scrollBy(0,%.0f);var h=document.documentElement.scrollHeight;"
                @"return '已滚到 '+Math.round(window.scrollY)+' / 总高 '+h;})()", px], 6);
            [self opSay:r];
            return YES;
        }

        if ([name isEqualToString:@"ui_back"]) {
            NSString *r = ASJS(w, @"(function(){var h=history.length;history.back();return '往回退一步（历史 '+h+' 条）';})()", 6);
            [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                                     beforeDate:[NSDate dateWithTimeIntervalSinceNow:1.2]];
            NSString *now = ASJS(w, @"'现在的地址: '+location.href", 6);
            [self opSay:[NSString stringWithFormat:@"%@\n%@", r, now]];
            return YES;
        }

        if ([name isEqualToString:@"ui_wait_text"]) {
            NSRange sp = [arg rangeOfString:@"||"];
            NSString *kw = sp.location == NSNotFound ? arg : [arg substringToIndex:sp.location];
            double sec = sp.location == NSNotFound ? 15 : [[arg substringFromIndex:sp.location + 2] doubleValue];
            if (sec <= 0) sec = 15;
            if (sec > 120) sec = 120;
            NSString *js = [NSString stringWithFormat:
                @"(function(){var b=document.body?document.body.innerText:'';"
                @"return (b.indexOf('%@')>=0)?'YES':'NO';})()", ASJSQuote(kw)];
            NSDate *end = [NSDate dateWithTimeIntervalSinceNow:sec];
            NSString *seen = @"NO";
            while ([end timeIntervalSinceNow] > 0) {
                seen = ASJS(w, js, 5);
                if ([seen isEqualToString:@"YES"]) break;
                [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                                         beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.7]];
            }
            [self opSay:[seen isEqualToString:@"YES"]
                ? [NSString stringWithFormat:@"页面上出现了「%@」", kw]
                : [NSString stringWithFormat:@"等了 %.0f 秒还没看到「%@」", sec, kw]];
            return YES;
        }

        return YES;
    }

    return NO;
}

@end
