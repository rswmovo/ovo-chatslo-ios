#import "ACore.h"
#import <Vision/Vision.h>

static NSString *AAccentKey = @"ui.accent";

UIColor *ASurface(void)     { return [UIColor colorWithRed:0.078 green:0.071 blue:0.094 alpha:1]; }
UIColor *ASurfaceHigh(void) { return [UIColor colorWithRed:0.137 green:0.125 blue:0.157 alpha:1]; }
UIColor *ASurfaceTop(void)  { return [UIColor colorWithRed:0.106 green:0.098 blue:0.125 alpha:1]; }
UIColor *APrimary(void)     { return AAccent(); }
UIColor *AOnPrimary(void)   { return [UIColor colorWithRed:0.157 green:0.086 blue:0.290 alpha:1]; }
UIColor *AText(void)        { return [UIColor colorWithRed:0.902 green:0.882 blue:0.918 alpha:1]; }
UIColor *ASub(void)         { return [UIColor colorWithRed:0.596 green:0.573 blue:0.639 alpha:1]; }
UIColor *AOutline(void)     { return [UIColor colorWithRed:0.286 green:0.271 blue:0.310 alpha:1]; }

UIColor *AAccent(void) {
    NSString *v = [[NSUserDefaults standardUserDefaults] stringForKey:AAccentKey] ?: @"淡紫";
    if ([v isEqualToString:@"青绿"]) return [UIColor colorWithRed:0.545 green:0.878 blue:0.780 alpha:1];
    if ([v isEqualToString:@"暖橙"]) return [UIColor colorWithRed:1.000 green:0.741 blue:0.541 alpha:1];
    if ([v isEqualToString:@"粉红"]) return [UIColor colorWithRed:1.000 green:0.702 blue:0.800 alpha:1];
    if ([v isEqualToString:@"天蓝"]) return [UIColor colorWithRed:0.678 green:0.824 blue:1.000 alpha:1];
    return [UIColor colorWithRed:0.816 green:0.737 blue:1.000 alpha:1];
}


static UIView *GHUD = nil;

void AHUD(NSString *text, BOOL show) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *w = UIApplication.sharedApplication.keyWindow;
        if (!w) return;
        if (!show) {
            if (GHUD) { [GHUD removeFromSuperview]; GHUD = nil; }
            return;
        }
        if (GHUD) { [GHUD removeFromSuperview]; GHUD = nil; }
        UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 176, 116)];
        box.backgroundColor = [ASurfaceTop() colorWithAlphaComponent:0.97];
        ARound(box, 18);
        box.center = CGPointMake(w.bounds.size.width / 2, w.bounds.size.height / 2);
        UIActivityIndicatorView *sp = [[UIActivityIndicatorView alloc]
            initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
        sp.color = APrimary();
        sp.center = CGPointMake(88, 42);
        [sp startAnimating];
        [box addSubview:sp];
        UILabel *l = ALabel(CGRectMake(12, 70, 152, 36), text, 12, UIFontWeightMedium, AText());
        l.numberOfLines = 2;
        l.textAlignment = NSTextAlignmentCenter;
        [box addSubview:l];
        box.alpha = 0;
        [w addSubview:box];
        [UIView animateWithDuration:0.15 animations:^{ box.alpha = 1; }];
        GHUD = box;
    });
}

UILabel *ALabel(CGRect f, NSString *t, CGFloat size, UIFontWeight w, UIColor *c) {
    UILabel *l = [[UILabel alloc] initWithFrame:f];
    l.text = t;
    l.font = [UIFont systemFontOfSize:size weight:w];
    l.textColor = c;
    l.backgroundColor = [UIColor clearColor];
    return l;
}

void ARound(UIView *v, CGFloat r) {
    v.layer.cornerRadius = r;
    v.layer.cornerCurve = kCACornerCurveContinuous;
    v.layer.masksToBounds = YES;
}

NSString *ATimeText(double stamp) {
    if (stamp <= 0) return @"";
    NSDate *d = [NSDate dateWithTimeIntervalSince1970:stamp];
    NSDateFormatter *f = [NSDateFormatter new];
    NSCalendar *cal = [NSCalendar currentCalendar];
    BOOL today = [cal isDateInToday:d];
    f.dateFormat = today ? @"HH:mm" : @"MM-dd HH:mm";
    return [f stringFromDate:d];
}

NSString *AEstimateTokens(NSString *s) {
    if (!s.length) return @"0";
    NSInteger cjk = 0, other = 0;
    for (NSUInteger i = 0; i < s.length; i++) {
        unichar c = [s characterAtIndex:i];
        if (c >= 0x4E00 && c <= 0x9FFF) cjk++;
        else other++;
    }
    NSInteger t = cjk + other / 3;
    return [NSString stringWithFormat:@"%ld", (long)MAX(1, t)];
}

#pragma mark - 模型

@implementation AMsg
@end

@implementation AConv
- (instancetype)init {
    self = [super init];
    if (self) {
        _cid = [[NSUUID UUID] UUIDString];
        _title = @"新对话";
        _msgs = [NSMutableArray array];
    }
    return self;
}
@end

#pragma mark - 存储

@implementation AStore

+ (instancetype)shared {
    static AStore *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [AStore new]; [s load]; });
    return s;
}

- (void)load {
    NSData *d = [[NSUserDefaults standardUserDefaults] objectForKey:@"ai.convs"];
    _convs = [NSMutableArray array];
    if (d.length) {
        id obj = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
        if ([obj isKindOfClass:[NSArray class]]) {
            for (NSDictionary *cd in obj) {
                if (![cd isKindOfClass:[NSDictionary class]]) continue;
                AConv *c = [AConv new];
                c.cid = cd[@"cid"] ?: [[NSUUID UUID] UUIDString];
                c.title = cd[@"title"] ?: @"新对话";
                [c.msgs removeAllObjects];
                for (NSDictionary *md in cd[@"msgs"]) {
                    if (![md isKindOfClass:[NSDictionary class]]) continue;
                    AMsg *m = [AMsg new];
                    m.role = md[@"role"] ?: @"user";
                    m.text = md[@"text"] ?: @"";
                    m.reasoning = md[@"reasoning"] ?: @"";
                    m.stamp = [md[@"stamp"] doubleValue];
                    m.latency = [md[@"latency"] doubleValue];
                    m.tokens = [md[@"tokens"] integerValue];
                    m.failed = [md[@"failed"] boolValue];
                    m.thinks = [md[@"thinks"] boolValue];
                    m.imagePath = [md[@"imagePath"] isKindOfClass:[NSString class]] ? md[@"imagePath"] : nil;
                    if ([md[@"steps"] isKindOfClass:[NSArray class]]) {
                        m.steps = [NSMutableArray array];
                        for (id line in md[@"steps"]) if ([line isKindOfClass:[NSString class]]) [m.steps addObject:line];
                    }
                    [c.msgs addObject:m];
                }
                [_convs addObject:c];
            }
        }
    }
    _lastCID = [[NSUserDefaults standardUserDefaults] stringForKey:@"ai.last"] ?: @"";
}

- (void)save {
    long cap = (long)[self num:@"behavior.maxConvs"];
    if (cap > 0 && (long)_convs.count > cap) {
        while ((long)_convs.count > cap) [_convs removeLastObject];
    }
    NSMutableArray *arr = [NSMutableArray array];
    for (AConv *c in _convs) {
        NSMutableArray *ms = [NSMutableArray array];
        for (AMsg *m in c.msgs) {
            [ms addObject:@{
                @"role": m.role ?: @"user", @"text": m.text ?: @"",
                @"reasoning": m.reasoning ?: @"", @"stamp": @(m.stamp),
                @"latency": @(m.latency), @"tokens": @(m.tokens), @"failed": @(m.failed),
                @"thinks": @(m.thinks), @"steps": m.steps ?: @[], @"imagePath": m.imagePath ?: @""
            }];
        }
        [arr addObject:@{ @"cid": c.cid ?: @"", @"title": c.title ?: @"新对话", @"msgs": ms }];
    }
    NSData *d = [NSJSONSerialization dataWithJSONObject:arr options:0 error:nil];
    if (d) [[NSUserDefaults standardUserDefaults] setObject:d forKey:@"ai.convs"];
    [[NSUserDefaults standardUserDefaults] setObject:(_lastCID ?: @"") forKey:@"ai.last"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (AConv *)createConv {
    AConv *c = [AConv new];
    [_convs insertObject:c atIndex:0];
    _lastCID = c.cid;
    [self save];
    return c;
}

- (void)removeConv:(AConv *)c {
    if (!c) return;
    [_convs removeObject:c];
    if ([_lastCID isEqualToString:c.cid]) _lastCID = @"";
    [self save];
}

- (AConv *)convWithCID:(NSString *)cid {
    for (AConv *c in _convs) if ([c.cid isEqualToString:cid]) return c;
    return nil;
}

- (NSDictionary *)rowFor:(NSString *)k {
    return ASettingRow(k);
}

- (id)get:(NSString *)k {
    id v = [[NSUserDefaults standardUserDefaults] objectForKey:k];
    if (v) return v;
    NSDictionary *row = ASettingRow(k);
    return row[@"def"];
}

- (BOOL)flag:(NSString *)k { return [[self get:k] boolValue]; }

- (double)num:(NSString *)k {
    id v = [self get:k];
    if ([v respondsToSelector:@selector(doubleValue)]) return [v doubleValue];
    return 0;
}

- (NSString *)str:(NSString *)k {
    id v = [self get:k];
    if ([v isKindOfClass:[NSString class]]) return v;
    if (v) return [NSString stringWithFormat:@"%@", v];
    return @"";
}

- (void)set:(id)v for:(NSString *)k {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if (v == nil) [d removeObjectForKey:k];
    else [d setObject:v forKey:k];
    [d synchronize];
}

- (long)settingCount {
    long n = 0;
    for (NSDictionary *g in ASettingGroups()) n += (long)[g[@"rows"] count];
    return n;
}

@end

#pragma mark - 设置表

#define SW(k, t, d)        @{ @"k": k, @"t": t, @"type": @"switch", @"def": @(d) }
#define SL(k, t, mn, mx, d) @{ @"k": k, @"t": t, @"type": @"slider", @"min": @(mn), @"max": @(mx), @"def": @(d) }
#define TX(k, t, d)        @{ @"k": k, @"t": t, @"type": @"text", @"def": d }
#define CH(k, t, o, d)     @{ @"k": k, @"t": t, @"type": @"choice", @"opts": o, @"def": d }

NSString *ASaneText(NSString *s, NSUInteger maxLen) {
    if (!s.length) return @"";
    NSMutableString *out = [NSMutableString stringWithCapacity:MIN(s.length, maxLen)];
    NSUInteger limit = maxLen ? maxLen : 400;
    BOOL lastSpace = NO;
    for (NSUInteger i = 0; i < s.length && out.length < limit; i++) {
        unichar c = [s characterAtIndex:i];
        if (c == '\n' || c == '\r' || c == '\t') {
            if (!lastSpace) { [out appendString:@" "]; lastSpace = YES; }
            continue;
        }
        if (c < 0x20 || c == 0x7F || (c >= 0xD800 && c <= 0xDFFF)) continue;
        [out appendFormat:@"%C", c];
        lastSpace = (c == ' ');
    }
    if (s.length > limit) [out appendString:@"…"];
    return out;
}

NSArray *ASettingGroups(void) {
    static NSArray *g;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        g = @[
          @{ @"title": @"接口 · 连接", @"rows": @[
             TX(@"api.base", @"接口地址", @"https://api.openai.com/v1"),
             TX(@"api.key", @"API Key", @""),
             @{ @"k": @"api.model", @"t": @"对话模型", @"type": @"model", @"def": @"" },
          ]},
          @{ @"title": @"接口 · 请求", @"rows": @[
             TX(@"api.path", @"接口路径", @"/chat/completions"),
             TX(@"api.headers", @"额外请求头", @""),
             SW(@"api.stream", @"流式输出", YES),
             SL(@"api.timeout", @"请求超时（秒）", 10, 180, 60),
             SL(@"api.retries", @"失败重试次数", 0, 3, 1),
          ]},
          @{ @"title": @"接口 · 安全", @"rows": @[
             SW(@"api.verify", @"忽略证书校验", NO),
          ]},
          @{ @"title": @"生成 · 采样", @"rows": @[
             SL(@"gen.temperature", @"温度 temperature", 0, 2, 0.8),
             SL(@"gen.top_p", @"top_p", 0, 1, 0.95),
             SL(@"gen.presence", @"话题新鲜度", 0, 2, 0.2),
             SL(@"gen.frequency", @"重复惩罚", 0, 2, 0.2),
             SW(@"gen.jitter", @"温度随机抖动", NO),
             SW(@"gen.seed", @"固定随机种子", NO),
          ]},
          @{ @"title": @"生成 · 长度", @"rows": @[
             SL(@"gen.max_tokens", @"最大输出 tokens", 128, 8192, 2048),
             SL(@"gen.maxchars", @"单条最长字数", 500, 8000, 2000),
             SL(@"gen.context", @"上下文条数", 2, 60, 12),
             TX(@"gen.stop", @"停止词（逗号分隔）", @""),
          ]},
          @{ @"title": @"思考", @"rows": @[
             SW(@"think.on", @"默认开启深度思考", YES),
             CH(@"think.mode", @"思考强度", (@[ @"低", @"中等", @"中强", @"高强" ]), @"中等"),
             CH(@"think.api", @"思考参数写法", (@[ @"自动", @"通义千问", @"OpenRouter", @"不发参数" ]), @"自动"),
             SL(@"think.budget", @"思考 token 预算", 512, 16384, 2048),
             SW(@"think.show", @"显示思考过程", YES),
          ]},
          @{ @"title": @"联网", @"rows": @[
             SW(@"web.on", @"默认开启联网搜索", NO),
             CH(@"web.style", @"搜索结果用法", (@[ @"摘要", @"列点", @"逐条引用" ]), @"摘要"),
             SL(@"web.count", @"最多参考条数", 1, 8, 3),
             SW(@"web.showSources", @"回复末尾列出来源", YES),
          ]},
          @{ @"title": @"人格 · 身份", @"rows": @[
             TX(@"persona.name", @"AI 名字", @"小O"),
             TX(@"persona.user", @"对你的称呼", @"你"),
             TX(@"persona.nick", @"自称", @"我"),
             TX(@"persona.system", @"角色设定", @"你是一个话不多但靠谱的助手。"),
          ]},
          @{ @"title": @"人格 · 语气", @"rows": @[
             CH(@"persona.tone", @"语气", (@[ @"温柔", @"理性", @"活泼", @"毒舌", @"学术" ]), @"温柔"),
             CH(@"persona.style", @"表达风格", (@[ @"口语", @"书面", @"文学" ]), @"口语"),
             CH(@"persona.length", @"回复长度", (@[ @"短", @"中", @"长" ]), @"中"),
             CH(@"persona.emoji", @"表情使用", (@[ @"不用", @"少量", @"较多" ]), @"少量"),
             SL(@"persona.formality", @"正式度", 0, 100, 40),
          ]},
          @{ @"title": @"人格 · 情绪", @"rows": @[
             SL(@"persona.emotion", @"情感强度", 0, 100, 60),
             SL(@"persona.humor", @"幽默度", 0, 100, 30),
             SL(@"persona.empathy", @"共情度", 0, 100, 70),
             SW(@"persona.askBack", @"末尾反问一句", NO),
          ]},
          @{ @"title": @"界面 · 排版", @"rows": @[
             SL(@"ui.font", @"正文字号", 12, 22, 15),
             SL(@"ui.line", @"行距倍数", 1.0, 1.8, 1.35),
             SL(@"ui.radius", @"气泡圆角", 6, 28, 18),
             CH(@"ui.accent", @"强调色", (@[ @"淡紫", @"青绿", @"暖橙", @"粉红", @"天蓝" ]), @"淡紫"),
          ]},
          @{ @"title": @"界面 · 显示", @"rows": @[
             SW(@"ui.timestamp", @"显示时间", YES),
             SW(@"ui.tokens", @"显示 token 估算", NO),
             SW(@"ui.latency", @"显示生成耗时", YES),
             SW(@"ui.avatar", @"显示头像", YES),
             SW(@"ui.grid", @"背景点阵", YES),
             CH(@"ui.bubble", @"我的气泡", (@[ @"主色", @"深灰", @"描边" ]), @"主色"),
          ]},
          @{ @"title": @"界面 · 交互", @"rows": @[
             SW(@"ui.haptic", @"触感反馈", YES),
             SW(@"ui.autoscroll", @"新消息自动滚到底", YES),
          ]},
          @{ @"title": @"行为 · 会话", @"rows": @[
             SW(@"behavior.autoTitle", @"自动命名会话", YES),
             SW(@"behavior.confirmDelete", @"删除会话前确认", YES),
             SW(@"behavior.reopen", @"启动打开上次会话", YES),
             SL(@"behavior.maxConvs", @"最多保留会话数", 10, 300, 50),
          ]},
          @{ @"title": @"行为 · 输入", @"rows": @[
             SW(@"behavior.draft", @"自动保存草稿", YES),
             SW(@"behavior.enterSend", @"回车直接发送", NO),
             SW(@"behavior.keepScreen", @"生成时不息屏", YES),
             SW(@"behavior.doneSound", @"回复完成提示音", NO),
             SW(@"behavior.copyBubble", @"长按复制消息", YES),
             SW(@"behavior.swipeDelete", @"左滑删除会话", YES),
          ]},
          @{ @"title": @"Agent · 权限", @"rows": @[
             SW(@"agent.on", @"默认打开 Agent 模式", NO),
             SW(@"agent.tools", @"用工具调用驱动 Agent（推荐）", YES),
             SW(@"agent.filepanel", @"下载完自动弹处理面板", NO),
             SW(@"agent.web", @"允许打开网页", YES),
             SW(@"agent.camera", @"允许打开相机", YES),
             SW(@"agent.torch", @"允许开关手电筒", YES),
             SW(@"agent.bluetooth", @"允许扫描蓝牙", YES),
             SW(@"agent.location", @"允许读取定位", YES),
             SW(@"agent.clipboard", @"允许写入剪贴板", YES),
             SW(@"agent.haptic", @"允许让手机震动", YES),
             SW(@"agent.app", @"允许打开别的 App", YES),
             SW(@"agent.fetch", @"允许对网址发请求", YES),
             SW(@"agent.download", @"允许下载文件", YES),
             SW(@"agent.photos", @"允许存图与删相册照片", YES),
             SW(@"agent.speak", @"允许朗读文字", YES),
             SW(@"agent.alarm", @"允许定提醒", YES),
             SW(@"agent.screen", @"允许调亮度与常亮", YES),
             SW(@"agent.mic", @"允许录音", YES),
             SW(@"agent.info", @"允许读设备信息", YES),
          ]},
        ];
    });
    return g;
}

NSDictionary *ASettingRow(NSString *key) {
    static NSMutableDictionary *map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = [NSMutableDictionary dictionary];
        for (NSDictionary *g in ASettingGroups()) {
            for (NSDictionary *r in g[@"rows"]) map[r[@"k"]] = r;
        }
    });
    return map[key];
}


#pragma mark - 本机图片理解（不靠接口，也说出画面是啥）

NSString *AImDescribe(NSString *path) {
    if (!path.length) return @"";
    static NSMutableDictionary *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSMutableDictionary dictionary]; });
    @synchronized (cache) {
        NSString *hit = cache[path];
        if (hit) return hit;
    }
    UIImage *img = [UIImage imageWithContentsOfFile:path];
    if (!img || !img.CGImage) return @"";
    NSMutableArray *labels = [NSMutableArray array];
    NSMutableString *text = [NSMutableString string];
    @try {
        VNImageRequestHandler *h = [[VNImageRequestHandler alloc] initWithCGImage:img.CGImage options:@{}];
        VNClassifyImageRequest *cls = [[VNClassifyImageRequest alloc] init];
        if ([h performRequests:@[ cls ] error:nil]) {
            NSArray *res = cls.results;
            res = [res sortedArrayUsingComparator:^NSComparisonResult(VNClassificationObservation *a, VNClassificationObservation *b) {
                return a.confidence > b.confidence ? NSOrderedAscending : NSOrderedDescending;
            }];
            for (VNClassificationObservation *o in res) {
                if (o.confidence < 0.20) break;
                [labels addObject:[NSString stringWithFormat:@"%@ %.0f%%", o.identifier, o.confidence * 100]];
                if (labels.count >= 6) break;
            }
        }
        VNRecognizeTextRequest *ocr = [[VNRecognizeTextRequest alloc] init];
        ocr.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
        ocr.usesLanguageCorrection = YES;
        ocr.recognitionLanguages = @[ @"zh-Hans", @"en-US" ];
        VNImageRequestHandler *h2 = [[VNImageRequestHandler alloc] initWithCGImage:img.CGImage options:@{}];
        if ([h2 performRequests:@[ ocr ] error:nil]) {
            for (VNRecognizedTextObservation *o in ocr.results) {
                NSString *line = [[o topCandidates:1].firstObject string];
                if (!line.length) continue;
                [text appendFormat:@"%@ ", line];
                if (text.length > 700) break;
            }
        }
    } @catch (NSException *e) {
        return @"";
    }
    NSMutableString *out = [NSMutableString string];
    if (labels.count) [out appendFormat:@"画面大概是：%@。", [labels componentsJoinedByString:@"、"]];
    NSString *t = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (t.length) [out appendFormat:@" 图上的字：%@", ASaneText(t, 700)];
    if (!out.length) [out appendString:@"没认出具体内容（画面太暗或太简单）"];
    NSString *r = [out copy];
    @synchronized (cache) { cache[path] = r; }
    return r;
}
