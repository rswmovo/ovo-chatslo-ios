#import "MainTabController.h"

@implementation MainTabController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();

    self.container = [[UIView alloc] initWithFrame:self.view.bounds];
    [self.view addSubview:self.container];

    self.chat = [[ChatListViewController alloc] init];
    self.chatNav = [[UINavigationController alloc] initWithRootViewController:self.chat];
    self.chatNav.navigationBarHidden = YES;

    self.feed = [[FeedViewController alloc] init];
    
    self.search = [[SearchViewController alloc] initWithMoments:@[]];
    UINavigationController *videoNav = [[UINavigationController alloc] initWithRootViewController:self.search];
    videoNav.navigationBarHidden = YES;
    self.videoSearchNav = videoNav;
    self.ai = [[AIChatViewController alloc] init];
    self.aiNav = [[UINavigationController alloc] initWithRootViewController:self.ai];
    self.aiNav.navigationBarHidden = YES;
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
    
    __weak typeof(self) weakAI = self;
    self.ai.onMessages = ^{
        MainTabController *strong = weakAI;
        if (!strong) { return; }
        [strong.aiNav pushViewController:strong.notif animated:YES];
    };
    
    __weak typeof(self) weakForum = self;
    self.forum.onSearch = ^{
        MainTabController *strong = weakForum;
        if (!strong) { return; }
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:strong.search];
        nav.navigationBarHidden = YES;
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        strong.search.onBack = ^{ [nav dismissViewControllerAnimated:YES completion:nil]; };
        [strong presentViewController:nav animated:YES completion:nil];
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

    self.bar = [[LGBar alloc] initWithTitles:@[LGT(@"聊天"), LGT(@"视频"), LGT(@"AI"), LGT(@"论坛"), LGT(@"我的")]
                                    symbols:@[@"bubble.left.and.bubble.right.fill", @"play.rectangle.fill",
                                              @"sparkles", @"text.bubble.fill", @"person.crop.circle.fill"]];
    self.bar.badgeIndex = 0;
    self.bar.onSelect = ^(NSInteger index) { [weakSelf switchTo:index]; };
    self.chatNav.delegate = self;
    self.aiNav.delegate = self;
    self.meNav.delegate = self;
    [self.view addSubview:self.bar];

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
                  (navigationController == self.aiNav && viewController == self.ai);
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
    if (self.feed.moments) { [self.search updateMoments:self.feed.moments]; }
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
    
    self.ai.bottomInset = MAX(0, h - self.bar.frame.origin.y);
    if (self.ai.viewIfLoaded) { [self.ai.view setNeedsLayout]; }
    if (self.current == (UIViewController *)self.chatNav || self.current == (UIViewController *)self.meNav ||
        self.current == (UIViewController *)self.aiNav) {
        self.current.view.frame = self.container.bounds;
    }
}

- (void)switchTo:(NSInteger)index {
    NSArray *pages = @[self.chatNav, self.feed, self.aiNav, self.forum, self.meNav];
    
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
    self.feed.onScreen = (index == 1);
    if (index == 1) { [self.feed resumePlayback]; } else { [self.feed pausePlayback]; }
    [self.bar setSelectedIndex:index animated:YES];
    
    UINavigationController *nav = [target isKindOfClass:[UINavigationController class]] ? (UINavigationController *)target : nil;
    self.bar.hidden = (nav && nav.viewControllers.count > 1);
    if (nav) { nav.view.frame = self.container.bounds; }
    if (index == 3) { [self.forum reloadPosts]; }
    if (index == 1) { [self checkVacc]; }
}

- (void)checkVacc {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) { return; }   
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (account && STR(account[@"name"]).length) { return; }
        VaccViewController *vacc = [[VaccViewController alloc] init];
        vacc.modalPresentationStyle = UIModalPresentationFullScreen;
        vacc.onDone = ^{
            self_.vaccChecked = NO;
            [vacc dismissViewControllerAnimated:YES completion:^{
                [self_.feed loadFeed];
            }];
        };
        [self_ presentViewController:vacc animated:YES completion:nil];
    }];
}

@end
