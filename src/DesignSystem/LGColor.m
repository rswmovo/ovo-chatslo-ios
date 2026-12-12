#import "LGUmbrella.h"

#pragma mark - 概念版主题

/* Info.plist 里带 LGConceptUI 就是概念版，之后不带这个键自动回到常规主题 */
BOOL LGConceptUIEnabled(void) {
    id flag = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"LGConceptUI"];
    if ([flag isKindOfClass:[NSNumber class]]) { return [flag boolValue]; }
    if ([flag isKindOfClass:[NSString class]]) { return [flag boolValue]; }
    return NO;
}

/* 霓虹序列：青 / 紫 / 粉 / 蓝，极光和强调色共用 */
UIColor *LGConceptNeon(NSInteger index) {
    switch (((index % 4) + 4) % 4) {
        case 0: return [UIColor colorWithRed:0.36 green:0.94 blue:0.98 alpha:1];
        case 1: return [UIColor colorWithRed:0.69 green:0.51 blue:1.00 alpha:1];
        case 2: return [UIColor colorWithRed:1.00 green:0.45 blue:0.72 alpha:1];
        default: return [UIColor colorWithRed:0.42 green:0.55 blue:1.00 alpha:1];
    }
}

/* 概念版的玻璃层：深紫底带透明度，让底层极光透出来 */
UIColor *LGConceptGlass(CGFloat white, CGFloat alpha) {
    return [UIColor colorWithRed:white * 0.72 + 0.03
                           green:white * 0.62 + 0.02
                            blue:white * 0.95 + 0.08
                           alpha:alpha];
}

#pragma mark - Material 3 调色板

UIColor *LGAdaptive(UIColor *light, UIColor *dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *trait) {
        /* App 内选择优先：1 浅色 / 2 深色 / 0 跟随系统 */
        if (LGKawaiiOn()) { return light; }
        if (LGConceptUIEnabled()) { return dark; }
        NSInteger mode = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.theme"];
        if (mode == 1) { return light; }
        if (mode == 2) { return dark; }
        return trait.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light;
    }];
}

BOOL LGDynamicColor(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.dynamicColor"] == 1;
}

/* 种子色（十六进制字符串，来自头像取色或默认紫） */
UIColor *LGSeedColor(void) {
    NSString *hex = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.seed"];
    if (hex.length != 7 || ![hex hasPrefix:@"#"]) { hex = @"#6D4CC8"; }
    unsigned int value = 0;
    [[NSScanner scannerWithString:[hex substringFromIndex:1]] scanHexInt:&value];
    return [UIColor colorWithRed:((value >> 16) & 0xFF) / 255.0
                            green:((value >> 8) & 0xFF) / 255.0
                             blue:(value & 0xFF) / 255.0 alpha:1.0];
}

void LGRGB2HSL(CGFloat r, CGFloat g, CGFloat b, CGFloat *h, CGFloat *sat, CGFloat *l) {
    CGFloat maxV = MAX(r, MAX(g, b)), minV = MIN(r, MIN(g, b));
    CGFloat delta = maxV - minV;
    CGFloat light = (maxV + minV) / 2;
    CGFloat hue = 0, s = 0;
    if (delta > 0.0001) {
        s = light > 0.5 ? delta / (2 - maxV - minV) : delta / (maxV + minV);
        if (maxV == r) { hue = (g - b) / delta + (g < b ? 6 : 0); }
        else if (maxV == g) { hue = (b - r) / delta + 2; }
        else { hue = (r - g) / delta + 4; }
        hue /= 6;
    }
    *h = hue; *sat = s; *l = light;
}

UIColor *LGHSL(CGFloat h, CGFloat s, CGFloat l) {
    if (s < 0.0001) { return [UIColor colorWithWhite:l alpha:1.0]; }
    CGFloat q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    CGFloat p = 2 * l - q;
    CGFloat r = fabs(h + 1.0 / 3), g = h, b = fabs(h - 1.0 / 3);
    NSArray *(^comp)(CGFloat) = ^NSArray *(CGFloat t) {
        if (t < 1.0 / 6) { return @[@(p + (q - p) * 6 * t)]; }
        if (t < 0.5) { return @[@(q)]; }
        if (t < 2.0 / 3) { return @[@(p + (q - p) * 6 * (2.0 / 3 - t))]; }
        return @[@(p)];
    };
    CGFloat rr = [comp(r)[0] doubleValue], gg = [comp(g)[0] doubleValue], bb = [comp(b)[0] doubleValue];
    return [UIColor colorWithRed:rr green:gg blue:bb alpha:1.0];
}

/* 动态取色：由种子色推整套 tonal palette */
UIColor *LGTone(CGFloat satFactor, CGFloat lightL, CGFloat darkL) {
    if (!LGDynamicColor()) { return nil; }
    CGFloat h = 0.72, sat = 0.5, l = 0.54;
    LGRGB2HSL(0, 0, 0, &h, &sat, &l);
    CGColorRef cg = LGSeedColor().CGColor;
    const CGFloat *comps = CGColorGetComponents(cg);
    LGRGB2HSL(comps[0], comps[1], comps[2], &h, &sat, &l);
    CGFloat sat2 = MIN(MAX(sat * satFactor, satFactor * 0.12), 0.62);
    return LGAdaptive(LGHSL(h, sat2, lightL), LGHSL(h, MIN(sat2, 0.42), darkL));
}

UIColor *M3Surface(void) {
    if (LGKawaiiOn()) { return [LGKawaiiColor(0) colorWithAlphaComponent:0.72]; }
    if (LGConceptUIEnabled()) { return LGConceptGlass(0.05, 0.62); }
    UIColor *d = LGTone(0.16, 0.975, 0.075);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.976 green:0.965 blue:0.996 alpha:1.0],
                      [UIColor colorWithRed:0.071 green:0.067 blue:0.082 alpha:1.0]);
}
UIColor *M3Container(void) {
    if (LGKawaiiOn()) { return [LGKawaiiColor(1) colorWithAlphaComponent:0.94]; }
    if (LGConceptUIEnabled()) { return LGConceptGlass(0.11, 0.78); }
    UIColor *d = LGTone(0.22, 0.945, 0.135);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.945 green:0.933 blue:0.976 alpha:1.0],
                      [UIColor colorWithRed:0.129 green:0.125 blue:0.149 alpha:1.0]);
}
UIColor *M3High(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(2); }
    if (LGConceptUIEnabled()) { return LGConceptGlass(0.19, 0.86); }
    UIColor *d = LGTone(0.28, 0.905, 0.180);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.910 green:0.894 blue:0.953 alpha:1.0],
                      [UIColor colorWithRed:0.169 green:0.165 blue:0.192 alpha:1.0]);
}
UIColor *M3Primary(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(3); }
    if (LGConceptUIEnabled()) { return LGConceptNeon(1); }
    UIColor *d = LGTone(1.0, 0.42, 0.76);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.427 green:0.298 blue:0.784 alpha:1.0],
                      [UIColor colorWithRed:0.796 green:0.737 blue:1.000 alpha:1.0]);
}
UIColor *M3PrimaryContainer(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(4); }
    if (LGConceptUIEnabled()) { return [LGConceptNeon(1) colorWithAlphaComponent:0.32]; }
    UIColor *d = LGTone(0.55, 0.885, 0.300);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.882 green:0.843 blue:1.000 alpha:1.0],
                      [UIColor colorWithRed:0.310 green:0.216 blue:0.545 alpha:1.0]);
}
UIColor *M3OnSurface(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(5); }
    if (LGConceptUIEnabled()) { return [UIColor colorWithRed:0.94 green:0.92 blue:1.0 alpha:1]; }
    UIColor *d = LGTone(0.18, 0.110, 0.905);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.106 green:0.090 blue:0.157 alpha:1.0],
                      [UIColor colorWithRed:0.902 green:0.882 blue:0.914 alpha:1.0]);
}
/* 气泡配色：按参考实现的主色容器 / 高层面色，不随主题种子漂移 */
UIColor *M3BubbleMine(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(7); }
    if (LGConceptUIEnabled()) { return [UIColor colorWithRed:0.40 green:0.24 blue:0.86 alpha:0.94]; }
    return LGAdaptive([UIColor colorWithRed:0x81/255.0 green:0xA0/255.0 blue:0xEB/255.0 alpha:1.0],
                      [UIColor colorWithRed:0x39/255.0 green:0x42/255.0 blue:0x57/255.0 alpha:1.0]);
}
UIColor *M3BubbleMineInk(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(5); }
    if (LGConceptUIEnabled()) { return [UIColor colorWithRed:0.96 green:0.94 blue:1.0 alpha:1]; }
    return LGAdaptive([UIColor colorWithRed:0x09/255.0 green:0x15/255.0 blue:0x33/255.0 alpha:1.0],
                      [UIColor colorWithRed:0x8B/255.0 green:0xA8/255.0 blue:0xF0/255.0 alpha:1.0]);
}
UIColor *M3BubbleOther(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(8); }
    if (LGConceptUIEnabled()) { return LGConceptGlass(0.16, 0.88); }
    return LGAdaptive([UIColor colorWithRed:0xDB/255.0 green:0xDF/255.0 blue:0xE9/255.0 alpha:1.0],
                      [UIColor colorWithRed:0x25/255.0 green:0x26/255.0 blue:0x28/255.0 alpha:1.0]);
}
UIColor *M3BubbleOtherInk(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(5); }
    if (LGConceptUIEnabled()) { return [UIColor colorWithRed:0.92 green:0.90 blue:1 alpha:1]; }
    return LGAdaptive([UIColor colorWithRed:0x1C/255.0 green:0x1C/255.0 blue:0x1F/255.0 alpha:1.0],
                      [UIColor colorWithRed:0xE6/255.0 green:0xE9/255.0 blue:0xF0/255.0 alpha:1.0]);
}

UIColor *M3Variant(void) {
    if (LGKawaiiOn()) { return LGKawaiiColor(6); }
    if (LGConceptUIEnabled()) { return [UIColor colorWithRed:0.66 green:0.61 blue:0.80 alpha:1]; }
    UIColor *d = LGTone(0.14, 0.400, 0.770);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.373 green:0.345 blue:0.424 alpha:1.0],
                      [UIColor colorWithRed:0.792 green:0.769 blue:0.816 alpha:1.0]);
}
