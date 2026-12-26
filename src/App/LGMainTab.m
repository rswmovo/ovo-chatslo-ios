#import "LGUmbrella.h"

#pragma mark - 底部栏


id LGMakeGlassEffectLegacy(void);

id LGMakeGlassEffect(void) {
    /* iOS 26/27 正确姿势：UIGlassEffect 用 +effectWithStyle:（style 0 = regular）创建，
       且要放进 UIGlassContainerEffect 的 contentView 里，容器负责采样背景，
       单独一个 UIVisualEffectView 挂玻璃只会得到近似磨砂的效果。 */
    Class glassClass = NSClassFromString(@"UIGlassEffect");
    if (glassClass) {
        SEL withStyle = NSSelectorFromString(@"effectWithStyle:");
        if ([glassClass respondsToSelector:withStyle]) {
            for (NSInteger style = 0; style <= 3; style++) {
                @try {
                    id effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassClass, withStyle, style);
                    if ([effect isKindOfClass:[UIVisualEffect class]]) {
                        @try { [effect setValue:@YES forKey:@"interactive"]; } @catch (__unused NSException *e) { }
                        return effect;
                    }
                } @catch (__unused NSException *e) { }
            }
        }
        SEL defaultSel = NSSelectorFromString(@"effect");
        if ([glassClass respondsToSelector:defaultSel]) {
            @try {
                id effect = ((id (*)(id, SEL))objc_msgSend)(glassClass, defaultSel);
                if ([effect isKindOfClass:[UIVisualEffect class]]) { return effect; }
            } @catch (__unused NSException *e) { }
        }
    }
    return LGMakeGlassEffectLegacy();
}

id LGMakeGlassEffectLegacy(void) {
    /* iOS 26/27 的液态玻璃：类名可能是 UIGlassEffect 或私有 _UIGlassEffect，
       构造方式不止一种，这里逐个探测，任何一步成功就返回真实 effect。 */
    NSArray *classNames = @[@"UIGlassEffect", @"_UIGlassEffect", @"UILiquidGlassEffect"];
    for (NSString *className in classNames) {
        Class glassClass = NSClassFromString(className);
        if (!glassClass) { continue; }

        NSArray *factoryNames = @[@"effect", @"glassEffect", @"defaultEffect"];
        for (NSString *name in factoryNames) {
            SEL sel = NSSelectorFromString(name);
            if (![glassClass respondsToSelector:sel]) { continue; }
            @try {
                id effect = ((id (*)(id, SEL))objc_msgSend)(glassClass, sel);
                if ([effect isKindOfClass:[UIVisualEffect class]]) { return effect; }
            } @catch (__unused NSException *e) { }
        }

        SEL withStyle = NSSelectorFromString(@"effectWithStyle:");
        if ([glassClass respondsToSelector:withStyle]) {
            for (NSInteger style = 0; style <= 4; style++) {
                @try {
                    id effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassClass, withStyle, style);
                    if ([effect isKindOfClass:[UIVisualEffect class]]) { return effect; }
                } @catch (__unused NSException *e) { }
            }
        }

        @try {
            id effect = [[glassClass alloc] init];
            if ([effect isKindOfClass:[UIVisualEffect class]]) { return effect; }
        } @catch (__unused NSException *e) { }
    }
    return nil;
}

UIVisualEffectView *LGMakeGlassHost(UIView *bar) {
    id glass = LGMakeGlassEffect();
    if (!glass) { return nil; }
    Class containerClass = NSClassFromString(@"UIGlassContainerEffect");
    UIVisualEffectView *host = nil;
    if (containerClass && [containerClass respondsToSelector:NSSelectorFromString(@"effect")]) {
        id container = ((id (*)(id, SEL))objc_msgSend)(containerClass, NSSelectorFromString(@"effect"));
        if ([container isKindOfClass:[UIVisualEffect class]]) {
            host = [[UIVisualEffectView alloc] initWithEffect:(UIVisualEffect *)container];
        }
    }
    if (!host) { host = [[UIVisualEffectView alloc] initWithEffect:(UIVisualEffect *)glass]; }
    host.userInteractionEnabled = NO;
    host.clipsToBounds = YES;
    if (!host.contentView.subviews.count) {
        UIVisualEffectView *glassView = [[UIVisualEffectView alloc] initWithEffect:(UIVisualEffect *)glass];
        glassView.userInteractionEnabled = NO;
        glassView.clipsToBounds = YES;
        glassView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [host.contentView addSubview:glassView];
    }
    [bar insertSubview:host atIndex:0];
    return host;
}

NSString *LGGlassStatusText(void) {
    id glass = LGMakeGlassEffect();
    if (glass) {
        NSString *cls = NSStringFromClass([glass class]);
        return [NSString stringWithFormat:@"系统液态玻璃已启用（%@）", cls];
    }
    BOOL hasClass = NSClassFromString(@"UIGlassEffect") != nil || NSClassFromString(@"_UIGlassEffect") != nil;
    return hasClass ? @"检测到 UIGlassEffect 但构造失败，已降级为磨砂" : @"系统没有 UIGlassEffect，已降级为磨砂";
}


BOOL LGMatIconsEnabled(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.matIcons"] == 1;
}

NSString *LGMaterialIconFont(void) {
    for (NSString *family in [UIFont familyNames]) {
        if ([family rangeOfString:@"Material" options:NSCaseInsensitiveSearch].location != NSNotFound) {
            NSArray *names = [UIFont fontNamesForFamilyName:family];
            if (names.count) { return names.firstObject; }
        }
    }
    for (NSString *family in [UIFont familyNames]) {
        if ([family rangeOfString:@"Icon" options:NSCaseInsensitiveSearch].location != NSNotFound) {
            NSArray *names = [UIFont fontNamesForFamilyName:family];
            if (names.count) { return names.firstObject; }
        }
    }
    return nil;
}

BOOL LGMaterialIconsRegister(void) {
    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSString *cached = [docs stringByAppendingPathComponent:@"MaterialIcons.otf"];
    NSString *bundled = [[NSBundle mainBundle] pathForResource:@"MaterialIcons" ofType:@"otf"];
    NSString *target = [[NSFileManager defaultManager] fileExistsAtPath:cached] ? cached : bundled;
    if (!target.length) { return NO; }
    NSURL *url = [NSURL fileURLWithPath:target];
    CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url, kCTFontManagerScopeProcess, NULL);
    gMaterialIconsReady = (LGMaterialIconFont() != nil);
    return gMaterialIconsReady;
}

void LGDownloadMaterialIcons(void (^done)(BOOL ok)) {
    NSString *remote = @"https://raw.githubusercontent.com/google/material-design-icons/master/font/MaterialIconsOutlined-Regular.otf";
    NSURL *url = [NSURL URLWithString:remote];
    if (!url) { if (done) { done(NO); } return; }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.timeoutInterval = 25;
    [[[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            BOOL ok = NO;
            if (data.length > 100000) {
                NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
                NSString *path = [docs stringByAppendingPathComponent:@"MaterialIcons.otf"];
                ok = [data writeToFile:path atomically:YES];
            }
            if (ok) { ok = LGMaterialIconsRegister(); }
            dispatch_async(dispatch_get_main_queue(), ^{ if (done) { done(ok); } });
        }] resume];
}

static NSDictionary *LGIconPackMap(void) {
    static NSDictionary *m = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        m = @{
            @"bubble.left.and.bubble.right.fill": @"friend",
            @"bubble.left": @"friend",
            @"bubble.left.fill": @"friend",
            @"person.2.fill": @"group",
            @"person.3.fill": @"group",
            @"person.crop.circle.fill": @"me",
            @"person.crop.circle": @"person",
            @"chevron.left": @"back",
            @"chevron.right": @"forward",
            @"chevron.up": @"up",
            @"chevron.down": @"down",
            @"xmark": @"close",
            @"ellipsis": @"more",
            @"magnifyingglass": @"search",
            @"plus": @"plus",
            @"gear": @"settings",
            @"bell.fill": @"bell",
            @"bell": @"bell",
            @"photo.fill": @"image",
            @"photo": @"image",
            @"video.fill": @"video",
            @"mic.fill": @"mic",
            @"square.and.arrow.up": @"share",
            @"square.and.arrow.down": @"download",
            @"heart": @"heart",
            @"heart.fill": @"heartfill",
            @"info.circle": @"info",
            @"wifi": @"wifi",
            @"internaldrive": @"storage",
            @"lock.rotation": @"lock",
            @"lock": @"lock",
            @"lock.fill": @"lock",
            @"qrcode": @"qr",
            @"megaphone": @"megaphone",
            @"hand.raised": @"shield",
            @"checkmark": @"check",
            @"checkmark.seal": @"check",
            @"textformat.size": @"font",
            @"puzzlepiece.extension.fill": @"plugin",
            @"questionmark.circle": @"question",
            @"exclamationmark.triangle": @"warn",
            @"trash": @"trash",
            @"doc": @"file",
            @"camera.fill": @"camera",
            @"play.fill": @"play",
            @"pause.fill": @"pause"
        };
    });
    return m;
}

static UIImage *LGIconPackImage(NSString *symbol, CGFloat size) {
    NSString *key = LGIconPackMap()[symbol];
    if (!key.length) { return nil; }
    NSString *path = [[NSBundle mainBundle] pathForResource:[@"ic_" stringByAppendingString:key] ofType:@"png" inDirectory:@"Icons"];
    if (!path.length) {
        path = [[NSBundle mainBundle] pathForResource:[@"Icons/ic_" stringByAppendingString:key] ofType:@"png"];
    }
    if (!path.length) { return nil; }
    static NSMutableDictionary *cache = nil;
    static dispatch_once_t once2;
    dispatch_once(&once2, ^{ cache = [NSMutableDictionary dictionary]; });
    UIImage *src = cache[path];
    if (!src) {
        src = [UIImage imageWithContentsOfFile:path];
        if (src) { cache[path] = src; }
    }
    if (!src) { return nil; }
    CGSize box = CGSizeMake(size, size);
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:box];
    UIImage *out = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        CGFloat w = src.size.width, h = src.size.height;
        CGFloat scale = MIN(box.width / w, box.height / h);
        CGRect r = CGRectMake((box.width - w * scale) / 2, (box.height - h * scale) / 2, w * scale, h * scale);
        [src drawInRect:r blendMode:kCGBlendModeNormal alpha:1.0];
    }];
    return [out imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

UIImage *LGIconImage(NSString *symbol, CGFloat size) {
    UIImage *packed = LGIconPackImage(symbol, size);
    if (packed) { return packed; }
    if (!LGMatIconsEnabled() || !gMaterialIconsReady) {
        return [UIImage systemImageNamed:symbol];
    }
    static NSDictionary *map = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @"bubble.left.and.bubble.right.fill": @0xe0cb,
            @"play.rectangle.fill": @0xe037,
            @"magnifyingglass": @0xe8b6,
            @"bell.fill": @0xe7f5,
            @"person.crop.circle.fill": @0xe7fd,
            @"face.smiling.fill": @0xe87c,
            @"face.smiling": @0xe87c,
            @"photo.fill": @0xe412,
            @"video.fill": @0xe04b,
            @"mic.fill": @0xe029,
            @"ellipsis": @0xe5d3,
            @"chevron.left": @0xe5cb,
            @"xmark": @0xe5cd,
            @"square.and.arrow.up": @0xe163,
            @"heart": @0xe25b,
            @"info.circle": @0xe88e,
            @"wifi": @0xe63e,
            @"internaldrive": @0xe2c7,
            @"person.crop.circle": @0xe853,
            @"lock.rotation": @0xe899,
            @"qrcode": @0xe00a,
            @"shield.lefthalf.fill": @0xe32a,
            @"rectangle.portrait.and.arrow.right": @0xe9ba,
            @"rectangle.bottomthird.inset.filled": @0xe1a5,
            @"textformat.size": @0xe1a1,
            @"checkmark.seal": @0xe86b,
            @"megaphone": @0xe0e2,
            @"hand.raised": @0xe567,
            @"square.and.arrow.down": @0xe2c4,
            @"waveform": @0xe188
        };
    });
    NSNumber *code = map[symbol];
    if (!code) { return [UIImage systemImageNamed:symbol]; }
    NSString *fontName = LGMaterialIconFont();
    if (!fontName) { return [UIImage systemImageNamed:symbol]; }
    UIFont *font = [UIFont fontWithName:fontName size:size];
    NSString *glyph = [NSString stringWithFormat:@"%C", (unichar)code.unsignedShortValue];
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size)];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [glyph drawInRect:CGRectMake(0, 0, size, size)
                withAttributes:@{NSFontAttributeName: font, NSForegroundColorAttributeName: [UIColor blackColor]}];
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

@implementation LGBar

+ (NSArray *)lgConceptColors {
    /* 首尾同色，conic 旋转时不会出现断层 */
    return @[(__bridge id)[UIColor colorWithRed:1.00 green:0.30 blue:0.43 alpha:1].CGColor,
             (__bridge id)[UIColor colorWithRed:1.00 green:0.52 blue:0.20 alpha:1].CGColor,
             (__bridge id)[UIColor colorWithRed:1.00 green:0.87 blue:0.30 alpha:1].CGColor,
             (__bridge id)[UIColor colorWithRed:0.34 green:0.94 blue:0.62 alpha:1].CGColor,
             (__bridge id)[UIColor colorWithRed:0.26 green:0.74 blue:1.00 alpha:1].CGColor,
             (__bridge id)[UIColor colorWithRed:0.56 green:0.42 blue:1.00 alpha:1].CGColor,
             (__bridge id)[UIColor colorWithRed:1.00 green:0.30 blue:0.43 alpha:1].CGColor];
}

/* 一圈会转的炫彩描边；mask 挂在容器上，旋转只动渐变，描边位置不跑 */
- (UIView *)lgConceptRingWithWidth:(CGFloat)lineWidth alpha:(CGFloat)alpha {
    UIView *ring = [[UIView alloc] initWithFrame:self.bounds];
    ring.userInteractionEnabled = NO;
    ring.backgroundColor = [UIColor clearColor];
    ring.alpha = alpha;

    CAShapeLayer *mask = [CAShapeLayer layer];
    mask.fillColor = [UIColor clearColor].CGColor;
    mask.strokeColor = [UIColor whiteColor].CGColor;
    mask.lineWidth = lineWidth;
    mask.lineCap = kCALineCapRound;
    ring.layer.mask = mask;

    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.type = kCAGradientLayerConic;
    gradient.colors = [LGBar lgConceptColors];
    gradient.locations = @[@0, @0.17, @0.34, @0.5, @0.66, @0.83, @1];
    gradient.startPoint = CGPointMake(0.5, 0.5);
    gradient.endPoint = CGPointMake(0.5, 0.0);
    gradient.frame = self.bounds;
    [ring.layer addSublayer:gradient];

    CABasicAnimation *spin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    spin.fromValue = @0;
    spin.toValue = @(M_PI * 2);
    spin.duration = (lineWidth > 6 ? 9.0 : 6.0);
    spin.repeatCount = HUGE_VALF;
    spin.removedOnCompletion = NO;
    [gradient addAnimation:spin forKey:@"conceptSpin"];

    [self insertSubview:ring atIndex:0];
    if (lineWidth > 6) {
        self.conceptHalo = ring; self.conceptHaloGradient = gradient; self.conceptHaloMask = mask;
    } else {
        self.conceptRing = ring; self.conceptRingGradient = gradient; self.conceptRingMask = mask;
    }
    return ring;
}

- (void)lgEnableConceptGlow {
    if (self.conceptOn) { return; }
    self.conceptOn = YES;

    self.layer.cornerRadius = 30;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.masksToBounds = NO;
    self.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.86];
    self.blurView.hidden = YES;

    /* 外发光：宽描边低透明度 */
    [self lgConceptRingWithWidth:18 alpha:0.42];
    /* 内亮线 */
    [self lgConceptRingWithWidth:2 alpha:1.0];

    /* 流光：一条斜向高光从左扫到右，被圆角矩形裁掉 */
    UIView *sheen = [[UIView alloc] initWithFrame:self.bounds];
    sheen.userInteractionEnabled = NO;
    sheen.backgroundColor = [UIColor clearColor];
    CAShapeLayer *sheenMask = [CAShapeLayer layer];
    sheenMask.fillColor = [UIColor whiteColor].CGColor;
    sheen.layer.mask = sheenMask;
    CAGradientLayer *sweep = [CAGradientLayer layer];
    sweep.colors = @[(__bridge id)[UIColor colorWithWhite:1 alpha:0].CGColor,
                     (__bridge id)[UIColor colorWithWhite:1 alpha:0.30].CGColor,
                     (__bridge id)[UIColor colorWithWhite:1 alpha:0].CGColor];
    sweep.locations = @[@0, @0.5, @1];
    sweep.startPoint = CGPointMake(0, 0.1);
    sweep.endPoint = CGPointMake(1, 0.9);
    sweep.frame = CGRectMake(-self.bounds.size.width * 0.7, 0, self.bounds.size.width * 0.7, self.bounds.size.height);
    [sheen.layer addSublayer:sweep];
    NSUInteger insertAt = self.items.count ? [self.subviews indexOfObject:self.items.firstObject] : 1;
    if (insertAt == NSNotFound) { insertAt = 1; }
    [self insertSubview:sheen atIndex:MIN(insertAt, self.subviews.count)];
    self.conceptSheen = sheen;
    self.conceptSheenGradient = sweep;
    self.conceptSheenMask = sheenMask;

    CABasicAnimation *sweepMove = [CABasicAnimation animationWithKeyPath:@"position.x"];
    sweepMove.fromValue = @(-self.bounds.size.width * 0.35);
    sweepMove.toValue = @(self.bounds.size.width * 1.35);
    sweepMove.duration = 4.6;
    sweepMove.repeatCount = HUGE_VALF;
    sweepMove.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [sweep addAnimation:sweepMove forKey:@"conceptSweep"];

    /* 每个按钮一枚跟随的炫彩光斑 */
    for (UIView *item in self.items) {
        UIView *glow = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 44, 44)];
        glow.tag = 102;
        glow.userInteractionEnabled = NO;
        glow.backgroundColor = [UIColor clearColor];
        glow.alpha = 0;
        glow.layer.cornerRadius = 22;
        CAGradientLayer *gg = [CAGradientLayer layer];
        gg.type = kCAGradientLayerConic;
        gg.colors = [LGBar lgConceptColors];
        gg.startPoint = CGPointMake(0.5, 0.5);
        gg.endPoint = CGPointMake(0.5, 0);
        gg.frame = glow.bounds;
        gg.cornerRadius = 22;
        gg.masksToBounds = YES;
        [glow.layer addSublayer:gg];
        CABasicAnimation *gspin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        gspin.fromValue = @0; gspin.toValue = @(M_PI * 2);
        gspin.duration = 5.0; gspin.repeatCount = HUGE_VALF;
        [gg addAnimation:gspin forKey:@"conceptItemSpin"];
        [item insertSubview:glow atIndex:0];
    }

    /* 选中指示器改成炫彩胶囊 */
    self.indicator.backgroundColor = [UIColor clearColor];
    CAGradientLayer *pill = [CAGradientLayer layer];
    pill.type = kCAGradientLayerConic;
    pill.colors = [LGBar lgConceptColors];
    pill.startPoint = CGPointMake(0.5, 0.5);
    pill.endPoint = CGPointMake(0.5, 0);
    pill.cornerRadius = 22;
    pill.opacity = 0.55;
    pill.frame = self.indicator.bounds;
    pill.name = @"conceptPill";
    [self.indicator.layer addSublayer:pill];
    self.indicator.layer.shadowColor = [UIColor colorWithRed:0.6 green:0.4 blue:1 alpha:1].CGColor;
    self.indicator.layer.shadowOpacity = 0.55;
    self.indicator.layer.shadowRadius = 12;
    self.indicator.layer.shadowOffset = CGSizeZero;
    self.indicator.clipsToBounds = NO;

    [self setNeedsLayout];
}

- (void)lgLayoutConceptLayers {
    if (!self.conceptOn) { return; }
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    CGFloat radius = self.layer.cornerRadius;

    for (UIView *ring in @[self.conceptHalo ?: [NSNull null], self.conceptRing ?: [NSNull null]]) {
        if (![ring isKindOfClass:[UIView class]]) { continue; }
        ring.frame = self.bounds;
    }
    if (self.conceptHalo) {
        CAShapeLayer *m = self.conceptHaloMask;
        CGFloat inset = m.lineWidth / 2.0;
        m.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds, inset, inset)
                                           cornerRadius:MAX(6, radius - inset)].CGPath;
        m.frame = self.bounds;
        self.conceptHaloGradient.frame = self.bounds;
    }
    if (self.conceptRing) {
        CAShapeLayer *m = self.conceptRingMask;
        CGFloat inset = m.lineWidth / 2.0;
        m.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds, inset, inset)
                                           cornerRadius:MAX(6, radius - inset)].CGPath;
        m.frame = self.bounds;
        self.conceptRingGradient.frame = self.bounds;
    }
    if (self.conceptSheen) {
        self.conceptSheen.frame = self.bounds;
        self.conceptSheenMask.path = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
        if (!self.conceptSheenGradient.animationKeys.count) {
            CGFloat sw = w * 0.7;
            self.conceptSheenGradient.frame = CGRectMake(-sw, 0, sw, h);
            CABasicAnimation *sweepMove = [CABasicAnimation animationWithKeyPath:@"position.x"];
            sweepMove.fromValue = @(-sw * 0.5);
            sweepMove.toValue = @(w + sw);
            sweepMove.duration = 4.6;
            sweepMove.repeatCount = HUGE_VALF;
            sweepMove.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
            [self.conceptSheenGradient addAnimation:sweepMove forKey:@"conceptSweep"];
        }
    }
    for (UIView *item in self.items) {
        UIView *glow = [item viewWithTag:102];
        if (!glow) { continue; }
        glow.frame = CGRectMake((CGRectGetWidth(item.bounds) - 44) / 2, 2, 44, 44);
        glow.layer.cornerRadius = 22;
    }
    /* 指示器的渐变跟着胶囊尺寸走 */
    for (CALayer *sub in self.indicator.layer.sublayers) {
        if ([sub isKindOfClass:[CAGradientLayer class]] && [sub.name isEqualToString:@"conceptPill"]) {
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            sub.frame = self.indicator.bounds;
            sub.cornerRadius = CGRectGetHeight(self.indicator.bounds) / 2;
            [CATransaction commit];
        }
    }
}


- (instancetype)initWithTitles:(NSArray *)titles symbols:(NSArray *)symbols {
    self = [super initWithFrame:CGRectZero];
    if (!self) { return nil; }
    self.backgroundColor = M3Container();
    self.layer.cornerRadius = 28;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.shadowColor = [UIColor blackColor].CGColor;
    self.layer.shadowOpacity = 0.35;
    self.layer.shadowRadius = 16;
    self.layer.shadowOffset = CGSizeMake(0, 6);

    self.indicator = [[UIView alloc] initWithFrame:CGRectZero];
    self.indicator.backgroundColor = M3PrimaryContainer();
    self.indicator.layer.cornerRadius = 18;
    self.indicator.layer.cornerCurve = kCACornerCurveContinuous;
    [self addSubview:self.indicator];

    self.items = [NSMutableArray array];
    for (NSUInteger i = 0; i < titles.count; i++) {
        UIView *item = [[UIView alloc] initWithFrame:CGRectZero];
        item.tag = (NSInteger)i;
        item.userInteractionEnabled = NO;

        UIImage *kawaiiIcon = nil;
        if (LGKawaiiOn()) {
            NSArray *names = @[@"kw_act_hachi.png", @"kw_act_chii.png", @"kw_act_usagi.png"];
            kawaiiIcon = LGKawaiiImage(i < names.count ? names[i] : names[1]);
        }
        UIImageView *icon = [[UIImageView alloc] initWithImage:kawaiiIcon ?: LGIconImage(symbols[i], 24)];
        icon.tag = 100;
        icon.tintColor = M3Variant();
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [item addSubview:icon];

        UILabel *label = LBL(CGRectZero, titles[i], 10.5, UIFontWeightMedium, M3Variant());
        label.textAlignment = NSTextAlignmentCenter;
        label.tag = 101;
        [item addSubview:label];

        [self addSubview:item];
        [self.items addObject:item];
    }

    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)]];
    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(longPressed:)];
    longPress.minimumPressDuration = 0.4;
    longPress.cancelsTouchesInView = NO;
    [self addGestureRecognizer:longPress];
    _selectedIndex = 0;
    if (LGConceptUIEnabled()) { [self lgEnableConceptGlow]; }
    return self;
}

- (void)lgApplyStyle:(NSInteger)style {
    @try {
    if (!self.commonEffect) {
        self.commonEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark];
    }
    if (!self.blurView) {
        self.blurView = [[UIVisualEffectView alloc] initWithEffect:self.commonEffect];
        self.blurView.userInteractionEnabled = NO;
        [self insertSubview:self.blurView atIndex:0];
    }
    self.blurView.effect = self.commonEffect;
    self.glassHost.hidden = YES;
    self.style = style;
    self.blurView.hidden = YES;
    self.backgroundColor = M3Container();
    self.layer.borderWidth = 0;
    self.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner |
                               kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    switch (style) {
        case 1: {   /* Flexible navigation bar：贴底通栏 + 毛玻璃 */
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 22;
            self.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
            self.layer.shadowOpacity = 0.12;
            self.layer.shadowRadius = 8;
            break;
        }
        case 2: {   /* 玻璃胶囊：半透明 + 细描边 + 无重投影 */
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 30;
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22].CGColor;
            self.layer.shadowOpacity = 0.10;
            self.layer.shadowRadius = 10;
            break;
        }
        case 3: {   /* 极简下划线：透明底、只显图标、底部短线 */
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 0;
            self.layer.shadowOpacity = 0;
            self.layer.borderWidth = 0.3;
            self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12].CGColor;
            break;
        }
        case 4: {   /* 圆角宽条 + 方块高亮 */
            self.backgroundColor = M3Container();
            self.layer.cornerRadius = 20;
            self.layer.shadowOpacity = 0.22;
            self.layer.shadowRadius = 12;
            break;
        }
        case 99: {  /* 已下线：液态玻璃（iOS 26+ 真调用系统 UIGlassEffect；低版本降级磨砂胶囊） */
            id glass = nil;
            @try { glass = LGMakeGlassEffect(); } @catch (__unused NSException *e) { glass = nil; }
            if (glass && !self.glassHost && self.bounds.size.width > 1) {
                @try { self.glassHost = LGMakeGlassHost(self); } @catch (__unused NSException *e) { self.glassHost = nil; }
            }
            if (self.glassHost) {
                self.glassHost.hidden = NO;
                self.blurView.hidden = YES;
                self.backgroundColor = [UIColor clearColor];
                self.glassHost.frame = self.bounds;
                self.glassHost.layer.cornerRadius = 30;
                self.glassHost.layer.cornerCurve = kCACornerCurveContinuous;
                if (self.glassHost.contentView.subviews.count) {
                    UIView *glassView = self.glassHost.contentView.subviews.firstObject;
                    glassView.frame = self.glassHost.contentView.bounds;
                    glassView.layer.cornerRadius = 30;
                    glassView.layer.cornerCurve = kCACornerCurveContinuous;
                    glassView.clipsToBounds = YES;
                }
                self.layer.cornerRadius = 30;
                self.layer.shadowOpacity = 0.08;
                self.layer.shadowRadius = 14;
                break;
            }
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            if (glass) {
                @try { [glass setValue:@YES forKey:@"interactive"]; } @catch (__unused NSException *e) { }
                self.blurView.effect = (UIVisualEffect *)glass;
                self.layer.borderWidth = 0;
            } else {
                self.blurView.effect = self.commonEffect;
                self.layer.borderWidth = 0.5;
                self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22].CGColor;
            }
            self.layer.cornerRadius = 30;
            self.layer.shadowOpacity = glass ? 0.08 : 0.14;
            self.layer.shadowRadius = 14;
            break;
        }
        case 5: {   /* 通栏下划线 */
            self.blurView.hidden = YES;
            self.backgroundColor = M3Container();
            self.layer.cornerRadius = 0;
            self.layer.shadowOpacity = 0;
            break;
        }
        case 6: {   /* 极窄胶囊 */
            self.blurView.hidden = YES;
            self.backgroundColor = M3Container();
            self.layer.cornerRadius = 26;
            self.layer.shadowOpacity = 0.18;
            self.layer.shadowRadius = 8;
            break;
        }
        case 7: {   /* 高光玻璃条 */
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 28;
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.30].CGColor;
            self.layer.shadowOpacity = 0.12;
            self.layer.shadowRadius = 12;
            break;
        }
        case 8: {   /* 卡片式 */
            self.blurView.hidden = YES;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 0;
            self.layer.shadowOpacity = 0;
            break;
        }
        case 9: {   /* 圆形按钮 */
            self.blurView.hidden = YES;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 0;
            self.layer.shadowOpacity = 0;
            break;
        }
        default: {  /* 悬浮胶囊（默认） */
            self.backgroundColor = M3Container();
            self.layer.cornerRadius = 28;
            self.layer.shadowOpacity = 0.35;
            self.layer.shadowRadius = 16;
            break;
        }
    }
    self.indicator.hidden = (style == 3);
    self.indicator.layer.cornerRadius = (style == 4) ? 14 : (style == 5 ? 0 : (style == 9 ? 19 : 18));
    self.indicator.layer.borderWidth = 0;
    if (style == 5) { self.indicator.backgroundColor = M3Primary(); }
    else if (style == 9) { self.indicator.backgroundColor = M3PrimaryContainer(); }
    if (style == 5) {
        self.indicator.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.16];
        self.indicator.layer.borderWidth = 0.5;
        self.indicator.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.30].CGColor;
    } else if (style != 3) {
        self.indicator.backgroundColor = M3PrimaryContainer();
        self.indicator.layer.borderWidth = 0;
    }
    self.selectedIndex = self.selectedIndex;
    [self setNeedsLayout];
    if (LGKawaiiOn()) {
        /* 吉伊卡哇版：底栏固定白奶油，不跟设置里的样式跑 */
        self.blurView.hidden = YES;
        if (self.glassHost) { self.glassHost.hidden = YES; }
        self.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.94];
        self.indicator.backgroundColor = LGKawaiiColor(4);
        self.layer.borderWidth = 0;
        self.layer.shadowColor = [UIColor colorWithRed:0.71 green:0.55 blue:0.55 alpha:1].CGColor;
        self.layer.shadowOpacity = 0.18;
        self.layer.shadowRadius = 14;
        self.layer.shadowOffset = CGSizeMake(0, 5);
    }
    if (self.conceptOn) {
        /* 概念版：不跟随设置里的底栏样式，光效优先 */
        self.blurView.hidden = YES;
        self.glassHost.hidden = YES;
        self.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.86];
        self.layer.borderWidth = 0;
        self.layer.shadowOpacity = 0.45;
        self.layer.shadowRadius = 18;
        self.indicator.hidden = NO;
    }
    [self layoutIfNeeded];
    } @catch (__unused NSException *exception) {
        self.blurView.hidden = NO;
        self.glassHost.hidden = YES;
        self.backgroundColor = M3Container();
        self.layer.cornerRadius = 28;
        self.layer.borderWidth = 0;
        self.layer.shadowOpacity = 0.35;
        self.layer.shadowRadius = 16;
        self.indicator.hidden = NO;
    }
}

- (void)setBadgeHidden:(BOOL)hidden {
    if (!self.dot) {
        self.dot = [[UIView alloc] initWithFrame:CGRectZero];
        self.dot.backgroundColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.35 alpha:1.0];
        self.dot.layer.cornerRadius = 4;
        [self addSubview:self.dot];
    }
    self.dot.hidden = hidden;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.blurView.frame = self.bounds;
    if (self.glassHost) {
        self.glassHost.frame = self.bounds;
        self.glassHost.layer.cornerRadius = self.layer.cornerRadius;
    }
    self.blurView.layer.cornerRadius = self.layer.cornerRadius;
    self.blurView.clipsToBounds = YES;
    CGFloat slot = self.bounds.size.width / MAX((CGFloat)self.items.count, 1);
    BOOL iconOnly = (self.style == 3 || self.style == 9);
    BOOL block = (self.style == 4);
    BOOL card = (self.style == 8);
    BOOL tiny = (self.style == 6);
    for (NSUInteger i = 0; i < self.items.count; i++) {
        UIView *item = self.items[i];
        CGFloat inset = card ? 5 : 0;
        item.frame = CGRectMake(slot * i + inset, 0, slot - inset * 2, self.bounds.size.height);
        if (card) {
            item.layer.cornerRadius = 14;
            item.layer.cornerCurve = kCACornerCurveContinuous;
        }
        UIImageView *icon = [item viewWithTag:100];
        UILabel *label = [item viewWithTag:101];
        label.hidden = iconOnly;
        if (LGKawaiiOn()) {
            CGFloat side = 30;
            icon.frame = CGRectMake((slot - side) / 2, 8, side, side);
            label.frame = CGRectMake(0, 38, slot, 14);
            continue;
        }
        if (iconOnly) {
            CGFloat side = (self.style == 9) ? 24 : 26;
            icon.frame = CGRectMake((CGRectGetWidth(item.frame) - side) / 2, (self.bounds.size.height - side) / 2, side, side);
        } else if (tiny) {
            icon.frame = CGRectMake((CGRectGetWidth(item.frame) - 19) / 2, 8, 19, 19);
            label.font = [UIFont systemFontOfSize:9 weight:UIFontWeightMedium];
            label.frame = CGRectMake(0, 29, CGRectGetWidth(item.frame), 11);
        } else if (block) {
            icon.frame = CGRectMake((slot - 24) / 2, 9, 24, 24);
            label.frame = CGRectMake(0, 34, slot, 14);
        } else {
            icon.frame = CGRectMake((slot - 22) / 2, 11, 22, 22);
            label.frame = CGRectMake(0, 34, slot, 14);
        }
    }
    if (self.style == 3) {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex + slot / 2 - 12, self.bounds.size.height - 5, 24, 3);
    } else if (block) {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex + (slot - 52) / 2, 5, 52, self.bounds.size.height - 10);
    } else if (self.style == 5) {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex, self.bounds.size.height - 4, slot, 3);
    } else if (self.style == 9) {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex + slot / 2 - 19, self.bounds.size.height / 2 - 19, 38, 38);
    } else {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex + 8, 7, slot - 16, self.bounds.size.height - 14);
    }
    self.indicator.alpha = 0.9;
    [self lgLayoutConceptLayers];
    if (self.dot && !self.dot.hidden) {
        NSInteger index = MIN(self.badgeIndex, (NSInteger)self.items.count - 1);
        UIView *item = self.items[index];
        self.dot.frame = CGRectMake(CGRectGetMidX(item.frame) + 8, 9, 8, 8);
    }
}

- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated {
    if (index < 0 || index >= (NSInteger)self.items.count) { return; }
    NSInteger previous = _selectedIndex;
    _selectedIndex = index;
    [self refreshColors];
    if (self.conceptOn && previous != index && index < (NSInteger)self.items.count) {
        UIView *glow = [self.items[index] viewWithTag:102];
        if (glow) {
            glow.transform = CGAffineTransformMakeScale(0.6, 0.6);
            [UIView animateWithDuration:0.5 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.6
                                 options:UIViewAnimationOptionCurveEaseOut animations:^{
                glow.transform = CGAffineTransformIdentity;
            } completion:nil];
        }
    }
    CGFloat slot = self.bounds.size.width / self.items.count;
    CGRect target;
    if (self.style == 3) { target = CGRectMake(slot * index + slot / 2 - 12, self.bounds.size.height - 5, 24, 3); }
    else if (self.style == 4) { target = CGRectMake(slot * index + (slot - 52) / 2, 5, 52, self.bounds.size.height - 10); }
    else if (self.style == 5) { target = CGRectMake(slot * index, self.bounds.size.height - 4, slot, 3); }
    else if (self.style == 9) { target = CGRectMake(slot * index + slot / 2 - 19, self.bounds.size.height / 2 - 19, 38, 38); }
    else { target = CGRectMake(slot * index + 8, 7, slot - 16, self.bounds.size.height - 14); }
    if (animated) {
        [UIView animateWithDuration:0.34 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0.3
                             options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                          animations:^{ self.indicator.frame = target; } completion:nil];
    } else {
        self.indicator.frame = target;
    }
}

- (void)refreshColors {
    for (NSUInteger i = 0; i < self.items.count; i++) {
        UIView *item = self.items[i];
        UIImageView *icon = [item viewWithTag:100];
        UILabel *label = [item viewWithTag:101];
        BOOL on = ((NSInteger)i == self.selectedIndex);
        UIColor *tint = on ? M3Primary() : M3Variant();
        if (self.conceptOn) {
            /* 炫彩版：选中白字白图标，光斑在背后转，颜色交给光 */
            tint = on ? [UIColor whiteColor] : [M3Variant() colorWithAlphaComponent:0.75];
            UIView *glow = [item viewWithTag:102];
            if (glow) {
                glow.alpha = on ? 0.9 : 0.0;
                if (on) {
                    if (![glow.layer animationForKey:@"conceptBreath"]) {
                        CABasicAnimation *breath = [CABasicAnimation animationWithKeyPath:@"opacity"];
                        breath.fromValue = @0.72f; breath.toValue = @1.0f;
                        breath.duration = 1.9;
                        breath.autoreverses = YES;
                        breath.repeatCount = HUGE_VALF;
                        [glow.layer addAnimation:breath forKey:@"conceptBreath"];
                    }
                } else {
                    [glow.layer removeAnimationForKey:@"conceptBreath"];
                }
            }
        }
        if (LGKawaiiOn()) {
            icon.tintColor = nil;
            label.textColor = on ? LGKawaiiColor(5) : LGKawaiiColor(6);
            label.font = LGKawaiiFont(11, on ? UIFontWeightBold : UIFontWeightMedium) ?: [UIFont systemFontOfSize:10.5 weight:(on ? UIFontWeightBold : UIFontWeightMedium)];
            [UIView animateWithDuration:0.24 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
                icon.transform = on ? CGAffineTransformMakeScale(1.12, 1.12) : CGAffineTransformMakeScale(0.94, 0.94);
            } completion:nil];
            continue;
        }
        icon.tintColor = tint;
        label.textColor = tint;
        if (self.style == 8) {
            item.backgroundColor = on ? M3PrimaryContainer() : [UIColor clearColor];
        } else if (self.style == 9) {
            UIImageView *mark = [item viewWithTag:100];
            mark.backgroundColor = [UIColor clearColor];
        }
    }
}

- (void)longPressed:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) { return; }
    CGFloat slot = self.bounds.size.width / MAX(1, (CGFloat)self.items.count);
    CGPoint point = [gesture locationInView:self];
    NSInteger index = MAX(0, MIN((NSInteger)self.items.count - 1, (NSInteger)(point.x / slot)));
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    [haptic impactOccurred];
    if (self.onLongPress) { self.onLongPress(index); }
}

- (void)tapped:(UITapGestureRecognizer *)gesture {
    CGFloat slot = self.bounds.size.width / self.items.count;
    CGPoint point = [gesture locationInView:self];
    NSInteger index = MAX(0, MIN((NSInteger)self.items.count - 1, (NSInteger)(point.x / slot)));
    if (index == self.selectedIndex) { return; }
    [self setSelectedIndex:index animated:YES];
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [haptic impactOccurred];
    LGKawaiiSound(@"kw_click");
    if (self.onSelect) { self.onSelect(index); }
}

@end
