#import "LGUmbrella.h"

#pragma mark - 弹幕

UIColor *LGDamakuColor(NSString *hex) {
    if (![hex isKindOfClass:[NSString class]] || hex.length < 7) { return [UIColor whiteColor]; }
    unsigned int v = 0;
    if (![[NSScanner scannerWithString:[hex substringFromIndex:1]] scanHexInt:&v]) { return [UIColor whiteColor]; }
    return [UIColor colorWithRed:((v >> 16) & 0xFF) / 255.0 green:((v >> 8) & 0xFF) / 255.0 blue:(v & 0xFF) / 255.0 alpha:1];
}


@implementation LGDamakuView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.clipsToBounds = YES;
        self.userInteractionEnabled = NO;
        self.items = [NSMutableArray array];
        self.emitted = [NSMutableSet set];
        self.live = [NSMutableArray array];
    }
    return self;
}

- (void)dealloc { [self.link invalidate]; }

- (void)bindMoment:(NSDictionary *)moment {
    NSString *mid = STR(moment[@"id"]);
    if ([mid isEqualToString:self.mid ?: @""]) { return; }
    [self reset];
    self.mid = mid;
    self.loaded = NO;
    self.loading = NO;
    self.items = [NSMutableArray array];
}

- (void)reset {
    [self.link invalidate];
    self.link = nil;
    for (UIView *v in self.subviews) { [v removeFromSuperview]; }
    [self.live removeAllObjects];
    [self.emitted removeAllObjects];
    self.laneCursor = 0;
    self.lastTime = 0;
}

- (void)loadIfNeeded {
    if (self.loaded || self.loading || !self.mid.length) { return; }
    self.loading = YES;
    NSString *encoded = [self.mid stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    __weak typeof(self) weakSelf = self;
    [LGAPI getRetry:[NSString stringWithFormat:@"/danmaku_list?mid=%@", encoded] tries:2 completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.loading = NO;
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.loaded = YES;
            NSString *message = STR(json[@"error"]);
            if (!message.length) { message = error.localizedDescription ?: @"弹幕加载失败"; }
            if (self_.onError) { self_.onError(message); }
            return;
        }
        self_.loading = NO;
        self_.loaded = YES;
        NSArray *raw = [json[@"items"] isKindOfClass:[NSArray class]] ? json[@"items"] : @[];
        [self_.items removeAllObjects];
        for (id item in raw) { if ([item isKindOfClass:[NSDictionary class]]) { [self_.items addObject:item]; } }
        [self_.items sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            double ta = [a[@"at"] doubleValue], tb = [b[@"at"] doubleValue];
            return ta < tb ? NSOrderedAscending : (ta > tb ? NSOrderedDescending : NSOrderedSame);
        }];
    }];
}

- (void)setRunning:(BOOL)running {
    _running = running;
    if (!running) { self.link.paused = YES; return; }
    if (!self.link) {
        self.link = [CADisplayLink displayLinkWithTarget:self selector:@selector(step:)];
        [self.link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
    self.link.paused = NO;
}

- (void)step:(CADisplayLink *)link {
    if (!self.running) { return; }
    double now = self.timeProvider ? self.timeProvider() : 0;
    if (now <= 0) { return; }
    if (now < self.lastTime - 0.8) {
        [self.emitted removeAllObjects];
        [self.live removeAllObjects];
        for (UIView *v in self.subviews) { [v removeFromSuperview]; }
    }
    self.lastTime = now;
    for (NSDictionary *item in self.items) {
        double at = [item[@"at"] doubleValue];
        NSString *key = STR(item[@"id"]);
        if (!key.length) { key = [NSString stringWithFormat:@"%p", item]; }
        if (at > now + 0.18) { continue; }
        if (at < now - 0.6) { continue; }
        if ([self.emitted containsObject:key]) { continue; }
        [self.emitted addObject:key];
        [self spawn:item at:now];
    }
    CGFloat width = self.bounds.size.width;
    NSMutableArray *dead = [NSMutableArray array];
    for (NSMutableDictionary *live in self.live) {
        UILabel *label = live[@"label"];
        double born = [live[@"born"] doubleValue];
        double elapsed = now - born;
        CGFloat lw = label.bounds.size.width;
        CGFloat x = width - (CGFloat)(elapsed / 7.2) * (width + lw);
        label.frame = CGRectMake(x, [live[@"y"] doubleValue], lw, 24);
        if (x + lw < -10 || elapsed > 7.5) {
            [label removeFromSuperview];
            [dead addObject:live];
        }
    }
    [self.live removeObjectsInArray:dead];
}

- (void)spawn:(NSDictionary *)item at:(double)now {
    NSString *text = STR(item[@"text"]);
    if (!text.length) { return; }
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = text;
    label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightHeavy];
    label.textColor = LGDamakuColor(STR(item[@"color"]));
    label.layer.shadowColor = [UIColor blackColor].CGColor;
    label.layer.shadowOpacity = 0.75;
    label.layer.shadowRadius = 2.0;
    label.layer.shadowOffset = CGSizeMake(0, 1);
    [label sizeToFit];
    CGFloat lw = MIN(label.bounds.size.width + 8, self.bounds.size.width - 24);
    NSInteger lanes = 5;
    CGFloat y = 8 + (self.laneCursor % lanes) * 28;
    self.laneCursor += 1;
    label.frame = CGRectMake(self.bounds.size.width, y, lw, 24);
    [self addSubview:label];
    NSMutableDictionary *live = [NSMutableDictionary dictionary];
    live[@"label"] = label;
    live[@"born"] = @(now);
    live[@"y"] = @(y);
    [self.live addObject:live];
    if (self.live.count > 22) {
        NSMutableDictionary *first = self.live.firstObject;
        UILabel *old = first[@"label"];
        [old removeFromSuperview];
        [self.live removeObjectAtIndex:0];
    }
}

- (void)sendText:(NSString *)text completion:(void (^)(BOOL, NSString *))completion {
    NSString *trim = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trim.length || !self.mid.length) { if (completion) { completion(NO, @"弹幕不能为空"); } return; }
    double at = self.timeProvider ? self.timeProvider() : 0;
    NSString *cid = [[NSUUID UUID] UUIDString];
    __weak typeof(self) weakSelf = self;
    [LGAPI postRetry:@"/danmaku_send" body:@{@"mid": self.mid, @"text": trim, @"at": @(at), @"color": @"#ffffff", @"cid": cid} tries:2
       completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *message = STR(json[@"error"]);
            if (!message.length) { message = error.localizedDescription ?: @"弹幕发送失败"; }
            if (completion) { completion(NO, message); }
            return;
        }
        NSDictionary *item = [json[@"item"] isKindOfClass:[NSDictionary class]] ? json[@"item"] : nil;
        if (item) {
            [self_.items addObject:item];
            [self_.items sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
                double ta = [a[@"at"] doubleValue], tb = [b[@"at"] doubleValue];
                return ta < tb ? NSOrderedAscending : (ta > tb ? NSOrderedDescending : NSOrderedSame);
            }];
            [self_.emitted removeObject:STR(item[@"id"])];
        }
        if (completion) { completion(YES, @""); }
    }];
}

@end
