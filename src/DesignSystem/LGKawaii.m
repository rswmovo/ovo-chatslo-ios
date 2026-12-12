#import "LGUmbrella.h"
#import <AudioToolbox/AudioToolbox.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>

#pragma mark - 吉伊卡哇皮肤

BOOL LGKawaiiOn(void) {
    id flag = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"LGKawaiiUI"];
    if ([flag isKindOfClass:[NSNumber class]]) { return [flag boolValue]; }
    if ([flag isKindOfClass:[NSString class]]) { return [flag boolValue]; }
    return NO;
}

UIImage *LGKawaiiImage(NSString *name) {
    if (!name.length) { return nil; }
    UIImage *image = [UIImage imageNamed:name];
    if (!image) {
        NSString *base = [name stringByDeletingPathExtension];
        NSString *ext = name.pathExtension.length ? name.pathExtension : @"png";
        NSString *path = [[NSBundle mainBundle] pathForResource:base ofType:ext];
        if (path) { image = [UIImage imageWithContentsOfFile:path]; }
    }
    if (!image) { return nil; }
    /* 贴纸是彩色的，别让 tintColor 把它染成单色 */
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

UIColor *LGKawaiiColor(NSInteger index) {
    switch (index) {
        case 0: return [UIColor colorWithRed:1.00 green:0.992 blue:0.969 alpha:1];   /* 奶油底 */
        case 1: return [UIColor colorWithRed:1.00 green:0.969 blue:0.949 alpha:1];   /* 卡片 */
        case 2: return [UIColor colorWithRed:1.00 green:0.937 blue:0.906 alpha:1];   /* 高一层 */
        case 3: return [UIColor colorWithRed:0.961 green:0.545 blue:0.659 alpha:1];  /* 草莓粉主色 */
        case 4: return [UIColor colorWithRed:1.00 green:0.851 blue:0.894 alpha:1];   /* 浅粉容器 */
        case 5: return [UIColor colorWithRed:0.290 green:0.231 blue:0.212 alpha:1];  /* 暖棕字 */
        case 6: return [UIColor colorWithRed:0.627 green:0.553 blue:0.525 alpha:1];  /* 次要字 */
        case 7: return [UIColor colorWithRed:1.00 green:0.788 blue:0.847 alpha:1];   /* 我的气泡 */
        case 8: return [UIColor colorWithRed:0.957 green:0.941 blue:0.918 alpha:1];  /* 对方气泡 */
        case 9: return [UIColor colorWithRed:0.659 green:0.784 blue:0.910 alpha:1];  /* 小八蓝 */
        case 10: return [UIColor colorWithRed:1.00 green:0.914 blue:0.690 alpha:1];  /* 乌萨奇黄 */
        default: return [UIColor colorWithRed:1.00 green:0.992 blue:0.969 alpha:1];
    }
}

#pragma mark - 字体

static BOOL gKawaiiFontReady = NO;
static void LGKawaiiInstallFontSwizzle(void);

void LGKawaiiPrepare(void) {
    if (gKawaiiFontReady) { return; }
    gKawaiiFontReady = YES;
    /* 3.0.8：字体固定，清掉旧版留下的自定义字体选择 */
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if (![defaults boolForKey:@"lg.fontForced308"]) {
        [defaults removeObjectForKey:@"lg.fontName"];
        [defaults setBool:YES forKey:@"lg.fontForced308"];
    }
    NSString *path = [[NSBundle mainBundle] pathForResource:@"zk" ofType:@"ttf"];
    if (!path.length) { LGKawaiiInstallFontSwizzle(); return; }
    CFErrorRef error = NULL;
    CTFontManagerRegisterFontsForURL((__bridge CFURLRef)[NSURL fileURLWithPath:path],
                                     kCTFontManagerScopeProcess, &error);
    if (error) { CFRelease(error); }
    LGKawaiiInstallFontSwizzle();
}

UIFont *LGKawaiiFont(CGFloat size, UIFontWeight weight) {
    static NSString *postScriptName = nil;
    static BOOL looked = NO;
    if (!looked) {
        looked = YES;
        LGKawaiiPrepare();
        for (NSString *family in [UIFont familyNames]) {
            if ([family.lowercaseString containsString:@"zcool"]) {
                NSArray *names = [UIFont fontNamesForFamilyName:family];
                if (names.count) { postScriptName = names.firstObject; break; }
            }
        }
    }
    if (!postScriptName.length) { return nil; }
    UIFont *font = [UIFont fontWithName:postScriptName size:size];
    if (!font) { return nil; }
    if (weight >= UIFontWeightSemibold) {
        UIFontDescriptor *desc = [font.fontDescriptor fontDescriptorWithSymbolicTraits:UIFontDescriptorTraitBold];
        UIFont *bold = desc ? [UIFont fontWithDescriptor:desc size:size] : nil;
        return bold ?: font;
    }
    return font;
}

#pragma mark - 音效

BOOL LGKawaiiSoundConfigured(void) {
    return [[NSUserDefaults standardUserDefaults] objectForKey:@"lg.kawaii.sound"] != nil;
}

BOOL LGKawaiiSoundEnabled(void) {
    NSNumber *boxed = [[NSUserDefaults standardUserDefaults] objectForKey:@"lg.kawaii.sound"];
    return boxed ? [boxed boolValue] : YES;
}

void LGKawaiiSoundSet(BOOL on) {
    [[NSUserDefaults standardUserDefaults] setBool:on forKey:@"lg.kawaii.sound"];
}

void LGKawaiiSound(NSString *name) {
    if (!LGKawaiiOn() || !name.length) { return; }
    if (!LGKawaiiSoundEnabled()) { return; }
    static NSMutableDictionary *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSMutableDictionary dictionary]; });
    NSNumber *boxed = cache[name];
    if (!boxed) {
        NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:@"wav"];
        if (!path.length) { return; }
        SystemSoundID sound = 0;
        OSStatus status = AudioServicesCreateSystemSoundID((__bridge CFURLRef)[NSURL fileURLWithPath:path], &sound);
        if (status != kAudioServicesNoError) { return; }
        boxed = @(sound);
        cache[name] = boxed;
    }
    AudioServicesPlaySystemSound((SystemSoundID)boxed.unsignedIntValue);
}

#pragma mark - 贴纸随机器

UIImage *LGKawaiiRandomSticker(NSString *seed) {
    static NSArray *names = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ names = @[@"kw_btn_hachi.png", @"kw_btn_chii.png", @"kw_btn_usagi.png"]; });
    if (!names.count) { return nil; }
    NSInteger pick = 0;
    if (seed.length) {
        NSUInteger hash = 0;
        const char *chars = seed.UTF8String;
        while (chars && *chars) { hash = hash * 31 + (unsigned char)(*chars++); }
        pick = hash % names.count;
    } else {
        pick = arc4random_uniform((uint32_t)names.count);
    }
    return LGKawaiiImage(names[pick]);
}

/* 只露出上半身，看起来像趴在条子上 */
UIView *LGKawaiiPeekView(NSString *name, CGFloat width) {
    UIImage *image = LGKawaiiImage(name);
    if (!image) { return nil; }
    CGFloat side = width;
    CGFloat height = round(width * 0.62);
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, side, height)];
    box.clipsToBounds = YES;
    box.userInteractionEnabled = NO;
    box.backgroundColor = [UIColor clearColor];
    UIImageView *view = [[UIImageView alloc] initWithImage:image];
    view.contentMode = UIViewContentModeScaleAspectFit;
    view.tag = 7704;
    view.frame = CGRectMake(0, height - side, side, side);
    [box addSubview:view];
    return box;
}

#pragma mark - 全局字体替换

static UIFont *(*gOrigSystemFont)(id, SEL, CGFloat) = NULL;
static UIFont *(*gOrigSystemFontWeight)(id, SEL, CGFloat, UIFontWeight) = NULL;
static UIFont *(*gOrigBoldSystemFont)(id, SEL, CGFloat) = NULL;

static UIFont *LGKawaiiSwapSystemFont(id self, SEL _cmd, CGFloat size) {
    UIFont *base = gOrigSystemFont ? gOrigSystemFont(self, _cmd, size) : nil;
    /* 用户在「更换字体」里选过就听用户的，没选才用贴纸字 */
    return LGStyledFont(base ?: [UIFont fontWithName:@"Helvetica" size:size]);
}

static UIFont *LGKawaiiSwapSystemFontWeight(id self, SEL _cmd, CGFloat size, UIFontWeight weight) {
    UIFont *base = gOrigSystemFontWeight ? gOrigSystemFontWeight(self, _cmd, size, weight) : nil;
    return LGStyledFont(base ?: [UIFont fontWithName:@"Helvetica" size:size]);
}

static UIFont *LGKawaiiSwapBoldSystemFont(id self, SEL _cmd, CGFloat size) {
    UIFont *base = gOrigBoldSystemFont ? gOrigBoldSystemFont(self, _cmd, size) : nil;
    return LGStyledFont(base ?: [UIFont fontWithName:@"Helvetica" size:size]);
}

static void LGKawaiiInstallFontSwizzle(void) {
    static BOOL installed = NO;
    if (installed) { return; }
    installed = YES;
    Method method = class_getClassMethod([UIFont class], @selector(systemFontOfSize:));
    if (method) {
        gOrigSystemFont = (void *)method_getImplementation(method);
        method_setImplementation(method, (IMP)LGKawaiiSwapSystemFont);
    }
    method = class_getClassMethod([UIFont class], @selector(systemFontOfSize:weight:));
    if (method) {
        gOrigSystemFontWeight = (void *)method_getImplementation(method);
        method_setImplementation(method, (IMP)LGKawaiiSwapSystemFontWeight);
    }
    method = class_getClassMethod([UIFont class], @selector(boldSystemFontOfSize:));
    if (method) {
        gOrigBoldSystemFont = (void *)method_getImplementation(method);
        method_setImplementation(method, (IMP)LGKawaiiSwapBoldSystemFont);
    }
}

#pragma mark - 音效首启询问

void LGKawaiiAskSoundIfNeeded(UIViewController *host) {
    if (!LGKawaiiOn() || !host) { return; }
    if (LGKawaiiSoundConfigured()) { return; }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (LGKawaiiSoundConfigured()) { return; }
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"吉伊卡哇音效"
                                                                      message:@"点按钮、发消息的时候要不要出声音？"
                                                               preferredStyle:UIAlertControllerStyleAlert];
        [sheet addAction:[UIAlertAction actionWithTitle:@"开启音效" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            LGKawaiiSoundSet(YES);
            LGKawaiiSound(@"kw_success");
        }]];
        [sheet addAction:[UIAlertAction actionWithTitle:@"关闭音效" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
            LGKawaiiSoundSet(NO);
        }]];
        [host presentViewController:sheet animated:YES completion:nil];
    });
}
