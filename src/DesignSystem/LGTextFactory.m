#import "LGUmbrella.h"

#pragma mark - 文本小工厂

/** 字体大小档位：0 小 / 1 标准 / 2 大 / 3 特大 */
CGFloat LGFontScale(void) {
    NSInteger level = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.fontLevel"];
    if (level == 0) { return 0.92; }
    if (level == 2) { return 1.14; }
    if (level == 3) { return 1.3; }
    return 1.0;
}

UILabel *LBL(CGRect frame, NSString *text, CGFloat size, UIFontWeight weight, UIColor *color) {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.font = LGStyledFont([UIFont systemFontOfSize:MAX(9.0, size * LGFontScale()) weight:weight]);
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

BOOL LGIsM3(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.designM3"] == 1;
}

UIButton *BTN(CGRect frame, NSString *title, id target, SEL action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = frame;
    button.backgroundColor = M3High();
    button.layer.cornerRadius = LGIsM3() ? 12 : CGRectGetHeight(frame) / 2;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    button.titleLabel.font = LGStyledFont([UIFont systemFontOfSize:14 weight:UIFontWeightMedium]);
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

UIButton *FILLED(CGRect frame, NSString *title, id target, SEL action) {
    UIButton *button = BTN(frame, title, target, action);
    if (LGKawaiiOn()) {
        /* 吉伊卡哇版：按钮做成贴纸片，粉底白描边，字走贴纸字体 */
        button.backgroundColor = LGKawaiiColor(4);
        button.layer.cornerRadius = 22;
        button.layer.borderWidth = 2.5;
        button.layer.borderColor = [UIColor whiteColor].CGColor;
        button.layer.shadowColor = [UIColor colorWithRed:0.71 green:0.55 blue:0.55 alpha:1].CGColor;
        button.layer.shadowOpacity = 0.22;
        button.layer.shadowRadius = 8;
        button.layer.shadowOffset = CGSizeMake(0, 4);
        [button setTitleColor:LGKawaiiColor(5) forState:UIControlStateNormal];
        UIFont *font = LGKawaiiFont(17, UIFontWeightBold);
        if (font) { button.titleLabel.font = font; }
        return button;
    }
    if (LGIsM3()) {
        button.backgroundColor = M3Primary();
        button.layer.cornerRadius = CGRectGetHeight(frame) / 2;
        [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    } else {
        button.backgroundColor = M3PrimaryContainer();
        [button setTitleColor:M3Primary() forState:UIControlStateNormal];
    }
    return button;
}

UITextField *FIELD(CGRect frame, NSString *placeholder, BOOL secure) {
    UITextField *field = [[UITextField alloc] initWithFrame:frame];
    field.backgroundColor = M3High();
    field.textColor = M3OnSurface();
    field.font = LGStyledFont([UIFont systemFontOfSize:16]);
    field.secureTextEntry = secure;
    field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholder
                                                                  attributes:@{NSForegroundColorAttributeName: M3Variant()}];
    field.layer.cornerRadius = LGIsM3() ? 4 : 14;
    field.layer.cornerCurve = kCACornerCurveContinuous;
    if (LGIsM3()) { field.layer.borderWidth = 1; field.layer.borderColor = M3Variant().CGColor; field.backgroundColor = [UIColor clearColor]; }
    field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, CGRectGetHeight(frame))];
    field.leftViewMode = UITextFieldViewModeAlways;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    return field;
}


/* 服务端有时把 quote 存成 JSON 字符串，两种都要认，否则引用显示空白 */
NSDictionary *LGQuoteDict(id raw) {
    if ([raw isKindOfClass:[NSDictionary class]]) { return (NSDictionary *)raw; }
    if ([raw isKindOfClass:[NSString class]]) {
        NSString *text = [(NSString *)raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!text.length) { return nil; }
        if ([text hasPrefix:@"{"]) {
            NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
            id obj = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
            if ([obj isKindOfClass:[NSDictionary class]]) { return obj; }
        }
        /* 也有服务端只存「名字：内容」这种纯文本，跟安卓一样拆开 */
        NSRange cut = [text rangeOfString:@"："];
        if (cut.location != NSNotFound && cut.location > 0 && cut.location < 24) {
            return @{@"name": [text substringToIndex:cut.location],
                     @"text": [text substringFromIndex:cut.location + 1]};
        }
        return @{@"text": text};
    }
    return nil;
}


/* 正文里的 #标签 变蓝加粗，输入和展示共用 */
NSAttributedString *LGAttributedTags(NSString *text, UIFont *font, UIColor *color) {
    NSString *raw = text ?: @"";
    NSMutableAttributedString *out = [[NSMutableAttributedString alloc] initWithString:raw
        attributes:@{NSFontAttributeName: font, NSForegroundColorAttributeName: color}];
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"#[^\\s#]+" options:0 error:nil];
    for (NSTextCheckingResult *m in [re matchesInString:raw options:0 range:NSMakeRange(0, raw.length)]) {
        [out addAttribute:NSForegroundColorAttributeName value:[UIColor colorWithRed:0.31 green:0.49 blue:0.97 alpha:1] range:m.range];
        [out addAttribute:NSFontAttributeName value:[UIFont systemFontOfSize:font.pointSize weight:UIFontWeightBold] range:m.range];
    }
    return out;
}

NSString *STR(id obj) {
    if (!obj || [obj isKindOfClass:[NSNull class]]) { return @""; }
    return [NSString stringWithFormat:@"%@", obj];
}

/* 我的资料缓存：冷启动先把名字/头像/签名/积分画出来，再走网络核对 */
NSDictionary *LGCachedMeProfile(void) {
    NSDictionary *cached = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"lg.me.cache"];
    return [cached isKindOfClass:[NSDictionary class]] ? cached : @{};
}
void LGCacheMeProfile(NSDictionary *user) {
    if (![user isKindOfClass:[NSDictionary class]]) { return; }
    NSMutableDictionary *cache = [LGCachedMeProfile() mutableCopy];
    for (NSString *key in @[@"name", @"avatar", @"signature", @"id"]) {
        NSString *value = STR(user[key]);
        if (value.length) { cache[key] = value; }
    }
    [[NSUserDefaults standardUserDefaults] setObject:cache forKey:@"lg.me.cache"];
}
void LGCacheMeCoins(NSInteger coins, BOOL infinite) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setInteger:coins forKey:@"lg.me.coins"];
    [defaults setBool:infinite forKey:@"lg.me.coins.infinite"];
}

NSString *LGMediaURLField(id value) {
    if ([value isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = value;
        NSString *url = STR(dict[@"url"]);
        if (url.length) { return url; }
        return STR(dict[@"src"]);
    }
    return STR(value);
}


NSString *AbsoluteURL(id raw) {
    NSString *url = STR(raw);
    if (!url.length) { return @""; }
    if ([url hasPrefix:@"http"]) { return url; }
    if ([url hasPrefix:@"/"]) { return [kOrigin stringByAppendingString:url]; }
    return [kOrigin stringByAppendingFormat:@"/%@", url];
}

/* 作者头像：优先视频号头像（vaccount），再看 author，最后按昵称生成字母头像，不回落“官方号”头像 */
NSString *LGHostAvatarURL(NSDictionary *m) {
    if (![m isKindOfClass:[NSDictionary class]]) { return @""; }
    NSDictionary *vacc = [m[@"vaccount"] isKindOfClass:[NSDictionary class]] ? m[@"vaccount"] : nil;
    NSString *url = STR(vacc[@"avatar"]);
    if (url.length) { return AbsoluteURL(url); }
    NSDictionary *author = [m[@"author"] isKindOfClass:[NSDictionary class]] ? m[@"author"] : nil;
    url = STR(author[@"avatar"]);
    NSInteger authorId = [author[@"id"] integerValue];
    if (url.length && authorId != 1) { return AbsoluteURL(url); }
    NSString *name = STR(author[@"name"] ?: m[@"author_name"]);
    if (!name.length) { name = @"OVO"; }
    NSString *seed = [name stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    return [NSString stringWithFormat:@"https://api.dicebear.com/7.x/initials/png?seed=%@", seed];
}

void LGToast(NSString *text);
void LGUploadImage(UIImage *image, void (^done)(NSString *url));
void LGSetFollowOverride(NSInteger uid, BOOL following);
NSNumber *LGFollowOverride(NSInteger uid);
NSMutableDictionary *LGForumReplyCache(void);
void LGForumReplyCacheReset(void);
void LGUploadAvatarImage(UIImage *image, void (^done)(NSString *url));
void LGUploadFile(NSData *data, NSString *filename, NSString *mime, void (^done)(NSString *url));

void LGChatResetAll(void);
