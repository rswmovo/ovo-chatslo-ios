#import "LGUmbrella.h"

/* 服务端字段有的返回布尔、有的返回数组（禁言名单/移除名单），一律安全取值，别直接 boolValue */
static BOOL LGSafeBool(id value) {
    if ([value isKindOfClass:[NSNumber class]]) { return [value boolValue]; }
    if ([value isKindOfClass:[NSString class]]) {
        NSString *lower = [(NSString *)value lowercaseString];
        return ([lower isEqualToString:@"1"] || [lower isEqualToString:@"true"] || [lower isEqualToString:@"yes"]);
    }
    return NO;
}

static BOOL LGFlagListHasMe(id list) {
    if (![list isKindOfClass:[NSArray class]]) { return NO; }
    NSString *me = LGMeId();
    for (id one in (NSArray *)list) {
        if ([one isKindOfClass:[NSDictionary class]]) {
            if ([STR(((NSDictionary *)one)[@"id"]) isEqualToString:me]) { return YES; }
        } else if ([STR(one) isEqualToString:me]) { return YES; }
    }
    return NO;
}

/* 文件级辅助函数（原在类体内） */
NSString *LGMsgHiddenKey(NSString *convKey) {
    return [NSString stringWithFormat:@"lg.hidden.%@", convKey ?: @"none"];
}

void LGWarmupSocial(void) {
    static BOOL started = NO;
    if (started) { return; }
    started = YES;
    NSMutableArray *convURLs = [NSMutableArray array];
    for (NSDictionary *c in [[LGChatStore shared] sortedConversations]) {
        NSString *avatar = [[LGChatStore shared] avatarForConv:c];
        if (avatar.length) { [convURLs addObject:avatar]; }
    }
    /* 不再读本地缓存：每次启动直接向服务器拉，缓存只留头像图片本身 */
    NSDictionary *me = [LGSession user];
    if (STR(me[@"avatar"]).length) { [convURLs addObject:STR(me[@"avatar"])]; }
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        NSArray *friends = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        if (!friends.count) { return; }
        NSMutableDictionary *people = [LGChatStore shared].people;
        NSMutableArray *urls = [NSMutableArray array];
        for (NSDictionary *u in friends) {
            if (![u isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *uid = STR(u[@"id"]);
            if (!uid.length) { continue; }
            NSMutableDictionary *entry = people[uid] ? [people[uid] mutableCopy] : [NSMutableDictionary dictionary];
            if (STR(u[@"name"]).length) { entry[@"name"] = STR(u[@"name"]); }
            if (STR(u[@"avatar"]).length) {
                entry[@"avatar"] = STR(u[@"avatar"]);
                [urls addObject:STR(u[@"avatar"])];
            }
            people[uid] = entry;
        }
        [[LGChatStore shared] save];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
    /* 后台核对自己的名字/头像/积分，变了就回写本地缓存并刷新界面 */
    NSString *uid = STR([LGSession user][@"id"]);
    if (uid.length) {
        [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
            NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            if (!user) { return; }
            NSMutableDictionary *merged = [[LGSession user] mutableCopy] ?: [NSMutableDictionary dictionary];
            for (NSString *k in @[@"name", @"avatar", @"coins", @"coin_infinite", @"bio"]) {
                if (user[k]) { merged[k] = user[k]; }
            }
            NSData *data = [NSJSONSerialization dataWithJSONObject:merged options:0 error:nil];
            [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"lg.user"];
            if (STR(merged[@"avatar"]).length) { [LGMedia prefetch:@[STR(merged[@"avatar"])] limit:2]; }
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGProfileDidChange" object:nil];
        }];
    }
}

NSAttributedString *LGChatText(NSDictionary *message, BOOL mine) {
    static NSCache *attrCache = nil;
    static dispatch_once_t aOnce;
    dispatch_once(&aOnce, ^{ attrCache = [[NSCache alloc] init]; attrCache.countLimit = 300; });
    NSString *trMidKey = STR(message[@"id"]);
    NSString *akey = [NSString stringWithFormat:@"%@|%d|%d|%lu|%d|%d", trMidKey, mine ? 1 : 0,
                      [message[@"_lgExpanded"] boolValue] ? 1 : 0,
                      (unsigned long)[STR(message[@"content"]) hash],
                      LGTranslateCached(trMidKey).length ? 1 : 0,
                      LGTranslateShowingOrg(trMidKey) ? 1 : 0];
    NSAttributedString *cachedAttr = [attrCache objectForKey:akey];
    if (cachedAttr) { return cachedAttr; }
    NSAttributedString *built = LGChatTextBuild(message, mine);
    if (built) { [attrCache setObject:built forKey:akey]; }
    return built;
}

NSAttributedString *LGChatTextBuild(NSDictionary *message, BOOL mine) {
    NSString *raw = STR(message[@"content"]);
    NSString *trMid = STR(message[@"id"]);
    if (LGTranslateIsTranslating(trMid)) { return [[NSAttributedString alloc] initWithString:@""]; }
    NSString *trHit = LGTranslateCached(trMid);
    if (trHit.length && !LGTranslateShowingOrg(trMid)) { raw = trHit; }
    if (!raw.length) { raw = LGPreviewText(message); }
    BOOL longText = LGTextIsLong(raw);
    BOOL expanded = [message[@"_lgExpanded"] boolValue];
    NSString *shown = (longText && !expanded) ? [LGFoldText(raw) stringByAppendingString:@"…"] : raw;
    UIFont *font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    NSMutableAttributedString *out = [[NSMutableAttributedString alloc] initWithString:(shown ?: @"")
        attributes:@{NSFontAttributeName: font, NSForegroundColorAttributeName: (mine ? M3BubbleMineInk() : M3BubbleOtherInk())}];
    if ([shown containsString:@"@"]) {
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"@[^\\s@]+" options:0 error:nil];
        NSString *me = STR([LGSession user][@"name"]);
        for (NSTextCheckingResult *m in [regex matchesInString:shown options:0 range:NSMakeRange(0, shown.length)]) {
            NSString *token = [shown substringWithRange:m.range];
            BOOL atMe = me.length && [token isEqualToString:[NSString stringWithFormat:@"@%@", me]];
            [out addAttribute:NSForegroundColorAttributeName value:M3Primary() range:m.range];
            [out addAttribute:NSFontAttributeName value:[UIFont systemFontOfSize:15 weight:(atMe ? UIFontWeightBold : UIFontWeightSemibold)] range:m.range];
        }
    }
    if (longText) {
        NSString *action = expanded ? @"\n收起" : @"\n展开";
        [out appendAttributedString:[[NSAttributedString alloc] initWithString:action attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold],
            NSForegroundColorAttributeName: expanded ? M3Variant() : M3Primary()
        }]];
    }
    return out;
}

#pragma mark - 文件选择




@implementation LGFilePickHelper
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *first = urls.count ? urls.firstObject : nil;
    void (^cb)(NSURL *) = self.onPick;
    gFilePickHelper = nil;
    if (cb) { cb(first); }
}
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    gFilePickHelper = nil;
}
@end

@implementation ChatViewController

- (instancetype)initWithKey:(NSString *)key {
    self = [super init];
    if (self) { _convKey = [key copy]; _lgWindowSize = 80; }
    return self;
}

- (NSMutableDictionary *)conv {
    return [[LGChatStore shared] convForKey:self.convKey create:YES];
}

- (void)fileGoneNote:(NSNotification *)note {
    NSString *url = STR(note.userInfo[@"url"]);
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *list = conv[@"messages"];
    BOOL changed = NO;
    for (NSUInteger i = 0; i < list.count; i++) {
        NSDictionary *f = list[i][@"file"];
        if (![f isKindOfClass:[NSDictionary class]]) { continue; }
        if (url.length && ![STR(f[@"url"]) isEqualToString:url]) { continue; }
        NSMutableDictionary *fresh = [list[i] mutableCopy];
        fresh[@"expired"] = @YES;
        list[i] = fresh;
        changed = YES;
        break;
    }
    if (!changed) { return; }
    [[LGChatStore shared] save];
    [self reloadMessages];
}


- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(fileGoneNote:) name:@"LGFileGone" object:nil];
    CGFloat w = self.view.bounds.size.width;

    /* 未读胶囊：自己不在时有新消息或被 @，点一下跳到第一条未读 */
    self.unreadPill = BTN(CGRectMake(0, 0, 178, 32), @"", self, @selector(unreadPillTapped));
    self.unreadPill.backgroundColor = M3Primary();
    self.unreadPill.layer.cornerRadius = 16;
    self.unreadPill.layer.cornerCurve = kCACornerCurveContinuous;
    self.unreadPill.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    [self.unreadPill setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.unreadPill.hidden = YES;
    self.unreadPill.tag = 8901;
    [self.view addSubview:self.unreadPill];

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 100)];
    [self.view addSubview:header];

    self.noticeBanner = [[UIView alloc] initWithFrame:CGRectZero];
    self.noticeBanner.backgroundColor = [UIColor colorWithRed:0.95 green:0.93 blue:0.82 alpha:1.0];
    self.noticeBanner.layer.cornerRadius = 10;
    self.noticeBanner.hidden = YES;
    [self.view addSubview:self.noticeBanner];
    [self.noticeBanner addSubview:LBL(CGRectMake(10, 5, 20, 20), @"📌", 12, UIFontWeightRegular, M3OnSurface())];
    self.noticeBannerLabel = LBL(CGRectMake(32, 5, w - 52, 20), @"", 11, UIFontWeightMedium, M3OnSurface());
    self.noticeBannerLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.noticeBanner addSubview:self.noticeBannerLabel];

    /* 正在输入提示：头像 + 名字 + 三个跳动的蓝点 */
    self.typingBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.typingBar.backgroundColor = [UIColor clearColor];
    self.typingBar.hidden = YES;
    [self.view addSubview:self.typingBar];
    self.typingAvatar = [[UIImageView alloc] initWithFrame:CGRectMake(18, 1, 22, 22)];
    self.typingAvatar.layer.cornerRadius = 11;
    self.typingAvatar.clipsToBounds = YES;
    self.typingAvatar.backgroundColor = M3High();
    [self.typingBar addSubview:self.typingAvatar];
    self.typingLabel = LBL(CGRectMake(46, 2, 96, 20), @"有人", 11.5, UIFontWeightMedium, M3OnSurface());
    self.typingLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.typingBar addSubview:self.typingLabel];
    /* 三个跳动蓝点 */
    for (NSInteger i = 0; i < 3; i++) {
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(144 + i * 7, 10, 5, 5)];
        dot.tag = 9810 + i;
        dot.backgroundColor = [UIColor colorWithRed:0.24 green:0.47 blue:0.95 alpha:1.0];
        dot.layer.cornerRadius = 2.5;
        dot.alpha = 0.25;
        [self.typingBar addSubview:dot];
    }
    UIButton *typingText = BTN(CGRectMake(168, 2, 90, 20), @"正在输入", nil, nil);
    /* BTN 默认带浅灰底，这里整条都是透明的，别让四个字单独挂个色块 */
    typingText.backgroundColor = [UIColor clearColor];
    typingText.layer.cornerRadius = 0;
    typingText.tag = 9820;
    typingText.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightRegular];
    [typingText setTitleColor:M3Variant() forState:UIControlStateNormal];
    typingText.userInteractionEnabled = NO;
    [self.typingBar addSubview:typingText];

    UIButton *back = BTN(CGRectMake(10, 52, 40, 40), @"", self, @selector(backTapped));
    [back setImage:LGIconImage(@"chevron.left", 27) forState:UIControlStateNormal];
    back.tintColor = M3Primary();
    [header addSubview:back];

    NSDictionary *conv = [self conv];
    NSString *title = [[LGChatStore shared] nameForConv:conv];
    if ([STR(conv[@"type"]) isEqualToString:@"u"]) {
        NSString *rk = LGRemarkGet([conv[@"peer"] integerValue]);
        if (rk.length) { title = rk; }
    }
    UILabel *nameLabel = LBL(CGRectMake(54, 54, w - 130, 24), title, 17, UIFontWeightSemibold, M3OnSurface());
    [header addSubview:nameLabel];
    NSString *subtitle = @"";
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) {
        NSDictionary *group = [LGChatStore shared].groups[STR(conv[@"gid"])];
        subtitle = [NSString stringWithFormat:@"%@ 人群聊", STR(group[@"member_count"] ?: group[@"members"])];
    }
    self.title = title;
    self.peerUid = [conv[@"peer"] integerValue];
    self.peerStatus = LBL(CGRectMake(54, 78, w - 200, 18), subtitle, 11, UIFontWeightRegular, M3Variant());
    [header addSubview:self.peerStatus];

    BOOL isDirect = [STR(conv[@"type"]) isEqualToString:@"u"] && self.peerUid > 0;
    if (!isDirect) {
        UIButton *search = BTN(CGRectMake(w - 96, 52, 42, 40), @"", self, @selector(searchChatTapped));
        [search setImage:LGIconImage(@"magnifyingglass", 24) forState:UIControlStateNormal];
        search.tintColor = M3Primary();
        [header addSubview:search];
    }
    CGFloat moreX = (w - 54);
    UIButton *more = BTN(CGRectMake(moreX, 52, 42, 40), @"", self, @selector(moreTapped));
    [more setImage:LGIconImage(@"ellipsis", 23) forState:UIControlStateNormal];
    more.tintColor = M3Primary();
    [header addSubview:more];

    if (isDirect) {
        [self refreshPeerStatus];
    }

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.table];

    UIView *composer = [[UIView alloc] initWithFrame:CGRectZero];
    composer.tag = 900;
    composer.backgroundColor = [UIColor clearColor];
    [self.view addSubview:composer];

    self.quoteBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.quoteBar.backgroundColor = M3High();
    self.quoteBar.layer.cornerRadius = 12;
    self.quoteBar.hidden = YES;
    [self.view addSubview:self.quoteBar];
    UIView *qAccent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 3, 26)];
    qAccent.backgroundColor = M3Primary();
    qAccent.tag = 8900;
    [self.quoteBar addSubview:qAccent];
    self.quoteBarLabel = LBL(CGRectMake(9, 2, 0, 22), @"", 11, UIFontWeightRegular, M3Variant());
    self.quoteBarLabel.tag = 8901;
    [self.quoteBar addSubview:self.quoteBarLabel];
    UIButton *quoteClose = BTN(CGRectMake(0, 0, 28, 28), @"✕", self, @selector(clearQuoteTapped));
    quoteClose.tag = 8902;
    quoteClose.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [quoteClose setTitleColor:M3Variant() forState:UIControlStateNormal];
    [self.quoteBar addSubview:quoteClose];

    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { [self checkGroupNotice]; }
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { LGGroupPrefetch([conv[@"gid"] integerValue]); }
    if ([[conv objectForKey:@"gid"] integerValue] > 0) {
        [NSTimer scheduledTimerWithTimeInterval:3.0 target:self selector:@selector(pollTyping) userInfo:nil repeats:YES];
    }

    self.stickerTray = [[StickerTray alloc] initWithFrame:CGRectZero];
    self.stickerTray.hidden = YES;
    __weak typeof(self) weakSelf = self;
    self.stickerTray.onDice = ^{
        typeof(self) self_ = weakSelf;
        if (self_) { [self_ diceTapped]; }
    };
    self.stickerTray.onPick = ^(NSDictionary *sticker) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSString *emoji = STR(sticker[@"emoji"]);
        if (emoji.length) {
            NSString *current = self_.input.text ?: @"";
            self_.input.text = [current stringByAppendingString:emoji];
            [self_.input becomeFirstResponder];
            return;
        }
        NSString *sid = STR(sticker[@"sid"]);
        if (!sid.length) { sid = STR(sticker[@"id"]); }
        NSMutableDictionary *extra = [NSMutableDictionary dictionary];
        if (sid.length) { extra[@"sticker_sid"] = sid; }
        if (AbsoluteURL(sticker[@"url"]).length) { extra[@"sticker_url"] = AbsoluteURL(sticker[@"url"]); }
        [self_ sendContent:@"" type:@"sticker" extra:extra];
    };
    [self.view addSubview:self.stickerTray];

    self.attachButton = BTN(CGRectMake(0, 3, 42, 42), @"", self, @selector(attachTapped));
    [self.attachButton setImage:LGIconImage(@"plus", 24) forState:UIControlStateNormal];
    [self.attachButton setPreferredSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:21 weight:UIFontWeightBold]
                                     forImageInState:UIControlStateNormal];
    self.attachButton.tintColor = M3OnSurface();
    self.attachButton.backgroundColor = M3PrimaryContainer();
    self.attachButton.layer.cornerRadius = 21;
    self.attachButton.layer.cornerCurve = kCACornerCurveContinuous;
    [composer addSubview:self.attachButton];

    self.stickerButton = BTN(CGRectMake(6, 6, 36, 36), @"", self, @selector(stickerTapped));
    self.stickerButton.hidden = YES;
    [self.stickerButton setImage:LGIconImage(@"face.smiling.fill", 20) forState:UIControlStateNormal];
    self.stickerButton.tintColor = M3Primary();
    [composer addSubview:self.stickerButton];

    self.imageButton = BTN(CGRectMake(46, 6, 36, 36), @"", self, @selector(imageTapped));
    [self.imageButton setImage:LGIconImage(@"photo.fill", 20) forState:UIControlStateNormal];
    self.imageButton.tintColor = M3Primary();
    self.imageButton.hidden = YES;
    [composer addSubview:self.imageButton];

    UIButton *cardButton = BTN(CGRectMake(86, 6, 36, 36), @"", self, @selector(cardTapped));
    [cardButton setImage:LGIconImage(@"person.crop.circle.fill", 20) forState:UIControlStateNormal];
    cardButton.tintColor = M3Primary();
    cardButton.tag = 9100;
    cardButton.hidden = YES;
    [composer addSubview:cardButton];

    self.voiceToggleButton = BTN(CGRectMake(126, 6, 36, 36), @"", self, @selector(voiceModeTapped));
    [self.voiceToggleButton setImage:LGIconImage(@"mic.fill", 20) forState:UIControlStateNormal];
    self.voiceToggleButton.tintColor = M3Primary();
    self.voiceToggleButton.hidden = YES;
    [composer addSubview:self.voiceToggleButton];

    self.input = FIELD(CGRectMake(58, 3, w - 24 - 58 - 58, 42), @"发消息…", NO);
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeySend;
    self.input.backgroundColor = M3High();
    self.input.layer.cornerRadius = 21;
    self.input.layer.cornerCurve = kCACornerCurveContinuous;
    self.input.clipsToBounds = YES;
    UIView *inputPad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 42)];
    self.input.leftView = inputPad;
    self.input.leftViewMode = UITextFieldViewModeAlways;
    [self.input addTarget:self action:@selector(inputChanged:) forControlEvents:UIControlEventEditingChanged];
    NSString *draft = STR(conv[@"draft"]);
    if (draft.length) { self.input.text = draft; }
    [composer addSubview:self.input];

    self.keyboardButton = BTN(CGRectMake(0, 3, 42, 42), @"", self, @selector(hideKeyboardTapped));
    [self.keyboardButton setImage:LGIconImage(@"keyboard.chevron.compact.down", 18) forState:UIControlStateNormal];
    self.keyboardButton.tintColor = M3OnSurface();
    self.keyboardButton.backgroundColor = M3High();
    self.keyboardButton.layer.cornerRadius = 21;
    self.keyboardButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.keyboardButton.hidden = YES;
    [composer addSubview:self.keyboardButton];

    self.sendButton = BTN(CGRectMake(w - 24 - 50, 3, 42, 42), @"", self, @selector(sendTapped));
    [self.sendButton setImage:LGIconImage(@"arrow.up", 22) forState:UIControlStateNormal];
    [self.sendButton setPreferredSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIFontWeightBold]
                                   forImageInState:UIControlStateNormal];
    self.sendButton.tintColor = M3OnSurface();
    self.sendButton.backgroundColor = M3PrimaryContainer();
    self.sendButton.layer.cornerRadius = 21;
    self.sendButton.layer.cornerCurve = kCACornerCurveContinuous;
    [composer addSubview:self.sendButton];

    CGFloat cw = w - 24;
    UIView *voiceBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cw, 48)];
    voiceBar.tag = 901;
    voiceBar.hidden = YES;
    [composer addSubview:voiceBar];
    self.voiceBar = voiceBar;

    self.voiceHoldButton = BTN(CGRectMake(6, 6, cw - 54, 36), @"按住 说话 · 上滑取消", self, nil);
    self.voiceHoldButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.voiceHoldButton.backgroundColor = M3High();
    self.voiceHoldButton.layer.cornerRadius = 18;
    self.voiceHoldButton.layer.cornerCurve = kCACornerCurveContinuous;
    [self.voiceHoldButton setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(voiceHold:)];
    hold.minimumPressDuration = 0.08;
    [self.voiceHoldButton addGestureRecognizer:hold];
    [voiceBar addSubview:self.voiceHoldButton];

    self.voiceCloseButton = BTN(CGRectMake(cw - 42, 6, 36, 36), @"", self, @selector(voiceCloseTapped));
    [self.voiceCloseButton setImage:LGIconImage(@"xmark", 18) forState:UIControlStateNormal];
    self.voiceCloseButton.tintColor = M3Variant();
    [voiceBar addSubview:self.voiceCloseButton];

    [self buildAttachMenu];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tableTapped:)];
    /* 不能吞掉触摸，否则 cell 的 didSelect 收不到，长文「展开」点不动 */
    tap.cancelsTouchesInView = NO;
    [self.table addGestureRecognizer:tap];
    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(messageLongPress:)];
    longPress.minimumPressDuration = 0.45;
    [self.table addGestureRecognizer:longPress];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(storeChanged)
                                                 name:@"LGChatDidChange" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(typingEvent:)
                                                 name:@"LGChatTyping" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(mentionEvent:)
                                                 name:@"LGChatMention" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(patEvent:)
                                                 name:@"LGChatPat" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
    [self reloadMessages];
    [self syncHistoryFromServer];
}

/* 打开会话先向服务器要完整记录，再和本地合并 */
- (void)syncHistoryFromServer {
    if (LGIsGuest() || ![LGSession token].length) { return; }
    NSMutableDictionary *conv = [self conv];
    BOOL isGroup = [STR(conv[@"type"]) isEqualToString:@"g"];
    NSString *path = isGroup
        ? [NSString stringWithFormat:@"/history?gid=%@&limit=400", conv[@"gid"] ?: @0]
        : [NSString stringWithFormat:@"/history?to=%@&limit=400", conv[@"peer"] ?: @0];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        NSArray *remote = [json[@"messages"] isKindOfClass:[NSArray class]] ? json[@"messages"] : nil;
        if (!remote.count) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSMutableDictionary *c = [self_ conv];
            NSMutableArray *local = [c[@"messages"] mutableCopy] ?: [NSMutableArray array];
            NSMutableSet *ids = [NSMutableSet set];
            for (NSDictionary *m in local) {
                NSString *i = STR(m[@"id"]);
                if (i.length) { [ids addObject:i]; }
            }
            BOOL added = NO;
            for (NSDictionary *raw in remote) {
                if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
                NSMutableDictionary *m = [raw mutableCopy];
                NSString *mid = STR(m[@"id"]);
                if (!mid.length || [ids containsObject:mid]) { continue; }
                m[@"mine"] = @([STR(m[@"from"]) integerValue] == [LGMeId() integerValue]);
                NSString *av = STR(m[@"from_avatar"]);
                if (av.length) { m[@"avatar"] = av; }
                [local addObject:m];
                [ids addObject:mid];
                added = YES;
            }
            if (!added) { return; }
            [local sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
                double ta = [a[@"ts"] doubleValue], tb = [b[@"ts"] doubleValue];
                return ta < tb ? NSOrderedAscending : (ta > tb ? NSOrderedDescending : NSOrderedSame);
            }];
            c[@"messages"] = local;
            [[LGChatStore shared] save];
            [self_ reloadMessages];
        });
    }];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self lgApplyChatBgIfNeeded];
    if (![[NSUserDefaults standardUserDefaults] boolForKey:@"lg.voiceTutorial"]) {
        [self showVoiceTutorial];
    }
    /* 会话内主动补拉，别等退出再进 */
    [self.liveTimer invalidate];
    self.liveTimer = [NSTimer scheduledTimerWithTimeInterval:3.0 repeats:YES block:^(NSTimer *t) {
        if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) { return; }
        [self syncHistoryFromServer];
    }];
}


- (void)showVoiceTutorial {
    UIView *mask = [[UIView alloc] initWithFrame:self.view.bounds];
    mask.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.45];
    mask.tag = 9300;
    CGFloat w = self.view.bounds.size.width;
    CGFloat cardW = MIN(320, w - 48);
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((w - cardW) / 2, self.view.bounds.size.height / 2 - 140, cardW, 250)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [mask addSubview:card];

    [card addSubview:LBL(CGRectMake(22, 20, cardW - 44, 26), @"语音消息可以这样发", 17, UIFontWeightBold, M3OnSurface())];
    NSArray *steps = @[@"① 点输入栏右侧的麦克风图标，整条输入栏会切换成语音模式。",
                       @"② 按住中间的「按住说话」按钮开始录音，上方会显示计时。",
                       @"③ 松手自动发送；想取消就手指向上滑，看到红色「松开取消」再松手；右侧叉号退出语音模式。"];
    CGFloat y = 56;
    for (NSString *step in steps) {
        UILabel *label = LBL(CGRectMake(22, y, cardW - 44, 46), step, 13, UIFontWeightRegular, M3Variant());
        label.numberOfLines = 0;
        [card addSubview:label];
        y += 52;
    }
    UIButton *ok = FILLED(CGRectMake(22, 206, cardW - 44, 36), @"知道了", self, @selector(dismissVoiceTutorial));
    [card addSubview:ok];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissVoiceTutorial)];
    [mask addGestureRecognizer:tap];
    [self.view addSubview:mask];
}

- (void)dismissVoiceTutorial {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"lg.voiceTutorial"];
    UIView *mask = [self.view viewWithTag:9300];
    [UIView animateWithDuration:0.2 animations:^{ mask.alpha = 0; } completion:^(BOOL finished) { [mask removeFromSuperview]; }];
}

- (void)startPeerTimer {
    [self.peerTimer invalidate];
    if (self.peerUid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    self.peerTimer = [NSTimer scheduledTimerWithTimeInterval:15.0 repeats:YES block:^(NSTimer *timer) {
        [weakSelf refreshPeerStatus];
    }];
}

- (void)stopPeerTimer {
    [self.peerTimer invalidate];
    self.peerTimer = nil;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self startPeerTimer];
    [LGChatStore shared].activeKey = self.convKey;
    [[LGChatStore shared] markRead:self.convKey];
    [self reportReadReceipts];
    [self reloadMessages];
    [self scrollToBottomAnimated:NO];
    [self scrollToHighlightIfNeeded];
    [self refreshMuteState];
}

/* 服务端 403：被剔除就退出并清会话，被禁言就收起输入栏 */
- (void)handleGroupDeniedReason:(NSString *)reason {
    if (![STR(reason) length]) { return; }
    if ([reason rangeOfString:@"剔除"].location != NSNotFound) {
        LGToast(@"你已被剔除出该群");
        [self removeCurrentGroupConversation];
        return;
    }
    if ([reason rangeOfString:@"禁言"].location != NSNotFound) {
        self.selfGroupMuted = YES;
        [self layoutChrome];
        LGToast(@"你已被禁言");
    }
}

- (void)removeCurrentGroupConversation {
    if (!self.convKey.length) { return; }
    NSMutableDictionary *all = [LGChatStore shared].conversations;
    [all removeObjectForKey:self.convKey];
    [[LGChatStore shared] save];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_.navigationController popToRootViewControllerAnimated:YES];
    });
}

/* 群里被全局禁言时本地也拦住发送，不依赖服务端版本 */
- (void)refreshMuteState {
    NSInteger gidValue = [self typingGid];
    if (gidValue <= 0) { self.selfGroupMuted = NO; return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)gidValue] completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
        if (!group) { return; }
        LGGroupStore(gidValue, group);
        id mutedValue = group[@"muted"];
        BOOL muted = LGSafeBool(group[@"mute_all"]) || LGSafeBool(group[@"i_am_muted"]);
        if ([mutedValue isKindOfClass:[NSArray class]]) { muted = muted || LGFlagListHasMe(mutedValue); }
        else if (mutedValue) { muted = muted || LGSafeBool(mutedValue); }
        id kickedValue = group[@"kicked"];
        BOOL iAmKicked = LGSafeBool(group[@"i_am_kicked"]);
        if ([kickedValue isKindOfClass:[NSArray class]]) { iAmKicked = iAmKicked || LGFlagListHasMe(kickedValue); }
        else if (kickedValue) { iAmKicked = iAmKicked || LGSafeBool(kickedValue); }
        if (iAmKicked) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                LGToast(@"你已被剔除出该群");
                [self_ removeCurrentGroupConversation];
            });
            return;
        }
        BOOL allowed = YES;
        if (muted) {
            NSString *me = LGMeId();
            allowed = [STR(group[@"owner"]) isEqualToString:me];
            if (!allowed) {
                for (NSDictionary *m in ([group[@"members"] isKindOfClass:[NSArray class]] ? group[@"members"] : @[])) {
                    if ([STR(m[@"id"]) isEqualToString:me]) { allowed = [STR(m[@"role"]) isEqualToString:@"admin"]; break; }
                }
            }
        }
        NSString *myRoleValue = STR(group[@"my_role"]);
        if (!myRoleValue.length) {
            NSString *meId = LGMeId();
            if ([STR(group[@"owner"]) isEqualToString:meId]) { myRoleValue = @"owner"; }
            else {
                for (NSDictionary *one in ([group[@"members"] isKindOfClass:[NSArray class]] ? group[@"members"] : @[])) {
                    if ([STR(one[@"id"]) isEqualToString:meId]) { myRoleValue = STR(one[@"role"]); break; }
                }
            }
        }
        if (myRoleValue.length) { LGSetMyGroupRole(gidValue, myRoleValue); }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.selfGroupMuted = !allowed;
            [self_ layoutChrome];
            [self_ reloadMessages];
        });
    }];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.liveTimer invalidate];
    self.liveTimer = nil;
    [self markAllRead];
    [self stopPeerTimer];
    if (self.input.text.length && ![self.convKey isEqualToString:kLGPreviewKey]) {
        NSMutableDictionary *conv0 = [self conv];
        conv0[@"draft"] = self.input.text;
        [[LGChatStore shared] save];
    } else if (!self.input.text.length) {
        NSMutableDictionary *conv0 = [self conv];
        [conv0 removeObjectForKey:@"draft"];
        [[LGChatStore shared] save];
    }

    if ([[LGChatStore shared].activeKey isEqualToString:self.convKey]) {
        [LGChatStore shared].activeKey = nil;
    }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutChrome];
}

- (void)layoutChrome {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat bottom = self.view.safeAreaInsets.bottom;
    CGFloat overlap = MAX(0, self.keyboardOverlap);
    UIView *composer = [self.view viewWithTag:900];
    CGFloat trayH = self.trayOpen ? 208 : 0;
    CGFloat trayGap = self.trayOpen ? 8 : 0;
    composer.frame = CGRectMake(12, h - 60 - bottom - overlap - trayH - trayGap, w - 24, 48);
    self.stickerTray.frame = CGRectMake(8, CGRectGetMaxY(composer.frame) + 8, w - 16,
                                        trayH + MAX(0, bottom - 8));
    self.attachButton.frame = CGRectMake(0, 3, 42, 42);
    BOOL kb = self.keyboardOverlap > 1 || [self.input isFirstResponder];
    self.keyboardButton.hidden = !kb;
    self.sendButton.frame = CGRectMake(w - 24 - 50, 3, 42, 42);
    if (kb) {
        self.keyboardButton.frame = CGRectMake(w - 24 - 100, 3, 42, 42);
        self.input.frame = CGRectMake(58, 3, w - 24 - 58 - 100 - 8, 42);
    } else {
        self.input.frame = CGRectMake(58, 3, w - 24 - 58 - 58, 42);
    }
    if (self.attachMenu && !self.attachMenu.hidden) {
        CGFloat menuH = self.attachMenu.bounds.size.height;
        self.attachMenu.frame = CGRectMake(12, composer.frame.origin.y - menuH - 8, 178, menuH);
    }
    CGFloat cw = w - 24;
    self.voiceBar.frame = CGRectMake(0, 0, cw, 48);
    self.voiceHoldButton.frame = CGRectMake(6, 6, cw - 54, 36);
    self.voiceCloseButton.frame = CGRectMake(cw - 42, 6, 36, 36);
    CGFloat composerTop = composer.frame.origin.y;
    if (self.quoteMessage) {
        self.quoteBar.hidden = NO;
        self.quoteBar.frame = CGRectMake(12, composerTop - 36, w - 24, 30);
        UIView *qAccent = [self.quoteBar viewWithTag:8900];
        qAccent.frame = CGRectMake(0, 0, 3, 26);
        UIButton *qClose = [self.quoteBar viewWithTag:8902];
        qClose.frame = CGRectMake(w - 24 - 32, 1, 28, 28);
        self.quoteBarLabel.frame = CGRectMake(9, 3, w - 24 - 44, 24);
        composerTop = self.quoteBar.frame.origin.y;
    } else {
        self.quoteBar.hidden = YES;
    }
    UILabel *muteBar = [self.view viewWithTag:9410];
    if (self.selfGroupMuted) {
        composer.hidden = YES;
        if (!muteBar) {
            muteBar = LBL(CGRectMake(12, h - 44 - bottom, w - 24, 36), @"你已被禁言，暂时不能发言", 12.5, UIFontWeightMedium, M3Variant());
            muteBar.tag = 9410;
            muteBar.textAlignment = NSTextAlignmentCenter;
            muteBar.backgroundColor = M3High();
            muteBar.layer.cornerRadius = 18;
            muteBar.clipsToBounds = YES;
            [self.view addSubview:muteBar];
        }
        muteBar.hidden = NO;
        muteBar.frame = CGRectMake(12, h - 44 - bottom, w - 24, 36);
        [self.view bringSubviewToFront:muteBar];
    } else {
        composer.hidden = NO;
        muteBar.hidden = YES;
    }
    CGFloat tableTop = self.noticeBanner.hidden ? 100 : 136;
    self.noticeBanner.frame = CGRectMake(12, 100, w - 24, 30);
    self.noticeBannerLabel.frame = CGRectMake(32, 5, w - 56, 20);
    /* 正在输入条紧贴输入框上方，参照微信 */
    CGFloat typingBottom = self.quoteMessage ? composerTop - 38 : composerTop - 2;
    self.typingBar.frame = CGRectMake(12, typingBottom - 28, w - 24, 28);
    self.table.frame = CGRectMake(0, tableTop, w, MAX(60, composerTop - tableTop - 8));
    if (self.unreadPill) {
        CGFloat pillW = MAX(120, self.unreadPill.titleLabel.intrinsicContentSize.width + 40);
        self.unreadPill.frame = CGRectMake((w - pillW) / 2, tableTop + 8, pillW, 32);
        [self.view bringSubviewToFront:self.unreadPill];
        if (self.typingBar && !self.typingBar.hidden) { [self.view bringSubviewToFront:self.typingBar]; }
    }
}

- (void)keyboardWillChange:(NSNotification *)note {
    if (self.trayOpen) {
        self.trayOpen = NO;
        self.stickerTray.hidden = YES;
    }
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat overlap = MAX(0, self.view.bounds.size.height - CGRectGetMinY(frame));
    self.keyboardOverlap = MAX(0, overlap - self.view.safeAreaInsets.bottom);
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{ [weakSelf layoutChrome]; }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf scrollToBottomAnimated:YES];
    });
}

- (void)keyboardWillHide:(NSNotification *)note {
    self.keyboardOverlap = 0;
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{ [weakSelf layoutChrome]; }];
}

- (void)loadEarlierTapped {
    self.lgWindowSize += 80;
    [self reloadMessages];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)jumpToMessageId:(NSString *)mid {
    if (!mid.length) { return; }
    NSInteger row = NSNotFound;
    for (NSUInteger i = 0; i < self.messages.count; i++) {
        if ([STR(self.messages[i][@"id"]) isEqualToString:mid]) { row = i; break; }
    }
    if (row == NSNotFound) { LGToast(@"引用内容已不存在"); return; }
    NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:0];
    [self.table scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UITableViewCell *cell = [self.table cellForRowAtIndexPath:path];
        cell.contentView.backgroundColor = M3PrimaryContainer();
        [UIView animateWithDuration:1.2 animations:^{ cell.contentView.backgroundColor = [UIColor clearColor]; }];
    });
}

- (void)scrollToHighlightIfNeeded {
    if (!self.highlightMessageId.length) { return; }
    NSString *mid = self.highlightMessageId;
    self.highlightMessageId = nil;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self jumpToMessageId:mid];
    });
}


/* 密文消息在这里解成明文再上屏；拿不到公钥的先占位，补一次公钥后重刷 */
- (NSArray *)e2eDecoded:(NSArray *)list {
    if (!list.count) { return list; }
    static BOOL tried = NO;
    NSMutableArray *need = [NSMutableArray array];
    NSMutableArray *out = [NSMutableArray arrayWithCapacity:list.count];
    for (NSDictionary *m in list) {
        NSString *content = STR(m[@"content"]);
        if (![content hasPrefix:@"E1:"]) { [out addObject:m]; continue; }
        NSInteger from = [STR(m[@"from"]) integerValue];
        NSDictionary *box = LGE2EOpen(content, from);
        if (!box) {
            NSMutableDictionary *w = [m mutableCopy];
            w[@"content"] = @"（这条消息无法显示）";
            [out addObject:w];
            if (![need containsObject:@(from)]) { [need addObject:@(from)]; }
            continue;
        }
        NSMutableDictionary *w = [m mutableCopy];
        w[@"content"] = STR(box[@"t"]);
        NSDictionary *qv = LGQuoteDict(w[@"quote"]);
        if (qv) {
            NSMutableDictionary *q2 = [qv mutableCopy];
            if (STR(box[@"qt"]).length) { q2[@"text"] = STR(box[@"qt"]); }
            if (!STR(q2[@"name"]).length && STR(box[@"qn"]).length) { q2[@"name"] = STR(box[@"qn"]); }
            w[@"quote"] = q2;
        }
        [out addObject:w];
    }
    if (need.count && !tried) {
        tried = YES;
        __weak typeof(self) weakSelf = self;
        LGE2EEnsurePubkeys(need, ^{
            typeof(self) self_ = weakSelf;
            if (self_) { [self_ reloadMessages]; }
        });
    }
    return out;
}

/* 启动预热：好友列表 + 所有头像一次拉齐，进会话不用再等 */

- (void)reloadMessages {
    NSMutableDictionary *conv = [self conv];
    NSArray *all = conv[@"messages"] ?: @[];
    /* 正在播的语音被撤回了：先停，再删缓存，然后才重绘 */
    if (self.playingMessageId.length) {
        for (NSDictionary *one in all) {
            if (![STR(one[@"id"]) isEqualToString:self.playingMessageId]) { continue; }
            if (![one[@"recalled"] boolValue]) { continue; }
            [[LGPlayer shared] stop];
            [self lgDropVoiceCache:self.playingMessageId];
            self.playingMessageId = @"";
            break;
        }
    }
    NSArray *hidden = [[NSUserDefaults standardUserDefaults] arrayForKey:LGMsgHiddenKey(self.convKey)] ?: @[];
    NSMutableArray *tagged = [NSMutableArray array];
    for (NSDictionary *m in all) {
        if (hidden.count && [hidden containsObject:STR(m[@"id"])]) { continue; }
        NSMutableDictionary *cp = [m mutableCopy];
        cp[@"_lgExpanded"] = @([self.lgExpandedIds containsObject:STR(m[@"id"])]);
        [tagged addObject:cp];
    }
    NSInteger totalCount = (NSInteger)tagged.count;
    NSInteger start = MAX(0, totalCount - MAX(1, self.lgWindowSize));
    NSMutableArray *windowed = [NSMutableArray array];
    if (start > 0) {
        [windowed addObject:@{@"type": @"more", @"hidden_count": @(start), @"id": @"more-row"}];
    }
    if (totalCount > 0) {
        [windowed addObjectsFromArray:[tagged subarrayWithRange:NSMakeRange(start, totalCount - start)]];
    }
    /* 先把引用解析成 _qname/_qtext，渲染时直接用，避免各处兜底逻辑不一致 */
    NSMutableDictionary *byId = [NSMutableDictionary dictionary];
    for (NSDictionary *m in tagged) {
        NSString *mid = STR(m[@"id"]);
        if (mid.length) { byId[mid] = m; }
    }
    NSMutableArray *resolved = [NSMutableArray arrayWithCapacity:windowed.count];
    for (NSDictionary *m in windowed) {
        NSDictionary *q = LGQuoteDict(m[@"quote"]);
        if (!q) { [resolved addObject:m]; continue; }
        NSMutableDictionary *cp = [m mutableCopy];
        NSString *qid = STR(q[@"id"]);
        NSString *qname = STR(q[@"name"]);
        if (!qname.length) { qname = STR(q[@"from_name"]); }
        NSString *qtext = STR(q[@"text"]);
        if (!qtext.length) { qtext = STR(q[@"content"]); }
        if (!qtext.length) { qtext = STR(q[@"quote_text"]); }
        NSDictionary *srcMsg = qid.length ? byId[qid] : nil;
        if (!qtext.length && srcMsg) { qtext = LGPreviewText(srcMsg); }
        if (!qname.length && srcMsg) { qname = STR(srcMsg[@"from_name"]); }
        if (!qtext.length || !qname.length) {
            NSDictionary *idx = LGQuoteIndexLookup(qid);
            if (!qtext.length) { qtext = STR(idx[@"text"]); }
            if (!qname.length) { qname = STR(idx[@"name"]); }
        }
        if (!qtext.length) { qtext = @"引用的消息"; }
        cp[@"_qname"] = qname ?: @"";
        cp[@"_qtext"] = qtext;
        [resolved addObject:cp];
    }
    self.messages = [self e2eDecoded:resolved];
    for (NSDictionary *m in self.messages) { LGQuoteIndexRemember(m); }
    [self.table reloadData];
    NSMutableArray *avatarURLs = [NSMutableArray array];
    NSMutableSet *seenUids = [NSMutableSet set];
    for (NSDictionary *m in self.messages) {
        NSString *from = STR(m[@"from"]);
        if (!from.length || [seenUids containsObject:from]) { continue; }
        [seenUids addObject:from];
        NSString *avatar = AbsoluteURL(STR([LGChatStore shared].people[from][@"avatar"]));
        if (avatar.length) { [avatarURLs addObject:avatar]; }
    }
    [self updateNewMsgPill];
}

- (NSMutableSet *)lgExpandedIds {
    static NSMutableSet *set = nil;
    if (!set) { set = [NSMutableSet set]; }
    return set;
}

- (void)hideMessage:(NSDictionary *)message {
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { LGToast(@"这条消息还没有编号，删不掉"); return; }
    NSMutableArray *hidden = [[[NSUserDefaults standardUserDefaults] arrayForKey:LGMsgHiddenKey(self.convKey)] mutableCopy] ?: [NSMutableArray array];
    if (![hidden containsObject:mid]) { [hidden addObject:mid]; }
    [[NSUserDefaults standardUserDefaults] setObject:hidden forKey:LGMsgHiddenKey(self.convKey)];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self reloadMessages];
    LGToast(@"已删除本条");
}

- (void)enterMultiSelect {
    if (self.multiMode) { return; }
    self.multiMode = YES;
    self.multiPicked = [NSMutableSet set];
    self.table.allowsMultipleSelection = YES;
    /* 多选时先把输入栏收起来，底部删除条不会压在上面 */
    [self.view viewWithTag:900].hidden = YES;
    [self.table reloadData];
    CGFloat w = self.view.bounds.size.width;
    UIButton *bar = FILLED(CGRectMake(16, self.view.bounds.size.height - 58 - self.view.safeAreaInsets.bottom, w - 32, 46),
                           @"删除所选 (0)", self, @selector(deletePickedMessages));
    bar.tag = 7801;
    [self.view addSubview:bar];
    self.multiDeleteButton = bar;
    LGToast(@"点行左边的圆圈勾选，再点底部删除");
}

- (void)deletePickedMessages {
    NSArray *ids = self.multiPicked.allObjects;
    if (!ids.count) { LGToast(@"先勾选要删的消息"); return; }
    NSMutableArray *hidden = [[[NSUserDefaults standardUserDefaults] arrayForKey:LGMsgHiddenKey(self.convKey)] mutableCopy] ?: [NSMutableArray array];
    for (NSString *mid in ids) { if (![hidden containsObject:mid]) { [hidden addObject:mid]; } }
    [[NSUserDefaults standardUserDefaults] setObject:hidden forKey:LGMsgHiddenKey(self.convKey)];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self exitMultiSelect];
    [self reloadMessages];
    LGToast([NSString stringWithFormat:@"已删除 %lu 条（仅本机）", (unsigned long)ids.count]);
}

- (void)exitMultiSelect {
    self.multiMode = NO;
    self.multiPicked = nil;
    self.table.allowsMultipleSelection = NO;
    [self.view viewWithTag:900].hidden = NO;
    [self.multiDeleteButton removeFromSuperview];
    self.multiDeleteButton = nil;
    [self.table reloadData];
}

- (void)tableView:(UITableView *)tableView didDeselectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.multiMode) { return; }
    NSDictionary *m = self.messages[indexPath.row];
    [self.multiPicked removeObject:STR(m[@"id"])];
    [self.multiDeleteButton setTitle:[NSString stringWithFormat:@"删除所选 (%lu)", (unsigned long)self.multiPicked.count] forState:UIControlStateNormal];
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)forwardMessage:(NSDictionary *)message {
    NSString *text = STR(message[@"content"]);
    NSString *fwdType = STR(message[@"type"]);
    if (!fwdType.length) { fwdType = @"text"; }
    NSMutableDictionary *extra = [NSMutableDictionary dictionary];
    for (NSString *key in @[@"image", @"video", @"audio", @"card", @"file", @"sticker_sid", @"sticker_url", @"sid", @"sticker_type"]) {
        if (message[key]) { extra[key] = message[key]; }
    }
    if (!text.length && ![fwdType isEqualToString:@"text"]) { text = @""; }
    if (!text.length && [fwdType isEqualToString:@"text"]) { LGToast(@"这条消息没有可转发的内容"); return; }
    LGForwardViewController *page = [[LGForwardViewController alloc] init];
    page.text = text;
    page.payload = @{@"type": fwdType, @"extra": extra};
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)tableTapped:(UITapGestureRecognizer *)gesture {
    CGPoint point = [gesture locationInView:self.table];
    NSIndexPath *path = [self.table indexPathForRowAtPoint:point];
    if (!path || path.row >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[path.row];
    NSString *type = STR(message[@"type"]);
    if ([type isEqualToString:@"video"]) {
        NSString *url = AbsoluteURL(LGMediaURLField(message[@"video"]));
        NSString *localMedia = STR(message[@"local_media_path"]);
        UIViewController *player = [[NSClassFromString(@"MomentPlayerViewController") alloc] init];
        player.modalPresentationStyle = UIModalPresentationFullScreen;
        if (localMedia.length && [[NSFileManager defaultManager] fileExistsAtPath:localMedia]) {
            [player setValue:localMedia forKey:@"localPath"];
        } else if (url.length) {
            [player setValue:url forKey:@"videoURLString"];
        } else { return; }
        [self presentViewController:player animated:YES completion:nil];
        return;
    }
    if ([type isEqualToString:@"image"] || [type isEqualToString:@"sticker"]) {
        LGPhotoBrowser *browser = [[LGPhotoBrowser alloc] init];
        browser.modalPresentationStyle = UIModalPresentationFullScreen;
        NSString *local = STR(message[@"upload_path"]);
        if (local.length && [[NSFileManager defaultManager] fileExistsAtPath:local]) {
            browser.localPath = local;
        } else {
            browser.url = AbsoluteURL(STR(message[@"image"]) ?: STR(message[@"sticker_url"]));
        }
        NSString *url = AbsoluteURL(STR(message[@"image"]) ?: STR(message[@"sticker_url"]));
        if (!browser.localPath.length && !url.length) { return; }
        [self presentViewController:browser animated:YES completion:nil];
        return;
    }
    if ([type isEqualToString:@"card"]) {
        NSDictionary *card = [message[@"card"] isKindOfClass:[NSDictionary class]] ? message[@"card"] : nil;
        if (!card) { return; }
        LGContactCardViewController *page = [[LGContactCardViewController alloc] initWithCard:card];
        page.modalPresentationStyle = UIModalPresentationOverFullScreen;
        [self presentViewController:page animated:YES completion:nil];
        return;
    }
    if (![type isEqualToString:@"audio"]) { return; }
    /* 先把别的条停掉，再把这条标成播放中 */
    for (UITableViewCell *any in self.table.visibleCells) {
        if ([any isKindOfClass:[ChatCell class]]) { ((ChatCell *)any).audioPlaying = NO; }
    }
    ChatCell *tapped = (ChatCell *)[self.table cellForRowAtIndexPath:path];
    tapped.audioPlaying = YES;
    double seconds = [[message[@"audio"] valueForKey:@"duration"] doubleValue];
    if (seconds <= 0) { seconds = [message[@"vdur"] doubleValue]; }
    if (seconds <= 0) { seconds = 1; }
    __weak ChatCell *weakTapped = tapped;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((seconds + 0.2) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        weakTapped.audioPlaying = NO;
    });
    NSDictionary *audio = [message[@"audio"] isKindOfClass:[NSDictionary class]] ? message[@"audio"] : nil;
    NSString *localPath = STR(audio[@"local_path"] ?: message[@"local_path"]);
    NSString *voiceMid = STR(message[@"id"]);
    self.playingMessageId = voiceMid;
    if (localPath.length && [[NSFileManager defaultManager] fileExistsAtPath:localPath]) {
        [[LGPlayer shared] playFile:localPath key:voiceMid];
        return;
    }
    NSString *url = AbsoluteURL(audio[@"url"] ?: message[@"url"]);
    if (!url.length) { self.playingMessageId = @""; return; }
    [[LGPlayer shared] playURL:url key:voiceMid];
}

/** 撤回后删掉本地语音缓存，不然从缓存里还能听 */
- (void)lgDropVoiceCache:(NSString *)mid {
    if (!mid.length) { return; }
    NSMutableDictionary *conv = [self conv];
    NSArray *list = [conv[@"messages"] isKindOfClass:[NSArray class]] ? conv[@"messages"] : @[];
    for (NSMutableDictionary *m in list) {
        if (![m isKindOfClass:[NSMutableDictionary class]]) { continue; }
        if (![STR(m[@"id"]) isEqualToString:mid]) { continue; }
        NSMutableDictionary *audio = [m[@"audio"] isKindOfClass:[NSDictionary class]] ? [m[@"audio"] mutableCopy] : nil;
        NSString *path = STR(audio[@"local_path"] ?: m[@"local_path"]);
        if (path.length) { [[NSFileManager defaultManager] removeItemAtPath:path error:nil]; }
        m[@"local_path"] = @"";
        if (audio) { audio[@"local_path"] = @""; m[@"audio"] = audio; }
        [[LGChatStore shared] save];
        return;
    }
}

- (void)storeChanged {
    /* 合并短时间内的多次通知，避免一次拉取触发十几遍整表重载（卡死就出在这） */
    static NSTimeInterval lastRun = 0;
    NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    if (now - lastRun < 0.25) { return; }
    lastRun = now;
    dispatch_async(dispatch_get_main_queue(), ^{
        BOOL wasNearBottom = self.stickBottom;
        [self reloadMessages];
        if ([LGChatStore shared].activeKey.length) { [[LGChatStore shared] markRead:self.convKey]; [self reportReadReceipts]; }
        /* 只有在底部附近才跟随新消息，往上翻历史时不要被拽回来 */
        if (wasNearBottom) { [self scrollToBottomAnimated:YES]; }
    });
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    CGFloat distance = scrollView.contentSize.height - scrollView.contentOffset.y - scrollView.bounds.size.height;
    self.stickBottom = distance < 90;
    if (self.stickBottom && self.unreadPill && !self.unreadPill.hidden) {
        [self markAllRead];
    }
}

- (NSString *)readKey {
    return [@"lg.read." stringByAppendingString:self.convKey ?: @""];
}

- (void)updateNewMsgPill {
    if (!self.unreadPill) { return; }
    NSString *anchor = [[NSUserDefaults standardUserDefaults] stringForKey:[self readKey]];
    if (!anchor.length || self.stickBottom) {
        self.unreadPill.hidden = YES;
        self.firstUnreadRow = NSNotFound;
        return;
    }
    NSInteger idx = NSNotFound;
    for (NSUInteger i = 0; i < self.messages.count; i++) {
        if ([STR(self.messages[i][@"id"]) isEqualToString:anchor]) { idx = (NSInteger)i; break; }
    }
    if (idx == NSNotFound) {
        /* 锚点消息已经不在（被清理），不打扰用户 */
        self.unreadPill.hidden = YES;
        self.firstUnreadRow = NSNotFound;
        return;
    }
    NSInteger start = idx + 1;
    NSInteger unread = (NSInteger)self.messages.count - start;
    if (unread <= 0) {
        self.unreadPill.hidden = YES;
        self.firstUnreadRow = NSNotFound;
        return;
    }
    BOOL mentioned = NO;
    NSString *meId = STR([LGSession user][@"id"]);
    for (NSInteger i = start; i < (NSInteger)self.messages.count; i++) {
        NSDictionary *m = self.messages[i];
        if ([STR(m[@"from"]) isEqualToString:meId]) { continue; }
        NSString *text = STR(m[@"content"]);
        if (text.length && meId.length && [text rangeOfString:[@"@" stringByAppendingString:STR([LGSession user][@"name"])]].location != NSNotFound) { mentioned = YES; }
        NSArray *ms = [m[@"mentions"] isKindOfClass:[NSArray class]] ? m[@"mentions"] : @[];
        for (id one in ms) {
            if ([STR(one) isEqualToString:meId]) { mentioned = YES; break; }
        }
    }
    self.firstUnreadRow = start;
    NSString *title = mentioned
        ? [NSString stringWithFormat:@"有人提到你 · %ld 条新消息", (long)unread]
        : [NSString stringWithFormat:@"%ld 条新消息", (long)unread];
    [self.unreadPill setTitle:title forState:UIControlStateNormal];
    self.unreadPill.hidden = NO;
    [self.view bringSubviewToFront:self.unreadPill];
}

- (void)markAllRead {
    if (!self.messages.count) { return; }
    NSString *lastId = STR([self.messages.lastObject objectForKey:@"id"]);
    if (!lastId.length) { return; }
    [[NSUserDefaults standardUserDefaults] setObject:lastId forKey:[self readKey]];
    self.unreadPill.hidden = YES;
}

- (void)unreadPillTapped {
    if (self.firstUnreadRow == NSNotFound || self.firstUnreadRow >= (NSInteger)self.messages.count) {
        [self markAllRead];
        return;
    }
    NSIndexPath *path = [NSIndexPath indexPathForRow:self.firstUnreadRow inSection:0];
    [self.table scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
    [self markAllRead];
}

- (void)scrollToBottomAnimated:(BOOL)animated {
    self.stickBottom = YES;
    if (!self.messages.count) { return; }
    NSIndexPath *last = [NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0];
    [self.table scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:animated];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    return YES;
}

- (void)inputChanged:(UITextField *)field {
    [self updateSendState];
    NSString *text = field.text ?: @"";
    if ([self isGroup] && [text hasSuffix:@"@"] && !self.mentionPicking
        && ![text hasSuffix:@" @"]) {
        [self pickMention];
    }
    [self layoutChrome];
    if (!text.length) { return; }
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (now - self.lastTypingSent < 2.0) { return; }
    self.lastTypingSent = now;
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    [LGAPI post:@"/typing" body:body completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)typingEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    if (![event isKindOfClass:[NSDictionary class]]) { return; }
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) {
        if ([event[@"gid"] integerValue] != [conv[@"gid"] integerValue]) { return; }
    } else {
        if ([event[@"from"] integerValue] != self.peerUid) { return; }
    }
    NSString *name = STR(event[@"name"]);
    self.peerStatus.text = [NSString stringWithFormat:@"%@ 正在输入…", name.length ? name : @"对方"];
    self.peerStatus.textColor = M3Primary();
    [self.typingResetTimer invalidate];
    __weak typeof(self) weakSelf = self;
    self.typingResetTimer = [NSTimer scheduledTimerWithTimeInterval:3.0 repeats:NO block:^(NSTimer *timer) {
        [weakSelf refreshPeerStatus];
    }];
}

- (void)mentionEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    NSDictionary *conv = [self conv];
    if ([event[@"gid"] integerValue] != [conv[@"gid"] integerValue]) { return; }
    if ([event[@"from"] integerValue] == [LGMeId() integerValue]) { return; }
    NSString *name = STR(event[@"name"]);
    LGToast([NSString stringWithFormat:@"%@ 在群里提到了你", name.length ? name : @"有人"]);
}

- (void)patAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSInteger from = [message[@"from"] integerValue];
    if (from == [LGMeId() integerValue]) { return; }
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = @(from); }
    [LGAPI post:@"/pat" body:body completion:^(NSDictionary *json, NSError *error) { }];
    UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
    LGToast(@"拍了拍");
}

- (void)patEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    NSString *name = STR(event[@"name"]);
    LGToast([NSString stringWithFormat:@"%@ 拍了拍你", name.length ? name : @"有人"]);
}

- (void)reportReadReceipts {
    if (!self.lgReceiptSent) { self.lgReceiptSent = [NSMutableSet set]; }
    NSMutableArray *ids = [NSMutableArray array];
    for (NSDictionary *m in [self.messages reverseObjectEnumerator]) {
        if (ids.count >= 80) { break; }
        if ([m[@"from"] integerValue] == [LGMeId() integerValue]) { continue; }
        if ([m[@"recalled"] boolValue]) { continue; }
        NSString *mid = STR(m[@"id"]);
        if (!mid.length || [mid hasPrefix:@"local-"]) { continue; }
        if ([self.lgReceiptSent containsObject:mid]) { continue; }
        [ids addObject:mid];
    }
    if (!ids.count) { return; }
    /* 服务端 /read 收到 ids 才给发送方推 read；每条只报一次，别把对面刷爆 */
    [self.lgReceiptSent addObjectsFromArray:ids];
    [LGAPI post:@"/read" body:@{@"ids": ids} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)diceTapped {
    NSInteger value = arc4random_uniform(6) + 1;
    [self sendContent:@"🎲" type:@"dice" extra:@{@"dice": @(value)}];
}

- (void)messageLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) { return; }
    CGPoint point = [gesture locationInView:self.table];
    NSIndexPath *ip = [self.table indexPathForRowAtPoint:point];
    if (!ip) { return; }
    NSDictionary *message = self.messages[ip.row];
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    NSString *type = STR(message[@"type"]);
    NSMutableArray *actions = [NSMutableArray array];
    double age = [[NSDate date] timeIntervalSince1970] - [message[@"ts"] doubleValue];
    if (![message[@"recalled"] boolValue]) {
        [actions addObject:@"引用"];
        [actions addObject:@"回复表情"];
        if ([type isEqualToString:@"text"] || [type isEqualToString:@"chain"]) { [actions addObject:@"复制"]; }
        if ([type isEqualToString:@"audio"]) { [actions addObject:@"转文字"]; }
        if ([type isEqualToString:@"audio"]) { [actions addObject:@"播放语速"]; }
        [actions addObject:@"转发"];
        [actions addObject:@"删除本条"];
        [actions addObject:@"多选删除"];
        if (mine && [type isEqualToString:@"text"]) {
            [actions addObject:@"修改"];
        }
        if (mine && ![message[@"pending"] boolValue]) { [actions addObject:@"撤回"]; }
        NSString *trText = STR(message[@"content"]);
        NSString *trId = STR(message[@"id"]);
        BOOL plain = (!type.length || [type isEqualToString:@"text"]);
        if (plain && trText.length && (LGTranslateCached(trId).length || LGTextIsForeign(trText))) {
            if (!LGTranslateCached(trId).length) { [actions addObject:@"翻译成中文"]; }
            else if (LGTranslateShowingOrg(trId)) { [actions addObject:@"显示译文"]; }
            else { [actions addObject:@"显示原文"]; }
        }
    }
    if (!actions.count) { return; }

    NSDictionary *iconMap = @{
        @"引用": @"arrowshape.turn.up.left",
        @"回复表情": @"face.smiling",
        @"复制": @"doc.on.doc",
        @"转文字": @"text.bubble",
        @"播放语速": @"speedometer",
        @"转发": @"arrowshape.turn.up.right",
        @"删除本条": @"trash",
        @"多选删除": @"checklist",
        @"修改": @"pencil",
        @"撤回": @"arrow.uturn.backward",
        @"翻译成中文": @"character.bubble",
        @"显示原文": @"text.alignleft",
        @"显示译文": @"character.book.closed"
    };
    NSMutableArray *menuItems = [NSMutableArray array];
    for (NSString *title in actions) {
        [menuItems addObject:@{@"title": title,
                               @"icon": iconMap[title] ?: @"circle",
                               @"danger": @([title isEqualToString:@"撤回"] || [title isEqualToString:@"删除本条"])}];
    }

    /* 锚点用这一行的气泡范围：自己消息取右侧一段，别人取左侧一段 */
    UITableViewCell *cell = [self.table cellForRowAtIndexPath:ip];
    CGRect rowRect = cell ? [cell convertRect:cell.bounds toView:self.view.window] : CGRectZero;
    if (CGRectIsEmpty(rowRect)) {
        rowRect = [self.table convertRect:[self.table rectForRowAtIndexPath:ip] toView:self.view.window];
    }
    CGFloat bubbleW = MIN(220, rowRect.size.width * 0.55);
    CGRect anchorRect = mine
        ? CGRectMake(CGRectGetMaxX(rowRect) - bubbleW - 16, rowRect.origin.y + 8, bubbleW, MAX(26, rowRect.size.height - 24))
        : CGRectMake(rowRect.origin.x + 52, rowRect.origin.y + 8, bubbleW, MAX(26, rowRect.size.height - 24));

    __weak typeof(self) weakSelf = self;
    [LGContextMenuView showInView:(self.view.window ?: self.view) anchor:anchorRect items:menuItems handler:^(NSInteger index) {
        if (index < 0 || index >= (NSInteger)actions.count) { return; }
        NSString *title = actions[index];
        if ([title isEqualToString:@"引用"]) { [weakSelf quoteMessage:message]; }
        else if ([title isEqualToString:@"复制"]) { [UIPasteboard generalPasteboard].string = STR(message[@"content"]); LGToast(@"已复制"); }
        else if ([title isEqualToString:@"修改"]) { [weakSelf editMessage:message]; }
        else if ([title isEqualToString:@"撤回"]) { [weakSelf recallMessage:message]; }
        else if ([title isEqualToString:@"回复表情"]) { [weakSelf reactToMessageAtIndex:ip.row]; }
        else if ([title isEqualToString:@"转文字"]) { [weakSelf transcribeAudioMessage:message]; }
        else if ([title isEqualToString:@"播放语速"]) { [weakSelf pickVoiceRate]; }
        else if ([title isEqualToString:@"转发"]) { [weakSelf forwardMessage:message]; }
        else if ([title isEqualToString:@"删除本条"]) { [weakSelf hideMessage:message]; }
        else if ([title isEqualToString:@"多选删除"]) { [weakSelf enterMultiSelect]; }
        else if ([title isEqualToString:@"翻译成中文"]) {
            NSString *trId = STR(message[@"id"]);
            LGTranslateSetTranslating(trId, YES);
            [weakSelf.table reloadData];
            LGTranslateRun(STR(message[@"content"]), ^(NSString *out) {
                LGTranslateSetTranslating(trId, NO);
                if (!out.length) {
                    [weakSelf.table reloadData];
                    LGToast(@"翻译失败，请稍后再试");
                    return;
                }
                LGTranslateStore(trId, out);
                [weakSelf.table reloadData];
                LGToast(@"已翻译");
            });
        }
        else if ([title isEqualToString:@"显示原文"]) {
            LGTranslateSetShowOrg(STR(message[@"id"]), YES);
            [weakSelf.table reloadData];
        }
        else if ([title isEqualToString:@"显示译文"]) {
            LGTranslateSetShowOrg(STR(message[@"id"]), NO);
            [weakSelf.table reloadData];
        }
    }];
}

- (void)pickVoiceRate {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"语音播放语速" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray *rates = @[@1.0, @1.5, @2.0];
    for (NSNumber *r in rates) {
        NSString *title = [NSString stringWithFormat:@"%.1fx", r.doubleValue];
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [[NSUserDefaults standardUserDefaults] setDouble:r.doubleValue forKey:@"lg.voiceRate"];
            [[NSUserDefaults standardUserDefaults] synchronize];
            LGToast([NSString stringWithFormat:@"语音语速 %@", title]);
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)transcribeAudioMessage:(NSDictionary *)message {
    NSString *local = STR(message[@"upload_path"]);
    NSString *remote = AbsoluteURL(STR(message[@"audio"]));
    if (!local.length && !remote.length) { LGToast(@"没有可识别的语音"); return; }
    [SFSpeechRecognizer requestAuthorization:^(SFSpeechRecognizerAuthorizationStatus status) {
        if (status != SFSpeechRecognizerAuthorizationStatusAuthorized) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"请在设置中允许语音识别"); });
            return;
        }
        NSURL *url = local.length ? [NSURL fileURLWithPath:local] : nil;
        void (^run)(NSURL *) = ^(NSURL *fileURL) {
            if (!fileURL) { return; }
            SFSpeechRecognizer *recognizer = [[SFSpeechRecognizer alloc] initWithLocale:[NSLocale localeWithLocaleIdentifier:@"zh-CN"]];
            SFSpeechURLRecognitionRequest *request = [[SFSpeechURLRecognitionRequest alloc] initWithURL:fileURL];
            request.shouldReportPartialResults = NO;
            [recognizer recognitionTaskWithRequest:request resultHandler:^(SFSpeechRecognitionResult *result, NSError *error) {
                NSString *text = result.bestTranscription.formattedString;
                if (!text.length) { return; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"语音转文字" message:text preferredStyle:UIAlertControllerStyleAlert];
                    [alert addAction:[UIAlertAction actionWithTitle:@"复制" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [UIPasteboard generalPasteboard].string = text; }]];
                    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
                    [self presentViewController:alert animated:YES completion:nil];
                });
            }];
        };
        if (url) { run(url); return; }
        NSURLSessionDownloadTask *task = [[NSURLSession sharedSession] downloadTaskWithURL:[NSURL URLWithString:remote] completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
            if (!location) { return; }
            NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:@"lg-asr.m4a"];
            [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
            [[NSFileManager defaultManager] copyItemAtURL:location toURL:[NSURL fileURLWithPath:tmp] error:nil];
            run([NSURL fileURLWithPath:tmp]);
        }];
        [task resume];
    }];
}

- (void)openMemberProfile:(NSString *)uidText name:(NSString *)name {
    NSInteger uid = uidText.integerValue;
    if (![self isGroup] || uid <= 0) { return; }
    if ([[NSString stringWithFormat:@"%ld", (long)uid] isEqualToString:LGMeId()]) { return; }
    LGMiniProfileViewController *page = [[LGMiniProfileViewController alloc] init];
    page.uid = uid;
    page.fallbackName = name;
    page.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)quoteMessage:(NSDictionary *)message {
    NSString *name = STR(message[@"from_name"]);
    if (!name.length) {
        BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
        name = mine ? @"我" : ([[LGChatStore shared] nameForConv:[self conv]] ?: @"对方");
    }
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }
    self.quoteMessage = @{@"id": STR(message[@"id"]), @"name": name, @"text": text};
    /* 引用一条就记一条，服务端把正文剥掉后也能补回来 */
    LGQuoteIndexRemember(message);
    self.input.placeholder = [NSString stringWithFormat:@"回复 %@…", name];
    self.quoteBarLabel.text = [NSString stringWithFormat:@"引用 %@：%@", name, text];
    self.quoteBar.hidden = NO;
    [self layoutChrome];
    [self.input becomeFirstResponder];
}

- (void)editMessage:(NSDictionary *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"修改消息" message:@"修改后对方会看到「已修改」标记" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.text = STR(message[@"content"]); }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *content = alert.textFields.firstObject.text ?: @"";
        if (!content.length) { return; }
        NSMutableDictionary *conv = [weakSelf conv];
        NSMutableArray *list = conv[@"messages"];
        NSString *mid = STR(message[@"id"]);
        for (NSUInteger i = 0; i < list.count; i++) {
            if (![STR(list[i][@"id"]) isEqualToString:mid]) { continue; }
            NSMutableDictionary *fresh = [list[i] mutableCopy];
            fresh[@"content"] = content;
            fresh[@"edited"] = @YES;
            /* 旧正文可能是端到端密文，留着会被解密回原文 */
            [fresh removeObjectForKey:@"sealed"];
            [fresh removeObjectForKey:@"enc"];
            [fresh removeObjectForKey:@"e2e"];
            list[i] = fresh;
            break;
        }
        [[LGChatStore shared] save];
        [weakSelf reloadMessages];
        LGToast(@"已修改");
        [LGAPI post:@"/msg_edit" body:@{@"id": mid, @"content": content} completion:^(NSDictionary *json, NSError *error) {
            if (error || [json[@"ok"] isEqual:@NO]) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"修改失败，可能已超过可修改时间"); }); }
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)recallMessage:(NSDictionary *)message {
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *list = conv[@"messages"];
    for (NSUInteger i = 0; i < list.count; i++) {
        if ([STR(list[i][@"id"]) isEqualToString:mid]) { list[i][@"recalled"] = @YES; break; }
    }
    [[LGChatStore shared] save];
    [self reloadMessages];
    [LGAPI post:@"/recall" body:@{@"id": mid} completion:^(NSDictionary *json, NSError *error) {
        if (error || [json[@"ok"] isEqual:@NO]) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"撤回失败，可能超过 2 分钟"); }); }
    }];
}

- (void)reactToMessageAtIndex:(NSInteger)index emoji:(NSString *)emoji {
    if (index < 0 || index >= (NSInteger)self.messages.count || !emoji.length) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *list = conv[@"messages"];
    for (NSUInteger i = 0; i < list.count; i++) {
        if (![STR(list[i][@"id"]) isEqualToString:mid]) { continue; }
        NSMutableArray *rs = [list[i][@"reactions"] isKindOfClass:[NSArray class]] ? [list[i][@"reactions"] mutableCopy] : [NSMutableArray array];
        [rs addObject:@{@"from": LGMeId(), @"emoji": emoji}];
        list[i][@"reactions"] = rs;
        break;
    }
    [[LGChatStore shared] save];
    [self reloadMessages];
    [LGAPI post:@"/react" body:@{@"id": mid, @"emoji": emoji} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)replyToImageAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"回复图片" message:@"回复会带上这张图片的引用" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"说点什么…"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *text = alert.textFields.firstObject.text ?: @"";
        text = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!text.length) { return; }
        NSString *name = STR(message[@"from_name"]);
        if (!name.length) { name = [[LGChatStore shared] nameForConv:[weakSelf conv]] ?: @"对方"; }
        [weakSelf sendContent:text type:@"text" extra:@{@"quote": @{@"id": mid, @"name": name, @"text": @"[图片]"}}];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)reactToMessageAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"选择一个表情回应" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray *emojis = @[@"❤️", @"😂", @"👍", @"😮", @"😢", @"🔥"];
    __weak typeof(self) weakSelf = self;
    for (NSString *emoji in emojis) {
        [sheet addAction:[UIAlertAction actionWithTitle:emoji style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            NSMutableDictionary *conv = [weakSelf conv];
            NSMutableArray *list = conv[@"messages"];
            for (NSUInteger i = 0; i < list.count; i++) {
                if (![STR(list[i][@"id"]) isEqualToString:mid]) { continue; }
                NSMutableArray *rs = [list[i][@"reactions"] isKindOfClass:[NSArray class]] ? [list[i][@"reactions"] mutableCopy] : [NSMutableArray array];
                [rs addObject:@{@"from": LGMeId(), @"emoji": emoji}];
                list[i][@"reactions"] = rs; break;
            }
            [[LGChatStore shared] save];
            [weakSelf reloadMessages];
            [LGAPI post:@"/react" body:@{@"id": mid, @"emoji": emoji} completion:^(NSDictionary *json, NSError *error) { }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)sendTapped {
    NSString *text = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { return; }
    self.input.text = @"";
    self.input.placeholder = @"发消息…";
    NSMutableDictionary *extra = [NSMutableDictionary dictionary];
    if (self.quoteMessage) { extra[@"quote"] = self.quoteMessage; }
    self.quoteMessage = nil;
    self.quoteBar.hidden = YES;
    [self sendContent:text type:@"text" extra:extra];
    [self layoutChrome];
}

- (void)clearQuoteTapped {
    self.quoteMessage = nil;
    self.quoteBar.hidden = YES;
    self.input.placeholder = @"发消息…";
    [self layoutChrome];
}

- (NSInteger)typingGid { return [[[self conv] objectForKey:@"gid"] integerValue]; }

- (void)startTypingDots {
    for (NSInteger i = 0; i < 3; i++) {
        UIView *dot = [self.typingBar viewWithTag:9810 + i];
        if (!dot || dot.layer.animationKeys.count) { continue; }
        CAKeyframeAnimation *bounce = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        bounce.values = @[@(-2.5), @1.0, @(-2.5)];
        bounce.keyTimes = @[@0.0, @0.5, @1.0];
        bounce.duration = 0.96;
        bounce.beginTime = CACurrentMediaTime() + i * 0.28;
        bounce.repeatCount = HUGE_VALF;
        bounce.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [dot.layer addAnimation:bounce forKey:@"bounce"];
        CAKeyframeAnimation *anim = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
        anim.values = @[@1.0, @0.4, @1.0];
        anim.keyTimes = @[@0.0, @0.5, @1.0];
        anim.duration = 0.96;
        anim.beginTime = bounce.beginTime;
        anim.repeatCount = HUGE_VALF;
        [dot.layer addAnimation:anim forKey:@"blink"];
    }
}

- (void)pollTyping {
    if ([self typingGid] <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/typing?gid=%ld", (long)[self typingGid]] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *list = [json[@"typing"] isKindOfClass:[NSArray class]] ? json[@"typing"] : @[];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!list.count) {
                self_.typingBar.hidden = YES;
                [self_ layoutChrome];
                return;
            }
            NSDictionary *first = [list.firstObject isKindOfClass:[NSDictionary class]] ? list.firstObject : nil;
            NSString *name = STR(first[@"name"]);
            if (!name.length) { name = @"有人"; }
            if (list.count > 1) { name = [NSString stringWithFormat:@"%@ 等 %lu 人 ", name, (unsigned long)list.count]; }
            else { name = [name stringByAppendingString:@" "]; }
            NSString *avatar = AbsoluteURL(STR(first[@"avatar"]));
            self_.typingAvatar.image = nil;
            if (avatar.length) {
                __weak UIImageView *weakAvatar = self_.typingAvatar;
                [LGMedia imageFor:avatar completion:^(UIImage *image) { if (image) { weakAvatar.image = image; } }];
            }
            self_.typingLabel.text = name;
            [self_ startTypingDots];
            BOOL wasHidden = self_.typingBar.hidden;
            self_.typingBar.hidden = NO;
            if (wasHidden) { [self_ layoutChrome]; }
        });
    }];
}

- (void)searchChatTapped {
    LGChatSearchViewController *page = [[LGChatSearchViewController alloc] init];
    page.convKey = self.convKey;
    page.messages = self.messages;
    [self.navigationController pushViewController:page animated:YES];
}

- (void)moreTapped {
    NSInteger gidValue = [[self conv][@"gid"] integerValue];
    if (gidValue > 0) {
        GroupInfoViewController *page = [[GroupInfoViewController alloc] initWithGid:gidValue];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    ChatSettingsViewController *page = [[ChatSettingsViewController alloc] initWithKey:self.convKey];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)checkGroupNotice {
    NSInteger gid = [[self conv][@"gid"] integerValue];
    if (gid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)gid]
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
        if (!group) { return; }
        LGGroupStore(gid, group);
        NSString *notice = STR(group[@"notice"]);
        self_.noticeBanner.hidden = !notice.length;
        self_.noticeBannerLabel.text = notice;
        [self_ layoutChrome];
        if (notice.length) {
            NSInteger ver = [group[@"notice_ver"] integerValue];
            NSDictionary *acks = [group[@"notice_acks"] isKindOfClass:[NSDictionary class]] ? group[@"notice_acks"] : @{};
            if ([acks[LGMeId()] integerValue] < ver) { [self_ ackGroupNotice:gid]; }
        }
    }];
}

- (void)ackGroupNotice:(NSInteger)gid {
    [LGAPI post:@"/group_notice_ack" body:@{@"gid": @(gid)} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)refreshPeerStatus {
    if (self.peerUid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%ld", (long)self.peerUid]
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (!user) { return; }
        NSDictionary *cached = [LGChatStore shared].people[[NSString stringWithFormat:@"%ld", (long)self_.peerUid]];
        BOOL online = [user[@"online"] boolValue] || [cached[@"online"] boolValue];
        self_.peerStatus.text = online ? @"● 在线" : @"○ 离线";
        self_.peerStatus.textColor = online ? [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0] : M3Variant();
    }];
}

- (void)callTapped { [self startCall:@"voice"]; }
- (void)videoCallTapped { [self startCall:@"video"]; }

- (void)startCall:(NSString *)kind {
    if (self.peerUid <= 0) { return; }
    NSString *name = [[LGChatStore shared] nameForConv:[self conv]];
    __weak typeof(self) weakSelf = self;
    void (^open)(void) = ^{
        CallViewController *call = [[CallViewController alloc] initWithPeer:weakSelf.peerUid name:name kind:kind room:@"" incoming:NO];
        call.modalPresentationStyle = UIModalPresentationFullScreen;
        [weakSelf presentViewController:call animated:YES completion:nil];
    };
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL grantedAudio) {
        if (!grantedAudio) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"没有麦克风权限，请到设置里允许"); });
            return;
        }
        if ([kind isEqualToString:@"video"]) {
            [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL grantedVideo) {
                if (!grantedVideo) {
                    dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"没有摄像头权限，请到设置里允许"); });
                    return;
                }
                dispatch_async(dispatch_get_main_queue(), open);
            }];
            return;
        }
        dispatch_async(dispatch_get_main_queue(), open);
    }];
}

- (void)imageTapped {
    /* 键盘先收起来，收键盘的动画别挡在弹相册前面 */
    if (self.input.isFirstResponder) { [self.input resignFirstResponder]; }
    if (@available(iOS 14.0, *)) {
        PHPickerConfiguration *config = [[PHPickerConfiguration alloc] init];
        config.selectionLimit = 9;
        if (@available(iOS 14.0, *)) {
            config.filter = [PHPickerFilter anyFilterMatchingSubfilters:@[[PHPickerFilter imagesFilter], [PHPickerFilter videosFilter]]];
        } else {
            config.filter = [PHPickerFilter imagesFilter];
        }
        PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
        return;
    }
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[LGPhotoPicker alloc] init]];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    LGPhotoPicker *picker = (LGPhotoPicker *)nav.topViewController;
    __weak typeof(self) weakSelf = self;
    picker.onPickMedia = ^(NSDictionary *media) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_ sendPickedMedia:media];
    };
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!results.count) { return; }
    /* 有的机型会把这个回调打两遍，重复的直接挡掉 */
    if (self.mediaPickBusy) { return; }
    self.mediaPickBusy = YES;
    __weak typeof(self) weakBusy = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        weakBusy.mediaPickBusy = NO;
    });
    __weak typeof(self) weakSelf = self;
    for (PHPickerResult *result in results) {
        NSItemProvider *provider = result.itemProvider;
        if ([provider hasItemConformingToTypeIdentifier:@"public.image"]) {
            [provider loadObjectOfClass:[UIImage class] completionHandler:^(id<NSItemProviderReading> object, NSError *error) {
                if (![object isKindOfClass:[UIImage class]]) { return; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (self_) { [self_ sendPickedMedia:@{@"kind": @"image", @"image": object}]; }
                });
            }];
            continue;
        }
        if ([provider hasItemConformingToTypeIdentifier:@"public.movie"]) {
            [provider loadFileRepresentationForTypeIdentifier:@"public.movie" completionHandler:^(NSURL *url, NSError *error) {
                if (!url || error) { return; }
                NSString *ext = url.pathExtension.lowercaseString;
                if (!ext.length) { ext = @"mp4"; }
                NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:
                                 [NSString stringWithFormat:@"lg-video-%@.%@", [[NSUUID UUID] UUIDString], ext]];
                [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
                if (![[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:tmp] error:nil]) { return; }
                NSData *data = [NSData dataWithContentsOfFile:tmp];
                if (!data.length) { return; }
                AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:tmp] options:nil];
                double duration = CMTimeGetSeconds(asset.duration);
                if (isnan(duration) || duration < 0) { duration = 0; }
                AVAssetImageGenerator *generator = [[AVAssetImageGenerator alloc] initWithAsset:asset];
                generator.appliesPreferredTrackTransform = YES;
                generator.maximumSize = CGSizeMake(720, 720);
                CGImageRef cg = [generator copyCGImageAtTime:CMTimeMakeWithSeconds(0.2, 600) actualTime:NULL error:nil];
                UIImage *poster = cg ? [UIImage imageWithCGImage:cg] : nil;
                if (cg) { CGImageRelease(cg); }
                NSString *mime = [ext isEqualToString:@"mov"] ? @"video/quicktime" : @"video/mp4";
                NSDictionary *media = @{@"kind": @"video", @"data": data, @"ext": ext,
                                        @"mime": mime, @"duration": @(duration)};
                if (poster) { media = [media mutableCopy]; ((NSMutableDictionary *)media)[@"poster"] = poster; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (self_) { [self_ sendPickedMedia:media]; }
                });
            }];
            continue;
        }
    }
}

- (void)sendPickedMedia:(NSDictionary *)media {
    NSString *kind = STR(media[@"kind"]);
    UIImage *signPoster = [media[@"poster"] isKindOfClass:[UIImage class]] ? media[@"poster"]
                        : ([media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil);
    NSString *signature = [NSString stringWithFormat:@"%@-%.0f-%.0f-%@", kind, signPoster.size.width,
                           signPoster.size.height, [[NSUUID UUID] UUIDString]];
    if (self.lastMediaSignature.length && [self.lastMediaSignature isEqualToString:signature]) { return; }
    self.lastMediaSignature = signature;
    /* 同一张图 1.5 秒内只发一次 */
    NSString *mediaKey = [NSString stringWithFormat:@"%p-%@", signPoster, kind];
    NSTimeInterval nowTs = [NSDate date].timeIntervalSince1970;
    if (self.lastMediaKey.length && [self.lastMediaKey isEqualToString:mediaKey] && nowTs - self.lastMediaSentAt < 1.5) { return; }
    self.lastMediaKey = mediaKey;
    self.lastMediaSentAt = nowTs;
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *local = [NSMutableDictionary dictionary];
    NSString *uuid = [[NSUUID UUID] UUIDString];
    local[@"id"] = [NSString stringWithFormat:@"local-%@", uuid];
    local[@"type"] = [kind isEqualToString:@"video"] ? @"video" : @"image";
    local[@"content"] = @"";
    local[@"from"] = @([LGMeId() integerValue]);
    local[@"to"] = conv[@"peer"] ?: @0;
    local[@"gid"] = conv[@"gid"] ?: @0;
    local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
    local[@"pending"] = @YES;
    local[@"uploading"] = @YES;
    local[@"upload_progress"] = @0;

    UIImage *poster = [media[@"poster"] isKindOfClass:[UIImage class]] ? media[@"poster"] : nil;
    if ([kind isEqualToString:@"video"]) {
        if (!poster) { poster = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil; }
        local[@"vdur"] = media[@"duration"] ?: @0;
        local[@"lastTextHint"] = @YES;
    } else {
        poster = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil;
    }
    NSString *posterPath = nil;
    if (poster) {
        posterPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
                      [NSString stringWithFormat:@"lg-upload-%@.jpg", uuid]];
        [UIImageJPEGRepresentation(poster, 0.85) writeToFile:posterPath atomically:YES];
        if (posterPath.length) { local[@"upload_path"] = posterPath; }
    }
    [(NSMutableArray *)conv[@"messages"] addObject:local];
    conv[@"lastTs"] = local[@"ts"];
    conv[@"lastText"] = [kind isEqualToString:@"video"] ? @"[视频]" : @"[图片]";
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];

    if (LGIsGuest()) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            local[@"uploading"] = @NO;
            local[@"pending"] = @NO;
            local[@"upload_progress"] = @1;
            if (posterPath.length) { local[@"local_media_path"] = posterPath; }
            [[LGChatStore shared] save];
            [self reloadMessages];
        });
        return;
    }

    __weak typeof(self) weakSelf = self;
    if ([kind isEqualToString:@"video"]) {
        NSData *data = [media[@"data"] isKindOfClass:[NSData class]] ? media[@"data"] : nil;
        if (!data.length) {
            local[@"uploading"] = @NO;
            local[@"pending"] = @NO;
            local[@"failed"] = @YES;
            local[@"metatext"] = @"视频读取失败";
            [self reloadMessages];
            return;
        }
        LGUploadHUD *hud = [LGUploadHUD showInView:self.view totalBytes:data.length];
        LGUploadFileProgress(data, [NSString stringWithFormat:@"video.%@", STR(media[@"ext"])],
                             STR(media[@"mime"]) ?: @"video/mp4", ^(double value) {
            local[@"upload_progress"] = @(value);
            [hud updateProgress:value];
            [weakSelf reloadMessages];
        }, ^(NSString *url) {
            local[@"uploading"] = @NO;
            [hud finishSuccess:url.length > 0 message:(url.length ? @"视频已上传，正在发送" : @"视频上传失败，请检查网络")];
            if (!url.length) {
                local[@"pending"] = @NO;
                local[@"failed"] = @YES;
                local[@"metatext"] = @"视频上传失败";
                [[LGChatStore shared] save];
                [weakSelf reloadMessages];
                return;
            }
            local[@"video"] = url;
            local[@"vdur"] = media[@"duration"] ?: @0;
            [weakSelf dispatchLocal:local];
        });
        return;
    }
    UIImage *image = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil;
    if (!image) { return; }
    LGUploadImageProgress(image, ^(double progress) {
        local[@"upload_progress"] = @(progress);
        [weakSelf reloadMessages];
    }, ^(NSString *url) {
        local[@"uploading"] = @NO;
        if (!url.length) {
            local[@"pending"] = @NO;
            local[@"failed"] = @YES;
            local[@"metatext"] = @"图片上传失败";
            [[LGChatStore shared] save];
            [weakSelf reloadMessages];
            return;
        }
        local[@"image"] = url;
        [weakSelf dispatchLocal:local];
    });
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (videoURL) {
            NSData *data = [NSData dataWithContentsOfURL:videoURL];
            LGToast(@"视频上传中…");
            LGUploadFile(data, @"video.mp4", @"video/mp4", ^(NSString *url) {
                [self_ sendContent:@"" type:@"video" extra:@{@"video": url}];
            });
            return;
        }
        if (!image) { return; }
        NSMutableDictionary *conv = [self_ conv];
        NSMutableDictionary *local = [NSMutableDictionary dictionary];
        NSString *uuid = [[NSUUID UUID] UUIDString];
        local[@"id"] = [NSString stringWithFormat:@"local-%@", uuid];
        local[@"type"] = @"image";
        local[@"content"] = @"";
        local[@"from"] = @([LGMeId() integerValue]);
        local[@"to"] = conv[@"peer"] ?: @0;
        local[@"gid"] = conv[@"gid"] ?: @0;
        local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
        local[@"pending"] = @YES;
        local[@"uploading"] = @YES;
        local[@"upload_progress"] = @0;
        NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
                          [NSString stringWithFormat:@"lg-upload-%@.jpg", uuid]];
        [UIImageJPEGRepresentation(image, 0.85) writeToFile:path atomically:YES];
        local[@"upload_path"] = path;
        [(NSMutableArray *)conv[@"messages"] addObject:local];
        conv[@"lastTs"] = local[@"ts"];
        conv[@"lastText"] = @"[图片]";
        [[LGChatStore shared] save];
        [self_ reloadMessages];
        [self_ scrollToBottomAnimated:YES];

        LGUploadImageProgress(image, ^(double progress) {
            local[@"upload_progress"] = @(progress);
            [self_ reloadMessages];
        }, ^(NSString *url) {
            local[@"uploading"] = @NO;
            if (!url.length) {
                local[@"pending"] = @NO;
                local[@"failed"] = @YES;
                local[@"metatext"] = @"图片上传失败";
                [[LGChatStore shared] save];
                [self_ reloadMessages];
                return;
            }
            local[@"image"] = url;
            [self_ dispatchLocal:local];
        });
    }];
}

- (void)dispatchLocal:(NSMutableDictionary *)local {
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = STR(local[@"type"]);
    body[@"content"] = STR(local[@"content"]);
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    for (NSString *key in @[@"image", @"video", @"audio", @"sid", @"sticker_sid", @"sticker_type", @"sticker_url", @"card", @"file"]) {
        if (local[key]) { body[key] = local[key]; }
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            local[@"pending"] = @NO;
            if (error || [json[@"ok"] isEqual:@NO]) {
                local[@"failed"] = @YES;
                local[@"metatext"] = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发送失败");
            } else {
                NSString *sid = STR(json[@"id"]);
                if (sid.length) { local[@"id"] = sid; }
            }
            [[LGChatStore shared] save];
            if (self_) { [self_ reloadMessages]; [self_ scrollToBottomAnimated:YES]; }
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)videoTapped {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (UIButton *)cardButtonView {
    return (UIButton *)[self.view viewWithTag:9100];
}

/* 正文里还留着的 @名字 才算有效，退格删掉的自动丢弃 */
- (NSArray *)aliveMentions:(NSString *)content {
    if (!self.mentionUIDs.count) { return @[]; }
    NSMutableArray *out = [NSMutableArray array];
    NSInteger gidValue = [[[self conv] objectForKey:@"gid"] integerValue];
    NSDictionary *group = LGGroupCached(gidValue);
    NSArray *members = [group[@"members"] isKindOfClass:[NSArray class]] ? group[@"members"] : @[];
    for (NSString *uid in self.mentionUIDs) {
        for (NSDictionary *member in members) {
            if (![STR(member[@"id"]) isEqualToString:uid]) { continue; }
            NSString *name = STR(member[@"name"]);
            if (name.length && [content containsString:[NSString stringWithFormat:@"@%@", name]]) { [out addObject:uid]; }
            break;
        }
    }
    return out;
}

/* 正文里的 @昵称 上主色，其余保持原色 */
- (NSAttributedString *)mentionStyledText:(NSString *)text mine:(BOOL)mine {
    UIFont *font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    UIColor *base = mine ? M3OnSurface() : M3OnSurface();
    NSMutableAttributedString *out = [[NSMutableAttributedString alloc] initWithString:(text ?: @"") attributes:@{NSFontAttributeName: font, NSForegroundColorAttributeName: base}];
    if (![text containsString:@"@"]) { return out; }
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"@[^\\s@]+" options:0 error:nil];
    NSString *me = STR([LGSession user][@"name"]);
    for (NSTextCheckingResult *m in [regex matchesInString:text options:0 range:NSMakeRange(0, text.length)]) {
        NSString *token = [text substringWithRange:m.range];
        BOOL atMe = me.length && [token isEqualToString:[NSString stringWithFormat:@"@%@", me]];
        [out addAttribute:NSForegroundColorAttributeName value:M3Primary() range:m.range];
        [out addAttribute:NSFontAttributeName value:[UIFont systemFontOfSize:15 weight:(atMe ? UIFontWeightBold : UIFontWeightSemibold)] range:m.range];
    }
    return out;
}

- (void)pickMention {
    self.mentionPicking = YES;
    NSInteger gidValue = [[[self conv] objectForKey:@"gid"] integerValue];
    NSDictionary *group = LGGroupCached(gidValue);
    NSArray *members = [group[@"members"] isKindOfClass:[NSArray class]] ? group[@"members"] : @[];
    if (!members.count) {
        self.mentionPicking = NO;
        LGGroupPrefetch(gidValue);
        LGToast(@"成员列表加载中，稍后再试");
        return;
    }
    __weak typeof(self) weakSelf = self;
    LGMentionPickerViewController *picker = [[LGMentionPickerViewController alloc] init];
    picker.members = members;
    picker.onPick = ^(NSDictionary *member) {
        weakSelf.mentionPicking = NO;
        [weakSelf insertMention:STR(member[@"name"]) uid:STR(member[@"id"])];
    };
    picker.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [self presentViewController:picker animated:NO completion:nil];
}

- (void)insertMention:(NSString *)name uid:(NSString *)uid {
    self.mentionPicking = NO;
    NSString *text = self.input.text ?: @"";
    if ([text hasSuffix:@"@"]) { text = [text substringToIndex:text.length - 1]; }
    if (text.length && ![text hasSuffix:@" "]) { text = [text stringByAppendingString:@" "]; }
    self.input.text = [text stringByAppendingFormat:@"@%@ ", name];
    if (uid.length && ![self.mentionUIDs containsObject:uid]) { [self.mentionUIDs addObject:uid]; }
    [self.input becomeFirstResponder];
    [self updateSendState];
}

- (void)hideKeyboardTapped {
    [self.view endEditing:YES];
}

- (void)buildAttachMenu {
    NSArray *items = @[@"表情", @"相册", @"语音", @"名片", @"文件"];
    NSArray *symbols = @[@"face.smiling", @"photo", @"mic", @"person.crop.rectangle", @"doc"];
    CGFloat rowH = 44;
    UIView *menu = [[UIView alloc] initWithFrame:CGRectZero];
    menu.tag = 9500;
    menu.backgroundColor = M3High();
    menu.layer.cornerRadius = 15;
    menu.layer.cornerCurve = kCACornerCurveContinuous;
    menu.layer.shadowColor = [UIColor blackColor].CGColor;
    menu.layer.shadowOpacity = 0.18;
    menu.layer.shadowRadius = 18;
    menu.layer.shadowOffset = CGSizeMake(0, 8);
    menu.hidden = YES;
    for (NSInteger i = 0; i < items.count; i++) {
        UIControl *row = [[UIControl alloc] initWithFrame:CGRectMake(0, i * rowH, 178, rowH)];
        row.tag = 9520 + i;
        [row addTarget:self action:@selector(attachRowTapped:) forControlEvents:UIControlEventTouchUpInside];
        UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(14, 14, 16, 16)];
        icon.image = LGIconImage(symbols[i], 15);
        icon.tintColor = M3Primary();
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [row addSubview:icon];
        UILabel *label = LBL(CGRectMake(45, 0, 178 - 55, rowH), items[i], 14, UIFontWeightMedium, M3OnSurface());
        [row addSubview:label];
        if (i < items.count - 1) {
            UIView *line = [[UIView alloc] initWithFrame:CGRectMake(45, rowH - 0.5, 178 - 45, 0.5)];
            line.backgroundColor = [M3Variant() colorWithAlphaComponent:0.18];
            [row addSubview:line];
        }
        [menu addSubview:row];
    }
    menu.frame = CGRectMake(12, 0, 178, rowH * items.count);
    [self.view addSubview:menu];
    self.attachMenu = menu;
}

- (void)attachRowTapped:(UIControl *)sender {
    NSInteger index = sender.tag - 9520;
    [self closeAttachMenu];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (index == 0) { [weakSelf stickerTapped]; }
        else if (index == 1) { [weakSelf imageTapped]; }
        else if (index == 2) { [weakSelf voiceModeTapped]; }
        else if (index == 3) { [weakSelf cardTapped]; }
        else { [weakSelf fileTapped:nil]; }
    });
}

- (void)closeAttachMenu {
    self.attachMenu.hidden = YES;
}

- (void)updateSendState {
    BOOL can = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length > 0;
    self.sendButton.alpha = can ? 1.0 : 0.45;
    self.sendButton.enabled = can;
}

- (void)attachTapped {
    if (!self.attachMenu.hidden) { [self closeAttachMenu]; return; }
    [self.view endEditing:YES];
    self.attachMenu.hidden = NO;
    [self.view bringSubviewToFront:self.attachMenu];
    [self layoutChrome];
    self.attachMenu.alpha = 0.0;
    self.attachMenu.transform = CGAffineTransformConcat(CGAffineTransformMakeTranslation(0, 18), CGAffineTransformMakeScale(0.94, 0.94));
    [UIView animateWithDuration:0.34 delay:0 usingSpringWithDamping:0.78 initialSpringVelocity:0.6
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.attachMenu.alpha = 1.0;
        self.attachMenu.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)_unusedAttachTapped {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"表情" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf stickerTapped]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"相册" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf imageTapped]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"名片" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf cardTapped]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"语音" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf voiceModeTapped]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.attachButton;
    sheet.popoverPresentationController.sourceRect = self.attachButton.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)fileTapped:(id)sender {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[@"public.item"]
                                                                                                 inMode:UIDocumentPickerModeImport];
    LGFilePickHelper *helper = [[LGFilePickHelper alloc] init];
    gFilePickHelper = helper;
    __weak typeof(self) weakSelf = self;
    helper.onPick = ^(NSURL *url) { [weakSelf sendFileAtURL:url]; };
    picker.delegate = helper;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)sendFileAtURL:(NSURL *)url {
    if (!url) { return; }
    [url startAccessingSecurityScopedResource];
    /* 先看大小再读，GB 级文件直接整块读进内存会当场炸掉 */
    NSNumber *bytes = nil;
    [url getResourceValue:&bytes forKey:NSURLFileSizeKey error:nil];
    unsigned long long fileSize = bytes.unsignedLongLongValue;
    if (fileSize > 100ULL * 1024 * 1024) {
        [url stopAccessingSecurityScopedResource];
        LGToast([NSString stringWithFormat:@"文件 %.1f MB，超过 100MB 上限", fileSize / 1048576.0]);
        return;
    }
    NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil];
    [url stopAccessingSecurityScopedResource];
    if (!data.length) { LGToast(@"文件读取失败"); return; }
    if (data.length > 100 * 1024 * 1024) { LGToast(@"文件不能超过 100MB"); return; }
    NSString *name = url.lastPathComponent.length ? url.lastPathComponent : @"file";
    NSString *ext = name.pathExtension.lowercaseString;
    NSDictionary *mimes = @{@"pdf": @"application/pdf", @"zip": @"application/zip", @"rar": @"application/vnd.rar",
                            @"txt": @"text/plain", @"md": @"text/markdown", @"json": @"application/json",
                            @"doc": @"application/msword", @"xls": @"application/vnd.ms-excel",
                            @"ppt": @"application/vnd.ms-powerpoint",
                            @"docx": @"application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                            @"xlsx": @"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                            @"pptx": @"application/vnd.openxmlformats-officedocument.presentationml.presentation",
                            @"apk": @"application/vnd.android.package-archive"};
    NSString *mime = mimes[ext] ?: @"application/octet-stream";
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *local = [NSMutableDictionary dictionary];
    NSString *uuid = [[NSUUID UUID] UUIDString];
    local[@"id"] = [NSString stringWithFormat:@"local-%@", uuid];
    local[@"type"] = @"file";
    local[@"content"] = [NSString stringWithFormat:@"[文件] %@", name];
    local[@"from"] = @([LGMeId() integerValue]);
    local[@"to"] = conv[@"peer"] ?: @0;
    local[@"gid"] = conv[@"gid"] ?: @0;
    local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
    local[@"pending"] = @YES;
    local[@"uploading"] = @YES;
    local[@"upload_progress"] = @0;
    local[@"file"] = @{@"name": name, @"size": @(data.length), @"mime": mime, @"url": @""};
    [(NSMutableArray *)conv[@"messages"] addObject:local];
    conv[@"lastTs"] = local[@"ts"];
    conv[@"lastText"] = [NSString stringWithFormat:@"[文件] %@", name];
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];

    __weak typeof(self) weakSelf = self;
    LGUploadFileProgress(data, name, mime, ^(double value) {
        local[@"upload_progress"] = @(value);
        [weakSelf reloadMessages];
    }, ^(NSString *u) {
        local[@"uploading"] = @NO;
        if (!u.length) {
            local[@"pending"] = @NO;
            local[@"failed"] = @YES;
            local[@"metatext"] = @"文件上传失败";
            [[LGChatStore shared] save];
            [weakSelf reloadMessages];
            return;
        }
        local[@"file"] = @{@"url": u, @"name": name, @"size": @(data.length), @"mime": mime};
        [weakSelf dispatchLocal:local];
    });
}

- (void)cardTapped {
    /* 整页选择器：群聊和好友分组，带搜索，点一行就发到当前会话 */
    LGContactCardPickerViewController *picker = [[LGContactCardPickerViewController alloc] init];
    picker.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    picker.onPick = ^(NSDictionary *card) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_ sendCard:card];
    };
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)pickCardFriend {
    NSArray *people = [[[LGChatStore shared].people allValues] sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [STR(a[@"name"]) compare:STR(b[@"name"])];
    }];
    UIAlertController *list = [UIAlertController alertControllerWithTitle:@"选好友名片" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (NSDictionary *p in people) {
        NSString *name = LGRemarkGet([STR(p[@"id"]) integerValue]) ?: STR(p[@"name"]);
        if (!name.length) { continue; }
        [list addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            NSDictionary *card = @{@"kind": @"user", @"id": p[@"id"] ?: @0, @"name": name,
                                   @"avatar": AbsoluteURL(p[@"avatar"]) ?: @"",
                                   @"desc": STR(p[@"signature"])};
            [weakSelf sendCard:card];
        }]];
    }
    [list addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    if (!list.actions.count) { LGToast(@"还没有好友"); return; }
    list.popoverPresentationController.sourceView = [self cardButtonView];
    list.popoverPresentationController.sourceRect = [self cardButtonView].bounds;
    [self presentViewController:list animated:YES completion:nil];
}

- (void)pickCardGroup {
    NSArray *groups = [[[LGChatStore shared].groups allValues] sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [STR(a[@"name"]) compare:STR(b[@"name"])];
    }];
    UIAlertController *list = [UIAlertController alertControllerWithTitle:@"选群名片" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (NSDictionary *g in groups) {
        if ([STR(g[@"id"]) integerValue] == 114514) { continue; }
        NSString *name = STR(g[@"name"]);
        if (!name.length) { continue; }
        [list addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            NSDictionary *card = @{@"kind": @"group", @"id": g[@"id"] ?: @0, @"name": name,
                                   @"avatar": AbsoluteURL(g[@"avatar"]) ?: @"",
                                   @"desc": [NSString stringWithFormat:@"%@ 人", STR(g[@"member_count"] ?: g[@"members"] ?: @"0")]};
            [weakSelf sendCard:card];
        }]];
    }
    [list addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    if (!list.actions.count) { LGToast(@"还没有群"); return; }
    list.popoverPresentationController.sourceView = [self cardButtonView];
    list.popoverPresentationController.sourceRect = [self cardButtonView].bounds;
    [self presentViewController:list animated:YES completion:nil];
}

- (void)sendCard:(NSDictionary *)card {
    /* 已经在某个会话里，直接发到这里，不再问发给谁 */
    if (!card) { return; }
    [self sendContent:[NSString stringWithFormat:@"[名片] %@", STR(card[@"name"])]
                 type:@"card"
                extra:@{@"card": card}];
}

- (void)voiceModeTapped {
    self.voiceMode = !self.voiceMode;
    [self.view endEditing:YES];
    if (self.voiceMode) {
        self.trayOpen = NO;
        self.stickerTray.hidden = YES;
    }
    [self applyVoiceModeUI];
    UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
}

- (void)applyVoiceModeUI {
    BOOL v = self.voiceMode;
    self.stickerButton.hidden = v;
    self.imageButton.hidden = v;
    self.input.hidden = v;
    self.sendButton.hidden = v;
    self.voiceToggleButton.hidden = v;
    self.voiceBar.hidden = !v;
    self.voiceToggleButton.backgroundColor = v ? M3PrimaryContainer() : [UIColor clearColor];
    self.voiceToggleButton.tintColor = M3Primary();
    [UIView animateWithDuration:0.2 animations:^{ [self layoutChrome]; } completion:^(BOOL finished) {
        /* 切回来时再强制排一次，避免残留上一套输入栏 */
        [self.view setNeedsLayout];
        [self.view layoutIfNeeded];
        [self.input setNeedsDisplay];
    }];
}

- (void)resetComposerToText {
    self.voiceMode = NO;
    self.voiceBar.hidden = YES;
    self.voiceBar.alpha = 1;
    self.attachButton.hidden = NO;
    self.stickerButton.hidden = NO;
    self.imageButton.hidden = NO;
    self.voiceToggleButton.hidden = NO;
    self.input.hidden = NO;
    self.input.alpha = 1;
    self.sendButton.hidden = NO;
    self.voiceToggleButton.backgroundColor = [UIColor clearColor];
    self.voiceToggleButton.tintColor = M3Primary();
    BOOL kb = self.keyboardOverlap > 1 || self.input.isFirstResponder;
    self.keyboardButton.hidden = !kb;
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
    [self layoutChrome];
}

- (void)voiceCloseTapped {
    if (self.recordTimer) {
        [self.recordTimer invalidate];
        self.recordTimer = nil;
    }
    if (self.recordHUD.hidden == NO) {
        [[LGRecorder shared] cancel];
        self.recordHUD.hidden = YES;
    }
    self.voiceCancelPending = NO;
    [self resetComposerToText];
    /* 再排一次，避免残留上一套输入栏 */
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self layoutChrome];
    });
}

- (void)showRecordHUD {
    if (!self.recordHUD) {
        CGFloat w = self.view.bounds.size.width;
        UIView *hud = [[UIView alloc] initWithFrame:CGRectMake((w - 190) / 2, self.view.bounds.size.height * 0.28, 190, 96)];
        hud.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.72];
        hud.layer.cornerRadius = 18;
        hud.layer.cornerCurve = kCACornerCurveContinuous;
        UIImageView *mic = [[UIImageView alloc] initWithFrame:CGRectMake(85, 12, 20, 20)];
        mic.image = LGIconImage(@"mic.fill", 18);
        mic.tintColor = [UIColor whiteColor];
        [hud addSubview:mic];
        UILabel *time = LBL(CGRectMake(0, 34, 190, 24), @"0.0″", 17, UIFontWeightSemibold, [UIColor whiteColor]);
        time.textAlignment = NSTextAlignmentCenter;
        time.tag = 9201;
        [hud addSubview:time];
        UILabel *tip = LBL(CGRectMake(0, 62, 190, 20), @"松手发送 · 上滑取消", 11, UIFontWeightRegular,
                           [[UIColor whiteColor] colorWithAlphaComponent:0.72]);
        tip.textAlignment = NSTextAlignmentCenter;
        tip.tag = 9202;
        [hud addSubview:tip];
        self.recordHUD = hud;
        self.recordLabel = time;
        [self.view addSubview:hud];
    }
    self.recordHUD.hidden = NO;
    self.recordLabel.text = @"0.0″";
    [(UILabel *)[self.recordHUD viewWithTag:9202] setText:@"松手发送 · 上滑取消"];
}

- (void)voiceHold:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        self.voiceCancelPending = NO;
        if (![[LGRecorder shared] start]) { return; }
        [self showRecordHUD];
        self.recordTimer = [NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
            [self.recordLabel setText:[NSString stringWithFormat:@"%.1f″", [[LGRecorder shared] currentSeconds]]];
        }];
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        CGPoint point = [gesture locationInView:(gesture.view ?: self.voiceHoldButton)];
        BOOL cancelling = point.y < -40;
        if (cancelling != self.voiceCancelPending) {
            self.voiceCancelPending = cancelling;
            [(UILabel *)[self.recordHUD viewWithTag:9202] setText:cancelling ? @"松开取消" : @"松手发送 · 上滑取消"];
            self.recordHUD.backgroundColor = cancelling
                ? [[UIColor colorWithRed:0.72 green:0.16 blue:0.20 alpha:1.0] colorWithAlphaComponent:0.85]
                : [[UIColor blackColor] colorWithAlphaComponent:0.72];
        }
    } else if (gesture.state == UIGestureRecognizerStateEnded ||
               gesture.state == UIGestureRecognizerStateCancelled ||
               gesture.state == UIGestureRecognizerStateFailed) {
        [self.recordTimer invalidate];
        self.recordTimer = nil;
        self.recordHUD.hidden = YES;
        if (self.voiceCancelPending || gesture.state == UIGestureRecognizerStateCancelled) {
            [[LGRecorder shared] cancel];
            self.voiceCancelPending = NO;
            return;
        }
        double duration = 0;
        NSData *data = [[LGRecorder shared] stopWithDuration:&duration];
        if (duration < 1.0) {
            LGToast(@"说话时间太短");
            return;
        }
        if (!data.length) { LGToast(@"录音为空"); return; }
        if (LGIsGuest()) {
            NSString *dir = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
            NSString *name = [NSString stringWithFormat:@"/lg_voice_%@.m4a", [[NSUUID UUID] UUIDString]];
            NSString *path = [dir stringByAppendingString:name];
            [data writeToFile:path atomically:YES];
            NSDictionary *audio = @{@"duration": @(round(duration)), @"local_path": path, @"preview": @YES};
            [self sendContent:@"" type:@"audio" extra:@{@"audio": audio}];
            return;
        }
        __weak typeof(self) weakSelf = self;
        LGToast(@"语音上传中…");
        LGUploadFile(data, @"voice.m4a", @"audio/m4a", ^(NSString *url) {
            typeof(self) self_ = weakSelf;
            if (!self_ || !url.length) { LGToast(@"语音上传失败"); return; }
            NSDictionary *audio = @{@"url": url, @"size": @(data.length), @"duration": @(round(duration)), @"mime": @"audio/m4a"};
            [self_ sendContent:@"" type:@"audio" extra:@{@"audio": audio}];
        });
    }
}

- (void)stickerTapped {
    self.trayOpen = !self.trayOpen;
    self.stickerTray.hidden = !self.trayOpen;
    if (self.trayOpen) {
        [self.view endEditing:YES];
        self.stickerButton.tintColor = M3Primary();
        [self.stickerTray reload];
    }
    [UIView animateWithDuration:0.24 animations:^{ [self layoutChrome]; }];
}

- (void)appendPreviewMessageWithContent:(NSString *)content type:(NSString *)type extra:(NSDictionary *)extra {
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *messages = conv[@"messages"];
    if (![messages isKindOfClass:[NSMutableArray class]]) {
        messages = [NSMutableArray array];
        conv[@"messages"] = messages;
    }
    NSString *text = content.length ? content : (STR(extra[@"sticker_emoji"]).length ? STR(extra[@"sticker_emoji"]) : @"");
    if ([type isEqualToString:@"audio"]) { text = @""; }
    NSString *localType = ([type isEqualToString:@"sticker"] && !STR(extra[@"sticker_url"]).length) ? @"text" : (type.length ? type : @"text");
    NSMutableDictionary *previewMessage = [@{
        @"id": [NSString stringWithFormat:@"preview-%lu", (unsigned long)(messages.count + 100)],
        @"type": localType,
        @"content": text,
        @"ts": @([[NSDate date] timeIntervalSince1970]),
        @"mine": @YES,
        @"from": @"me",
        @"preview": @YES
    } mutableCopy];
    if ([extra isKindOfClass:[NSDictionary class]]) {
        for (NSString *key in extra) {
            if ([key isEqualToString:@"audio"] || [key isEqualToString:@"sticker_url"] || [key isEqualToString:@"sticker_sid"]) {
                previewMessage[key] = extra[key];
            }
        }
    }
    [messages addObject:previewMessage];
    conv[@"lastText"] = LGPreviewText(previewMessage);
    conv[@"lastTs"] = @([[NSDate date] timeIntervalSince1970]);
    conv[@"preview"] = @YES;
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];
}

- (void)sendContent:(NSString *)content type:(NSString *)type extra:(NSDictionary *)extra {
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *targets = [NSMutableArray array];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) {
        NSArray *mems = LGGroupCached([STR(conv[@"gid"]) integerValue])[@"members"];
        if ([mems isKindOfClass:[NSArray class]]) {
            for (id one in mems) {
                if ([one isKindOfClass:[NSDictionary class]]) {
                    NSInteger uid = [STR([one objectForKey:@"id"]) integerValue];
                    if (uid > 0 && ![targets containsObject:@(uid)]) { [targets addObject:@(uid)]; }
                }
            }
        }
    } else {
        NSInteger peer = [STR(conv[@"peer"]) integerValue];
        if (peer > 0) { [targets addObject:@(peer)]; }
    }
    /* 自己也塞进去：换机后还能解开自己发出去的历史 */
    NSInteger meUid = [STR(LGMeId()) integerValue];
    if (meUid > 0 && ![targets containsObject:@(meUid)]) { [targets addObject:@(meUid)]; }
    NSDictionary *q = [extra[@"quote"] isKindOfClass:[NSDictionary class]] ? extra[@"quote"] : nil;
    NSString *plain = content ?: @"";
    __weak typeof(self) weakSelf = self;
    LGE2EEnsurePubkeys(targets, ^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSString *sealed = targets.count ? LGE2ESeal(plain, STR(q[@"name"]), STR(q[@"text"]), targets) : nil;
        NSMutableDictionary *sendExtra = extra ? [extra mutableCopy] : [NSMutableDictionary dictionary];
        /* 引用正文不再剥掉：剥了对方和自己重进会话都会变成空白 */
        (void)sealed;
        [self_ deliverContent:plain sealed:sealed type:type extra:sendExtra displayExtra:extra];
    });
}

- (void)deliverContent:(NSString *)content sealed:(NSString *)sealed type:(NSString *)type
                 extra:(NSDictionary *)extra displayExtra:(NSDictionary *)displayExtra {
    if (self.selfGroupMuted) {
        LGToast(@"群已开启全局禁言，暂时不能发言");
        return;
    }
    if (LGIsGuest()) {
        if (![self.convKey isEqualToString:kLGPreviewKey]) {
            LGToast(@"游客模式：登录账号后才能发送消息");
            return;
        }
        [self appendPreviewMessageWithContent:content type:type extra:extra];
        return;
    }
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    if (self.mentionUIDs.count && [STR(conv[@"type"]) isEqualToString:@"g"]) {
        body[@"mentions"] = [self aliveMentions:content];
    }
    body[@"type"] = type;
    body[@"content"] = sealed.length ? sealed : (content ?: @"");
    body[@"random_id"] = [[NSUUID UUID] UUIDString];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    [body addEntriesFromDictionary:extra];

    NSMutableDictionary *local = [body mutableCopy];
    local[@"content"] = content ?: @"";
    NSDictionary *displayQuote = LGQuoteDict(displayExtra[@"quote"]);
    if (displayQuote) { local[@"quote"] = displayQuote; }
    local[@"id"] = [NSString stringWithFormat:@"local-%@", [[NSUUID UUID] UUIDString]];
    local[@"from"] = @([LGMeId() integerValue]);
    local[@"to"] = conv[@"peer"] ?: @0;
    local[@"gid"] = conv[@"gid"] ?: @0;
    local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
    local[@"pending"] = @YES;
    [(NSMutableArray *)conv[@"messages"] addObject:local];
    conv[@"lastTs"] = local[@"ts"];
    conv[@"lastText"] = LGPreviewText(local);
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];

    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSMutableDictionary *conv2 = [self_ conv];
            NSString *localId = local[@"id"];
            for (NSMutableDictionary *message in conv2[@"messages"]) {
                if (![STR(message[@"id"]) isEqualToString:localId]) { continue; }
                if (error || [json[@"ok"] isEqual:@NO]) {
                    message[@"pending"] = @NO;
                    message[@"failed"] = @YES;
                    NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                    BOOL timeout = [reason rangeOfString:@"超时"].location != NSNotFound;
                    message[@"metatext"] = timeout ? @"发送超时，可能已送达，点一下重发" : (reason.length ? reason : @"发送失败，点一下重发");
                    [self_ handleGroupDeniedReason:reason];
                } else {
                    message[@"pending"] = @NO;
                    NSString *sid = STR(json[@"id"]);
                    if (sid.length) { message[@"id"] = sid; }
                }
                break;
            }
            [[LGChatStore shared] save];
            [self_ reloadMessages];
            [self_ scrollToBottomAnimated:YES];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.messages.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *message = self.messages[indexPath.row];
    BOOL header = [self showsHeaderAt:indexPath.row];
    return [ChatViewController heightForMessage:message width:tableView.bounds.size.width group:[self isGroup] header:header];
}

/* 渲染用的最终富文本：折叠、省略号、“展开/收起”行，一处生成、两处共用 */



+ (CGFloat)heightForMessage:(NSDictionary *)message width:(CGFloat)width group:(BOOL)group header:(BOOL)header {
    static NSMutableDictionary *heightCache = nil;
    static dispatch_once_t hOnce;
    dispatch_once(&hOnce, ^{ heightCache = [NSMutableDictionary dictionary]; });
    NSString *cacheKey = [NSString stringWithFormat:@"%@|%.0f|%d|%d|%d|%lu",
                          STR(message[@"id"]), width, header ? 1 : 0, group ? 1 : 0,
                          [message[@"_lgExpanded"] boolValue] ? 1 : 0,
                          (unsigned long)[STR(message[@"content"]) hash]];
    NSNumber *hit = heightCache[cacheKey];
    if (hit) { return hit.doubleValue; }
    CGFloat h = [self heightForMessageUncached:message width:width group:group header:header];
    if (heightCache.count > 600) { [heightCache removeAllObjects]; }
    heightCache[cacheKey] = @(h);
    return h;
}

+ (CGFloat)heightForMessageUncached:(NSDictionary *)message width:(CGFloat)width group:(BOOL)group header:(BOOL)header {
    NSString *type = STR(message[@"type"]);
    CGFloat top = header ? 30 : 10;
    if ([message[@"recalled"] boolValue]) { return header ? 60 : 50; }
    if (LGTranslateIsTranslating(STR(message[@"id"]))) { return header ? 64 : 54; }
    NSArray *reactions = [message[@"reactions"] isKindOfClass:[NSArray class]] ? message[@"reactions"] : @[];
    CGFloat extra = reactions.count ? 22 : 0;
    NSDictionary *quoteObj0 = LGQuoteDict(message[@"quote"]);
    CGFloat quoteH = quoteObj0 ? 32 : 0;
    if ([type isEqualToString:@"more"]) { return 46; }
    if ([type isEqualToString:@"dice"]) { return 126 + extra + quoteH; }
    if ([type isEqualToString:@"sticker"]) { return 126 + extra + quoteH; }
    if ([type isEqualToString:@"image"] || [type isEqualToString:@"video"]) { return 176 + extra + quoteH; }
    if ([type isEqualToString:@"card"]) {
        NSDictionary *c0 = [message[@"card"] isKindOfClass:[NSDictionary class]] ? message[@"card"] : nil;
        return (STR(c0[@"desc"]).length ? 121 : 105) + extra + quoteH + top + 16;
    }
    NSAttributedString *attr = LGChatText(message, NO);
    CGFloat maxWidth = MIN(280, width - 112);
    CGRect rect = [attr boundingRectWithSize:CGSizeMake(maxWidth - 26, CGFLOAT_MAX)
                                     options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                                     context:nil];
    return MAX(52, top + ceil(rect.size.height) + 18 + 22 + quoteH);
}

/* 同一个人连续发言（5 分钟内）只在第一条显示头像和名字 */
- (BOOL)showsHeaderAt:(NSInteger)row {
    if (row <= 0 || row >= (NSInteger)self.messages.count) { return YES; }
    NSDictionary *cur = self.messages[row];
    NSDictionary *prev = self.messages[row - 1];
    if (![STR(cur[@"from"]) isEqualToString:STR(prev[@"from"])]) { return YES; }
    NSString *curRole = STR(cur[@"from_role"]);
    if (!curRole.length) {
        NSInteger gidValue = [[[self conv] objectForKey:@"gid"] integerValue];
        if (STR(LGGroupCached(gidValue)[@"owner"]).length && [STR(LGGroupCached(gidValue)[@"owner"]) isEqualToString:STR(cur[@"from"])]) { curRole = @"owner"; }
    }
    /* 同一个人连续发多条只亮第一条，群主也不额外重复 */
    double dt = [cur[@"ts"] doubleValue] - [prev[@"ts"] doubleValue];
    return !(dt >= 0 && dt < 300);
}

- (BOOL)isGroup {
    return [STR([self conv][@"type"]) isEqualToString:@"g"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    ChatCell *cell = [tableView dequeueReusableCellWithIdentifier:@"msg"];
    if (!cell) { cell = [[ChatCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"msg"]; }
    NSDictionary *message = self.messages[indexPath.row];
    NSString *type = STR(message[@"type"]);
    if ([type isEqualToString:@"more"]) {
        cell.bubble.hidden = YES;
        cell.textLabel2.hidden = YES;
        cell.avatarView.hidden = YES;
        UILabel *more = [cell.contentView viewWithTag:8899];
        if (!more) {
            more = LBL(CGRectMake(0, 8, tableView.bounds.size.width, 30), @"", 12.5, UIFontWeightMedium, M3Variant());
            more.tag = 8899;
            more.textAlignment = NSTextAlignmentCenter;
            more.userInteractionEnabled = YES;
            [more addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(loadEarlierTapped)]];
            [cell.contentView addSubview:more];
        }
        more.hidden = NO;
        more.frame = CGRectMake(0, 8, tableView.bounds.size.width, 30);
        more.text = [NSString stringWithFormat:@"查看更早消息（还有 %@ 条）", message[@"hidden_count"] ?: @0];
        return cell;
    }
    [[cell.contentView viewWithTag:8899] removeFromSuperview];
    /* 已读头像行每次复用先清空，各分支自己决定是否重建 */
    [cell.readBar.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    cell.readBar.hidden = YES;
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    BOOL grouped = [self isGroup];
    CGFloat width = tableView.bounds.size.width;
    NSString *origText = STR(message[@"content"]);
    if (!origText.length) { origText = LGPreviewText(message); }
    BOOL lgLongText = LGTextIsLong(origText);
    BOOL lgExpandedText = [message[@"_lgExpanded"] boolValue];
    /* 这里必须和 heightForMessage 用同一份文本，否则气泡会按全文撑到几千像素 */
    NSString *text = (lgLongText && !lgExpandedText) ? LGFoldText(origText) : origText;
    cell.bubble.hidden = NO;
    [[cell.contentView viewWithTag:7600] setHidden:YES];
    cell.textLabel2.hidden = NO;
    cell.cardAvatar.hidden = YES;
    cell.cardInitial.hidden = YES;
    cell.cardAvatar.image = nil;
    for (NSInteger tag = 8850; tag <= 8858; tag++) { [[cell.contentView viewWithTag:tag] setHidden:YES]; }
    [cell.contentView viewWithTag:8870].hidden = YES;
    cell.bubble.layer.borderWidth = 0;
    cell.bubble.layer.cornerRadius = 16;
    cell.textLabel2.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    cell.textLabel2.numberOfLines = 0;
    cell.textLabel2.textAlignment = NSTextAlignmentLeft;
    cell.reactionLabel.hidden = YES;
    cell.quoteView.hidden = YES;
    cell.replyBar.hidden = YES;
    cell.mediaView.hidden = YES;
    cell.mediaView.image = nil;
    cell.avatarView.hidden = mine;
    NSString *senderRole = STR(message[@"from_role"]);
    /* 站长（UID 1）：不管什么角色都挂「站长」 */
    BOOL webmasterSender = [STR(message[@"from"]) isEqualToString:@"1"];
    BOOL ownerSender = [senderRole isEqualToString:@"owner"];
    if (!mine && grouped && !ownerSender) {
        NSInteger gidValue = [[[self conv] objectForKey:@"gid"] integerValue];
        NSDictionary *groupInfo = LGGroupCached(gidValue);
        NSString *senderUid = STR(message[@"from"]);
        if (gidValue > 0 && !groupInfo) { LGGroupPrefetch(gidValue); }
        for (NSDictionary *mem in ([groupInfo[@"members"] isKindOfClass:[NSArray class]] ? groupInfo[@"members"] : @[])) {
            if ([STR(mem[@"id"]) isEqualToString:senderUid]) {
                NSString *memRole = STR(mem[@"role"]);
                if (memRole.length && ![memRole isEqualToString:@"member"]) { senderRole = memRole; }
                if ([memRole isEqualToString:@"owner"]) { ownerSender = YES; }
                break;
            }
        }
        if (!ownerSender && groupInfo && [STR(groupInfo[@"owner"]) isEqualToString:senderUid]) { ownerSender = YES; senderRole = @"owner"; }
        if ([senderRole isEqualToString:@"member"]) { senderRole = @""; }
    }
    BOOL header = [self showsHeaderAt:indexPath.row];
    cell.nameLabel.hidden = !header;
    cell.avatarView.hidden = !header;
    cell.metaLabel.text = LGTimeText([message[@"ts"] doubleValue]);

    cell.recallLabel.hidden = YES;
    cell.bubble.alpha = 1.0;
    cell.bubble.hidden = NO;
    if ([message[@"recalled"] boolValue]) {
        CGFloat rTop = header ? 30 : 10;
        CGFloat rW = 120, rH = 36;
        CGFloat rRightPad = mine ? 56 : 16;
        CGFloat rX = mine ? (width - rRightPad - rW) : 56;
        cell.mediaView.hidden = YES;
        cell.textLabel2.hidden = NO;
        UIEdgeInsets pad0 = UIEdgeInsetsZero;
        (void)pad0;
        UIFont *itFont = [UIFont italicSystemFontOfSize:13.5];
        cell.textLabel2.attributedText = [[NSAttributedString alloc] initWithString:@"内容已撤回"
            attributes:@{NSFontAttributeName: itFont,
                         NSForegroundColorAttributeName: (mine ? [[UIColor whiteColor] colorWithAlphaComponent:0.8] : M3Variant())}];
        cell.textLabel2.textAlignment = NSTextAlignmentCenter;
        cell.bubble.frame = CGRectMake(rX, rTop, rW, rH);
        cell.bubble.backgroundColor = mine ? M3BubbleMine() : M3BubbleOther();
        cell.textLabel2.frame = CGRectMake(0, 9, rW, 18);
        cell.textLabel2.alpha = 1;
        cell.bubble.alpha = 0.55;
        cell.metaLabel.text = LGTimeText([message[@"ts"] doubleValue]);
        cell.metaLabel.textAlignment = mine ? NSTextAlignmentRight : NSTextAlignmentLeft;
        CGFloat mw = 190;
        cell.metaLabel.frame = CGRectMake(mine ? (width - 56 - mw) : 56, rTop + rH + 3, mw, 12);
        cell.onQuoteTap = nil;
        cell.quoteMessageId = nil;
        cell.onSwipeQuote = nil;
        return cell;
    }

    CGFloat quoteX = grouped && !mine ? 56 : 16;
    if (!mine) {
        cell.avatarView.frame = CGRectMake(16, 24, 32, 32);
        cell.avatarView.hidden = !header;
        NSDictionary *peer = [LGChatStore shared].people[STR(message[@"from"])];
        NSString *peerName = STR(peer[@"name"]);
        cell.avatarInitial.text = peerName.length ? [peerName substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(peer[@"avatar"]);
        cell.avatarView.image = nil;
        if (avatarURL.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { weakCell.avatarView.image = image; weakCell.avatarInitial.text = @""; }
            }];
        }
        cell.nameLabel.frame = CGRectMake(quoteX, 8, width - 80, 16);
        cell.nameLabel.textAlignment = NSTextAlignmentLeft;
        cell.nameLabel.text = peerName.length ? peerName : @"";
        /* 站长和群主/管理员是两种身份，同时存在就并排挂两枚标签 */
        NSMutableArray *peerBadges = [NSMutableArray array];
        if (webmasterSender) {
            [peerBadges addObject:@[@"站长", [UIColor colorWithRed:0.922 green:0.659 blue:0.200 alpha:1.0]]];
        }
        if (senderRole.length) {
            [peerBadges addObject:@[([senderRole isEqualToString:@"owner"] ? @"群主" : @"管理员"), M3Primary()]];
        }
        cell.roleBadge.hidden = peerBadges.count < 1 || !header;
        cell.roleBadge2.hidden = peerBadges.count < 2 || !header;
        if (peerBadges.count) {
            CGSize nameSize = [cell.nameLabel.text sizeWithAttributes:@{NSFontAttributeName: cell.nameLabel.font}];
            CGFloat bx = quoteX + nameSize.width + 5;
            NSArray *peerLabels = @[cell.roleBadge, cell.roleBadge2];
            for (NSInteger bi = 0; bi < peerBadges.count; bi++) {
                UILabel *badgeView = peerLabels[bi];
                NSArray *item = peerBadges[bi];
                badgeView.text = item[0];
                badgeView.backgroundColor = item[1];
                CGFloat badgeW = [badgeView.text sizeWithAttributes:@{NSFontAttributeName: badgeView.font}].width + 10;
                badgeView.frame = CGRectMake(bx, 8, badgeW, 14);
                bx += badgeW + 4;
            }
        }
    } else if (mine) {
        NSString *myName = STR([LGSession user][@"name"]);
        if (!myName.length) { myName = @"我"; }
        cell.nameLabel.attributedText = [[NSAttributedString alloc] initWithString:myName attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightMedium],
            NSForegroundColorAttributeName: M3Variant()
        }];
        cell.nameLabel.textAlignment = NSTextAlignmentRight;
        cell.nameLabel.frame = CGRectMake(width - 56 - 184, 8, 184, 16);
        cell.roleBadge.hidden = YES;
        cell.roleBadge2.hidden = YES;
        NSInteger mineGid = [[[self conv] objectForKey:@"gid"] integerValue];
        if (mineGid > 0 && header) {
            NSDictionary *ownGroup = LGGroupCached(mineGid);
            NSString *ownRole = LGMyGroupRole(mineGid);
            if (!ownRole.length) { ownRole = STR(ownGroup[@"my_role"]); }
            if (!ownRole.length) {
                for (NSDictionary *own in ([ownGroup[@"members"] isKindOfClass:[NSArray class]] ? ownGroup[@"members"] : @[])) {
                    if ([STR(own[@"id"]) isEqualToString:LGMeId()]) { ownRole = STR(own[@"role"]); break; }
                }
            }
            if (!ownRole.length && [STR(ownGroup[@"owner"]) isEqualToString:LGMeId()]) { ownRole = @"owner"; }
            BOOL meWebmaster = [LGMeId() isEqualToString:@"1"];
            NSMutableArray *mineBadges = [NSMutableArray array];
            if (meWebmaster) {
                [mineBadges addObject:@[@"站长", [UIColor colorWithRed:0.922 green:0.659 blue:0.200 alpha:1.0]]];
            }
            if ([ownRole isEqualToString:@"owner"] || [ownRole isEqualToString:@"admin"]) {
                [mineBadges addObject:@[([ownRole isEqualToString:@"owner"] ? @"群主" : @"管理员"), M3Primary()]];
            }
            cell.roleBadge.hidden = mineBadges.count < 1;
            cell.roleBadge2.hidden = mineBadges.count < 2;
            if (mineBadges.count) {
                CGSize mineNameSize = cell.nameLabel.attributedText.length ? [cell.nameLabel.attributedText size] : CGSizeZero;
                CGFloat rightEdge = width - 56 - mineNameSize.width - 5;
                NSArray *mineLabels = @[cell.roleBadge, cell.roleBadge2];
                for (NSInteger bi = mineBadges.count - 1; bi >= 0; bi--) {
                    UILabel *badgeView = mineLabels[bi];
                    NSArray *item = mineBadges[bi];
                    badgeView.text = item[0];
                    badgeView.backgroundColor = item[1];
                    CGFloat badgeW = [badgeView.text sizeWithAttributes:@{NSFontAttributeName: badgeView.font}].width + 10;
                    rightEdge -= badgeW;
                    badgeView.frame = CGRectMake(rightEdge, 8, badgeW, 14);
                    rightEdge -= 4;
                }
            }
        }
    }

    if (mine && header) {
        NSString *myName = STR([LGSession user][@"name"]);
        cell.avatarView.hidden = NO;
        cell.avatarView.frame = CGRectMake(width - 48, 24, 32, 32);
        cell.avatarInitial.text = myName.length ? [myName substringToIndex:1] : @"我";
        NSString *myAvatar = AbsoluteURL([LGSession user][@"avatar"]);
        cell.avatarView.image = nil;
        if (myAvatar.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:myAvatar completion:^(UIImage *image) {
                if (image) { weakCell.avatarView.image = image; weakCell.avatarInitial.text = @""; }
            }];
        }
    }

    CGFloat bubbleWidth = 0, bubbleHeight = 0;
    BOOL audioBubble = [type isEqualToString:@"audio"];
    if (audioBubble) {
        bubbleWidth = 118; bubbleHeight = 42;
    } else if ([type isEqualToString:@"dice"]) {
        bubbleWidth = 90; bubbleHeight = 90;
    } else if ([type isEqualToString:@"card"]) {
        bubbleWidth = 236;
        {
            NSDictionary *c0 = [message[@"card"] isKindOfClass:[NSDictionary class]] ? message[@"card"] : nil;
            bubbleHeight = STR(c0[@"desc"]).length ? 121 : 105;
        }
    } else if ([type isEqualToString:@"file"]) {
        bubbleWidth = 236; bubbleHeight = 64;
    } else if ([type isEqualToString:@"sticker"]) {
        bubbleWidth = 96; bubbleHeight = 96;
    } else if ([type isEqualToString:@"image"] || [type isEqualToString:@"video"]) {
        bubbleWidth = 150; bubbleHeight = 128;
    } else {
        CGFloat maxWidth = MIN(280, width - 112);
        NSAttributedString *attrText = LGChatText(message, mine);
        CGRect rect = [attrText boundingRectWithSize:CGSizeMake(maxWidth - 26, CGFLOAT_MAX)
                                             options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                                             context:nil];
        bubbleWidth = MIN(maxWidth, MAX(44, ceil(rect.size.width) + 26));
        bubbleHeight = ceil(rect.size.height) + 18;
    }

    CGFloat top = header ? 26 : 8;
    /* 自己发消息且带头像时，右侧要多留一个头像+间距，否则头像压在气泡上 */
    CGFloat rightPad = mine ? 56 : 16;
    CGFloat x = mine ? (width - rightPad - bubbleWidth) : 56;
    NSDictionary *quote = LGQuoteDict(message[@"quote"]);
    CGFloat quoteH = quote ? 32 : 0;
    CGFloat bubbleH = bubbleHeight + quoteH;
    CGFloat bubbleY = top;

    /* 引用内容长、正文短时，气泡跟着引用拉长，别把引用截成一截 */
    NSString *preQuoteName = STR(message[@"_qname"]);
    NSString *preQuoteText = STR(message[@"_qtext"]);
    if (!preQuoteName.length) { preQuoteName = STR(quote[@"name"]); }
    if (!preQuoteText.length) { preQuoteText = STR(quote[@"text"]); }
    BOOL quoteCanWiden = (!type.length || [type isEqualToString:@"text"]);
    if (quote && (!preQuoteText.length || !preQuoteName.length)) {
        NSString *qid = STR(quote[@"id"]);
        for (NSDictionary *src in self.messages) {
            if (!qid.length || ![STR(src[@"id"]) isEqualToString:qid]) { continue; }
            if (!preQuoteText.length) { preQuoteText = LGPreviewText(src); }
            if (!preQuoteName.length) { preQuoteName = STR(src[@"from_name"]); }
            break;
        }
        if (!preQuoteText.length || !preQuoteName.length) {
            NSDictionary *idx = LGQuoteIndexLookup(qid);
            if (!preQuoteText.length) { preQuoteText = STR(idx[@"text"]); }
            if (!preQuoteName.length) { preQuoteName = STR(idx[@"name"]); }
        }
    }
    if (quote && quoteCanWiden) {
        NSString *shownQuote = preQuoteName.length ? [NSString stringWithFormat:@"%@：%@", preQuoteName, preQuoteText ?: @""] : (preQuoteText ?: @"");
        UIFont *qf = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
        CGFloat qw = ceil([shownQuote sizeWithAttributes:@{NSFontAttributeName: qf}].width) + 30;
        CGFloat bubbleMax = MIN(280, width - 112);
        if (qw > bubbleWidth) { bubbleWidth = MIN(bubbleMax, qw); }
    }
    x = mine ? (width - rightPad - bubbleWidth) : 56;
    cell.bubble.frame = CGRectMake(x, bubbleY, bubbleWidth, bubbleH);
    [[cell.contentView viewWithTag:7703] removeFromSuperview];
    if (quote) {
        cell.quoteView.hidden = NO;
        cell.quoteView.backgroundColor = mine ? [[UIColor whiteColor] colorWithAlphaComponent:0.20]
                                              : [[UIColor blackColor] colorWithAlphaComponent:0.06];
        cell.quoteView.frame = CGRectMake(x + 7, bubbleY + 7, bubbleWidth - 14, 28);
        UIView *accent = [cell.quoteView viewWithTag:8800];
        accent.frame = CGRectMake(0, 0, 3, 28);
        UILabel *ql = cell.quoteLabel ?: (UILabel *)[cell.quoteView viewWithTag:8801];
        NSString *qname = preQuoteName;
        NSString *qtext = preQuoteText;
        if (!qtext.length) { qtext = STR(quote[@"quote_text"]); }
        if (!qtext.length) { qtext = STR(quote[@"qt"]); }
        if (!qtext.length) {
            /* 再兜一层：正文、内容字段、被引用消息本体都试一遍 */
            qtext = STR(quote[@"content"]);
            if (!qtext.length) {
                NSString *qid2 = STR(quote[@"id"]);
                for (NSDictionary *src2 in self.messages) {
                    if (qid2.length && [STR(src2[@"id"]) isEqualToString:qid2]) { qtext = LGPreviewText(src2); break; }
                }
            }
        }
        if (!qname.length) { qname = STR(quote[@"from_name"]); }
        if (!qtext.length) { qtext = @"引用的消息"; }
        ql.hidden = NO;
        ql.alpha = 1;
        ql.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
        ql.textColor = mine ? [UIColor colorWithWhite:1 alpha:0.85] : M3Variant();
        ql.text = qname.length ? [NSString stringWithFormat:@"%@：%@", qname, qtext] : qtext;
        ql.frame = CGRectMake(10, 3, MAX(20, bubbleWidth - 32), 22);
        [cell.contentView bringSubviewToFront:cell.quoteView];
        cell.quoteMessageId = STR(quote[@"id"]);
        __weak typeof(self) weakSelfQ = self;
        cell.onQuoteTap = ^(NSString *qid) { [weakSelfQ jumpToMessageId:qid]; };
    } else {
        cell.onQuoteTap = nil;
        cell.quoteMessageId = nil;
    }
    cell.bubble.backgroundColor = mine ? M3BubbleMine() : M3BubbleOther();
    __weak typeof(self) weakSelfSwipe = self;
    cell.onSwipeQuote = ^{
        [weakSelfSwipe quoteMessage:message];
        [weakSelfSwipe.input becomeFirstResponder];
    };
    __weak typeof(self) weakSelfAvatar = self;
    cell.onAvatarTap = ^{ [weakSelfAvatar openMemberProfile:STR(message[@"from"]) name:STR(message[@"from_name"])]; };
    [cell configureAudio:audioBubble message:message mine:mine];
    if (quoteH > 0 && audioBubble) {
        cell.audioIcon.frame = CGRectOffset(cell.audioIcon.frame, 0, quoteH);
        cell.audioTime.frame = CGRectOffset(cell.audioTime.frame, 0, quoteH);
        cell.audioBars.frame = CGRectOffset(cell.audioBars.frame, 0, quoteH);
        cell.audioGradient.frame = cell.bubble.bounds;
    }

    if ([type isEqualToString:@"dice"]) {
        cell.textLabel2.hidden = NO;
        cell.textLabel2.text = [NSString stringWithFormat:@"%@", @[@"⚀", @"⚁", @"⚂", @"⚃", @"⚄", @"⚅"][MAX(0, MIN(5, [message[@"dice"] integerValue] - 1))]];
        cell.textLabel2.font = [UIFont systemFontOfSize:54 weight:UIFontWeightRegular];
        cell.textLabel2.textAlignment = NSTextAlignmentCenter;
        cell.textLabel2.frame = CGRectMake(0, 4 + quoteH, bubbleWidth, bubbleHeight - 8);
    } else if ([type isEqualToString:@"file"]) {
        [cell hideUploadRing];
        cell.textLabel2.hidden = YES;
        NSDictionary *fd = [message[@"file"] isKindOfClass:[NSDictionary class]] ? message[@"file"] : nil;
        NSString *fname = STR(fd[@"name"]);
        if (!fname.length) { fname = @"文件"; }
        long long fsize = [fd[@"size"] longLongValue];
        NSString *fsizeText = fsize >= 1048576 ? [NSString stringWithFormat:@"%.1f MB", fsize / 1048576.0]
                             : (fsize >= 1024 ? [NSString stringWithFormat:@"%.0f KB", fsize / 1024.0]
                                              : [NSString stringWithFormat:@"%lld B", fsize]);
        cell.bubble.backgroundColor = M3Container();
        cell.bubble.layer.cornerRadius = 16;
        cell.bubble.layer.borderWidth = 0.5;
        cell.bubble.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.18].CGColor;

        UIView *box = [cell.contentView viewWithTag:8870];
        if (!box) {
            box = [[UIView alloc] initWithFrame:CGRectZero];
            box.tag = 8870;
            [cell.contentView addSubview:box];
            UIView *ic = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 38, 38)];
            ic.tag = 8871;
            ic.backgroundColor = M3PrimaryContainer();
            ic.layer.cornerRadius = 11;
            ic.layer.cornerCurve = kCACornerCurveContinuous;
            [box addSubview:ic];
            UIImageView *ii = [[UIImageView alloc] initWithFrame:CGRectMake(9, 9, 20, 20)];
            ii.image = LGIconImage(@"doc.fill", 19);
            ii.tintColor = M3Primary();
            ii.contentMode = UIViewContentModeScaleAspectFit;
            [ic addSubview:ii];
            UILabel *nm = LBL(CGRectZero, @"", 13.5, UIFontWeightMedium, M3OnSurface());
            nm.tag = 8872;
            nm.lineBreakMode = NSLineBreakByTruncatingMiddle;
            [box addSubview:nm];
            UILabel *sz = LBL(CGRectZero, @"", 11, UIFontWeightRegular, M3Variant());
            sz.tag = 8873;
            [box addSubview:sz];
            UIImageView *ch = [[UIImageView alloc] initWithFrame:CGRectZero];
            ch.image = LGIconImage(@"arrow.down.circle", 20);
            ch.tintColor = M3Primary();
            ch.contentMode = UIViewContentModeScaleAspectFit;
            ch.tag = 8874;
            [box addSubview:ch];
            UIControl *hit = [[UIControl alloc] initWithFrame:CGRectZero];
            hit.tag = 8876;
            [hit addTarget:cell action:@selector(fileHit:) forControlEvents:UIControlEventTouchUpInside];
            [box addSubview:hit];
            UILabel *badge = LBL(CGRectZero, @"!", 13, UIFontWeightBold, [UIColor whiteColor]);
            badge.tag = 8878;
            badge.textAlignment = NSTextAlignmentCenter;
            badge.backgroundColor = [UIColor colorWithRed:0.85 green:0.20 blue:0.18 alpha:1.0];
            badge.layer.cornerRadius = 10;
            badge.clipsToBounds = YES;
            [box addSubview:badge];
        }
        box.hidden = NO;
        box.frame = CGRectMake(x, bubbleY, bubbleWidth, bubbleH);
        [box viewWithTag:8871].frame = CGRectMake(13, (bubbleH - 38) / 2, 38, 38);
        UILabel *nm = (UILabel *)[box viewWithTag:8872];
        nm.text = fname;
        nm.frame = CGRectMake(61, (bubbleH - 34) / 2, bubbleWidth - 61 - 38, 18);
        UILabel *sz = (UILabel *)[box viewWithTag:8873];
        sz.text = fsizeText;
        sz.frame = CGRectMake(61, (bubbleH - 34) / 2 + 17, bubbleWidth - 61 - 38, 14);
        [box viewWithTag:8874].frame = CGRectMake(bubbleWidth - 32, (bubbleH - 20) / 2, 20, 20);
        UIView *ring = [box viewWithTag:8877];
        if (!ring) {
            ring = [[UIView alloc] initWithFrame:CGRectMake(bubbleWidth - 32, (bubbleH - 20) / 2, 20, 20)];
            ring.tag = 8877;
            ring.userInteractionEnabled = NO;
            CAShapeLayer *arc = [CAShapeLayer layer];
            arc.frame = CGRectMake(0, 0, 20, 20);
            arc.path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(2, 2, 16, 16)].CGPath;
            arc.fillColor = [UIColor clearColor].CGColor;
            arc.strokeColor = M3Primary().CGColor;
            arc.lineWidth = 2;
            arc.lineCap = kCALineCapRound;
            arc.strokeStart = 0;
            arc.strokeEnd = 0.05;
            [ring.layer addSublayer:arc];
            [box addSubview:ring];
        }
        ring.frame = CGRectMake(bubbleWidth - 32, (bubbleH - 20) / 2, 20, 20);
        BOOL uploadingFile = [message[@"uploading"] boolValue];
        BOOL goneFile = [message[@"expired"] boolValue];
        cell.fileExpired = goneFile;
        ring.hidden = !uploadingFile;
        [box viewWithTag:8874].hidden = uploadingFile || goneFile;
        UILabel *badge = (UILabel *)[box viewWithTag:8878];
        badge.frame = CGRectMake(bubbleWidth - 32, (bubbleH - 20) / 2, 20, 20);
        badge.hidden = !(goneFile && !uploadingFile);
        CAShapeLayer *arc = (CAShapeLayer *)ring.layer.sublayers.firstObject;
        arc.strokeColor = M3Primary().CGColor;
        arc.strokeEnd = MAX(0.04, MIN(1.0, [message[@"upload_progress"] doubleValue]));
        [box viewWithTag:8876].frame = box.bounds;
        [cell.contentView bringSubviewToFront:box];
        cell.onFileTap = nil;
        cell.filePayload = fd;
    } else if ([type isEqualToString:@"sticker"] || [type isEqualToString:@"image"] || [type isEqualToString:@"video"]) {
        cell.textLabel2.hidden = YES;
        cell.mediaView.hidden = NO;
        cell.mediaView.frame = CGRectMake(2, 2 + quoteH, bubbleWidth - 4, bubbleHeight - 4);
        UILabel *play = [cell.contentView viewWithTag:7600];
        if ([type isEqualToString:@"video"]) {
            if (!play) {
                play = LBL(CGRectMake(0, 0, 34, 34), @"▶", 15, UIFontWeightSemibold, [UIColor whiteColor]);
                play.tag = 7600;
                play.textAlignment = NSTextAlignmentCenter;
                play.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.55];
                play.layer.cornerRadius = 17;
                play.clipsToBounds = YES;
            }
            [cell.contentView addSubview:play];
            play.frame = CGRectMake(CGRectGetMidX(cell.bubble.frame) - 17, CGRectGetMidY(cell.bubble.frame) - 17, 34, 34);
            play.hidden = NO;
            [cell.contentView bringSubviewToFront:play];
        } else if (play) {
            play.hidden = YES;
        }
        NSString *raw = [type isEqualToString:@"sticker"] ? STR(message[@"sticker_url"]) : STR(message[@"image"]);
        if ([type isEqualToString:@"video"]) {
            id videoValue = message[@"video"];
            NSString *poster = LGMediaURLField(message[@"poster"]);
            if (!poster.length && [videoValue isKindOfClass:[NSDictionary class]]) {
                poster = LGMediaURLField(videoValue[@"thumb"] ?: videoValue[@"poster"] ?: videoValue[@"cover"]);
            }
            raw = poster;
        }
        if (!raw.length && [type isEqualToString:@"sticker"]) {
            raw = LGStickerURLForSid(STR(message[@"sticker_sid"] ?: message[@"sid"]));
        }
        [cell hideUploadRing];
        NSString *localPath = STR(message[@"upload_path"]);
        if (localPath.length) {
            UIImage *local = [UIImage imageWithContentsOfFile:localPath];
            if (local) { cell.mediaView.image = local; }
        }
        NSString *url = AbsoluteURL(raw);
        if (url.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:url completion:^(UIImage *image) {
                if (image) { weakCell.mediaView.image = image; }
            }];
        } else if ([type isEqualToString:@"video"]) {
            /* 视频没封面就自己从视频里抽一帧，别留一块黑 */
            Class posterCls = NSClassFromString(@"LGVideoPoster");
            NSString *vurl = AbsoluteURL(LGMediaURLField(message[@"video"]));
            if (!vurl.length) {
                NSString *lp = STR(message[@"local_media_path"]);
                if (lp.length && [[NSFileManager defaultManager] fileExistsAtPath:lp]) { vurl = lp; }
            }
            if (vurl.length && posterCls) {
                __weak ChatCell *weakCell = cell;
                UIImage *hit = [posterCls performSelector:@selector(cachedPosterForURL:) withObject:vurl];
                if (hit) { cell.mediaView.image = hit; }
                else {
                    SEL sel = @selector(posterForURL:completion:);
                    IMP imp = [posterCls methodForSelector:sel];
                    void (*fn)(id, SEL, NSString *, void (^)(UIImage *)) = (void *)imp;
                    if (fn) {
                        fn(posterCls, sel, vurl, ^(UIImage *img) {
                            if (img) { weakCell.mediaView.image = img; }
                        });
                    }
                }
            }
        }
        if ([message[@"uploading"] boolValue]) {
            [cell showUploadRing:[message[@"upload_progress"] doubleValue]];
        }
    } else if ([type isEqualToString:@"card"]) {
        [cell hideUploadRing];
        NSDictionary *card = [message[@"card"] isKindOfClass:[NSDictionary class]] ? message[@"card"] : nil;
        BOOL groupCard = [STR(card[@"kind"]) isEqualToString:@"group"];
        NSString *cardName = STR(card[@"name"]);
        if (!cardName.length) { cardName = groupCard ? @"群名片" : @"个人名片"; }
        NSString *cardDesc = STR(card[@"desc"]);
        NSInteger cardCount = [card[@"count"] integerValue];
        NSString *cardSub = groupCard ? @"群名片" : @"个人名片";
        if (groupCard && cardCount > 0) { cardSub = [NSString stringWithFormat:@"群名片 · %ld 人", (long)cardCount]; }
        CGFloat cInnerW = bubbleWidth - 28;
        CGFloat cDivY = cardDesc.length ? 85 : 69;

        UILabel *cName = (UILabel *)[cell.contentView viewWithTag:8850];
        if (!cName) {
            cName = LBL(CGRectZero, @"", 15.5, UIFontWeightBold, M3OnSurface());
            cName.tag = 8850;
            [cell.contentView addSubview:cName];
            UILabel *cTag = LBL(CGRectZero, @"", 11, UIFontWeightRegular, M3Variant());
            cTag.tag = 8851;
            [cell.contentView addSubview:cTag];
            UILabel *cDesc = LBL(CGRectZero, @"", 11.5, UIFontWeightRegular, M3Variant());
            cDesc.tag = 8852;
            cDesc.numberOfLines = 2;
            [cell.contentView addSubview:cDesc];
            UIView *cDiv = [[UIView alloc] initWithFrame:CGRectZero];
            cDiv.tag = 8855;
            cDiv.backgroundColor = [M3Variant() colorWithAlphaComponent:0.16];
            [cell.contentView addSubview:cDiv];
            UILabel *cGo = LBL(CGRectZero, @"", 12.5, UIFontWeightSemibold, M3Primary());
            cGo.tag = 8856;
            [cell.contentView addSubview:cGo];
            UILabel *cChev = LBL(CGRectZero, @"›", 15, UIFontWeightSemibold, M3Primary());
            cChev.tag = 8857;
            cChev.textAlignment = NSTextAlignmentRight;
            [cell.contentView addSubview:cChev];
            UILabel *cArrow = LBL(CGRectZero, @"›", 19, UIFontWeightRegular, M3Variant());
            cArrow.tag = 8858;
            cArrow.textAlignment = NSTextAlignmentRight;
            [cell.contentView addSubview:cArrow];
        }
        UILabel *cTag = (UILabel *)[cell.contentView viewWithTag:8851];
        UILabel *cDesc = (UILabel *)[cell.contentView viewWithTag:8852];
        UIView *cDiv = [cell.contentView viewWithTag:8855];
        UILabel *cGo = (UILabel *)[cell.contentView viewWithTag:8856];
        UILabel *cChev = (UILabel *)[cell.contentView viewWithTag:8857];
        UILabel *cArrow = (UILabel *)[cell.contentView viewWithTag:8858];
        cName.hidden = NO; cTag.hidden = NO; cDiv.hidden = NO; cGo.hidden = NO; cChev.hidden = NO; cArrow.hidden = NO;

        cell.bubble.backgroundColor = M3Container();
        cell.bubble.layer.cornerRadius = 16;
        cell.bubble.layer.cornerCurve = kCACornerCurveContinuous;
        cell.bubble.layer.borderWidth = 0.5;
        cell.bubble.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.18].CGColor;

        CGFloat cy = bubbleY + quoteH;
        cName.frame = CGRectMake(x + 68, cy + 16, cInnerW - 68 - 26, 20);
        cName.text = cardName;
        cTag.frame = CGRectMake(x + 68, cy + 37, cInnerW - 68 - 26, 15);
        cTag.text = cardSub;
        cArrow.frame = CGRectMake(x + bubbleWidth - 27, cy + 20, 14, 22);
        if (cardDesc.length) {
            cDesc.hidden = NO;
            cDesc.frame = CGRectMake(x + 14, cy + 63, cInnerW, 17);
            cDesc.text = cardDesc;
        } else {
            cDesc.hidden = YES;
            cDesc.text = @"";
        }
        cDiv.frame = CGRectMake(x, cy + cDivY, bubbleWidth, 0.5);
        cGo.frame = CGRectMake(x + 14, cy + cDivY + 8, 120, 20);
        cGo.text = groupCard ? @"查看群资料" : @"查看资料";
        cChev.frame = CGRectMake(x + bubbleWidth - 26, cy + cDivY + 8, 12, 20);
        [cell.contentView bringSubviewToFront:cell.bubble];
        for (UIView *vv in @[cName, cTag, cDesc, cDiv, cGo, cChev, cArrow]) { [cell.contentView bringSubviewToFront:vv]; }

        CGFloat cAv = 44;
        cell.cardAvatar.hidden = NO;
        cell.cardInitial.hidden = NO;
        cell.cardAvatar.frame = CGRectMake(14, 12, cAv, cAv);
        cell.cardAvatar.layer.cornerRadius = groupCard ? 13 : cAv / 2;
        cell.cardAvatar.layer.cornerCurve = kCACornerCurveContinuous;
        cell.cardInitial.frame = cell.cardAvatar.frame;
        cell.cardInitial.text = cardName.length ? [cardName substringToIndex:1] : @"?";
        [cell.contentView bringSubviewToFront:cell.cardAvatar];
        [cell.contentView bringSubviewToFront:cell.cardInitial];
        NSString *cardAvatarURL = AbsoluteURL(STR(card[@"avatar"]));
        cell.cardAvatar.image = nil;
        if (cardAvatarURL.length) {
            __weak ChatCell *weakCardCell = cell;
            [LGMedia imageFor:cardAvatarURL completion:^(UIImage *image) {
                if (image) { weakCardCell.cardAvatar.image = image; weakCardCell.cardInitial.text = @""; }
            }];
        }
        cell.textLabel2.hidden = YES;
    } else {
        [cell hideUploadRing];
        cell.textLabel2.hidden = NO;
        cell.textLabel2.attributedText = LGChatText(message, mine);
        cell.textLabel2.frame = CGRectMake(13, 9 + quoteH, bubbleWidth - 26, bubbleHeight - 18);
        {
            BOOL busyTr = LGTranslateIsTranslating(STR(message[@"id"]));
            UIActivityIndicatorView *spin = (UIActivityIndicatorView *)[cell.contentView viewWithTag:8811];
            if (busyTr) {
                if (!spin) {
                    spin = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
                    spin.tag = 8811;
                    spin.hidesWhenStopped = YES;
                    [cell.contentView addSubview:spin];
                }
                spin.color = mine ? [UIColor whiteColor] : M3Primary();
                spin.center = CGPointMake(CGRectGetMidX(cell.bubble.frame), CGRectGetMidY(cell.bubble.frame));
                spin.hidden = NO;
                [spin startAnimating];
                cell.textLabel2.hidden = YES;
                [cell.contentView bringSubviewToFront:spin];
            } else if (spin) {
                [spin stopAnimating];
                spin.hidden = YES;
            }
        }
    }

    NSString *meta = LGTimeText([message[@"ts"] doubleValue]);
    if ([STR(message[@"pinned_local"]) isEqualToString:@"1"]) { meta = @"刚刚"; }
    if ([message[@"pending"] boolValue]) {
        double age = [[NSDate date] timeIntervalSince1970] - [message[@"ts"] doubleValue];
        meta = age > 8 ? @"已发送 · 等待服务器确认" : @"发送中…";
    }
    if ([message[@"failed"] boolValue]) { meta = STR(message[@"metatext"]).length ? STR(message[@"metatext"]) : @"发送失败"; }
    if ([message[@"edited"] boolValue]) { meta = [meta stringByAppendingString:@" · 已修改"]; }
    {
        NSString *trKeyMeta = STR(message[@"id"]);
        if (LGTranslateCached(trKeyMeta).length && !LGTranslateShowingOrg(trKeyMeta)) {
            meta = [meta stringByAppendingString:@" · 已翻译"];
        }
    }
    /* 已读不再拼进时间文本，改由下方头像行显示 */
    CGFloat metaWidth = 190;
    cell.metaLabel.text = meta;
    cell.metaLabel.textAlignment = mine ? NSTextAlignmentRight : NSTextAlignmentLeft;
    cell.metaLabel.frame = CGRectMake(mine ? (width - rightPad - metaWidth) : x, bubbleY + bubbleH + 3, metaWidth, 12);
    if (mine) {
        [self lgLayoutReadBar:cell message:message width:width rightPad:rightPad bubbleY:bubbleY bubbleH:bubbleH];
        NSDictionary *readMsg = message;
        __weak typeof(self) weakSelfRead = self;
        cell.onReadTap = ^{ [weakSelfRead lgShowReadStatus:readMsg]; };
    } else {
        cell.onReadTap = nil;
    }
    __weak typeof(self) weakSelfPat = self;
    cell.onPat = ^{ [weakSelfPat patAtIndex:indexPath.row]; };
    BOOL imageMsg = [type isEqualToString:@"image"];
    if (imageMsg) {
        cell.replyBar.hidden = YES;
        cell.onImageEmoji = nil;
        cell.onImageReply = nil;
    } else {
        cell.onImageEmoji = nil;
        cell.onImageReply = nil;
    }
    NSArray *reactions = [message[@"reactions"] isKindOfClass:[NSArray class]] ? message[@"reactions"] : @[];
    cell.reactionLabel.hidden = (!reactions.count || imageMsg);
    if (reactions.count) {
        NSMutableDictionary *counts = [NSMutableDictionary dictionary];
        for (NSDictionary *r in reactions) { NSString *e = STR(r[@"emoji"]); if (e.length) { counts[e] = @([counts[e] integerValue] + 1); } }
        NSMutableArray *parts = [NSMutableArray array];
        for (NSString *e in counts) { [parts addObject:[NSString stringWithFormat:@"%@ %@", e, counts[e]]]; }
        cell.reactionLabel.text = [parts componentsJoinedByString:@"  "];
        cell.reactionLabel.frame = CGRectMake(mine ? (width - rightPad - 160) : x, bubbleY + bubbleH + 17, 160, 16);
        cell.reactionLabel.textAlignment = mine ? NSTextAlignmentRight : NSTextAlignmentLeft;
        cell.reactionLabel.tag = indexPath.row;
        __weak typeof(self) weakSelf = self;
        cell.onReact = ^{ [weakSelf reactToMessageAtIndex:indexPath.row]; };
    } else {
        cell.onReact = nil;
    }

    /* 多选：行内画一个勾选圈，选中填色打勾 */
    [[cell.contentView viewWithTag:7901] removeFromSuperview];
    if (self.multiMode) {
        cell.avatarView.hidden = YES;
        NSString *pickId = STR(message[@"id"]);
        BOOL picked = pickId.length && [self.multiPicked containsObject:pickId];
        CGFloat circleY = bubbleY + MAX(0, (bubbleH - 26) / 2);
        CGFloat circleX = MAX(2, x - 30);
        UIView *circle = [[UIView alloc] initWithFrame:CGRectMake(circleX, circleY, 26, 26)];
        circle.tag = 7901;
        circle.backgroundColor = picked ? M3Primary() : [UIColor clearColor];
        circle.layer.cornerRadius = 13;
        circle.layer.borderWidth = picked ? 0 : 1.6;
        circle.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.55].CGColor;
        UILabel *tick = LBL(circle.bounds, @"✓", 15, UIFontWeightBold, [UIColor whiteColor]);
        tick.textAlignment = NSTextAlignmentCenter;
        tick.hidden = !picked;
        [circle addSubview:tick];
        [cell.contentView addSubview:circle];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.multiMode) {
        NSDictionary *picked = self.messages[indexPath.row];
        NSString *mid = STR(picked[@"id"]);
        if (mid.length) { [self.multiPicked addObject:mid]; }
        [self.multiDeleteButton setTitle:[NSString stringWithFormat:@"删除所选 (%lu)", (unsigned long)self.multiPicked.count] forState:UIControlStateNormal];
        [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
        return;
    }
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *message = self.messages[indexPath.row];
    if ([message[@"failed"] boolValue]) { [self resendMessage:message]; return; }
    if (LGTextIsLong(STR(message[@"content"])) && [STR(message[@"type"]) isEqualToString:@"text"]) {
        NSString *mid = STR(message[@"id"]);
        if (mid.length) {
            if ([self.lgExpandedIds containsObject:mid]) { [self.lgExpandedIds removeObject:mid]; }
            else { [self.lgExpandedIds addObject:mid]; }
            [self reloadMessages];
        }
        return;
    }
    if ([STR(message[@"type"]) isEqualToString:@"image"] || [STR(message[@"type"]) isEqualToString:@"sticker"]) {
        NSString *url = AbsoluteURL([STR(message[@"type"]) isEqualToString:@"image"] ? STR(message[@"image"]) : STR(message[@"sticker_url"]));
        if (!url.length) { return; }
        UIViewController *viewer = [[UIViewController alloc] init];
        viewer.view.backgroundColor = [UIColor blackColor];
        UIImageView *image = [[UIImageView alloc] initWithFrame:viewer.view.bounds];
        image.contentMode = UIViewContentModeScaleAspectFit;
        image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [viewer.view addSubview:image];
        [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissViewer)];
        [viewer.view addGestureRecognizer:tap];
        /* 长按保存到相册 */
        UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(saveViewerImage:)];
        image.userInteractionEnabled = YES;
        [image addGestureRecognizer:hold];
        image.tag = 7701;
        viewer.modalPresentationStyle = UIModalPresentationFullScreen;
        [self presentViewController:viewer animated:YES completion:nil];
    }
}

- (void)showFullText:(NSString *)text {
    UIViewController *vc = [[UIViewController alloc] init];
    vc.view.backgroundColor = M3Surface();
    CGFloat w = vc.view.bounds.size.width;
    CGFloat h = vc.view.bounds.size.height;
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(20, 24, w - 100, 28)];
    title.text = [NSString stringWithFormat:@"全文 · %lu 字", (unsigned long)text.length];
    title.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    title.textColor = M3OnSurface();
    [vc.view addSubview:title];
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(w - 68, 20, 56, 36);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    [close addTarget:vc action:@selector(dismissViewControllerAnimated:completion:) forControlEvents:UIControlEventTouchUpInside];
    [vc.view addSubview:close];
    UITextView *tv = [[UITextView alloc] initWithFrame:CGRectMake(16, 64, w - 32, h - 120)];
    tv.text = text;
    tv.font = [UIFont systemFontOfSize:14];
    tv.textColor = M3OnSurface();
    tv.backgroundColor = M3Container();
    tv.layer.cornerRadius = 16;
    tv.editable = NO;
    tv.textContainerInset = UIEdgeInsetsMake(14, 14, 14, 14);
    tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [vc.view addSubview:tv];
    vc.modalPresentationStyle = UIModalPresentationPageSheet;
    UIViewController *top = self;
    while (top.presentedViewController) { top = top.presentedViewController; }
    [top presentViewController:vc animated:YES completion:nil];
}

- (void)saveViewerImage:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) { return; }
    UIImageView *image = (UIImageView *)g.view;
    UIImage *pic = image.image;
    if (!pic) { LGToast(@"图片还没加载好"); return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"保存到相册" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
            [PHAssetChangeRequest creationRequestForAssetFromImage:pic];
        } completionHandler:^(BOOL success, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                LGToast(success ? @"已保存到相册" : @"保存失败，检查相册权限");
            });
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = image;
    sheet.popoverPresentationController.sourceRect = CGRectMake(image.bounds.size.width / 2, image.bounds.size.height / 2, 1, 1);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)resendMessage:(NSDictionary *)rawMessage {
    NSMutableDictionary *message = [rawMessage mutableCopy];
    message[@"failed"] = @NO;
    message[@"pending"] = @YES;
    message[@"metatext"] = @"发送中…";
    NSMutableDictionary *conv0 = [self conv];
    NSMutableArray *list0 = conv0[@"messages"];
    for (NSUInteger i = 0; i < list0.count; i++) {
        if ([STR(list0[i][@"id"]) isEqualToString:STR(message[@"id"])]) { list0[i] = message; break; }
    }
    [self reloadMessages];
    NSDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = STR(message[@"type"]);
    body[@"content"] = STR(message[@"content"]);
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    for (NSString *key in @[@"image", @"video", @"audio", @"sid", @"sticker_sid", @"sticker_type", @"sticker_url"]) {
        if (message[key]) { body[key] = message[key]; }
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            message[@"pending"] = @NO;
            if (error || [json[@"ok"] isEqual:@NO]) {
                message[@"failed"] = @YES;
                NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                message[@"metatext"] = [reason rangeOfString:@"超时"].location != NSNotFound ? @"发送超时，点一下重发" : @"发送失败，点一下重发";
            } else {
                NSString *sid = STR(json[@"id"]);
                if (sid.length) { message[@"id"] = sid; }
                message[@"metatext"] = LGTimeText([message[@"ts"] doubleValue]);
                LGKawaiiSound(@"kw_send");
            }
            [[LGChatStore shared] save];
            [self_ reloadMessages];
            [self_ scrollToBottomAnimated:YES];
        });
    }];
}

- (void)dismissViewer {
    [self dismissViewControllerAnimated:YES completion:nil];
}


#pragma mark - 聊天背景（磨砂）

/** 这个会话设了背景就铺在图最底层；table 本来就是透明的，消息照常清楚 */
- (void)lgApplyChatBgIfNeeded {
    BOOL dark = NO;
    if (@available(iOS 13.0, *)) { dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark); }
    UIImage *bg = self.convKey.length ? [LGChatBackground frostedImageForConversation:self.convKey dark:dark] : nil;
    UIImageView *layer = (UIImageView *)[self.view viewWithTag:9911];
    if (!bg) {
        layer.image = nil;
        layer.hidden = YES;
        self.view.backgroundColor = M3Surface();
        return;
    }
    if (!layer) {
        layer = [[UIImageView alloc] initWithFrame:self.view.bounds];
        layer.tag = 9911;
        layer.contentMode = UIViewContentModeScaleAspectFill;
        layer.clipsToBounds = YES;
        layer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self.view insertSubview:layer atIndex:0];
    }
    layer.image = bg;
    layer.hidden = NO;
    self.view.backgroundColor = [UIColor clearColor];
}

#pragma mark - 已读回执（头像行）

/** read_by 可能是 [uid,uid]，也可能是 {"12":true}，统一成数组 */
static NSArray *LGReadByList(NSDictionary *m) {
    id raw = m[@"read_by"];
    if ([raw isKindOfClass:[NSArray class]]) { return raw; }
    if ([raw isKindOfClass:[NSDictionary class]]) { return [raw allKeys]; }
    if (raw) { return @[raw]; }
    return @[];
}

/** 点已读头像行：谁读了、谁没读（自绘卡片，不走系统弹窗） */
- (void)lgShowReadStatus:(NSDictionary *)m {
    NSInteger meId = [LGMeId() integerValue];
    NSMutableSet *readSet = [NSMutableSet set];
    NSMutableArray *readNames = [NSMutableArray array];
    NSArray *readers = [m[@"readers"] isKindOfClass:[NSArray class]] ? m[@"readers"] : @[];
    for (id r in readers) {
        if (![r isKindOfClass:[NSDictionary class]]) { continue; }
        NSInteger u = [r[@"uid"] integerValue];
        if (u <= 0 || u == meId) { continue; }
        [readSet addObject:@(u)];
        NSString *nm = STR(r[@"name"]);
        [readNames addObject:nm.length ? nm : [self lgDisplayNameOfUid:u]];
    }
    if (!readers.count) {
        for (id one in LGReadByList(m)) {
            NSInteger u = [one respondsToSelector:@selector(integerValue)] ? [one integerValue] : [STR(one) integerValue];
            if (u <= 0 || u == meId || [readSet containsObject:@(u)]) { continue; }
            [readSet addObject:@(u)];
            [readNames addObject:[self lgDisplayNameOfUid:u]];
        }
    }
    NSMutableArray *unreadNames = [NSMutableArray array];
    for (NSDictionary *x in [self lgMemberList]) {
        if (![x isKindOfClass:[NSDictionary class]]) { continue; }
        NSInteger u = [x[@"uid"] integerValue] ?: [x[@"id"] integerValue];
        if (u <= 0 || u == meId || [readSet containsObject:@(u)]) { continue; }
        [unreadNames addObject:[self lgDisplayNameOfUid:u]];
    }
    [LGReadStatusCard showInView:(self.view.window ?: self.view)
                           title:@"这条消息的已读情况"
                       readNames:readNames
                     unreadNames:unreadNames];
}

- (NSArray *)lgMemberList {
    NSDictionary *g = LGGroupCached([[[self conv] objectForKey:@"gid"] integerValue]);
    return [g[@"members"] isKindOfClass:[NSArray class]] ? g[@"members"] : @[];
}

- (NSString *)lgDisplayNameOfUid:(NSInteger)uid {
    for (NSDictionary *x in [self lgMemberList]) {
        if (![x isKindOfClass:[NSDictionary class]]) { continue; }
        NSInteger xid = [x[@"uid"] integerValue] ?: [x[@"id"] integerValue];
        if (xid != uid) { continue; }
        NSString *nm = STR(x[@"name"]);
        if (nm.length) { return nm; }
        nm = STR(x[@"nickname"]);
        if (nm.length) { return nm; }
    }
    NSDictionary *person = [LGChatStore shared].people[[NSString stringWithFormat:@"%ld", (long)uid]];
    NSString *name = STR(person[@"name"]);
    if (name.length) { return name; }
    return [NSString stringWithFormat:@"用户%ld", (long)uid];
}

/** 群聊：已读人头像一排，成员全读完补「全部已读」；私聊：对方头像 + 已读 */
- (void)lgLayoutReadBar:(ChatCell *)cell message:(NSDictionary *)message width:(CGFloat)w
               rightPad:(CGFloat)rightPad bubbleY:(CGFloat)bubbleY bubbleH:(CGFloat)bubbleH {
    UIView *bar = cell.readBar;
    if (!bar) { return; }
    [bar.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    bar.hidden = YES;

    NSArray *readers = [message[@"readers"] isKindOfClass:[NSArray class]] ? message[@"readers"] : @[];
    /* 服务端实际下发的是 read_by（uid 数组），readers 是兼容用的另一套字段 */
    NSArray *byList = LGReadByList(message);
    BOOL isRead = [message[@"read"] boolValue] || readers.count > 0 || byList.count > 0
        || [message[@"read_count"] integerValue] > 0;

    BOOL group = [self isGroup];

    /* 私信：气泡下面一对对号 —— 刚发出去是单勾，对方读过变双勾 */
    if (!group) {
        if ([message[@"failed"] boolValue] || [message[@"pending"] boolValue]) { return; }
        /* vector 对号：未读一勾；读过在勾后面再叠一勾，成一个双勾符号 */
        UIColor *col = isRead ? M3Primary() : M3Variant();
        UIView *tick = [[UIView alloc] initWithFrame:CGRectMake(w - rightPad - 20, bubbleY + bubbleH + 1, 15, 12)];
        tick.backgroundColor = [UIColor clearColor];
        void (^addCheck)(CGFloat) = ^(CGFloat dx) {
            UIBezierPath *path = [UIBezierPath bezierPath];
            [path moveToPoint:CGPointMake(dx + 0.6f, 6.6f)];
            [path addLineToPoint:CGPointMake(dx + 3.4f, 9.8f)];
            [path addLineToPoint:CGPointMake(dx + 9.6f, 2.0f)];
            CAShapeLayer *l = [CAShapeLayer layer];
            l.path = path.CGPath;
            l.fillColor = nil;
            l.strokeColor = col.CGColor;
            l.lineWidth = 1.5f;
            l.lineCap = kCALineCapRound;
            l.lineJoin = kCALineJoinRound;
            [tick.layer addSublayer:l];
        };
        if (isRead) { addCheck(3.4f); }
        addCheck(0.0f);
        [bar addSubview:tick];
        bar.frame = tick.frame;
        bar.hidden = NO;
        return;
    }
    NSMutableArray *uids = [NSMutableArray array];
    NSInteger meId = [LGMeId() integerValue];
    for (id r in readers) {
        if (![r isKindOfClass:[NSDictionary class]]) { continue; }
        NSInteger u = [r[@"uid"] integerValue];
        if (u > 0 && u != meId) { [uids addObject:@(u)]; }
    }
    if (!uids.count) {
        for (id one in byList) {
            NSInteger u = [one respondsToSelector:@selector(integerValue)] ? [one integerValue] : [STR(one) integerValue];
            if (u > 0 && u != meId && ![uids containsObject:@(u)]) { [uids addObject:@(u)]; }
        }
    }
    if (!uids.count && !group && self.peerUid > 0) { [uids addObject:@(self.peerUid)]; }

    NSInteger show = MIN((NSInteger)uids.count, 4);
    CGFloat sz = 14.0, overlap = 10.0, cx = 0;
    for (NSInteger i = 0; i < show; i++) {
        UIView *dot = [self lgMiniAvatarForUid:[uids[i] integerValue] size:sz];
        dot.frame = CGRectMake(cx, 0, sz, sz);
        dot.layer.zPosition = 10 - i;
        [bar addSubview:dot];
        cx += overlap;
    }
    if (show > 0) { cx -= overlap; cx += sz; }

    NSString *caption = @"";
    /* 头像重叠一排，后面统一跟「· 已读」，一看就知道这排头像是已读标记 */
    if (uids.count > 0) {
        caption = [self lgAllReadInGroup:message count:(NSInteger)uids.count] ? @"· 全部已读" : @"· 已读";
    } else if (!group) {
        caption = @"· 已读";
    } else {
        NSInteger rc = [message[@"read_count"] integerValue];
        if (rc > 0) { caption = @"· 已读"; }
    }

    CGFloat capW = 0;
    if (caption.length) {
        UILabel *cap = LBL(CGRectMake(cx + (show ? 3 : 0), 0, 80, sz), caption, 9.5, UIFontWeightRegular, M3Variant());
        cap.textAlignment = NSTextAlignmentLeft;
        capW = [caption sizeWithAttributes:@{NSFontAttributeName: cap.font}].width;
        cap.frame = CGRectMake(cx + (show ? 3 : 0), (sz - 12) / 2.0, capW + 2, 12);
        [bar addSubview:cap];
    }

    CGFloat barW = cx + (caption.length ? (show ? 3 : 0) + capW : 0);
    if (barW <= 0) { return; }
    bar.frame = CGRectMake(w - rightPad - barW, bubbleY + bubbleH + 2, barW, sz);
    bar.hidden = NO;

    /* 时间让位：右对齐到已读行左侧 */
    CGFloat metaW = 190;
    cell.metaLabel.frame = CGRectMake(w - rightPad - barW - 6 - metaW, bubbleY + bubbleH + 3, metaW, 12);
    cell.metaLabel.textAlignment = NSTextAlignmentRight;
}

static NSUInteger LGReadBarDotSeed(NSInteger uid) { return (NSUInteger)(labs((long)uid) % 6); }

- (UIView *)lgMiniAvatarForUid:(NSInteger)uid size:(CGFloat)sz {
    UIView *wrap = [[UIView alloc] initWithFrame:CGRectMake(0, 0, sz, sz)];
    wrap.backgroundColor = [UIColor whiteColor];
    wrap.layer.cornerRadius = sz / 2.0;
    wrap.layer.cornerCurve = kCACornerCurveContinuous;
    wrap.clipsToBounds = YES;

    CGFloat inner = sz - 2.0;
    NSDictionary *person = [LGChatStore shared].people[[NSString stringWithFormat:@"%ld", (long)uid]];
    NSString *nm = STR(person[@"name"]);
    NSArray *colors = @[[UIColor colorWithRed:0.24 green:0.55 blue:1.00 alpha:1],
                        [UIColor colorWithRed:0.07 green:0.72 blue:0.42 alpha:1],
                        [UIColor colorWithRed:0.97 green:0.56 blue:0.04 alpha:1],
                        [UIColor colorWithRed:0.48 green:0.35 blue:0.97 alpha:1],
                        [UIColor colorWithRed:0.93 green:0.42 blue:0.37 alpha:1],
                        [UIColor colorWithRed:0.20 green:0.60 blue:0.86 alpha:1]];
    UIView *ph = [[UIView alloc] initWithFrame:CGRectMake(1, 1, inner, inner)];
    ph.backgroundColor = colors[LGReadBarDotSeed(uid) % colors.count];
    ph.layer.cornerRadius = inner / 2.0;
    ph.clipsToBounds = YES;
    UILabel *ini = LBL(CGRectMake(0, 0, inner, inner), nm.length ? [nm substringToIndex:1] : @"?",
                       sz * 0.46, UIFontWeightSemibold, [UIColor whiteColor]);
    ini.textAlignment = NSTextAlignmentCenter;
    [ph addSubview:ini];
    [wrap addSubview:ph];

    NSString *url = AbsoluteURL(STR(person[@"avatar"]));
    if (url.length) {
        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(1, 1, inner, inner)];
        iv.contentMode = UIViewContentModeScaleAspectFill;
        iv.layer.cornerRadius = inner / 2.0;
        iv.clipsToBounds = YES;
        [LGMedia imageFor:url completion:^(UIImage *image) { if (image) { iv.image = image; } }];
        [wrap addSubview:iv];
    }
    return wrap;
}

- (BOOL)lgAllReadInGroup:(NSDictionary *)message count:(NSInteger)count {
    if ([message[@"read_all"] boolValue]) { return YES; }
    if (count <= 0) { return NO; }
    NSDictionary *g = LGGroupCached([[[self conv] objectForKey:@"gid"] integerValue]);
    NSArray *mem = [g[@"members"] isKindOfClass:[NSArray class]] ? g[@"members"] : nil;
    if (!mem.count) { return NO; }
    NSInteger total = 0, meId = [LGMeId() integerValue];
    for (NSDictionary *x in mem) {
        if ([x isKindOfClass:[NSDictionary class]] && [x[@"uid"] integerValue] != meId) { total++; }
    }
    return total > 0 && count >= total;
}

@end

void LGToast(NSString *text) {
    if (!text.length) { return; }
    UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
    UILabel *label = LBL(CGRectMake(24, window.bounds.size.height - 160, window.bounds.size.width - 48, 40), text, 13, UIFontWeightMedium, [UIColor whiteColor]);
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 2;
    label.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.95];
    label.layer.cornerRadius = 14;
    label.layer.cornerCurve = kCACornerCurveContinuous;
    label.clipsToBounds = YES;
    label.alpha = 0;
    [window addSubview:label];
    [UIView animateWithDuration:0.2 animations:^{ label.alpha = 1; } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.25 delay:2.0 options:UIViewAnimationOptionCurveEaseIn animations:^{ label.alpha = 0; }
                         completion:^(BOOL finished) { [label removeFromSuperview]; }];
    }];
}
