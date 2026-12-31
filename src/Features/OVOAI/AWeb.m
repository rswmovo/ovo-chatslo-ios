#import "ACore.h"
#include "ADemo.h"
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <ifaddrs.h>
#import <unistd.h>
#import <stdlib.h>

#include "php.h"
#include <string.h>

#pragma mark - PHP 的 HTTP 钩子（走系统网络栈，https 也能用）

static char g_phpCrashNote[256];

static char *OVOPhpHttp(const char *url, const char *post, const char *ctype,
                        const char *extraHeaders, int *status) {
    if (!url || !url[0]) return NULL;
    NSString *us = [NSString stringWithUTF8String:url];
    NSURL *u = [NSURL URLWithString:us];
    if (!u) return NULL;
    NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:u];
    r.timeoutInterval = 20;
    if (post) {
        r.HTTPMethod = @"POST";
        r.HTTPBody = [NSData dataWithBytes:post length:strlen(post)];
        if (ctype && ctype[0]) [r setValue:[NSString stringWithUTF8String:ctype] forHTTPHeaderField:@"Content-Type"];
    }
    if (extraHeaders && extraHeaders[0]) {
        NSString *hs = [NSString stringWithUTF8String:extraHeaders];
        for (NSString *line in [hs componentsSeparatedByString:@"\n"]) {
            NSRange c = [line rangeOfString:@":"];
            if (c.location == NSNotFound || c.location == 0) continue;
            NSString *k = [[line substringToIndex:c.location] stringByTrimmingCharactersInSet:
                           [NSCharacterSet whitespaceAndNewlineCharacterSet]];
            NSString *v = [[line substringFromIndex:c.location + 1] stringByTrimmingCharactersInSet:
                           [NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (k.length && v.length) [r setValue:v forHTTPHeaderField:k];
        }
    }
    __block NSData *out = nil;
    __block NSInteger code = 0;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:r
        completionHandler:^(NSData *d, NSURLResponse *resp, NSError *e) {
            out = d;
            if ([resp isKindOfClass:[NSHTTPURLResponse class]]) code = [(NSHTTPURLResponse *)resp statusCode];
            dispatch_semaphore_signal(sem);
        }];
    [t resume];
    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(25 * NSEC_PER_SEC)));
    if (status) *status = (int)code;
    if (!out) return NULL;
    char *buf = (char *)malloc(out.length + 1);
    memcpy(buf, out.bytes, out.length);
    buf[out.length] = 0;
    return buf;
}

#pragma mark - HTTP 服务

@interface AWebServer ()
@property (nonatomic, assign) int fd;
@property (nonatomic, strong) dispatch_source_t src;
@property (nonatomic, copy) NSString *root;
@property (nonatomic, assign) NSInteger port;
@property (nonatomic, assign) NSInteger hits;
@property (nonatomic, strong) NSMutableArray *recent;
@end

@implementation AWebServer

+ (instancetype)shared {
    static AWebServer *g;
    static dispatch_once_t o;
    dispatch_once(&o, ^{ g = [AWebServer new]; });
    return g;
}

- (BOOL)running { return _fd > 0; }

- (NSString *)lanIP {
    struct ifaddrs *ifs = NULL;
    NSString *ip = nil;
    if (getifaddrs(&ifs) == 0) {
        for (struct ifaddrs *p = ifs; p; p = p->ifa_next) {
            if (!p->ifa_addr || p->ifa_addr->sa_family != AF_INET) continue;
            NSString *name = [NSString stringWithUTF8String:p->ifa_name];
            if (![name isEqualToString:@"en0"] && ![name isEqualToString:@"en1"]) continue;
            char buf[INET_ADDRSTRLEN];
            struct sockaddr_in *sin = (struct sockaddr_in *)p->ifa_addr;
            inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf));
            ip = [NSString stringWithUTF8String:buf];
            break;
        }
        freeifaddrs(ifs);
    }
    return ip ?: @"127.0.0.1";
}

- (NSString *)lanURL { return [NSString stringWithFormat:@"http://%@:%ld/", [self lanIP], (long)_port]; }

- (BOOL)start:(NSInteger)port root:(NSString *)root error:(NSString **)err {
    if (self.running) [self stop];
    NSString *dir = root.length ? root : [[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject
                                          stringByAppendingPathComponent:@"Sites"] stringByAppendingPathComponent:@"default"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    _root = dir;
    BOOL hasIndex = NO;
    for (NSString *n in @[ @"index.php", @"index.html" ])
        if ([[NSFileManager defaultManager] fileExistsAtPath:[dir stringByAppendingPathComponent:n]]) hasIndex = YES;
    NSString *idxPath = [dir stringByAppendingPathComponent:@"index.php"];
    if (hasIndex) {
        NSString *old = [NSString stringWithContentsOfFile:idxPath encoding:NSUTF8StringEncoding error:nil];
        if ([old containsString:@"OVO 内网站点已上线"] || ![old containsString:@"第 1 步 · 上传图片"]) hasIndex = NO;
    }
    if (!hasIndex) {
        NSString *demo = [NSString stringWithUTF8String:ADemoSitePHP()];
        [[demo dataUsingEncoding:NSUTF8StringEncoding] writeToFile:idxPath atomically:YES];
    }
    php_set_http_hook(OVOPhpHttp);
    _port = port > 0 ? port : 8080;
    _hits = 0;
    _recent = [NSMutableArray array];

    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) { if (err) *err = @"建 socket 失败"; return NO; }
    int one = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_ANY);
    addr.sin_port = htons((uint16_t)_port);
    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0) {
        close(fd);
        if (err) *err = [NSString stringWithFormat:@"端口 %ld 被占用", (long)_port];
        return NO;
    }
    if (listen(fd, 16) != 0) { close(fd); if (err) *err = @"listen 失败"; return NO; }
    _fd = fd;

    __weak AWebServer *ws = self;
    _src = dispatch_source_create(DISPATCH_SOURCE_TYPE_READ, (uintptr_t)fd, 0,
                                  dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
    dispatch_source_set_event_handler(_src, ^{
        AWebServer *s = ws;
        if (!s || s.fd <= 0) return;
        int cfd = accept(s.fd, NULL, NULL);
        if (cfd < 0) return;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            [s handleClient:cfd];
        });
    });
    dispatch_resume(_src);
    return YES;
}

- (void)stop {
    if (_src) { dispatch_source_cancel(_src); _src = nil; }
    if (_fd > 0) { close(_fd); _fd = -1; }
}

- (void)handleClient:(int)cfd {
    struct timeval tv; tv.tv_sec = 10; tv.tv_usec = 0;
    setsockopt(cfd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    NSMutableData *buf = [NSMutableData data];
    char tmp[4096];
    NSInteger need = -1;
    NSUInteger headEnd = NSNotFound;
    NSTimeInterval start = [NSDate date].timeIntervalSince1970;
    while (YES) {
        ssize_t n = recv(cfd, tmp, sizeof(tmp), 0);
        if (n <= 0) break;
        [buf appendBytes:tmp length:(NSUInteger)n];
        if (headEnd == NSNotFound) {
            NSRange r = [buf rangeOfData:[@"\r\n\r\n" dataUsingEncoding:NSUTF8StringEncoding]
                                 options:0 range:NSMakeRange(0, buf.length)];
            if (r.location != NSNotFound) {
                headEnd = r.location + r.length;
                NSString *head = [[NSString alloc] initWithData:[buf subdataWithRange:NSMakeRange(0, r.location)]
                                                       encoding:NSUTF8StringEncoding];
                for (NSString *line in [head componentsSeparatedByString:@"\r\n"]) {
                    if ([line.lowercaseString hasPrefix:@"content-length:"]) {
                        need = [[line substringFromIndex:15] integerValue];
                    }
                }
            }
        }
        if (headEnd != NSNotFound) {
            NSUInteger have = buf.length - headEnd;
            if (need < 0 || (NSInteger)have >= need) break;
        }
        if (need > 32 * 1024 * 1024) {
            NSData *tooBig = [self raw:413 text:@"这个文件太大了（上限 32MB）"];
            const uint8_t *p = tooBig.bytes;
            NSUInteger left = tooBig.length;
            while (left > 0) {
                ssize_t w = send(cfd, p, left, 0);
                if (w <= 0) break;
                p += w;
                left -= (NSUInteger)w;
            }
            close(cfd);
            _hits++;
            return;
        }
        if (buf.length > 32 * 1024 * 1024) break;
    }

    NSData *resp = [self respondTo:buf];
    if (resp.length) {
        const uint8_t *p = resp.bytes;
        NSUInteger left = resp.length;
        while (left > 0) {
            ssize_t w = send(cfd, p, left, 0);
            if (w <= 0) break;
            p += w;
            left -= (NSUInteger)w;
        }
    }
    close(cfd);
    _hits++;
    (void)start;
}

- (NSString *)mime:(NSString *)ext {
    NSDictionary *m = @{ @"html": @"text/html; charset=utf-8", @"htm": @"text/html; charset=utf-8",
                         @"css": @"text/css; charset=utf-8", @"js": @"application/javascript; charset=utf-8",
                         @"json": @"application/json; charset=utf-8", @"txt": @"text/plain; charset=utf-8",
                         @"png": @"image/png", @"jpg": @"image/jpeg", @"jpeg": @"image/jpeg",
                         @"gif": @"image/gif", @"webp": @"image/webp", @"svg": @"image/svg+xml",
                         @"mp4": @"video/mp4", @"mp3": @"audio/mpeg", @"pdf": @"application/pdf",
                         @"ico": @"image/x-icon", @"woff2": @"font/woff2", @"zip": @"application/zip",
                         @"heic": @"image/heic", @"heif": @"image/heif", @"avif": @"image/avif",
                         @"bmp": @"image/bmp", @"mov": @"video/quicktime", @"m4v": @"video/mp4",
                         @"m4a": @"audio/mp4", @"wav": @"audio/wav", @"ogg": @"audio/ogg",
                         @"doc": @"application/msword", @"docx": @"application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                         @"xls": @"application/vnd.ms-excel", @"xlsx": @"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                         @"ppt": @"application/vnd.ms-powerpoint", @"pptx": @"application/vnd.openxmlformats-officedocument.presentationml.presentation",
                         @"apk": @"application/vnd.android.package-archive", @"epub": @"application/epub+zip" };
    return m[ext.lowercaseString] ?: @"application/octet-stream";
}

- (NSData *)respondTo:(NSData *)raw {
    NSString *head = [[NSString alloc] initWithData:raw encoding:NSUTF8StringEncoding];
    if (!head.length) head = [[NSString alloc] initWithData:raw encoding:NSISOLatin1StringEncoding];
    NSArray *lines = [head componentsSeparatedByString:@"\r\n"];
    if (!lines.count) return nil;
    NSArray *parts = [lines[0] componentsSeparatedByString:@" "];
    if (parts.count < 2) return nil;
    NSString *method = parts[0];
    NSString *target = parts[1];

    NSDictionary *headers = @{};
    NSMutableDictionary *hd = [NSMutableDictionary dictionary];
    NSMutableData *bodyData = [NSMutableData data];
    NSUInteger headEnd = NSNotFound;
    NSRange r = [raw rangeOfData:[@"\r\n\r\n" dataUsingEncoding:NSUTF8StringEncoding] options:0 range:NSMakeRange(0, raw.length)];
    if (r.location != NSNotFound) {
        headEnd = r.location + r.length;
        if (raw.length > headEnd) [bodyData appendData:[raw subdataWithRange:NSMakeRange(headEnd, raw.length - headEnd)]];
    }
    for (NSString *line in lines) {
        NSRange c = [line rangeOfString:@":"];
        if (c.location == NSNotFound || c.location == 0) continue;
        [hd setObject:[[line substringFromIndex:c.location + 1] stringByTrimmingCharactersInSet:
                       [NSCharacterSet whitespaceCharacterSet]]
               forKey:[line substringToIndex:c.location].lowercaseString];
    }
    headers = hd;

    NSString *path = target;
    NSString *query = @"";
    NSRange q = [target rangeOfString:@"?"];
    if (q.location != NSNotFound) {
        path = [target substringToIndex:q.location];
        query = [target substringFromIndex:q.location + 1];
    }
    path = [path stringByRemovingPercentEncoding] ?: path;
    if ([path hasPrefix:@"/"]) path = [path substringFromIndex:1];
    if (!path.length) path = @"index.php";

    NSMutableDictionary *get = [NSMutableDictionary dictionary];
    for (NSString *kv in [query componentsSeparatedByString:@"&"]) {
        NSRange e = [kv rangeOfString:@"="];
        if (e.location == NSNotFound) continue;
        NSString *k = [[kv substringToIndex:e.location] stringByRemovingPercentEncoding] ?: @"";
        NSString *v = [[kv substringFromIndex:e.location + 1] stringByRemovingPercentEncoding] ?: @"";
        if (k.length) get[k] = v;
    }
    NSMutableDictionary *post = [NSMutableDictionary dictionary];
    if (bodyData.length && [headers[@"content-type"] hasPrefix:@"application/x-www-form-urlencoded"]) {
        NSString *b = [[NSString alloc] initWithData:bodyData encoding:NSUTF8StringEncoding];
        for (NSString *kv in [b componentsSeparatedByString:@"&"]) {
            NSRange e = [kv rangeOfString:@"="];
            if (e.location == NSNotFound) continue;
            NSString *k = [[kv substringToIndex:e.location] stringByRemovingPercentEncoding] ?: @"";
            NSString *v = [[kv substringFromIndex:e.location + 1] stringByRemovingPercentEncoding] ?: @"";
            if (k.length) post[k] = v;
        }
    }

    NSString *full = [_root stringByAppendingPathComponent:path];
    full = [full stringByStandardizingPath];
    if (![full hasPrefix:_root]) {     // 防 ../ 越界
        return [self raw:403 text:@"403 Forbidden"];
    }
    BOOL isDir = NO;
    if (![[NSFileManager defaultManager] fileExistsAtPath:full isDirectory:&isDir]) {
        [_recent addObject:[NSString stringWithFormat:@"%@ /%@ → 404", method, path]];
        if (_recent.count > 30) [_recent removeObjectAtIndex:0];
        return [self raw:404 text:@"404 Not Found"];
    }
    if (isDir) {
        for (NSString *idx in @[ @"index.php", @"index.html", @"index.htm" ]) {
            NSString *cand = [full stringByAppendingPathComponent:idx];
            if ([[NSFileManager defaultManager] fileExistsAtPath:cand]) { full = cand; isDir = NO; break; }
        }
        if (isDir) {
            NSArray *items = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:full error:nil];
            NSMutableString *h = [NSMutableString stringWithFormat:
                @"<!doctype html><meta charset=utf8><meta name=viewport content='width=device-width'>"
                 "<style>body{background:#141218;color:#e6e0e9;font:16px -apple-system;padding:20px}"
                 "a{color:#a8c7fa;text-decoration:none;display:block;padding:8px 0;border-bottom:1px solid #333}</style>"
                 "<h3>%@</h3>", path.length ? path : @"/"];
            for (NSString *it in [items sortedArrayUsingSelector:@selector(compare:)]) {
                [h appendFormat:@"<a href='%@'>%@</a>", it, it];
            }
            return [self html:h];
        }
    }

    NSString *ext = full.pathExtension.lowercaseString;
    if ([ext isEqualToString:@"php"]) {
        NSString *src = [NSString stringWithContentsOfFile:full encoding:NSUTF8StringEncoding error:nil];
        if (!src.length) src = [NSString stringWithContentsOfFile:full encoding:NSISOLatin1StringEncoding error:nil];
        PhpReq pr;
        memset(&pr, 0, sizeof pr);
        pr.query = query.UTF8String;
        pr.post = bodyData.length ? (const char *)bodyData.bytes : NULL;
        pr.post_len = bodyData.length;
        pr.content_type = [headers[@"content-type"] UTF8String];
        pr.cookie = [headers[@"cookie"] UTF8String];
        pr.root = _root.UTF8String;
        pr.path = path.UTF8String;
        pr.method = method.UTF8String;
        char *hdrs = NULL;
        char *out = NULL;
        int guard = AFCrashGuardBegin();
        if (guard == 0) {
            out = php_run(src.UTF8String ?: "", src.UTF8String ? strlen(src.UTF8String) : 0, &pr, &hdrs);
            AFCrashGuardEnd();
        } else {
            snprintf(g_phpCrashNote, sizeof g_phpCrashNote, "这次脚本踩内存崩了（信号 %d），已经拦下，App 没退出。把脚本改简单点再试。", guard);
            free(hdrs); hdrs = NULL;
            out = NULL;
        }
        NSString *html = out ? [NSString stringWithUTF8String:out] : nil;
        if (out) free(out);
        NSString *extra = nil;
        if (hdrs) { extra = [NSString stringWithUTF8String:hdrs]; free(hdrs); }
        if (!html.length) {
            NSString *note = g_phpCrashNote[0] ? [NSString stringWithUTF8String:g_phpCrashNote] : nil;
            html = note ? [NSString stringWithFormat:@"<h3>%@</h3>", note]
                        : @"<h3>这段 PHP 没跑出内容</h3><p>支持：echo、变量、if/for/while/foreach、数组、函数、include、$_GET/$_POST/$_FILES、session、mysqli、curl。</p>";
        }
        [_recent addObject:[NSString stringWithFormat:@"%@ /%@ → 200 php", method, path]];
        if (_recent.count > 30) [_recent removeObjectAtIndex:0];
        return [self html:html extra:extra];
    }
    NSData *d = [NSData dataWithContentsOfFile:full];
    [_recent addObject:[NSString stringWithFormat:@"%@ /%@ → 200 %@", method, path, ext.length ? ext : @"file"]];
    if (_recent.count > 30) [_recent removeObjectAtIndex:0];
    return [self body:200 data:d mime:[self mime:ext]];
}

- (NSData *)raw:(NSInteger)code text:(NSString *)t {
    return [self body:code data:[t dataUsingEncoding:NSUTF8StringEncoding] mime:@"text/plain; charset=utf-8"];
}

- (NSData *)html:(NSString *)h {
    return [self body:200 data:[(h ?: @"") dataUsingEncoding:NSUTF8StringEncoding] mime:@"text/html; charset=utf-8"];
}

- (NSData *)html:(NSString *)h extra:(NSString *)extra {
    return [self body:200 data:[(h ?: @"") dataUsingEncoding:NSUTF8StringEncoding]
                 mime:@"text/html; charset=utf-8" extra:extra];
}

- (NSData *)body:(NSInteger)code data:(NSData *)d mime:(NSString *)mime {
    return [self body:code data:d mime:mime extra:nil];
}

- (NSData *)body:(NSInteger)code data:(NSData *)d mime:(NSString *)mime extra:(NSString *)extra {
    if (extra.length) {
        extra = [extra stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (extra.length) extra = [extra stringByAppendingString:@"\r\n"];
    }
    NSString *head = [NSString stringWithFormat:
        @"HTTP/1.1 %ld %@\r\nContent-Type: %@\r\nContent-Length: %lu\r\n"
         "Cache-Control: no-store\r\nConnection: close\r\n%@\r\n",
        (long)code, code == 200 ? @"OK" : (code == 404 ? @"Not Found" : (code == 413 ? @"Payload Too Large" : @"Forbidden")),
        mime, (unsigned long)(d ? d.length : 0), extra.length ? extra : @""];
    NSMutableData *out = [[head dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
    if (d.length) [out appendData:d];
    return out;
}

- (NSString *)statusText {
    if (!self.running) return @"服务没开";
    NSMutableString *s = [NSMutableString stringWithFormat:
        @"后台服务在跑\n地址：%@\n也可以是：http://127.0.0.1:%ld/（本机）\n目录：%@\n已处理 %ld 个请求",
        [self lanURL], (long)_port, _root, (long)_hits];
    if (_recent.count) {
        [s appendString:@"\n最近：\n"];
        for (NSString *line in [_recent reverseObjectEnumerator]) {
            [s appendFormat:@"· %@\n", line];
            if (s.length > 1500) break;
        }
    }
    return s;
}

@end
