#import "ACore.h"
#import <libxml/HTMLparser.h>
#import <libxml/xpath.h>

#pragma mark - 请求体

@interface AChatClient () <NSURLSessionDataDelegate>
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) NSURLSessionDataTask *task;
@property (nonatomic, strong) NSMutableData *raw;
@property (nonatomic, strong) NSMutableString *content;
@property (nonatomic, strong) NSMutableString *reasoning;
@property (nonatomic, copy) void (^onDelta)(NSString *, NSString *);
@property (nonatomic, copy) void (^onDone)(NSString *);
@property (nonatomic, copy) void (^onTools)(NSArray *, NSString *);
@property (nonatomic, strong) NSMutableDictionary *toolAcc;
@property (nonatomic, strong) NSMutableDictionary *toolIdMap;
@property (nonatomic, assign) NSInteger toolNext;
@property (nonatomic, strong) NSArray *rawTail;
@property (nonatomic, assign) BOOL done;
@property (nonatomic, assign) CFTimeInterval lastData;
@end

@implementation AChatClient

- (instancetype)init {
    self = [super init];
    if (self) {
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        double to = [[AStore shared] num:@"api.timeout"];
        if (to < 5) to = 60;
        cfg.timeoutIntervalForRequest = to;
        cfg.timeoutIntervalForResource = to * 3;
        BOOL verify = [[AStore shared] flag:@"api.verify"];
        _session = [NSURLSession sessionWithConfiguration:cfg delegate:self delegateQueue:nil];
        _session.sessionDescription = verify ? @"noverify" : @"";
        _raw = [NSMutableData data];
    }
    return self;
}

- (NSURLSession *)freshSession {
    NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
    double to = [[AStore shared] num:@"api.timeout"];
    if (to < 5) to = 60;
    cfg.timeoutIntervalForRequest = to;
    cfg.timeoutIntervalForResource = to * 3;
    return [NSURLSession sessionWithConfiguration:cfg delegate:self delegateQueue:nil];
}

- (void)cancel {
    _done = YES;
    [_task cancel];
    _task = nil;
    _busy = NO;
}

/* 换个 NSURLSession 走一遍（刷新配置用） */
- (void)sendMessages:(NSArray<AMsg *> *)msgs
             onDelta:(void (^)(NSString *, NSString *))onDelta
              onDone:(void (^)(NSString *))onDone {
    [self sendMessages:msgs tools:nil rawTail:nil onDelta:onDelta onTools:nil onDone:onDone];
}

- (void)sendMessages:(NSArray<AMsg *> *)msgs
               tools:(NSArray *)tools
             rawTail:(NSArray *)rawTail
             onDelta:(void (^)(NSString *, NSString *))onDelta
             onTools:(void (^)(NSArray *, NSString *))onTools
              onDone:(void (^)(NSString *))onDone {
    AStore *st = [AStore shared];
    NSString *base = [st str:@"api.base"];
    NSString *path = [st str:@"api.path"];
    if (!base.length) { if (onDone) onDone(@"还没填接口地址，去设置里配一下"); return; }
    if ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
    if (path.length && ![path hasPrefix:@"/"]) path = [@"/" stringByAppendingString:path];
    NSString *urlStr = [base stringByAppendingString:path.length ? path : @"/chat/completions"];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlStr]];
    req.HTTPMethod = @"POST";
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    NSString *key = [st str:@"api.key"];
    if (key.length) [req setValue:[@"Bearer " stringByAppendingString:key] forHTTPHeaderField:@"Authorization"];
    [req setValue:@"OVO-AI/1.0 (iOS)" forHTTPHeaderField:@"User-Agent"];

    NSString *extra = [st str:@"api.headers"];
    if (extra.length) {
        id obj = [NSJSONSerialization JSONObjectWithData:[extra dataUsingEncoding:NSUTF8StringEncoding]
                                                 options:0 error:nil];
        if ([obj isKindOfClass:[NSDictionary class]]) {
            for (NSString *k in obj) [req setValue:[NSString stringWithFormat:@"%@", obj[k]] forHTTPHeaderField:k];
        }
    }

    NSMutableArray *arr = [NSMutableArray array];
    NSInteger ctx = (NSInteger)[st num:@"gen.context"];
    if (ctx < 2) ctx = 12;
    NSInteger start = MAX(0, (NSInteger)msgs.count - ctx);
    BOOL visionOn = ![[st str:@"api.vision"] isEqualToString:@"off"];
    for (NSInteger i = start; i < (NSInteger)msgs.count; i++) {
        AMsg *m = msgs[(NSUInteger)i];
        NSString *body = m.text ?: @"";
        if (m.filePath.length) {
            NSData *fd = [NSData dataWithContentsOfFile:m.filePath];
            NSString *fname = m.fileName.length ? m.fileName : m.filePath.lastPathComponent;
            NSString *txt = nil;
            if (fd.length && fd.length <= 400 * 1024)
                txt = [[NSString alloc] initWithData:fd encoding:NSUTF8StringEncoding];
            if (txt.length) {
                body = [NSString stringWithFormat:@"%@\n\n【附件：%@】\n````\n%@\n````", body, fname, txt];
            } else {
                body = [NSString stringWithFormat:@"%@\n\n【附件：%@，%lu 字节，手机里的路径 %@。要看内容可以用 fs_read 读它】",
                        body, fname, (unsigned long)fd.length, m.filePath];
            }
        }
        if (m.imagePath.length && !visionOn) {
            NSString *desc = AImDescribe(m.imagePath);
            body = [NSString stringWithFormat:@"%@\n\n【图片在手机里：%@。本机识别结果：%@。可以按这个描述回答，"
                    @"要看原图可以用 Agent 读它】", body, m.imagePath, desc.length ? desc : @"没认出来"];
        }
        if (m.imagePath.length && visionOn) {
            NSData *d = [NSData dataWithContentsOfFile:m.imagePath];
            if (d.length) {
                NSMutableArray *parts = [NSMutableArray array];
                if (!body.length) body = @"看一下这张图";
                [parts addObject:@{ @"type": @"text", @"text": body }];
                NSString *b64 = [d base64EncodedStringWithOptions:0];
                [parts addObject:@{ @"type": @"image_url",
                                    @"image_url": @{ @"url": [NSString stringWithFormat:@"data:image/jpeg;base64,%@", b64] } }];
                [arr addObject:@{ @"role": m.role ?: @"user", @"content": parts }];
                continue;
            }
        }
        if (!body.length) continue;
        [arr addObject:@{ @"role": m.role ?: @"user", @"content": body }];
    }

    if (rawTail.count) [arr addObjectsFromArray:rawTail];

    double temp = [st num:@"gen.temperature"];
    if ([st flag:@"gen.jitter"]) {
        double j = ((double)(arc4random() % 200) / 1000.0) - 0.1;   // ±0.1
        temp = MAX(0, MIN(2, temp + j));
    }

    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"model"] = [st str:@"api.model"];
    body[@"messages"] = arr;
    body[@"temperature"] = @(temp);
    body[@"top_p"] = @([st num:@"gen.top_p"]);
    body[@"max_tokens"] = @((NSInteger)[st num:@"gen.max_tokens"]);
    double pp = [st num:@"gen.presence"];
    double fp = [st num:@"gen.frequency"];
    if (pp > 0) body[@"presence_penalty"] = @(pp);
    if (fp > 0) body[@"frequency_penalty"] = @(fp);
    NSString *stop = [st str:@"gen.stop"];
    if (stop.length) body[@"stop"] = [stop componentsSeparatedByString:@","];
    if ([st flag:@"gen.seed"]) body[@"seed"] = @(20251226);

    NSString *mode = [st str:@"think.mode"];
    NSString *proto = [st str:@"think.api"];
    NSInteger budget = (NSInteger)[st num:@"think.budget"];
    if (budget < 256) budget = 2048;
    BOOL thinkOn = [st flag:@"think.on"];
    if ([proto isEqualToString:@"不发参数"]) {
        // 只靠提示词，不加任何厂商参数
    } else if ([proto isEqualToString:@"通义千问"]) {
        body[@"enable_thinking"] = @(thinkOn);
        if (thinkOn) body[@"thinking_budget"] = @(budget);
    } else if ([proto isEqualToString:@"OpenRouter"]) {
        NSString *eff = @"medium";
        if ([mode isEqualToString:@"低"]) eff = @"low";
        else if ([mode isEqualToString:@"中强"] || [mode isEqualToString:@"高强"]) eff = @"high";
        body[@"reasoning"] = thinkOn ? @{ @"effort": eff, @"max_tokens": @(budget) }
                                     : @{ @"effort": @"minimal" };
    } else if (thinkOn) {
        if ([mode isEqualToString:@"低"]) body[@"reasoning_effort"] = @"low";
        else if ([mode isEqualToString:@"中强"] || [mode isEqualToString:@"高强"]) body[@"reasoning_effort"] = @"high";
        else body[@"reasoning_effort"] = @"medium";
    }

    if (tools.count) {
        body[@"tools"] = tools;
        body[@"tool_choice"] = @"auto";
    }

    BOOL stream = [st flag:@"api.stream"];
    body[@"stream"] = @(stream);

    req.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];

    _content = [NSMutableString string];
    _reasoning = [NSMutableString string];
    _raw = [NSMutableData data];
    _lastData = CACurrentMediaTime();
    _onDelta = [onDelta copy];
    _onDone = [onDone copy];
    _onTools = [onTools copy];
    _toolAcc = [NSMutableDictionary dictionary];
    _toolIdMap = [NSMutableDictionary dictionary];
    _toolNext = 0;
    _done = NO;
    _busy = YES;

    _session = [self freshSession];
    _task = [_session dataTaskWithRequest:req];
    [_task resume];
}

- (void)finish:(NSString *)err {
    if (_done) return;
    _done = YES;
    _busy = NO;
    void (^cb)(NSString *) = _onDone;
    void (^tb)(NSArray *, NSString *) = _onTools;
    _onDelta = nil;
    _onDone = nil;
    _onTools = nil;

    NSArray *calls = nil;
    if (!err.length && _toolAcc.count) {
        NSMutableArray *a = [NSMutableArray array];
        NSArray *keys = [_toolAcc.allKeys sortedArrayUsingSelector:@selector(compare:)];
        for (NSNumber *k in keys) {
            NSDictionary *d = _toolAcc[k];
            if (![d[@"name"] isKindOfClass:[NSString class]] || ![d[@"name"] length]) continue;
            [a addObject:@{ @"id": d[@"id"] ?: [NSString stringWithFormat:@"call_%@", k],
                            @"name": d[@"name"],
                            @"arguments": d[@"arguments"] ?: @"{}" }];
        }
        if (a.count) calls = a;
    }
    NSString *content = [_content copy] ?: @"";
    dispatch_async(dispatch_get_main_queue(), ^{
        if (calls.count && tb) tb(calls, content);
        else if (cb) cb(err);
    });
}

#pragma mark - NSURLSessionDataDelegate

- (void)URLSession:(NSURLSession *)s dataTask:(NSURLSessionDataTask *)t
    didReceiveResponse:(NSURLResponse *)resp completionHandler:(void (^)(NSURLSessionResponseDisposition))ch {
    NSInteger code = 200;
    if ([resp isKindOfClass:[NSHTTPURLResponse class]]) code = ((NSHTTPURLResponse *)resp).statusCode;
    if (code >= 400) @synchronized (self) { [_raw setLength:0]; }
    ch(NSURLSessionResponseAllow);
}

static NSString *AStrFromBytes(const uint8_t *b, NSUInteger n) {
    if (!n || !b) return @"";
    NSString *s = [[NSString alloc] initWithBytes:b length:n encoding:NSUTF8StringEncoding];
    if (!s) s = [[NSString alloc] initWithBytes:b length:n encoding:NSISOLatin1StringEncoding];
    return s ?: @"";
}

- (void)URLSession:(NSURLSession *)s dataTask:(NSURLSessionDataTask *)t didReceiveData:(NSData *)data {
    if (!data.length) return;
    BOOL overflow = NO;
    @synchronized (self) {
        if (_done) return;
        _lastData = CACurrentMediaTime();
        [_raw appendData:data];
        if (_raw.length > 4 * 1024 * 1024) { [_raw setLength:0]; overflow = YES; }
        else [self drainLines];
    }
    if (overflow) [self finish:@"回复太长，已中断"];
}

- (NSTimeInterval)idleSeconds {
    if (!_lastData) return 0;
    return CACurrentMediaTime() - _lastData;
}

- (NSString *)rawText {
    NSString *t = nil;
    @synchronized (self) { t = AStrFromBytes(_raw.bytes, _raw.length); }
    return t ?: @"";
}

/* 按字节找换行，避免多字节汉字被切一半时整段丢失 */
- (void)drainLines {
    const uint8_t *b = (const uint8_t *)_raw.bytes;
    NSUInteger n = _raw.length, lineStart = 0, cut = 0;
    while (lineStart < n) {
        NSUInteger nl = NSNotFound;
        for (NSUInteger i = lineStart; i < n; i++) if (b[i] == '\n') { nl = i; break; }
        if (nl == NSNotFound) break;
        NSString *line = AStrFromBytes(b + lineStart, nl - lineStart);
        if (![self eatLine:line]) break;            /* 不是 SSE 行：从这行起整段留给整包解析 */
        lineStart = nl + 1;
        cut = lineStart;
        if (_done) return;
    }
    if (cut > 0 && cut <= n) {
        NSData *rest = [NSData dataWithBytes:(b + cut) length:(n - cut)];
        _raw = [rest mutableCopy] ?: [NSMutableData data];
    }
}

/* 吃一行；返回 NO 表示这不是 SSE 行，整包留给 didComplete 当 JSON 解析 */
- (BOOL)eatLine:(NSString *)line {
    NSString *trim = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trim.length) return YES;
    if (![trim hasPrefix:@"data:"]) return NO;
    NSString *js = [[trim substringFromIndex:5] stringByTrimmingCharactersInSet:
                    [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([js isEqualToString:@"[DONE]"]) { [self finish:nil]; return YES; }
    [self handleJSON:[js dataUsingEncoding:NSUTF8StringEncoding] streaming:YES];
    return YES;
}

- (void)handleJSON:(NSData *)d streaming:(BOOL)streaming {
    if (!d.length) return;
    id obj = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
    if (![obj isKindOfClass:[NSDictionary class]]) return;
    NSDictionary *j = obj;

    if (j[@"error"]) {
        NSString *msg = j[@"error"][@"message"] ?: @"接口返回错误";
        [self finish:msg];
        return;
    }

    NSArray *choices = j[@"choices"];
    if (![choices isKindOfClass:[NSArray class]] || choices.count == 0) return;
    NSDictionary *c0 = choices[0];
    if (![c0 isKindOfClass:[NSDictionary class]]) return;

    NSString *piece = nil, *reason = nil;
    if (streaming) {
        NSDictionary *delta = c0[@"delta"];
        if ([delta isKindOfClass:[NSDictionary class]]) {
            piece = [delta[@"content"] isKindOfClass:[NSString class]] ? delta[@"content"] : nil;
            reason = [delta[@"reasoning_content"] isKindOfClass:[NSString class]] ? delta[@"reasoning_content"] : nil;
            if (!reason) reason = [delta[@"reasoning"] isKindOfClass:[NSString class]] ? delta[@"reasoning"] : nil;
            id tc = delta[@"tool_calls"];
            if ([tc isKindOfClass:[NSArray class]]) [self absorbTools:tc];
        }
        if (c0[@"finish_reason"] && c0[@"finish_reason"] != [NSNull null]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ [self finish:nil]; });
        }
    } else {
        NSDictionary *msg = c0[@"message"];
        if ([msg isKindOfClass:[NSDictionary class]]) {
            piece = [msg[@"content"] isKindOfClass:[NSString class]] ? msg[@"content"] : nil;
            reason = [msg[@"reasoning_content"] isKindOfClass:[NSString class]] ? msg[@"reasoning_content"] : nil;
            id tc = msg[@"tool_calls"];
            if ([tc isKindOfClass:[NSArray class]]) [self absorbTools:tc];
        }
        [self finish:nil];
    }

    if (reason.length) [_reasoning appendString:reason];
    if (piece.length) [_content appendString:piece];
    if (reason.length || piece.length) {
        NSString *cc = [_content copy], *rr = [_reasoning copy];
        void (^cb)(NSString *, NSString *) = _onDelta;
        dispatch_async(dispatch_get_main_queue(), ^{ if (cb) cb(cc, rr); });
    }
}

- (void)absorbTools:(NSArray *)tc {
    if (!_toolAcc) _toolAcc = [NSMutableDictionary dictionary];
    if (!_toolIdMap) _toolIdMap = [NSMutableDictionary dictionary];
    for (NSDictionary *d in tc) {
        if (![d isKindOfClass:[NSDictionary class]]) continue;
        NSInteger idx = 0;
        NSString *tid = [d[@"id"] isKindOfClass:[NSString class]] ? d[@"id"] : nil;
        if (d[@"index"] != nil && [d[@"index"] isKindOfClass:[NSNumber class]]) {
            idx = [d[@"index"] integerValue];       /* 标准流式：自带序号 */
        } else if (tid.length && _toolIdMap[tid]) {
            idx = [_toolIdMap[tid] integerValue];   /* 没序号但同一个 id：接着拼 */
        } else if (tid.length) {
            idx = _toolNext++;                      /* 没序号的新动作：单独算一条 */
            _toolIdMap[tid] = @(idx);
        } else {
            idx = MAX(0, _toolNext - 1);            /* 什么都没有：并进上一条 */
        }
        NSMutableDictionary *cur = _toolAcc[@(idx)];
        if (!cur) { cur = [NSMutableDictionary dictionary]; _toolAcc[@(idx)] = cur; }
        if ([d[@"id"] isKindOfClass:[NSString class]]) cur[@"id"] = d[@"id"];
        NSDictionary *fn = d[@"function"];
        if ([fn isKindOfClass:[NSDictionary class]]) {
            if ([fn[@"name"] isKindOfClass:[NSString class]]) cur[@"name"] = fn[@"name"];
            if ([fn[@"arguments"] isKindOfClass:[NSString class]])
                cur[@"arguments"] = [(cur[@"arguments"] ?: @"") stringByAppendingString:fn[@"arguments"]];
        }
    }
}

- (void)URLSession:(NSURLSession *)s
    didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge
      completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *))ch {
    if ([[AStore shared] flag:@"api.verify"] &&
        [challenge.protectionSpace.authenticationMethod isEqualToString:NSURLAuthenticationMethodServerTrust]) {
        ch(NSURLSessionAuthChallengeUseCredential,
           [NSURLCredential credentialForTrust:challenge.protectionSpace.serverTrust]);
        return;
    }
    ch(NSURLSessionAuthChallengePerformDefaultHandling, nil);
}

- (void)URLSession:(NSURLSession *)s task:(NSURLSessionTask *)t didCompleteWithError:(NSError *)e {
    if (!e && !_done && _content.length == 0) {
        NSData *left = nil;
        @synchronized (self) { left = [_raw copy]; }
        NSString *txt = AStrFromBytes(left.bytes, left.length);
        if ([txt rangeOfString:@"{"].location != NSNotFound) {
            [self handleJSON:[txt dataUsingEncoding:NSUTF8StringEncoding] streaming:NO];
        }
    }
    if (e) {
        NSInteger code = 0;
        if ([t.response isKindOfClass:[NSHTTPURLResponse class]]) code = ((NSHTTPURLResponse *)t.response).statusCode;
        NSString *detail = [self rawText];
        if (detail.length > 500) detail = [detail substringToIndex:500];
        NSString *msg = e.localizedDescription ?: @"网络错误";
        if (code >= 400) msg = [NSString stringWithFormat:@"HTTP %ld %@", (long)code, detail];
        [self finish:msg];
        return;
    }
    [self finish:nil];
}

@end


#pragma mark - 模型列表

@implementation AModels

+ (void)fetch:(void (^)(NSArray<NSString *> *, NSString *))done {
    void (^cb)(NSArray<NSString *> *, NSString *) = [done copy];
    AStore *st = [AStore shared];
    NSString *base = [st str:@"api.base"];
    if (!base.length) { if (cb) cb(@[], @"还没填接口地址"); return; }
    if ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
    if ([base hasSuffix:@"/chat/completions"]) {
        base = [base substringToIndex:base.length - 17];
    }
    NSString *urlStr = [base stringByAppendingString:@"/models"];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlStr]];
    req.HTTPMethod = @"GET";
    NSString *key = [st str:@"api.key"];
    if (key.length) [req setValue:[@"Bearer " stringByAppendingString:key] forHTTPHeaderField:@"Authorization"];
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [req setValue:@"OVO-AI/1.0 (iOS)" forHTTPHeaderField:@"User-Agent"];
    req.timeoutInterval = 20;

    [[[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        if (e) { if (cb) cb(@[], e.localizedDescription); return; }
        NSInteger code = 200;
        if ([r isKindOfClass:[NSHTTPURLResponse class]]) code = ((NSHTTPURLResponse *)r).statusCode;
        NSMutableArray *ids = [NSMutableArray array];
        NSString *err = nil;
        if (d.length) {
            id obj = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
            id arr = nil;
            if ([obj isKindOfClass:[NSDictionary class]]) arr = obj[@"data"] ?: obj[@"models"];
            else if ([obj isKindOfClass:[NSArray class]]) arr = obj;
            if ([arr isKindOfClass:[NSArray class]]) {
                for (id it in arr) {
                    NSString *mid = nil;
                    if ([it isKindOfClass:[NSString class]]) mid = it;
                    else if ([it isKindOfClass:[NSDictionary class]]) {
                        mid = it[@"id"] ?: it[@"name"] ?: it[@"model"];
                    }
                    if ([mid isKindOfClass:[NSString class]] && mid.length) [ids addObject:mid];
                }
            } else {
                err = @"返回里没有模型列表";
            }
        }
        if (code >= 400) err = [NSString stringWithFormat:@"HTTP %ld", (long)code];
        NSArray *sorted = [ids sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
        if (cb) cb(sorted, err);
    }] resume];
}

@end

#pragma mark - 联网搜索


@implementation AWebSearch

static NSString *AXTrim(NSString *s) {
    return [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

static NSString *AXText(xmlNodePtr node, xmlXPathContextPtr ctx, const char *xp) {
    xmlXPathObjectPtr o = xmlXPathNodeEval(node, BAD_CAST xp, ctx);
    NSString *res = nil;
    if (o && o->nodesetval && o->nodesetval->nodeNr > 0) {
        xmlChar *c = xmlNodeGetContent(o->nodesetval->nodeTab[0]);
        if (c) {
            res = [NSString stringWithUTF8String:(const char *)c];
            xmlFree(c);
        }
    }
    if (o) xmlXPathFreeObject(o);
    return AXTrim(res ?: @"");
}

static NSArray *AParse(NSData *d, const char *container, const char *titleXp,
                       const char *urlXp, const char *snipXp) {
    NSMutableArray *out = [NSMutableArray array];
    if (!d.length) return out;
    htmlDocPtr doc = htmlReadMemory((const char *)d.bytes, (int)d.length, NULL, "UTF-8",
                                    HTML_PARSE_RECOVER | HTML_PARSE_NOERROR | HTML_PARSE_NOWARNING);
    if (!doc) return out;
    xmlXPathContextPtr ctx = xmlXPathNewContext(doc);
    xmlXPathObjectPtr obj = xmlXPathEvalExpression(BAD_CAST container, ctx);
    if (obj && obj->nodesetval) {
        int n = obj->nodesetval->nodeNr;
        for (int i = 0; i < n && (int)out.count < 8; i++) {
            xmlNodePtr li = obj->nodesetval->nodeTab[i];
            NSString *t = AXText(li, ctx, titleXp);
            NSString *u = AXText(li, ctx, urlXp);
            NSString *sn = snipXp ? AXText(li, ctx, snipXp) : @"";
            if (t.length && u.length) {
                [out addObject:@{ @"title": t, @"url": u, @"snippet": sn ?: @"" }];
            }
        }
    }
    if (obj) xmlXPathFreeObject(obj);
    xmlXPathFreeContext(ctx);
    xmlFreeDoc(doc);
    return out;
}

+ (void)get:(NSString *)url done:(void (^)(NSData *d))done {
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    [req setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 "
                   @"(KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
        forHTTPHeaderField:@"User-Agent"];
    [req setValue:@"zh-CN,zh;q=0.9" forHTTPHeaderField:@"Accept-Language"];
    [req setValue:@"text/html,application/xhtml+xml" forHTTPHeaderField:@"Accept"];
    req.timeoutInterval = 10;
    [[[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        NSInteger code = 200;
        if ([r isKindOfClass:[NSHTTPURLResponse class]]) code = ((NSHTTPURLResponse *)r).statusCode;
        if (e || code >= 400) d = nil;
        dispatch_async(dispatch_get_main_queue(), ^{ if (done) done(d); });
    }] resume];
}

+ (void)search:(NSString *)query done:(void (^)(NSArray<NSDictionary *> *))done {
    if (!query.length) { if (done) done(@[]); return; }
    NSString *enc = [query stringByAddingPercentEncodingWithAllowedCharacters:
                     [NSCharacterSet URLQueryAllowedCharacterSet]];
    void (^cb)(NSArray *) = [done copy];

    // 1. 必应中国
    NSString *bing = [NSString stringWithFormat:
        @"https://cn.bing.com/search?q=%@&mkt=zh-CN&setlang=zh-Hans", enc];
    [self get:bing done:^(NSData *d) {
        NSArray *r1 = AParse(d, "//li[contains(@class,'b_algo')]",
                             ".//h2",
                             ".//div[contains(@class,'b_algoheader')]/a/@href",
                             ".//div[contains(@class,'b_caption')]//p");
        if (r1.count) { if (cb) cb(r1); return; }

        // 2. 百度兜底
        NSString *baidu = [NSString stringWithFormat:@"https://www.baidu.com/s?wd=%@", enc];
        [self get:baidu done:^(NSData *d2) {
            NSArray *r2 = AParse(d2, "//div[contains(@class,'result')]",
                                 ".//h3",
                                 ".//h3/a/@href",
                                 ".//div[contains(@class,'c-abstract')]");
            if (r2.count) { if (cb) cb(r2); return; }

            // 3. DuckDuckGo 兜底
            NSString *ddg = [NSString stringWithFormat:@"https://lite.duckduckgo.com/lite/?q=%@", enc];
            [self get:ddg done:^(NSData *d3) {
                NSArray *r3 = AParse(d3, "//a[contains(@class,'result-link')]",
                                     ".", "@href", "");
                if (r3.count) { if (cb) cb(r3); return; }
                NSMutableArray *fixed = [NSMutableArray array];
                // 这条规则里 title 就是链接文字，url 是 href
                if (r3.count == 0 && d3.length) {
                    htmlDocPtr doc = htmlReadMemory((const char *)d3.bytes, (int)d3.length, NULL, "UTF-8",
                                                    HTML_PARSE_RECOVER | HTML_PARSE_NOERROR | HTML_PARSE_NOWARNING);
                    if (doc) {
                        xmlXPathContextPtr ctx = xmlXPathNewContext(doc);
                        xmlXPathObjectPtr o = xmlXPathEvalExpression(
                            BAD_CAST "//a[contains(@class,'result-link')]", ctx);
                        if (o && o->nodesetval) {
                            for (int i = 0; i < o->nodesetval->nodeNr && i < 8; i++) {
                                xmlNodePtr a = o->nodesetval->nodeTab[i];
                                xmlChar *c = xmlNodeGetContent(a);
                                xmlChar *h = xmlGetProp(a, BAD_CAST "href");
                                NSString *t = c ? [NSString stringWithUTF8String:(const char *)c] : @"";
                                NSString *u = h ? [NSString stringWithUTF8String:(const char *)h] : @"";
                                if (c) xmlFree(c);
                                if (h) xmlFree(h);
                                if (t.length && u.length) [fixed addObject:@{ @"title": t, @"url": u, @"snippet": @"" }];
                            }
                        }
                        if (o) xmlXPathFreeObject(o);
                        xmlXPathFreeContext(ctx);
                        xmlFreeDoc(doc);
                    }
                }
                if (cb) cb(fixed);
            }];
        }];
    }];
}

@end

#pragma mark - 意图决策器

@implementation APlanner

+ (void)plan:(NSString *)user reply:(NSString *)reply done:(void (^)(NSArray *, NSString *))done {
    void (^cb)(NSArray *, NSString *) = [done copy];
    AStore *st = [AStore shared];
    NSString *base = [st str:@"api.base"];
    NSString *path = [st str:@"api.path"];
    if (!base.length) { if (cb) cb(@[], @"还没填接口地址"); return; }
    if ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
    if (path.length && ![path hasPrefix:@"/"]) path = [@"/" stringByAppendingString:path];
    NSString *urlStr = [base stringByAppendingString:path.length ? path : @"/chat/completions"];

    NSMutableArray *acts = [NSMutableArray array];
    for (NSDictionary *d in [AAgent catalog])
        [acts addObject:[NSString stringWithFormat:@"%@(%@)", d[@"act"], d[@"t"]]];

    NSString *sp = [NSString stringWithFormat:
        @"你是这台 iPhone 上客户端的动作决策器。只判断一件事：用户这句话要不要真的操作手机。\n"
        @"可用动作（action 取括号前的英文名）：%@\n"
        @"只输出 JSON 数组，不要任何解释、不要 markdown。要动手就输出如 "
        @"[{\"action\":\"download\",\"arg\":\"https://example.com/a.pdf\"}]；不需要动手就输出 []。\n"
        @"用户给的是指令、链接、或要你处理文件/照片/请求，都算要动手。",
        [acts componentsJoinedByString:@"、"]];
    NSString *ut = [NSString stringWithFormat:@"用户这句话：%@\n助手原本的回答：%@",
                    user ?: @"", reply.length > 400 ? [reply substringToIndex:400] : (reply ?: @"")];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlStr]];
    req.HTTPMethod = @"POST";
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    NSString *key = [st str:@"api.key"];
    if (key.length) [req setValue:[@"Bearer " stringByAppendingString:key] forHTTPHeaderField:@"Authorization"];
    req.timeoutInterval = 40;

    NSDictionary *body = @{ @"model": [st str:@"api.model"],
                            @"messages": @[ @{ @"role": @"system", @"content": sp },
                                            @{ @"role": @"user", @"content": ut } ],
                            @"temperature": @0,
                            @"max_tokens": @400,
                            @"stream": @NO };
    req.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];

    [[[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        if (e) { if (cb) cb(@[], e.localizedDescription); return; }
        id obj = d.length ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
        if (![obj isKindOfClass:[NSDictionary class]]) { if (cb) cb(@[], @"决策返回看不懂"); return; }
        NSString *txt = obj[@"choices"][0][@"message"][@"content"];
        if (![txt isKindOfClass:[NSString class]]) { if (cb) cb(@[], nil); return; }
        NSRange a = [txt rangeOfString:@"["], b = [txt rangeOfString:@"]" options:NSBackwardsSearch];
        if (a.location == NSNotFound || b.location == NSNotFound || b.location < a.location) {
            if (cb) cb(@[], nil); return;
        }
        NSString *js = [txt substringWithRange:NSMakeRange(a.location, b.location - a.location + 1)];
        id arr = [NSJSONSerialization JSONObjectWithData:[js dataUsingEncoding:NSUTF8StringEncoding]
                                                 options:0 error:nil];
        NSMutableArray *out = [NSMutableArray array];
        if ([arr isKindOfClass:[NSArray class]]) {
            for (id it in arr) {
                if (![it isKindOfClass:[NSDictionary class]]) continue;
                NSString *act = it[@"action"];
                if (![act isKindOfClass:[NSString class]] || !act.length) continue;
                NSString *arg = [it[@"arg"] isKindOfClass:[NSString class]] ? it[@"arg"] : @"";
                [out addObject:@{ @"action": act, @"arg": arg }];
            }
        }
        if (cb) cb(out, nil);
    }] resume];
}

@end
