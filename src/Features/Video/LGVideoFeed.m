#import "LGUmbrella.h"

#pragma mark - 首页视频流


@implementation FeedViewController

- (void)showProfileLoading {
    [self hideProfileLoading];
    UIView *mask = [[UIView alloc] initWithFrame:self.view.bounds];
    mask.tag = 7300;
    mask.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    mask.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.26];
    UIActivityIndicatorView *spin = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
    spin.color = [UIColor whiteColor];
    spin.center = CGPointMake(CGRectGetWidth(mask.bounds) / 2, CGRectGetHeight(mask.bounds) / 2);
    [spin startAnimating];
    [mask addSubview:spin];
    [self.view addSubview:mask];
}

- (void)hideProfileLoading {
    [[self.view viewWithTag:7300] removeFromSuperview];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();

    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.scroll.pagingEnabled = YES;
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.delegate = self;
    self.scroll.backgroundColor = M3Surface();
    [self.view addSubview:self.scroll];

    self.statusLabel = LBL(CGRectZero, @"正在拉取视频…", 14, UIFontWeightRegular, M3Variant());
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];

    self.refresh = [[UIRefreshControl alloc] init];
    [self.refresh addTarget:self action:@selector(loadFeed) forControlEvents:UIControlEventValueChanged];
    [self.scroll addSubview:self.refresh];

    [self loadCachedFeed];
    [self loadFeed];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.scroll.frame = self.view.bounds;
    self.statusLabel.frame = CGRectMake(20, self.view.bounds.size.height / 2 - 20,
                                        self.view.bounds.size.width - 40, 40);
    [self layoutCells];
}

- (void)layoutCells {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat inset = 12;
    CGFloat barSpace = 96;
    CGFloat cellHeight = h;
    for (NSUInteger i = 0; i < self.cells.count; i++) {
        LGVideoCell *cell = self.cells[i];
        cell.frame = CGRectMake(inset, i * cellHeight + 8 + self.view.safeAreaInsets.top,
                                w - inset * 2, h - barSpace - self.view.safeAreaInsets.top);
    }
    self.scroll.contentSize = CGSizeMake(w, cellHeight * self.cells.count);
    self.scroll.contentInset = UIEdgeInsetsMake(0, 0, barSpace, 0);
}

- (void)loadCachedFeed {
    NSArray *cached = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.feed.cache.v1"];
    if (!cached.count) { return; }
    NSMutableArray *valid = [NSMutableArray array];
    for (id item in cached) { if ([item isKindOfClass:[NSDictionary class]]) { [valid addObject:item]; } }
    if (!valid.count) { return; }
    self.moments = valid;
    [self renderMoments:valid];
}

- (void)saveFeedToCache:(NSArray *)moments {
    NSMutableArray *valid = [NSMutableArray array];
    for (id item in moments) { if ([item isKindOfClass:[NSDictionary class]]) { [valid addObject:item]; } }
    if (valid.count) { [[NSUserDefaults standardUserDefaults] setObject:valid forKey:@"lg.feed.cache.v1"]; }
}

- (void)appendNewMoments:(NSArray *)feed {
    NSMutableSet *ids = [NSMutableSet set];
    for (NSDictionary *m in self.moments) {
        NSString *mid = STR(m[@"id"]);
        if (mid.length) { [ids addObject:mid]; }
    }
    NSMutableArray *newItems = [NSMutableArray array];
    for (id item in feed) {
        if (![item isKindOfClass:[NSDictionary class]]) { continue; }
        NSString *mid = STR(item[@"id"]);
        if (mid.length && [ids containsObject:mid]) { continue; }
        if (mid.length) { [ids addObject:mid]; }
        [newItems addObject:item];
    }
    if (!newItems.count) { return; }
    NSMutableArray *merged = [self.moments mutableCopy];
    [merged addObjectsFromArray:newItems];
    self.moments = merged;
    for (NSDictionary *moment in newItems) {
        LGVideoCell *cell = [self cellForMoment:moment];
        if (!cell) { continue; }
        [self.scroll addSubview:cell];
        [self.cells addObject:cell];
    }
    [self layoutCells];
    if (self.onScreen) { [self resumePlayback]; }
}

- (void)loadFeed {
    __weak typeof(self) weakSelf = self;
    [LGAPI getRetry:@"/vfeed" tries:2 completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_.refresh endRefreshing];
        if (error) {
            self_.statusLabel.text = [NSString stringWithFormat:@"网络错误：%@", error.localizedDescription];
            return;
        }
        if ([json[@"ok"] boolValue] == NO) {
            NSString *message = STR(json[@"error"]).length ? STR(json[@"error"]) : @"拉取失败";
            self_.statusLabel.text = message;
            if ([message containsString:@"视频账号"]) { [self_ showVaccEntry]; }
            return;
        }
        NSArray *all = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        NSArray *moments = all.count > 30 ? [all subarrayWithRange:NSMakeRange(0, 30)] : all;
        [self_ saveFeedToCache:moments];
        if (!self_.moments.count) {
            self_.moments = moments;
            [self_ renderMoments:moments];
        } else {
            [self_ appendNewMoments:moments];
        }
    }];
}

- (void)showVaccEntry {
    if ([self.view viewWithTag:800]) { return; }
    UIButton *button = FILLED(CGRectMake(40, self.view.bounds.size.height / 2 + 26,
                                         self.view.bounds.size.width - 80, 46), @"去开通视频号", self, @selector(vaccTapped));
    button.tag = 800;
    [self.view addSubview:button];
}

- (void)vaccTapped {
    Class cls = NSClassFromString(@"VaccViewController");
    if (!cls) { return; }
    UIViewController *page = [[cls alloc] init];
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    __weak UIViewController *weakPage = page;
    void (^done)(void) = ^{
        [weakPage dismissViewControllerAnimated:YES completion:^{ [weakSelf loadFeed]; }];
    };
    [page setValue:[done copy] forKey:@"onDone"];
    [self presentViewController:page animated:YES completion:nil];
}

- (LGVideoCell *)cellForMoment:(NSDictionary *)moment {
    if (![moment isKindOfClass:[NSDictionary class]]) { return nil; }
    __weak typeof(self) weakSelf = self;
    LGVideoCell *cell = [[LGVideoCell alloc] initWithFrame:CGRectZero];
    cell.onComment = ^(NSDictionary *m) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        CommentViewController *sheet = [[CommentViewController alloc] initWithMoment:m];
        sheet.modalPresentationStyle = UIModalPresentationOverFullScreen;
        sheet.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
        sheet.onChanged = ^{
            /* 只把这一个视频的评论写回本地，别整页重拉，否则发一条评论要等整个 feed */
            typeof(self) strong = weakSelf;
            if (!strong) { return; }
            NSMutableArray *list = [strong.moments mutableCopy];
            NSInteger mid = [m[@"id"] integerValue];
            for (NSUInteger i = 0; i < list.count; i++) {
                NSDictionary *item = list[i];
                if ([item[@"id"] integerValue] != mid) { continue; }
                NSMutableDictionary *copy = [item mutableCopy];
                copy[@"comments"] = [sheet.comments copy];
                list[i] = copy;
                break;
            }
            strong.moments = list;
            for (LGVideoCell *c in strong.cells) {
                if ([[c.moment objectForKey:@"id"] integerValue] == mid) { [c configure:c.moment]; }
            }
        };
        [self_ presentViewController:sheet animated:YES completion:nil];
    };
    __weak LGVideoCell *weakCell = cell;
    cell.onLike = ^(NSDictionary *m) {
        typeof(self) self_ = weakSelf;
        LGVideoCell *cell_ = weakCell;
        if (!self_ || !cell_) { return; }
        NSArray *oldLikes = [m[@"likes"] isKindOfClass:[NSArray class]] ? m[@"likes"] : @[];
        NSString *me = LGMeId();
        BOOL liked = NO;
        for (id who in oldLikes) { if ([STR(who) isEqualToString:me]) { liked = YES; break; } }
        BOOL next = !liked;
        NSInteger count = (NSInteger)oldLikes.count + (next ? 1 : -1);
        if (count < 0) count = 0;
        NSInteger comments = [m[@"comments"] isKindOfClass:[NSArray class]] ? [m[@"comments"] count] : 0;
        [cell_ applyLiked:next];
        cell_.countLabel.text = [NSString stringWithFormat:@"%ld 赞 · %ld 评", (long)count, (long)comments];
        [LGAPI post:@"/like" body:@{@"moment_id": STR(m[@"id"])} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error || [json[@"ok"] isEqual:@NO]) {
                    [cell_ applyLiked:liked];
                    cell_.countLabel.text = [NSString stringWithFormat:@"%ld 赞 · %ld 评", (long)oldLikes.count, (long)comments];
                    LGToast(error ? error.localizedDescription : @"点赞失败");
                    return;
                }
                BOOL serverLiked = [json[@"liked"] boolValue];
                NSInteger serverCount = [json[@"likes"] integerValue];
                [cell_ applyLiked:serverLiked];
                cell_.countLabel.text = [NSString stringWithFormat:@"%ld 赞 · %ld 评", (long)serverCount, (long)comments];
            });
        }];
    };
    cell.onAuthor = ^(NSDictionary *m) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSInteger uid = [m[@"user_id"] integerValue];
        if (uid <= 0) {
            NSDictionary *author = [m[@"author"] isKindOfClass:[NSDictionary class]] ? m[@"author"] : nil;
            uid = [author[@"id"] integerValue];
        }
        if (uid <= 0) { LGToast(@"拿不到作者主页"); return; }
        /* 主页还没加载出来时不打开新页，先在原地转圈；拿到资料再进 */
        if (self_.profileLoading) { return; }
        self_.profileLoading = YES;
        [self_ showProfileLoading];
        __weak typeof(self_) weakFeed = self_;
        [LGAPI get:[NSString stringWithFormat:@"/profile?id=%ld", (long)uid] completion:^(NSDictionary *json, NSError *error) {
            FeedViewController *feed = weakFeed;
            if (!feed) { return; }
            feed.profileLoading = NO;
            [feed hideProfileLoading];
            if (error) { LGToast(@"主页加载失败，请稍后重试"); return; }
            NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            if (!user) { LGToast(@"这个主页还在准备中"); return; }
            VaccHomeViewController *home = [[VaccHomeViewController alloc] initWithUid:uid];
            if (feed.navigationController) { [feed.navigationController pushViewController:home animated:YES]; }
            else {
                UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:home];
                nav.navigationBarHidden = YES;
                nav.modalPresentationStyle = UIModalPresentationFullScreen;
                [feed presentViewController:nav animated:YES completion:nil];
            }
        }];
    };
    [cell configure:moment];
    return cell;

}

- (void)renderMoments:(NSArray *)moments {
    for (LGVideoCell *cell in self.cells) { [cell pause]; [cell removeFromSuperview]; }
    self.cells = [NSMutableArray array];

    if (!moments.count) {
        self.statusLabel.text = @"还没有人发视频";
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFeedLoaded" object:self];
        return;
    }
    self.statusLabel.text = @"";

    for (NSDictionary *moment in moments) {
        LGVideoCell *cell = [self cellForMoment:moment];
        if (!cell) { continue; }
        [self.scroll addSubview:cell];
        [self.cells addObject:cell];
    }
    [self layoutCells];
    if (self.onScreen) { [self resumePlayback]; }
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFeedLoaded" object:self];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    self.onScreen = YES;
    [self resumePlayback];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    self.onScreen = NO;
    [self pausePlayback];
}

- (void)prepareNextTwo:(NSInteger)index {
    for (NSInteger i = index + 1; i <= index + 2 && i < (NSInteger)self.cells.count; i++) {
        [self.cells[(NSUInteger)i] preload];
    }
}

- (void)resumePlayback {
    if (!self.cells.count) { return; }
    CGFloat h = self.view.bounds.size.height;
    if (h <= 0) { return; }
    NSInteger index = (NSInteger)(self.scroll.contentOffset.y / h);
    for (NSUInteger i = 0; i < self.cells.count; i++) {
        LGVideoCell *cell = self.cells[i];
        if ((NSInteger)i == index && self.onScreen) { [cell play]; }
        else { [cell pause]; }
    }
    if (self.onScreen) { [self prepareNextTwo:index]; }
}

- (void)pausePlayback {
    for (LGVideoCell *cell in self.cells) { [cell pause]; }
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    CGFloat h = self.view.bounds.size.height;
    NSInteger index = (NSInteger)(scrollView.contentOffset.y / h);
    for (NSUInteger i = 0; i < self.cells.count; i++) {
        LGVideoCell *cell = self.cells[i];
        if ((NSInteger)i == index) { [cell play]; }
        else { [cell pause]; }
    }
    [self prepareNextTwo:index];
}

@end
