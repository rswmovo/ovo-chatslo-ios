#import "LGUmbrella.h"

void LGUnreadSheetPresent(UINavigationController *nav);

#pragma mark - 启动加载层（黑色背景 + 双弧旋转）


@implementation LGArcLoader

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.userInteractionEnabled = NO;
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.layer.sublayers.count == 0) {
        [self buildOnce];
    }
}

/* 只画一次：把两条弧渲成一张图，之后靠图层旋转，避免每帧重绘 */
- (void)buildOnce {
    CGFloat size = MIN(self.bounds.size.width, self.bounds.size.height);
    if (size <= 0) { return; }
    @try {
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(size, size), NO, 0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        CGFloat r = size * 0.30;
        CGContextTranslateCTM(ctx, size / 2, size / 2);
        CGContextSetLineCap(ctx, kCGLineCapRound);

        CGContextSetLineWidth(ctx, size * 0.072);
        CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.75 green:0.68 blue:0.94 alpha:1.0].CGColor);
        CGContextBeginPath(ctx);
        [self addArcTo:ctx radius:r from:288 sweep:-196 amp:0 phase:0 steps:220];
        CGContextStrokePath(ctx);

        CGContextSetLineWidth(ctx, size * 0.078);
        CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.42 green:0.30 blue:0.71 alpha:1.0].CGColor);
        CGContextBeginPath(ctx);
        [self addArcTo:ctx radius:r from:302 sweep:148 amp:size * 0.05 phase:0 steps:300];
        CGContextStrokePath(ctx);

        UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        if (!image) { return; }

        CALayer *spin = [CALayer layer];
        spin.frame = CGRectMake(0, 0, size, size);
        spin.position = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
        spin.contents = (id)image.CGImage;
        spin.contentsScale = image.scale;
        [self.layer addSublayer:spin];

        CABasicAnimation *rotate = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        rotate.fromValue = @0;
        rotate.toValue = @(2 * M_PI);
        rotate.duration = 1.5;
        rotate.repeatCount = HUGE_VALF;
        rotate.removedOnCompletion = NO;
        [spin addAnimation:rotate forKey:@"spin"];
    } @catch (NSException *e) {
        /* 画不出来也不能让启动页崩 */
    }
}

- (void)addArcTo:(CGContextRef)ctx radius:(CGFloat)r from:(CGFloat)fromDeg sweep:(CGFloat)sweepDeg
             amp:(CGFloat)amp phase:(CGFloat)phase steps:(int)steps {
    for (int i = 0; i <= steps; i++) {
        CGFloat t = (CGFloat)i / (CGFloat)steps;
        CGFloat rad = (fromDeg + sweepDeg * t) * M_PI / 180.0;
        CGFloat rr = r + (amp == 0 ? 0 : sin(t * M_PI * 5.2 + phase) * amp);
        CGPoint p = CGPointMake(cos(rad) * rr, sin(rad) * rr);
        if (i == 0) { CGContextMoveToPoint(ctx, p.x, p.y); } else { CGContextAddLineToPoint(ctx, p.x, p.y); }
    }
}

@end

@implementation MainTabController

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    LGKawaiiAskSoundIfNeeded(self);
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    if (LGKawaiiOn()) {
        /* 吉伊卡哇版：铺一张贴纸壁纸，页面半透明叠上去 */
        self.view.backgroundColor = [UIColor clearColor];
        UIImage *paper = LGKawaiiImage(@"kw_bg.jpg");
        if (paper) {
            UIImageView *bg = [[UIImageView alloc] initWithImage:paper];
            bg.frame = self.view.bounds;
            bg.contentMode = UIViewContentModeScaleAspectFill;
            bg.clipsToBounds = YES;
            bg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [self.view insertSubview:bg atIndex:0];
        }
    }
    if (LGConceptUIEnabled()) {
        /* 概念版：主背景换成会动的极光，页面用半透明玻璃叠在上面 */
        self.view.backgroundColor = [UIColor clearColor];
        LGConceptAurora *aurora = [[LGConceptAurora alloc] initWithFrame:self.view.bounds];
        aurora.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self.view insertSubview:aurora atIndex:0];
    }

    self.container = [[UIView alloc] initWithFrame:self.view.bounds];
    self.container.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.container];

    self.chat = [[ChatListViewController alloc] init];
    self.chatNav = [[UINavigationController alloc] initWithRootViewController:self.chat];
    self.chatNav.navigationBarHidden = YES;

    self.contacts = [[LGContactsViewController alloc] init];
    self.contactsNav = [[UINavigationController alloc] initWithRootViewController:self.contacts];
    self.contactsNav.navigationBarHidden = YES;
    self.forum = [[ForumViewController alloc] init];
    self.notif = [[NotifViewController alloc] init];
    self.me = [[MeViewController alloc] init];
    self.meNav = [[UINavigationController alloc] initWithRootViewController:self.me];
    self.meNav.navigationBarHidden = YES;

    __weak typeof(self) weakSelf = self;
    self.chat.onUnread = ^(NSInteger unread) {
        weakSelf.chatUnread = unread;
        [weakSelf refreshBadge];
    };
    self.notif.onLoaded = ^(NSInteger unread) {
        weakSelf.notifUnread = unread;
        [weakSelf refreshBadge];
    };
    /* 通讯录：论坛与消息都从这里进 */
    __weak typeof(self) weakContacts = self;
    __weak typeof(self) weakTab = self;
    self.contacts.onOpenForum = ^{
        MainTabController *strong = weakContacts;
        if (!strong) { return; }
        [strong.contactsNav pushViewController:strong.forum animated:YES];
        [strong.forum reloadPosts];
    };
    self.contacts.onOpenNotif = ^{
        MainTabController *strong = weakContacts;
        if (!strong) { return; }
        [strong.contactsNav pushViewController:strong.notif animated:YES];
        [strong.notif loadNotifs];
    };
    self.contacts.onNotifyLoaded = ^(NSInteger unread) {
        MainTabController *strong = weakTab;
        if (!strong) { return; }
        strong.notifUnread = unread;
        [strong refreshBadge];
    };
    self.me.onLogout = ^{
        MainTabController *strong = weakSelf;
        if (!strong) { return; }
        [[LGPoller shared] stop];
        UIWindow *window = strong.view.window;
        window.rootViewController = [[AccountViewController alloc] init];
        [UIView transitionWithView:window duration:0.3 options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{ [window makeKeyAndVisible]; } completion:nil];
    };

    self.bar = [[LGBar alloc] initWithTitles:@[@"好友", @"通讯录", @"我的"]
                                    symbols:@[@"bubble.left.and.bubble.right.fill", @"person.2.fill", @"person.crop.circle.fill"]];
    self.bar.badgeIndex = 0;
    self.bar.onSelect = ^(NSInteger index) { [weakSelf switchTo:index]; };
    /* 长按「好友」：从底部弹半屏未读面板 */
    self.bar.onLongPress = ^(NSInteger index) {
        if (index != 0) { return; }
        MainTabController *strong = weakSelf;
        if (!strong) { return; }
        LGUnreadSheetPresent(strong.chatNav);
    };
    self.chatNav.delegate = self;
    self.contactsNav.delegate = self;
    self.meNav.delegate = self;
    [self.view addSubview:self.bar];

    if (LGConceptUIEnabled() || LGKawaiiOn()) {
        for (UINavigationController *nav in @[self.chatNav, self.contactsNav, self.meNav]) {
            nav.view.backgroundColor = [UIColor clearColor];
        }
    }
    if (LGKawaiiOn()) {
        for (UIViewController *page in @[self.chat, self.contacts, self.me]) {
            page.view.backgroundColor = [UIColor clearColor];
        }
    }
    if (LGKawaiiOn()) {
        self.bar.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.94];
        self.bar.layer.shadowColor = [UIColor colorWithRed:0.71 green:0.55 blue:0.55 alpha:1].CGColor;
        self.bar.layer.shadowOpacity = 0.18;
        self.bar.layer.shadowRadius = 14;
        self.bar.layer.shadowOffset = CGSizeMake(0, 5);
    }

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(barStyleChanged)
                                                 name:@"LGBarStyleChanged" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(feedLoaded:)
                                                 name:@"LGFeedLoaded" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(callEvent:)
                                                 name:@"LGCallSignal" object:nil];

    if (LGIsGuest()) {
        UILabel *banner = LBL(CGRectMake(0, 0, self.view.bounds.size.width, 30),
                              @"游客模式 · 仅可浏览界面，联网功能需登录后使用", 11, UIFontWeightSemibold, [UIColor whiteColor]);
        banner.textAlignment = NSTextAlignmentCenter;
        banner.backgroundColor = [UIColor colorWithRed:0.85 green:0.45 blue:0.15 alpha:1.0];
        banner.tag = 910;
        banner.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [self.view addSubview:banner];
    }
    [self switchTo:0];
    [self.notif loadNotifs];
    if (!LGIsGuest()) { LGPreloadStickers(); [[LGPoller shared] start]; }

}

- (void)navigationController:(UINavigationController *)navigationController willShowViewController:(UIViewController *)viewController animated:(BOOL)animated {
    BOOL isRoot = (navigationController == self.chatNav && viewController == self.chat) ||
                  (navigationController == self.meNav && viewController == self.me) ||
                  (navigationController == self.contactsNav && viewController == self.contacts);
    self.bar.hidden = !isRoot;
    if (!isRoot) {
        self.chatNav.view.frame = self.container.bounds;
        self.meNav.view.frame = self.container.bounds;
    }
}

- (void)refreshBadge {
    [self.bar setBadgeHidden:(self.chatUnread + self.notifUnread) == 0];
}

- (void)callEvent:(NSNotification *)note {
    /* 语音、视频通话已下架，服务端信号不再弹窗 */
    return;
    NSDictionary *event = [note.object isKindOfClass:[NSDictionary class]] ? note.object : nil;
    if (!event) { return; }
    if (![STR(event[@"action"]) isEqualToString:@"ring"]) { return; }
    NSInteger from = [event[@"from"] integerValue];
    if (from <= 0 || from == [LGMeId() integerValue]) { return; }
    if ([CallViewController current]) { return; }
    NSString *name = STR(event[@"fromName"]);
    if (!name.length) { name = @"对方"; }
    CallViewController *call = [[CallViewController alloc] initWithPeer:from name:name
                                                                   kind:STR(event[@"kind"])
                                                                   room:STR(event[@"room"]) incoming:YES];
    call.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:call animated:YES completion:nil];
}

- (void)barStyleChanged {
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
    [self.bar setNeedsLayout];
}

- (void)feedLoaded:(NSNotification *)note {
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat h = self.view.bounds.size.height;
    CGFloat w = self.view.bounds.size.width;
    self.container.frame = self.view.bounds;
    NSInteger barStyle = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.barStyle"];
    if (barStyle < 0 || barStyle > 9) {
        barStyle = 0;
        [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"lg.barStyle"];
    }
    if (barStyle == 1) {
        self.bar.frame = CGRectMake(0, h - self.view.safeAreaInsets.bottom - 64, w, 64 + self.view.safeAreaInsets.bottom);
    } else if (barStyle == 3) {
        self.bar.frame = CGRectMake(0, h - self.view.safeAreaInsets.bottom - 58, w, 58 + self.view.safeAreaInsets.bottom);
    } else if (barStyle == 4) {
        self.bar.frame = CGRectMake(10, h - self.view.safeAreaInsets.bottom - 74, w - 20, 70);
    } else if (barStyle == 5) {
        self.bar.frame = CGRectMake(0, h - self.view.safeAreaInsets.bottom - 62, w, 62 + self.view.safeAreaInsets.bottom);
    } else if (barStyle == 6) {
        self.bar.frame = CGRectMake((w - 280) / 2, h - self.view.safeAreaInsets.bottom - 64, 280, 54);
    } else if (barStyle == 7) {
        self.bar.frame = CGRectMake(14, h - self.view.safeAreaInsets.bottom - 80, w - 28, 68);
    } else if (barStyle == 8) {
        self.bar.frame = CGRectMake(8, h - self.view.safeAreaInsets.bottom - 76, w - 16, 68);
    } else if (barStyle == 9) {
        self.bar.frame = CGRectMake(12, h - self.view.safeAreaInsets.bottom - 70, w - 24, 56);
    } else {
        self.bar.frame = CGRectMake(16, h - self.view.safeAreaInsets.bottom - 78, w - 32, 66);
    }
    [self.bar lgApplyStyle:barStyle];
    if (self.current == (UIViewController *)self.chatNav || self.current == (UIViewController *)self.meNav ||
        self.current == (UIViewController *)self.contactsNav) {
        self.current.view.frame = self.container.bounds;
    }
}

- (void)switchTo:(NSInteger)index {
    NSArray *pages = @[self.chatNav, self.contactsNav, self.meNav];
    UIViewController *previous = self.current;
    /* 关键：切 tab 只切显示，不销毁也不重建页面，视频播放器与已下载内容都保留 */
    for (UIViewController *page in pages) {
        if (page.view.superview != self.container || !page.parentViewController) {
            if (!page.parentViewController) [self addChildViewController:page];
            page.view.frame = self.container.bounds;
            if (page.view.superview != self.container) [self.container addSubview:page.view];
            [page didMoveToParentViewController:self];
        }
        page.view.hidden = (page != pages[index]);
    }
    UIViewController *target = pages[index];
    self.current = target;
    if (index == 1) { [self.contacts reload]; }
    [self.bar setSelectedIndex:index animated:YES];
    /* 切 tab 时按各自的栈深度恢复底栏可见性（搜索栈里 push 了消息页时保持隐藏） */
    UINavigationController *nav = [target isKindOfClass:[UINavigationController class]] ? (UINavigationController *)target : nil;
    self.bar.hidden = (nav && nav.viewControllers.count > 1);
    if (nav) { nav.view.frame = self.container.bounds; }

    /* 概念版：切页时淡入 + 轻微上浮，跟着底栏的光走 */
    if (self.bar.conceptOn && previous && previous != target && target.view) {
        UIView *incoming = target.view;
        incoming.alpha = 0;
        incoming.transform = CGAffineTransformMakeScale(0.988, 0.988);
        [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.92 initialSpringVelocity:0.35
                             options:UIViewAnimationOptionCurveEaseOut animations:^{
            incoming.alpha = 1;
            incoming.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

- (void)checkVacc {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) { return; }   // 请求失败/登录失效时绝不弹「开通」，避免误判
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (account && STR(account[@"name"]).length) { return; }
        VaccViewController *vacc = [[VaccViewController alloc] init];
        vacc.modalPresentationStyle = UIModalPresentationFullScreen;
        vacc.onDone = ^{
            self_.vaccChecked = NO;
            [vacc dismissViewControllerAnimated:YES completion:nil];
        };
        [self_ presentViewController:vacc animated:YES completion:nil];
    }];
}

@end
