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

UIImage *LGIconImage(NSString *symbol, CGFloat size) {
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

        UIImageView *icon = [[UIImageView alloc] initWithImage:LGIconImage(symbols[i], 24)];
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
    _selectedIndex = 0;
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
    if (self.dot && !self.dot.hidden) {
        NSInteger index = MIN(self.badgeIndex, (NSInteger)self.items.count - 1);
        UIView *item = self.items[index];
        self.dot.frame = CGRectMake(CGRectGetMidX(item.frame) + 8, 9, 8, 8);
    }
}

- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated {
    if (index < 0 || index >= (NSInteger)self.items.count) { return; }
    _selectedIndex = index;
    [self refreshColors];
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

- (void)tapped:(UITapGestureRecognizer *)gesture {
    CGFloat slot = self.bounds.size.width / self.items.count;
    CGPoint point = [gesture locationInView:self];
    NSInteger index = MAX(0, MIN((NSInteger)self.items.count - 1, (NSInteger)(point.x / slot)));
    if (index == self.selectedIndex) { return; }
    [self setSelectedIndex:index animated:YES];
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [haptic impactOccurred];
    if (self.onSelect) { self.onSelect(index); }
}

@end
