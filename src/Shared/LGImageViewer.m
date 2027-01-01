#import "LGUmbrella.h"

#pragma mark - 图片查看器（点开可缩放）


@implementation LGPhotoViewer

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    scroll.delegate = self;
    scroll.minimumZoomScale = 1.0;
    scroll.maximumZoomScale = 4.0;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.bouncesZoom = YES;
    [self.view addSubview:scroll];

    UIImageView *iv = [[UIImageView alloc] initWithFrame:scroll.bounds];
    iv.tag = 8801;
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    iv.userInteractionEnabled = YES;
    [scroll addSubview:iv];
    if (self.image) { iv.image = self.image; }
    if (self.url.length && !self.image) {
        __weak typeof(self) weakSelf = self;
        [LGMedia imageFor:self.url completion:^(UIImage *img) {
            typeof(self) self_ = weakSelf;
            if (!self_ || !img) { return; }
            UIImageView *view = (UIImageView *)[self_.view viewWithTag:8801];
            if (view) { view.image = img; }
        }];
    }

    UITapGestureRecognizer *single = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapClose)];
    single.numberOfTapsRequired = 1;
    [self.view addGestureRecognizer:single];
    UITapGestureRecognizer *doubleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(doubleTapped:)];
    doubleTap.numberOfTapsRequired = 2;
    [self.view addGestureRecognizer:doubleTap];
    [single requireGestureRecognizerToFail:doubleTap];
}

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView {
    return [self.view viewWithTag:8801];
}

- (void)tapClose { [self dismissViewControllerAnimated:NO completion:nil]; }

- (void)doubleTapped:(UITapGestureRecognizer *)tap {
    UIScrollView *scroll = nil;
    for (UIView *v in self.view.subviews) { if ([v isKindOfClass:[UIScrollView class]]) { scroll = (UIScrollView *)v; } }
    if (!scroll) { return; }
    if (scroll.zoomScale > 1.05) {
        [scroll setZoomScale:1.0 animated:YES];
    } else {
        CGPoint point = [tap locationInView:[self.view viewWithTag:8801]];
        CGFloat side = scroll.bounds.size.width / 2.4;
        [scroll zoomToRect:CGRectMake(point.x - side / 2, point.y - side / 2, side, side) animated:YES];
    }
}

@end



NSString *LGForumReplyAudioURL(NSDictionary *reply) {
    id raw = reply[@"audio"];
    if ([raw isKindOfClass:[NSDictionary class]]) { raw = ((NSDictionary *)raw)[@"url"]; }
    NSString *url = AbsoluteURL(STR(raw));
    return url.length ? url : @"";
}

/* 论坛评论语音：先下到内存再播，避免直连 403 */
void LGPlayForumAudio(NSString *raw) {
    NSString *url = LGShareURL(AbsoluteURL(raw));
    if (!url.length) { return; }
    [gForumAudioPlayer stop];
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback withOptions:0 error:nil];
    [session setActive:YES error:nil];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    NSString *ck = LGCookieHeader();
    if (ck.length) { [req setValue:ck forHTTPHeaderField:@"Cookie"]; }
    [[[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
        if (!data.length) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"语音加载失败"); });
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            gForumAudioPlayer = [[AVAudioPlayer alloc] initWithData:data error:nil];
            [gForumAudioPlayer play];
        });
    }] resume];
}

/* 论坛语音：只负责把音频拿下来，播放与进度交给页面 */
void LGLoadForumAudio(NSString *raw, void (^done)(AVAudioPlayer *player)) {
    NSString *url = LGShareURL(AbsoluteURL(raw));
    if (!url.length) { if (done) { done(nil); } return; }
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback withOptions:0 error:nil];
    [session setActive:YES error:nil];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    NSString *ck = LGCookieHeader();
    if (ck.length) { [req setValue:ck forHTTPHeaderField:@"Cookie"]; }
    [[[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
        AVAudioPlayer *player = data.length ? [[AVAudioPlayer alloc] initWithData:data error:nil] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{ if (done) { done(player); } });
    }] resume];
}




/* 论坛请求：连不上就静默重试，三次都挂才交给弹窗，中间不弹任何提示 */
void LGForumGet(NSString *path, NSInteger attempt, void (^done)(NSDictionary *json, NSError *error)) {
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        BOOL failed = (error != nil) || ![json isKindOfClass:[NSDictionary class]] || [json[@"ok"] isEqual:@NO];
        if (!failed) { done(json, nil); return; }
        if (attempt < 3) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                LGForumGet(path, attempt + 1, done);
            });
            return;
        }
        NSError *err = error ?: [NSError errorWithDomain:@"LGNet" code:-1009
                                                   userInfo:@{NSLocalizedDescriptionKey: @"连不上服务器"}];
        done(nil, err);
    }];
}

/* 连不上服务器：一个 X、一句提示，重试 / 退出 */
void LGShowNetFailDialog(UIViewController *host, void (^retry)(void), void (^leave)(void)) {
    if (!host || !host.view) { if (retry || leave) { } return; }
    UIView *old = [host.view viewWithTag:8899];
    if (old) { return; }
    UIView *dim = [[UIView alloc] initWithFrame:host.view.bounds];
    dim.tag = 8899;
    dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.36];
    dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [host.view addSubview:dim];

    CGFloat w = MIN(host.view.bounds.size.width - 72, 300);
    CGFloat h = 232;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((host.view.bounds.size.width - w) / 2,
                                                           (host.view.bounds.size.height - h) / 2, w, h)];
    card.backgroundColor = M3Surface();
    card.layer.cornerRadius = 24;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [dim addSubview:card];

    UIView *ring = [[UIView alloc] initWithFrame:CGRectMake((w - 60) / 2, 26, 60, 60)];
    ring.backgroundColor = M3Container();
    ring.layer.cornerRadius = 30;
    [card addSubview:ring];
    UIImageView *x = [[UIImageView alloc] initWithFrame:CGRectMake(16, 16, 28, 28)];
    x.image = [UIImage systemImageNamed:@"xmark"];
    x.tintColor = M3Variant();
    x.contentMode = UIViewContentModeScaleAspectFit;
    [ring addSubview:x];

    UILabel *msg = LBL(CGRectMake(16, 100, w - 32, 22), @"连不上服务器，请确认网络", 15, UIFontWeightSemibold, M3OnSurface());
    msg.textAlignment = NSTextAlignmentCenter;
    [card addSubview:msg];
    UILabel *sub = LBL(CGRectMake(16, 126, w - 32, 18), @"已经自动试了 3 次", 12, UIFontWeightRegular, M3Variant());
    sub.textAlignment = NSTextAlignmentCenter;
    [card addSubview:sub];

    UIButton *again = FILLED(CGRectMake(18, 162, (w - 46) / 2, 44), @"重试", nil, nil);
    [again addTarget:nil action:nil forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:again];
    UIButton *quit = BTN(CGRectMake(18 + (w - 46) / 2 + 10, 162, (w - 46) / 2, 44), @"退出", nil, nil);
    quit.backgroundColor = M3Container();
    [quit setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [card addSubview:quit];

    /* 用 block 直接挂在按钮上，免得再造两个 selector */
    [again addAction:[UIAction actionWithHandler:^(__unused UIAction *a) {
        [dim removeFromSuperview];
        if (retry) { retry(); }
    }] forControlEvents:UIControlEventTouchUpInside];
    [quit addAction:[UIAction actionWithHandler:^(__unused UIAction *a) {
        [dim removeFromSuperview];
        if (leave) { leave(); }
    }] forControlEvents:UIControlEventTouchUpInside];
}

@implementation LGForumFavViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat top = 100;
    if (!self.embedded) {
        UIButton *back = BTN(CGRectMake(10, 52, 40, 34), @"‹", self, @selector(backTapped));
        back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
        [self.view addSubview:back];
        [self.view addSubview:LBL(CGRectMake(56, 56, w - 76, 30), @"我的收藏", 20, UIFontWeightBold, M3OnSurface())];
    } else {
        top = 8;
    }
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, top, w, self.view.bounds.size.height - top) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 92;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.rows = [[LGForumFavList() reverseObjectEnumerator] allObjects];
    [self.table reloadData];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return MAX(1, (NSInteger)self.rows.count);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    CGFloat w = tableView.bounds.size.width;
    if (!self.rows.count) {
        UILabel *empty = LBL(CGRectMake(0, 48, w, 24), @"还没有收藏的帖子", 13, UIFontWeightRegular, M3Variant());
        empty.textAlignment = NSTextAlignmentCenter;
        [cell.contentView addSubview:empty];
        return cell;
    }
    NSDictionary *post = self.rows[indexPath.row];
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 6, w - 32, 80)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 18;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];
    UILabel *name = LBL(CGRectMake(14, 10, w - 90, 18), STR(post[@"name"]).length ? STR(post[@"name"]) : @"用户", 12, UIFontWeightSemibold, M3Primary());
    [card addSubview:name];
    UILabel *text = LBL(CGRectMake(14, 30, w - 76, 40), STR(post[@"text"]), 13, UIFontWeightRegular, M3OnSurface());
    text.numberOfLines = 2;
    [card addSubview:text];
    UIButton *del = BTN(CGRectMake(w - 68, 10, 36, 30), @"", self, @selector(removeTapped:));
    [del setImage:[UIImage systemImageNamed:@"bookmark.fill"] forState:UIControlStateNormal];
    del.tintColor = M3Primary();
    del.tag = indexPath.row;
    [card addSubview:del];
    return cell;
}

- (void)removeTapped:(UIButton *)sender {
    NSInteger index = sender.tag;
    if (index < 0 || index >= (NSInteger)self.rows.count) { return; }
    LGForumFavToggle(self.rows[index]);
    self.rows = [[LGForumFavList() reverseObjectEnumerator] allObjects];
    [self.table reloadData];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.row >= (NSInteger)self.rows.count) { return; }
    ForumDetailViewController *page = [[ForumDetailViewController alloc] initWithPost:self.rows[indexPath.row]];
    [self.navigationController pushViewController:page animated:YES];
}

@end

@implementation ForumViewController {
    UIView *_pane;
    LGForumFavViewController *_favVC;
    LGForumAccountVC *_meVC;
    LGForumChatListVC *_chatVC;
    NSInteger _tab;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.posts = [NSMutableArray array];
    self.expandedIds = [NSMutableSet set];
    self.page = 0;
    self.hasMore = YES;
    CGFloat w = self.view.bounds.size.width;

    /* 论坛并进通讯录后是 push 进来的，需要返回键 */
    CGFloat titleX = 24;
    if (self.navigationController) {
        UIButton *back = BTN(CGRectMake(10, 58, 40, 36), @"‹", self, @selector(forumBackTapped));
        back.titleLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightMedium];
        [back setTitleColor:M3OnSurface() forState:UIControlStateNormal];
        [self.view addSubview:back];
        titleX = 56;
    }
    UILabel *title = LBL(CGRectMake(titleX, 62, 200, 30), @"论坛", 26, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];

    UIButton *favEntry = [UIButton buttonWithType:UIButtonTypeSystem];
    favEntry.frame = CGRectMake(w - 110, 60, 40, 40);
    [favEntry setImage:[UIImage systemImageNamed:@"bookmark"] forState:UIControlStateNormal];
    favEntry.tintColor = M3Primary();
    [favEntry addTarget:self action:@selector(favEntryTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:favEntry];


    UIButton *search = [UIButton buttonWithType:UIButtonTypeSystem];
    search.frame = CGRectMake(w - 64, 60, 40, 40);
    [search setImage:[UIImage systemImageNamed:@"magnifyingglass"] forState:UIControlStateNormal];
    search.tintColor = M3Primary();
    search.backgroundColor = M3Container();
    search.layer.cornerRadius = 20;
    search.layer.cornerCurve = kCACornerCurveContinuous;
    [search addTarget:self action:@selector(searchTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:search];
    __weak typeof(self) weakSearch = self;
    self.onSearch = ^{
        typeof(self) self_ = weakSearch;
        if (!self_) { return; }
        LGForumSearchVC *page = [[LGForumSearchVC alloc] init];
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
        nav.navigationBarHidden = YES;
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        [self_ presentViewController:nav animated:YES completion:nil];
    };

    /* 底部导航：帖子 / 收藏 / 我的主页（每个 tab 只一个图标 + 一行文字） */
    UIView *nav = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 64)];
    nav.tag = 9700;
    nav.backgroundColor = M3Container();
    [self.view addSubview:nav];
    UIView *navLine = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 0.5)];
    navLine.backgroundColor = [M3Variant() colorWithAlphaComponent:0.18];
    [nav addSubview:navLine];

    NSArray *titles = @[ @"帖子", @"收藏", @"私聊", @"我的主页" ];
    NSArray *icons = @[ @"text.bubble.fill", @"bookmark", @"bubble.left.and.bubble.right", @"person.crop.circle" ];
    for (NSInteger i = 0; i < 4; i++) {
        CGFloat cellW = w / 4.0;
        UIView *box = [[UIView alloc] initWithFrame:CGRectMake(cellW * i, 0, cellW, 64)];
        UIImageView *ic = [[UIImageView alloc] initWithFrame:CGRectMake((cellW - 22) / 2, 11, 22, 22)];
        ic.image = LGIconImage(icons[i], 22);
        ic.contentMode = UIViewContentModeScaleAspectFit;
        ic.tintColor = (i == 0) ? M3Primary() : M3Variant();
        ic.tag = 9730 + i;
        [box addSubview:ic];
        UILabel *lb = LBL(CGRectMake(0, 37, cellW, 15), titles[i], 10.5, UIFontWeightMedium,
                         (i == 0) ? M3Primary() : M3Variant());
        lb.textAlignment = NSTextAlignmentCenter;
        lb.tag = 9710 + i;
        [box addSubview:lb];
        UIButton *hit = [UIButton buttonWithType:UIButtonTypeCustom];
        hit.frame = box.bounds;
        hit.tag = 9720 + i;
        [hit addTarget:self action:@selector(navTapped:) forControlEvents:UIControlEventTouchUpInside];
        [box addSubview:hit];
        [nav addSubview:box];
    }

    /* 中间内容区：收藏和我的主页都塞这里，底部栏一直在 */
    _pane = [[UIView alloc] initWithFrame:CGRectMake(0, 100, w, 300)];
    _pane.hidden = YES;
    _pane.backgroundColor = M3Surface();
    [self.view addSubview:_pane];

    /* 右下角 FAB：M3 规范 56×56、圆角 16dp、纯色 primary、24dp 加号 */
    UIView *fab = [[UIView alloc] initWithFrame:CGRectMake(w - 124, 0, 108, 50)];
    fab.tag = 9600;
    fab.backgroundColor = M3PrimaryContainer();
    fab.layer.cornerRadius = 16;
    fab.layer.cornerCurve = kCACornerCurveContinuous;
    fab.layer.shadowColor = [UIColor blackColor].CGColor;
    fab.layer.shadowOpacity = 0.35;
    fab.layer.shadowRadius = 14;
    fab.layer.shadowOffset = CGSizeMake(0, 6);
    UIImageView *plus = [[UIImageView alloc] initWithFrame:CGRectMake(14, 15, 20, 20)];
    plus.image = [UIImage systemImageNamed:@"square.and.pencil"];
    plus.tintColor = M3Primary();
    plus.contentMode = UIViewContentModeScaleAspectFit;
    [fab addSubview:plus];
    UILabel *fabLabel = LBL(CGRectMake(40, 14, 60, 22), @"发动态", 13.5, UIFontWeightSemibold, M3Primary());
    [fab addSubview:fabLabel];
    UIButton *hit = [UIButton buttonWithType:UIButtonTypeCustom];
    hit.frame = fab.bounds;
    [hit addTarget:self action:@selector(composeTapped) forControlEvents:UIControlEventTouchUpInside];
    [fab addSubview:hit];
    [self.view addSubview:fab];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.estimatedRowHeight = 160;
    [self.view addSubview:self.table];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(reloadPosts) forControlEvents:UIControlEventValueChanged];
    self.table.refreshControl = refresh;

    self.emptyLabel = LBL(CGRectZero, @"还没有帖子，点右上角发第一条", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.color = M3Primary();
    self.spinner.hidesWhenStopped = YES;
    [self.view addSubview:self.spinner];

    [self reloadPosts];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    UIView *nav = [self.view viewWithTag:9700];
    if (nav) { nav.frame = CGRectMake(0, h - 64, w, 64); [self.view bringSubviewToFront:nav]; }
    self.table.frame = CGRectMake(0, 100, w, h - 100 - 64);
    self.emptyLabel.frame = CGRectMake(24, 180, w - 48, 24);
    self.spinner.center = CGPointMake(w / 2, 160);
    if (_pane) {
        _pane.frame = CGRectMake(0, 100, w, MAX(160, h - 100 - 64));
        for (UIViewController *child in self.childViewControllers) { child.view.frame = _pane.bounds; }
    }
    UIView *fab = [self.view viewWithTag:9600];
    if (fab) {
        fab.hidden = (_tab != 0);
        fab.frame = CGRectMake(w - 128, h - 140, 108, 50);
        /* 列表是后加的，会盖住按钮，这里把它提回最上层 */
        [self.view bringSubviewToFront:fab];
    }
}

- (void)navTapped:(UIButton *)sender {
    [self switchToTab:sender.tag - 9720];
}

/* 底部栏是真导航：选中就换内容，不新开页面，栏一直在 */
- (void)switchToTab:(NSInteger)idx {
    _tab = idx;
    BOOL first = (idx == 0);
    self.table.hidden = !first;
    _pane.hidden = first;
    if (!first) { [self.spinner stopAnimating]; }

    if (idx == 2) {
        if (!_chatVC) {
            _chatVC = [[LGForumChatListVC alloc] init];
            _chatVC.embedded = YES;
            [self addChildViewController:_chatVC];
            _chatVC.view.frame = _pane.bounds;
            [_pane addSubview:_chatVC.view];
            [_chatVC didMoveToParentViewController:self];
        }
        [_chatVC refresh];
        _chatVC.view.hidden = NO;
        if (_favVC) { _favVC.view.hidden = YES; }
        if (_meVC) { _meVC.view.hidden = YES; }
    } else if (idx == 1) {
        if (!_favVC) {
            _favVC = [[LGForumFavViewController alloc] init];
            _favVC.embedded = YES;
            [self addChildViewController:_favVC];
            _favVC.view.frame = _pane.bounds;
            [_pane addSubview:_favVC.view];
            [_favVC didMoveToParentViewController:self];
        }
        _favVC.view.hidden = NO;
        if (_meVC) { _meVC.view.hidden = YES; }
        if (_chatVC) { _chatVC.view.hidden = YES; }
        _favVC.rows = [[LGForumFavList() reverseObjectEnumerator] allObjects];
        [_favVC.table reloadData];
    } else if (idx == 3) {
        if (!_meVC) {
            _meVC = [[LGForumAccountVC alloc] initWithUid:nil];
            _meVC.embedded = YES;
            [self addChildViewController:_meVC];
            _meVC.view.frame = _pane.bounds;
            [_pane addSubview:_meVC.view];
            [_meVC didMoveToParentViewController:self];
        }
        _meVC.view.hidden = NO;
        if (_favVC) { _favVC.view.hidden = YES; }
        if (_chatVC) { _chatVC.view.hidden = YES; }
    } else {
        if (_favVC) { _favVC.view.hidden = YES; }
        if (_meVC) { _meVC.view.hidden = YES; }
        if (_chatVC) { _chatVC.view.hidden = YES; }
    }

    /* 选中态换色：按 tag 精确取，别扫到别的东西 */
    UIView *nav = [self.view viewWithTag:9700];
    for (UIView *box in nav.subviews) {
        for (NSInteger i = 0; i < 4; i++) {
            UILabel *lb = (UILabel *)[box viewWithTag:9710 + i];
            if (lb) { lb.textColor = (i == idx) ? M3Primary() : M3Variant(); }
            UIImageView *ic = (UIImageView *)[box viewWithTag:9730 + i];
            if (ic) { ic.tintColor = (i == idx) ? M3Primary() : M3Variant(); }
        }
    }
    [self.view bringSubviewToFront:nav];
    UIView *fabV = [self.view viewWithTag:9600];
    if (fabV) { [self.view bringSubviewToFront:fabV]; }
}

- (void)forumHomeTapped {
    LGOpenForumHome(self, nil);
}

- (void)forumBackTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)reloadPosts {
    self.page = 0;
    self.hasMore = YES;
    [self loadPage:1];
}

- (void)loadPage:(NSInteger)page {
    if (self.loading) { return; }
    self.loading = YES;
    if (page > 1) { [self.spinner startAnimating]; }
    NSMutableString *path = [NSMutableString stringWithFormat:@"/forum_posts?page=%ld&size=9", (long)page];
    if (self.tag.length) {
        [path appendFormat:@"&tag=%@", [self.tag stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]]];
    }
    __weak typeof(self) weakSelf = self;
    LGForumGet(path, 1, ^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.loading = NO;
        [self_.spinner stopAnimating];
        [self_.table.refreshControl endRefreshing];
        if (error || json == nil) {
            if (page == 1) {
                self_.hasMore = NO;
                [self_.table reloadData];
                LGShowNetFailDialog(self_, ^{ [self_ reloadPosts]; }, ^{
                    if (self_.navigationController) { [self_.navigationController popViewControllerAnimated:YES]; }
                    else { [self_ dismissViewControllerAnimated:YES completion:nil]; }
                });
            }
            return;
        }
        NSArray *list = [json[@"posts"] isKindOfClass:[NSArray class]] ? json[@"posts"] : @[];
        if (page == 1) { [self_.posts removeAllObjects]; }
        [self_.posts addObjectsFromArray:list];
        self_.page = page;
        self_.hasMore = [json[@"hasMore"] boolValue];
        self_.emptyLabel.hidden = self_.posts.count > 0;
        [self_.table reloadData];
        if (page == 1) { LGForumReplyCacheReset(); }
        [self_ prefetchReplies:list];
    });
}

- (void)favEntryTapped {
    [self switchToTab:1];
}

- (void)forumFavTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    NSDictionary *target = nil;
    for (NSDictionary *p in self.posts) {
        if ([p[@"id"] integerValue] == pid) { target = p; break; }
    }
    if (!target) { return; }
    BOOL on = LGForumFavToggle(target);
    LGToast(on ? @"已收藏" : @"已取消收藏");
    [self.table reloadData];
}

- (void)prefetchReplies:(NSArray *)list {
    NSInteger limit = MIN((NSInteger)list.count, 9);
    for (NSInteger i = 0; i < limit; i++) {
        NSInteger pid = [list[i][@"id"] integerValue];
        if (pid <= 0) { continue; }
        NSString *key = [NSString stringWithFormat:@"%ld", (long)pid];
        if (LGForumReplyCache()[key]) { continue; }
        [LGAPI get:[NSString stringWithFormat:@"/forum_replies?id=%ld&page=1&size=20", (long)pid] completion:^(NSDictionary *json, NSError *error) {
            if (error || [json[@"ok"] isEqual:@NO]) { return; }
            NSArray *replies = [json[@"replies"] isKindOfClass:[NSArray class]] ? json[@"replies"] : @[];
            dispatch_async(dispatch_get_main_queue(), ^{
                LGForumReplyCache()[key] = replies;
            });
        }];
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.posts.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *post = self.posts[indexPath.row];
    BOOL expanded = [self.expandedIds containsObject:(post[@"id"] ?: @0)];
    return [LGForumCell heightForPost:post width:tableView.bounds.size.width expanded:expanded];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    LGForumCell *cell = [tableView dequeueReusableCellWithIdentifier:@"forum"];
    if (!cell) { cell = [[LGForumCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"forum"]; }
    NSDictionary *post = self.posts[indexPath.row];
    BOOL expanded = [self.expandedIds containsObject:(post[@"id"] ?: @0)];
    [cell applyPost:post width:tableView.bounds.size.width expanded:expanded target:self];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [self openDetail:self.posts[indexPath.row]];
}

- (void)openDetail:(NSDictionary *)post {
    ForumDetailViewController *page = [[ForumDetailViewController alloc] initWithPost:post];
    page.onChanged = ^{
        // 详情页有新的点赞 / 回复时，回到列表刷新一次
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)forumAuthorTapped:(UITapGestureRecognizer *)sender {
    NSInteger uid = sender.view.tag;
    if (uid <= 0) { return; }
    LGOpenForumHome(self, [NSString stringWithFormat:@"%ld", (long)uid]);
}

- (void)forumExpandTapped:(UIButton *)sender {
    NSNumber *key = @(sender.tag);
    if ([self.expandedIds containsObject:key]) { [self.expandedIds removeObject:key]; }
    else { [self.expandedIds addObject:key]; }
    [self.table reloadData];
}

- (void)forumLikeTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    NSInteger index = NSNotFound;
    for (NSInteger i = 0; i < (NSInteger)self.posts.count; i++) {
        if ([self.posts[i][@"id"] integerValue] == pid) { index = i; break; }
    }
    if (index == NSNotFound) { return; }
    NSMutableDictionary *post = [self.posts[index] mutableCopy];
    BOOL liked = ![post[@"liked"] boolValue];
    post[@"liked"] = @(liked);
    post[@"likeCount"] = @([post[@"likeCount"] integerValue] + (liked ? 1 : -1));
    self.posts[index] = post;
    [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:index inSection:0]]
                      withRowAnimation:UITableViewRowAnimationNone];
    [LGAPI post:@"/forum_like" body:@{@"pid": @(pid)} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)forumCoinTapped:(UIButton *)sender { [self askCoinForPid:sender.tag]; }

- (void)askCoinForPid:(NSInteger)pid {
    NSDictionary *found = nil;
    for (NSDictionary *post in self.posts) {
        if ([post[@"id"] integerValue] == pid) { found = post; break; }
    }
    __weak typeof(self) weakSelf = self;
    [LGForumCoinSheet presentFrom:self
                  totalCoins:[found[@"coinCount"] integerValue]
                     myCoins:[found[@"myCoins"] integerValue]
                      onPick:^(NSInteger count) {
        [weakSelf sendCoinForPid:pid count:count];
    }];
}

- (void)sendCoinForPid:(NSInteger)pid count:(NSInteger)count {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_coin" body:@{@"pid": @(pid), @"count": @(count)} completion:^(NSDictionary *json, NSError *error) {
        NSLog(@"forum_coin %@ %@", @(pid), json ?: error);
        if (error || [json[@"ok"] isEqual:@NO]) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            [self_ applyCoinResult:json pid:pid];
        });
    }];
}

- (void)forumReplyTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    for (NSDictionary *post in self.posts) {
        if ([post[@"id"] integerValue] == pid) { [self openDetail:post]; return; }
    }
}

- (void)applyCoinResult:(NSDictionary *)json pid:(NSInteger)pid {
    LGKawaiiSound(@"kw_coin");
    for (NSInteger i = 0; i < (NSInteger)self.posts.count; i++) {
        if ([self.posts[i][@"id"] integerValue] != pid) { continue; }
        NSMutableDictionary *post = [self.posts[i] mutableCopy];
        if (json[@"coinCount"] != nil) { post[@"coinCount"] = json[@"coinCount"]; }
        if (json[@"myCoins"] != nil) { post[@"myCoins"] = json[@"myCoins"]; }
        self.posts[i] = post;
        [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:i inSection:0]]
                          withRowAnimation:UITableViewRowAnimationNone];
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            for (UITableViewCell *cell in self_.table.visibleCells) {
                for (UIView *view in cell.contentView.subviews) {
                    if (![view isKindOfClass:[UIButton class]] || view.tag != pid) { continue; }
                    UIButton *button = (UIButton *)view;
                    if (button.currentImage == nil) { continue; }
                    [UIView animateWithDuration:0.1 animations:^{
                        button.transform = CGAffineTransformMakeScale(1.18, 1.18);
                    } completion:^(BOOL finished) {
                        [UIView animateWithDuration:0.3 delay:0 usingSpringWithDamping:0.5 initialSpringVelocity:0.8
                                            options:UIViewAnimationOptionCurveEaseOut animations:^{
                            button.transform = CGAffineTransformIdentity;
                        } completion:nil];
                    }];
                }
            }
        });
        return;
    }
}

- (void)searchTapped { if (self.onSearch) { self.onSearch(); } }

- (void)composeTapped {
    ForumComposeViewController *page = [[ForumComposeViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onPublished = ^{
        [weakSelf performSelector:@selector(reloadPosts) withObject:nil afterDelay:0.35];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (!self.hasMore || self.loading) { return; }
    CGFloat offset = scrollView.contentOffset.y;
    CGFloat total = scrollView.contentSize.height;
    if (offset + scrollView.bounds.size.height > total - 200) {
        [self loadPage:self.page + 1];
    }
}

@end


@implementation ForumDetailViewController {
    NSTimer *_voiceTimer;
    NSInteger _voiceTimerTag;
    BOOL _authorFollowKnown;
    BOOL _authorFollowing;
    NSString *_authorIP;
}

- (NSTimer *)voiceTimer { return _voiceTimer; }
- (void)setVoiceTimer:(NSTimer *)t { _voiceTimer = t; }
- (NSInteger)voiceTimerTag { return _voiceTimerTag; }
- (void)setVoiceTimerTag:(NSInteger)tag { _voiceTimerTag = tag; }

- (instancetype)initWithPost:(NSDictionary *)post {
    self = [super init];
    if (self) {
        _post = post;
        _replies = [NSMutableArray array];
        NSArray *cached = LGForumReplyCache()[[NSString stringWithFormat:@"%ld", (long)[post[@"id"] integerValue]]];
        if ([cached isKindOfClass:[NSArray class]]) { [_replies addObjectsFromArray:cached]; }
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    /* 返回：一个浮在帖子上的圆形箭头，不要单独占一栏 */
    UIButton *back = BTN(CGRectMake(10, 46, 44, 40), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:30 weight:UIFontWeightMedium];
    [back setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    back.backgroundColor = [UIColor clearColor];
    back.tag = 7001;
    [self.view addSubview:back];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.table];

    UIView *inputBar = [[UIView alloc] initWithFrame:CGRectMake(0, h - 68, w, 68)];
    inputBar.backgroundColor = M3Container();
    inputBar.tag = 7100;
    [self.view addSubview:inputBar];
    UIView *barLine = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 0.5)];
    barLine.backgroundColor = [M3Variant() colorWithAlphaComponent:0.18];
    [inputBar addSubview:barLine];
    self.inputField = FIELD(CGRectMake(12, 14, w - 104, 40), @"写评论…", NO);
    self.inputField.delegate = self;
    self.inputField.returnKeyType = UIReturnKeySend;
    self.inputField.backgroundColor = M3High();
    self.inputField.layer.cornerRadius = 20;
    self.inputField.layer.cornerCurve = kCACornerCurveContinuous;
    self.inputField.borderStyle = UITextBorderStyleNone;
    self.inputField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 40)];
    self.inputField.leftViewMode = UITextFieldViewModeAlways;
    [inputBar addSubview:self.inputField];
    [self.inputField addTarget:self action:@selector(forumDraftChanged) forControlEvents:UIControlEventEditingChanged];
    /* 评论草稿：退出再进来还在 */
    NSString *forumDraft = [[NSUserDefaults standardUserDefaults] stringForKey:self.forumDraftKey];
    if (forumDraft.length) { self.inputField.text = forumDraft; }
    self.replyTargetLabel = LBL(CGRectMake(16, 0, w - 100, 14), @"", 10, UIFontWeightMedium, M3Primary());
    [inputBar addSubview:self.replyTargetLabel];
    self.sendButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.sendButton.frame = CGRectMake(w - 84, 16, 72, 36);
    self.sendButton.backgroundColor = M3Primary();
    self.sendButton.layer.cornerRadius = 18;
    self.sendButton.layer.cornerCurve = kCACornerCurveContinuous;
    [self.sendButton setTitle:@"发送" forState:UIControlStateNormal];
    [self.sendButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.sendButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.sendButton addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    [inputBar addSubview:self.sendButton];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];

    /* 先把已经有的帖子内容画出来，别等接口回来才有东西 */
    [self rebuildRows];
    [self.table reloadData];
    [self updateEmptyState];
    [self loadDetail];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat bottom = (self.keyboardTop > 0 && self.keyboardTop < h) ? self.keyboardTop : h;
    UIView *bar = [self.view viewWithTag:7100];
    if (bar) { bar.frame = CGRectMake(0, bottom - 64, w, 64); }
    /* 帖子直接从顶部铺，返回箭头压在上面 */
    self.table.frame = CGRectMake(0, 0, w, MAX(120, bottom - 64));
    self.table.contentInset = UIEdgeInsetsMake(8, 0, 8, 0);
    UIView *backBtn = [self.view viewWithTag:7001];
    if (backBtn) { [self.view bringSubviewToFront:backBtn]; }
    [self layoutEmptyLabel];
}

- (void)backTapped {
    if (self.navigationController && self.navigationController.viewControllers.count > 1 &&
        [self.navigationController.viewControllers containsObject:self]) {
        [self.navigationController popViewControllerAnimated:YES];
        return;
    }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)loadDetail {
    NSInteger pid = [self.post[@"id"] integerValue];
    __weak typeof(self) weakSelf = self;
    /* 评论只先拉前 9 条，剩下的等滑到底再说 */
    [self loadRepliesPage:1 more:NO];
    NSString *path = [NSString stringWithFormat:@"/forum_post?id=%ld", (long)pid];
    LGForumGet(path, 1, ^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || json == nil) {
            LGShowNetFailDialog(self_, ^{ [self_ loadDetail]; },
                                ^{ [self_ dismissViewControllerAnimated:YES completion:nil]; });
            return;
        }
        self_.detailTries = 0;
        NSDictionary *post = [json[@"post"] isKindOfClass:[NSDictionary class]] ? json[@"post"] : nil;
        if (post) { self_.post = post; }
        [self_ rebuildRows];
        [self_.table reloadData];
        [self_ updateEmptyState];
    });
}

- (NSString *)displayTextForReply:(NSDictionary *)reply {
    NSString *text = STR(reply[@"text"]);
    NSString *toName = STR(reply[@"toName"]);
    if (toName.length) { text = [NSString stringWithFormat:@"回复 @%@：%@", toName, text]; }
    return text;
}

- (void)rebuildRows {
    if (!self.rows) { self.rows = [NSMutableArray array]; }
    if (!self.expanded) { self.expanded = [NSMutableSet set]; }
    NSMutableDictionary *byId = [NSMutableDictionary dictionary];
    for (NSDictionary *r in self.replies) { byId[[NSString stringWithFormat:@"%ld", (long)[r[@"id"] integerValue]]] = r; }
    NSMutableDictionary *children = [NSMutableDictionary dictionary];
    NSMutableArray *roots = [NSMutableArray array];
    for (NSDictionary *r in self.replies) {
        NSInteger parent = [r[@"parent"] integerValue];
        /* 父级找不到就当根，避免评论被藏起来 */
        NSString *key = [NSString stringWithFormat:@"%ld", (long)parent];
        if (parent > 0 && byId[key]) {
            NSInteger rootId = parent;
            NSDictionary *up = byId[key];
            if ([up[@"parent"] integerValue] > 0) { rootId = [up[@"parent"] integerValue]; }
            NSString *rk = [NSString stringWithFormat:@"%ld", (long)rootId];
            NSMutableArray *arr = children[rk];
            if (!arr) { arr = [NSMutableArray array]; children[rk] = arr; }
            [arr addObject:r];
        } else {
            [roots addObject:r];
        }
    }
    [roots sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        BOOL pa = [a[@"pinned"] boolValue], pb = [b[@"pinned"] boolValue];
        if (pa != pb) { return pa ? NSOrderedAscending : NSOrderedDescending; }
        return [a[@"ts"] integerValue] < [b[@"ts"] integerValue] ? NSOrderedAscending : NSOrderedDescending;
    }];
    [self.rows removeAllObjects];
    for (NSDictionary *root in roots) {
        NSInteger rid = [root[@"id"] integerValue];
        NSString *rk = [NSString stringWithFormat:@"%ld", (long)rid];
        NSArray *kids = children[rk] ?: @[];
        [self.rows addObject:@{@"reply": root, @"isReply": @NO, @"count": @(kids.count)}];
        if ([self.expanded containsObject:@(rid)]) {
            for (NSDictionary *kid in kids) {
                [self.rows addObject:@{@"reply": kid, @"isReply": @YES, @"count": @0}];
            }
        }
    }
}

- (void)toggleThreadTapped:(UIButton *)sender {
    NSNumber *key = @(sender.tag);
    if ([self.expanded containsObject:key]) { [self.expanded removeObject:key]; }
    else { [self.expanded addObject:key]; }
    [self rebuildRows];
    [self.table reloadData];
}

- (void)deleteReplyTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    if (rid <= 0) { return; }
    NSInteger pid = [self.post[@"id"] integerValue];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"删除这条评论？"
                                                                   message:@"删除后其他人也看不到，不能恢复。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [LGAPI post:@"/forum_del_reply" body:@{@"pid": @(pid), @"rid": @(rid), @"id": @(rid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                if (error || [json[@"ok"] isEqual:@NO]) {
                    LGToast(@"服务器暂不支持删除评论");
                    return;
                }
                NSMutableArray *next = [NSMutableArray array];
                for (NSDictionary *r in self_.replies) {
                    if ([r[@"id"] integerValue] != rid) { [next addObject:r]; }
                }
                self_.replies = next;
                [self_ rebuildRows];
                [self_.table reloadData];
                [self_ updateEmptyState];
                LGToast(@"已删除");
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)pinReplyTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    if (rid <= 0) { return; }
    NSInteger pid = [self.post[@"id"] integerValue];
    BOOL pinned = NO;
    for (NSDictionary *r in self.replies) { if ([r[@"id"] integerValue] == rid) { pinned = [r[@"pinned"] boolValue]; break; } }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_pin_reply" body:@{@"pid": @(pid), @"rid": (pinned ? @0 : @(rid))} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"置顶失败，稍后再试"); return; }
            NSMutableArray *next = [NSMutableArray array];
            for (NSDictionary *r in self_.replies) {
                NSMutableDictionary *copy = [r mutableCopy];
                copy[@"pinned"] = @([r[@"id"] integerValue] == rid ? !pinned : NO);
                [next addObject:copy];
            }
            self_.replies = next;
            [self_ rebuildRows];
            [self_.table reloadData];
            LGToast(pinned ? @"已取消置顶" : @"已置顶");
        });
    }];
}

- (void)loadRepliesPage:(NSInteger)target more:(BOOL)more {
    if (self.repliesLoading) { return; }
    self.repliesLoading = YES;
    NSInteger pid = [self.post[@"id"] integerValue];
    __weak typeof(self) weakSelf = self;
    NSString *path = [NSString stringWithFormat:@"/forum_replies?id=%ld&page=%ld&size=9", (long)pid, (long)target];
    LGForumGet(path, 1, ^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.repliesLoading = NO;
            if (error || json == nil) {
                LGShowNetFailDialog(self_, ^{ [self_ loadRepliesPage:target more:more]; },
                                    ^{ [self_ dismissViewControllerAnimated:YES completion:nil]; });
                return;
            }
            NSArray *list = [json[@"replies"] isKindOfClass:[NSArray class]] ? json[@"replies"] : nil;
            if (!list) { return; }
            if (!more) { [self_.replies removeAllObjects]; }
            [self_.replies addObjectsFromArray:list];
            self_.repliesPage = target;
            self_.repliesHasMore = [json[@"hasMore"] boolValue];
            [self_ rebuildRows];
            [self_.table reloadData];
            [self_ updateEmptyState];
        });
    });
}

- (void)loadMoreRepliesIfNeeded {
    if (!self.repliesHasMore || self.repliesLoading) { return; }
    [self loadRepliesPage:self.repliesPage + 1 more:YES];
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row >= (NSInteger)self.rows.count - 2) { [self loadMoreRepliesIfNeeded]; }
}

- (BOOL)isMyPost {
    if ([self.post[@"is_mine"] boolValue]) { return YES; }
    return [self.post[@"uid"] integerValue] > 0 && [self.post[@"uid"] integerValue] == [LGMeId() integerValue];
}

- (void)updateEmptyState {
    UILabel *lab = [self.view viewWithTag:7400];
    if (self.replies.count == 0) {
        if (!lab) {
            lab = LBL(CGRectZero, @"还没有评论，来发第一条", 13, UIFontWeightRegular, M3Variant());
            lab.tag = 7400;
            lab.textAlignment = NSTextAlignmentCenter;
            [self.view addSubview:lab];
        }
        lab.hidden = NO;
        [self layoutEmptyLabel];
    } else if (lab) {
        lab.hidden = YES;
    }
}

/* 空状态跟着帖子正文的实际高度走，别压在正文上 */
- (void)layoutEmptyLabel {
    UILabel *lab = [self.view viewWithTag:7400];
    if (!lab || lab.hidden) { return; }
    CGFloat w = self.view.bounds.size.width;
    CGFloat top = CGRectGetMinY(self.table.frame);
    CGFloat postH = [self postHeightForWidth:w] + 12;
    lab.frame = CGRectMake(0, top + postH + 28, w, 20);
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : self.rows.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = tableView.bounds.size.width;
    if (indexPath.section == 0) {
        return [self postHeightForWidth:w] + 12;
    }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *reply = row[@"reply"];
    BOOL nested = [row[@"isReply"] boolValue];
    CGFloat indent = nested ? 64 : 92;
    CGFloat textH = LGForumTextH([self displayTextForReply:reply], w - indent, [UIFont systemFontOfSize:13], 0);
    CGFloat extra = ([row[@"count"] integerValue] > 0) ? 26 : 0;
    CGFloat audioH = LGForumReplyAudioURL(reply).length ? 38 : 0;
    /* 42 名字区 + 正文 + 语音条 + 操作行 24 + 回复行 + 底部 10 */
    return 42 + textH + audioH + 24 + extra + 12;
}

- (CGFloat)postHeightForWidth:(CGFloat)w {
    CGFloat inner = w - 32 - 28;
    CGFloat bodyH = LGForumTextH(STR(self.post[@"text"]), inner, [UIFont systemFontOfSize:15], 0);
    CGFloat y = 58 + bodyH;
    if (LGForumTagsText(self.post).length) { y += 26; }
    NSArray *images = [self.post[@"images"] isKindOfClass:[NSArray class]] ? self.post[@"images"] : @[];
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        y += ih + 8;
    }
    if (LGForumVideoURL(self.post).length) { y += inner * 0.56 + 10; }
    return y + 46;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"fpost"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"fpost"];
            cell.backgroundColor = [UIColor clearColor];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
        }
        for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
        [self buildPostCell:cell width:tableView.bounds.size.width];
        return cell;
    }
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"freply"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"freply"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *reply = row[@"reply"];
    BOOL nested = [row[@"isReply"] boolValue];
    NSInteger kids = [row[@"count"] integerValue];
    CGFloat w = tableView.bounds.size.width;
    CGFloat x = nested ? 60 : 16;

    /* 评论做成一块带圆角的卡，跟参考那个评论区的样子一致 */
    CGFloat rowH = [self tableView:tableView heightForRowAtIndexPath:indexPath];
    NSInteger nextRow = indexPath.row + 1;
    BOOL hasChildBelow = (nextRow < (NSInteger)self.rows.count) && [self.rows[nextRow][@"isReply"] boolValue];
    BOOL lastChild = YES;
    if (nested) {
        if (nextRow < (NSInteger)self.rows.count) {
            lastChild = ![self.rows[nextRow][@"isReply"] boolValue];
        }
    }
    /* 回复跟主评论连成一块，只靠颜色区分，中间不留缝 */
    CGFloat cardX = nested ? 34 : 6;
    CGFloat cardTop = nested ? 0 : 4;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(cardX, cardTop, w - cardX - 6, rowH - cardTop)];
    card.backgroundColor = nested ? [UIColor colorWithRed:0.36 green:0.62 blue:0.45 alpha:0.13] : M3Container();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    if (nested) {
        card.layer.maskedCorners = lastChild
            ? (kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner | kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner)
            : (kCALayerMaxXMinYCorner | kCALayerMinXMinYCorner);
    } else if (kids > 0) {
        card.layer.maskedCorners = (kCALayerMaxXMinYCorner | kCALayerMinXMinYCorner);
    }
    [cell.contentView insertSubview:card atIndex:0];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(x, 8, nested ? 26 : 32, nested ? 26 : 32)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = (nested ? 13 : 16);
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    NSString *name = STR(reply[@"name"]);
    UILabel *letter = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?", 13, UIFontWeightSemibold, M3Primary());
    letter.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:letter];
    NSString *avatarURL = AbsoluteURL(reply[@"avatar"]);
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) {
            if (!img) { return; }
            avatar.image = img;
            for (UIView *sv in avatar.subviews) { if ([sv isKindOfClass:[UILabel class]]) { sv.hidden = YES; } }
        }];
    }

    CGFloat textX = x + (nested ? 34 : 42);
    CGFloat textW = w - textX - (nested ? 40 : 34);
    NSString *showName = name.length ? name : @"用户";
    if ([reply[@"pinned"] boolValue] && !nested) { showName = [@"置顶  " stringByAppendingString:showName]; }
    NSMutableAttributedString *nameAttr = [[NSMutableAttributedString alloc] initWithString:showName attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: M3Primary()
    }];
    NSInteger postUid = [self.post[@"uid"] integerValue];
    if (postUid > 0 && [reply[@"uid"] integerValue] == postUid) {
        NSAttributedString *up = [[NSAttributedString alloc] initWithString:@" UP " attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:9 weight:UIFontWeightHeavy],
            NSForegroundColorAttributeName: [UIColor whiteColor],
            NSBackgroundColorAttributeName: [UIColor colorWithRed:0.94 green:0.19 blue:0.24 alpha:1.0]
        }];
        [nameAttr appendAttributedString:up];
    }
    UILabel *nameLab = LBL(CGRectMake(textX, 8, textW - 90, 16), @"", 12, UIFontWeightSemibold, M3Primary());
    nameLab.attributedText = nameAttr;
    [cell.contentView addSubview:nameLab];
    NSString *replyIP = LGForumValueIP(reply);
    NSString *stampLine = LGForumTimeText(reply[@"ts"]);
    if (replyIP.length) { stampLine = [NSString stringWithFormat:@"%@  %@", stampLine, replyIP]; }
    [cell.contentView addSubview:LBL(CGRectMake(textX, 25, textW - 90, 14), stampLine, 10, UIFontWeightRegular, M3Variant())];

    /* 楼主可见的置顶按钮 */
    if ([self isMyPost] && !nested) {
        BOOL pinned = [reply[@"pinned"] boolValue];
        UIButton *pin = [UIButton buttonWithType:UIButtonTypeSystem];
        pin.frame = CGRectMake(w - 74, 6, 58, 22);
        pin.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        [pin setTitle:(pinned ? @"取消置顶" : @"置顶") forState:UIControlStateNormal];
        [pin setTitleColor:M3Primary() forState:UIControlStateNormal];
        pin.tag = [reply[@"id"] integerValue];
        [pin addTarget:self action:@selector(pinReplyTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:pin];
    }

    NSString *text = [self displayTextForReply:reply];
    CGFloat textH = LGForumTextH(text, textW, [UIFont systemFontOfSize:13], 0);
    UILabel *body = LBL(CGRectMake(textX, 42, textW, textH), text, 13, UIFontWeightRegular, M3OnSurface());
    body.numberOfLines = 0;
    [cell.contentView addSubview:body];

    NSString *audioURL = LGForumReplyAudioURL(reply);
    if (audioURL.length) {
        double dur = 0;
        id araw = reply[@"audio"];
        if ([araw isKindOfClass:[NSDictionary class]]) { dur = [((NSDictionary *)araw)[@"duration"] doubleValue]; }
        if (dur <= 0) { dur = [reply[@"vdur"] doubleValue]; }
        if (dur <= 0) { dur = [reply[@"audio_duration"] doubleValue]; }
        if (dur <= 0) { dur = [reply[@"duration"] doubleValue]; }
        double secsD = dur > 0 ? ceil(dur) : 0;
        if (secsD < 1) { secsD = 1; }
        CGFloat voiceW = MIN(textW, MAX(132, 96 + secsD * 3.2));
        UIView *voiceBox = [[UIView alloc] initWithFrame:CGRectMake(textX, 42 + textH + 4, voiceW, 38)];
        voiceBox.backgroundColor = M3High();
        voiceBox.layer.cornerRadius = 19;
        voiceBox.layer.cornerCurve = kCACornerCurveContinuous;
        voiceBox.tag = indexPath.row;
        voiceBox.userInteractionEnabled = YES;
        [voiceBox addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(playReplyVoiceView:)]];

        UIImageView *playIcon = [[UIImageView alloc] initWithFrame:CGRectMake(11, 10, 18, 18)];
        playIcon.image = [UIImage systemImageNamed:@"play.fill"];
        playIcon.tintColor = M3Primary();
        playIcon.contentMode = UIViewContentModeScaleAspectFit;
        playIcon.tag = 9101;
        [voiceBox addSubview:playIcon];

        UILabel *timeLab = LBL(CGRectMake(33, 9, 58, 20), (dur > 0 ? [NSString stringWithFormat:@"%.0f″", secsD] : @"语音"),
                               12, UIFontWeightSemibold, M3Primary());
        timeLab.tag = 9102;
        [voiceBox addSubview:timeLab];

        UIView *barsBox = [[UIView alloc] initWithFrame:CGRectMake(voiceW - 40, 8, 28, 22)];
        barsBox.tag = 9103;
        [voiceBox addSubview:barsBox];
        CGFloat barH[6] = {10, 16, 20, 13, 18, 11};
        for (NSInteger i = 0; i < 6; i++) {
            UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(i * 4.4, 22 - barH[i], 2.6, barH[i])];
            bar.backgroundColor = [M3Primary() colorWithAlphaComponent:0.65];
            bar.layer.cornerRadius = 1.3;
            [barsBox addSubview:bar];
        }
        [cell.contentView addSubview:voiceBox];
    }

    BOOL liked = [reply[@"liked"] boolValue];
    CGFloat actionY = 42 + textH + (audioURL.length ? 38 : 0) + 2;
    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    like.frame = CGRectMake(textX - 6, actionY, 70, 24);
    NSInteger ridTag = [reply[@"id"] integerValue];
    if (!ridTag) { ridTag = [reply[@"rid"] integerValue]; }
    if (!ridTag) { ridTag = [reply[@"replyId"] integerValue]; }
    like.tag = ridTag;
    like.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [like setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    [like setTitle:[NSString stringWithFormat:@" %@", STR(reply[@"likeCount"])] forState:UIControlStateNormal];
    like.tintColor = liked ? M3Primary() : M3Variant();
    [like setTitleColor:(liked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    [like addTarget:self action:@selector(replyLikeTapped:) forControlEvents:UIControlEventTouchUpInside];
    [cell.contentView addSubview:like];

    UIButton *replyBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    replyBtn.frame = CGRectMake(textX + 64, actionY, 60, 24);
    replyBtn.tag = [reply[@"id"] integerValue];
    replyBtn.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [replyBtn setTitle:@"回复" forState:UIControlStateNormal];
    [replyBtn setTitleColor:M3Variant() forState:UIControlStateNormal];
    [replyBtn addTarget:self action:@selector(replyToTapped:) forControlEvents:UIControlEventTouchUpInside];
    [cell.contentView addSubview:replyBtn];

    BOOL mineReply = [reply[@"is_mine"] boolValue]
        || ([reply[@"uid"] integerValue] > 0 && [reply[@"uid"] integerValue] == [LGMeId() integerValue]);
    if (mineReply) {
        UIButton *del = [UIButton buttonWithType:UIButtonTypeSystem];
        del.frame = CGRectMake(textX + 116, actionY, 60, 24);
        del.tag = [reply[@"id"] integerValue];
        del.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        [del setTitle:@"删除" forState:UIControlStateNormal];
        [del setTitleColor:[UIColor systemRedColor] forState:UIControlStateNormal];
        [del addTarget:self action:@selector(deleteReplyTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:del];
    }

    if (kids > 0 && !nested) {
        NSInteger pid = [reply[@"id"] integerValue];
        BOOL open = [self.expanded containsObject:@(pid)];
        UIButton *toggle = [UIButton buttonWithType:UIButtonTypeSystem];
        toggle.frame = CGRectMake(textX - 6, actionY + 24, 160, 22);
        toggle.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        NSString *title = open ? @"收起回复  ⌃" : [NSString stringWithFormat:@"共 %ld 条回复  ⌄", (long)kids];
        [toggle setTitle:title forState:UIControlStateNormal];
        [toggle setTitleColor:M3Primary() forState:UIControlStateNormal];
        toggle.tag = pid;
        [toggle addTarget:self action:@selector(toggleThreadTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:toggle];
    }

    CGFloat contentBottom = actionY + 24 + (kids > 0 && !nested ? 22 : 0) + 6;
    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(textX, contentBottom, w - textX - 16, 0.5)];
    line.backgroundColor = [M3Variant() colorWithAlphaComponent:0.18];
    [cell.contentView addSubview:line];
    return cell;
}

- (void)paintFollowButton:(UIButton *)btn {
    BOOL on = _authorFollowing;
    [btn setTitle:(on ? @"已关注" : @"关注") forState:UIControlStateNormal];
    if (on) {
        [btn setTitleColor:M3Variant() forState:UIControlStateNormal];
        btn.tintColor = M3Variant();
        btn.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.45].CGColor;
        btn.backgroundColor = [UIColor clearColor];
    } else {
        [btn setTitleColor:M3Primary() forState:UIControlStateNormal];
        btn.tintColor = M3Primary();
        btn.layer.borderColor = [M3Primary() colorWithAlphaComponent:0.55].CGColor;
        btn.backgroundColor = [M3Primary() colorWithAlphaComponent:0.10];
    }
}

- (void)loadAuthorFollow {
    NSString *uid = STR(self.post[@"uid"]);
    if (!uid.length) { return; }
    _authorFollowKnown = YES;
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/facc_of?id=%@&sharecode=2AADU6GCOD", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        id acc = json[@"account"];
        BOOL following = [acc isKindOfClass:[NSDictionary class]] ? [acc[@"isFollowing"] boolValue] : NO;
        NSString *ip = LGForumValueIP([acc isKindOfClass:[NSDictionary class]] ? acc : nil);
        BOOL changed = (following != self_->_authorFollowing) || ![(ip ?: @"") isEqualToString:(self_->_authorIP ?: @"")];
        self_->_authorFollowing = following;
        self_->_authorIP = ip;
        if (changed) { [self_.table reloadData]; }
    }];
}

- (void)dmTapped {
    LGOpenForumChat(self, STR(self.post[@"uid"]), STR(self.post[@"name"]), STR(self.post[@"avatar"]));
}

- (void)authorFollowTapped {
    NSString *uid = STR(self.post[@"uid"]);
    NSString *mineId = STR([LGSession user][@"id"]);
    if (!uid.length) { return; }
    if (mineId.length && [uid isEqualToString:mineId]) { LGToast(@"不能关注自己"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/facc_follow" body:@{@"to": uid} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        BOOL next = !self_->_authorFollowing;
        if (json[@"following"] != nil) { next = [json[@"following"] boolValue]; }
        else if (json[@"isFollowing"] != nil) { next = [json[@"isFollowing"] boolValue]; }
        self_->_authorFollowKnown = YES;
        self_->_authorFollowing = next;
        [self_.table reloadData];
        LGToast(next ? @"已关注" : @"已取消关注");
    }];
}

- (void)buildPostCell:(UITableViewCell *)cell width:(CGFloat)w {
    CGFloat inner = w - 32 - 28;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 6, w - 32, [self postHeightForWidth:w])];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(14, 14, 40, 40)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = 20;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [card addSubview:avatar];
    NSString *name = STR(self.post[@"name"]);
    UILabel *letter = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?", 16, UIFontWeightSemibold, M3Primary());
    letter.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:letter];
    NSString *avatarURL = AbsoluteURL(self.post[@"avatar"]);
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) {
            if (!img) { return; }
            avatar.image = img;
            letter.hidden = YES;
        }];
    }
    NSString *authorUid = STR(self.post[@"uid"]);
    NSString *mineId = STR([LGSession user][@"id"]);
    BOOL showFollow = authorUid.length && !(mineId.length && [authorUid isEqualToString:mineId]);
    CGFloat followW = showFollow ? 66 : 0;
    UILabel *nameLab = LBL(CGRectMake(62, 16, inner - 48 - followW, 20), name.length ? name : @"用户", 15, UIFontWeightSemibold, M3OnSurface());
    [card addSubview:nameLab];
    NSString *postStamp = LGForumTimeText(self.post[@"ts"]);
    if (_authorIP.length) { postStamp = [NSString stringWithFormat:@"%@  %@", postStamp, _authorIP]; }
    [card addSubview:LBL(CGRectMake(62, 37, inner - 48, 14), postStamp, 11, UIFontWeightRegular, M3Variant())];
    if (showFollow) {
        UIButton *dm = [UIButton buttonWithType:UIButtonTypeSystem];
        dm.frame = CGRectMake(w - 32 - 14 - followW - 58, 14, 52, 30);
        dm.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
        [dm setTitle:@"私聊" forState:UIControlStateNormal];
        [dm setTitleColor:M3Primary() forState:UIControlStateNormal];
        dm.backgroundColor = M3Container();
        dm.layer.cornerRadius = 15;
        [dm addTarget:self action:@selector(dmTapped) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:dm];

        UIButton *follow = [UIButton buttonWithType:UIButtonTypeSystem];
        follow.frame = CGRectMake(w - 32 - 14 - followW, 14, followW, 30);
        follow.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
        follow.tag = 7900;
        follow.layer.cornerRadius = 15;
        follow.layer.cornerCurve = kCACornerCurveContinuous;
        follow.layer.borderWidth = 1;
        [follow addTarget:self action:@selector(authorFollowTapped) forControlEvents:UIControlEventTouchUpInside];
        [self paintFollowButton:follow];
        [card addSubview:follow];
        if (!_authorFollowKnown) { [self loadAuthorFollow]; }
    }

    CGFloat bodyH = LGForumTextH(STR(self.post[@"text"]), inner, [UIFont systemFontOfSize:15], 0);
    UILabel *body = LBL(CGRectMake(14, 58, inner, bodyH), STR(self.post[@"text"]), 15, UIFontWeightRegular, M3OnSurface());
    body.numberOfLines = 0;
    [card addSubview:body];
    CGFloat y = 58 + bodyH;

    NSString *tags = LGForumTagsText(self.post);
    if (tags.length) {
        [card addSubview:LBL(CGRectMake(14, y + 6, inner, 18), tags, 12, UIFontWeightMedium, M3Primary())];
        y += 26;
    }

    NSArray *images = [self.post[@"images"] isKindOfClass:[NSArray class]] ? self.post[@"images"] : @[];
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        NSInteger i = 0;
        for (id raw in images) {
            if (i > 1) { break; }
            UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(14 + i * (iw + 8), y + 6, iw, ih)];
            iv.backgroundColor = M3High();
            iv.contentMode = UIViewContentModeScaleAspectFill;
            iv.clipsToBounds = YES;
            iv.layer.cornerRadius = 12;
            iv.layer.cornerCurve = kCACornerCurveContinuous;
            iv.userInteractionEnabled = YES;
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(previewTapped:)];
            [iv addGestureRecognizer:tap];
            iv.tag = 7700 + i;
            [card addSubview:iv];
            NSString *url = AbsoluteURL(raw);
            if (url.length) { [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { iv.image = img; } }]; }
            i++;
        }
        y += ih + 8;
    }

    NSString *videoURL = LGForumVideoURL(self.post);
    if (videoURL.length) {
        CGFloat vh = inner * 0.56;
        UIView *vbox = [[UIView alloc] initWithFrame:CGRectMake(14, y + 6, inner, vh)];
        vbox.backgroundColor = [UIColor colorWithWhite:0.1 alpha:1];
        vbox.layer.cornerRadius = 14;
        vbox.layer.cornerCurve = kCACornerCurveContinuous;
        vbox.clipsToBounds = YES;
        vbox.userInteractionEnabled = YES;
        UIImageView *cover = [[UIImageView alloc] initWithFrame:vbox.bounds];
        cover.contentMode = UIViewContentModeScaleAspectFill;
        cover.clipsToBounds = YES;
        [vbox addSubview:cover];
        id vraw = self.post[@"video"];
        NSString *poster = ([vraw isKindOfClass:[NSDictionary class]]) ? AbsoluteURL(STR(((NSDictionary *)vraw)[@"poster"])) : @"";
        UIImage *cachedPoster = [LGVideoPoster cachedPosterForURL:videoURL];
        if (cachedPoster) {
            cover.image = cachedPoster;
        } else if (poster.length) {
            [LGMedia imageFor:poster completion:^(UIImage *img) { if (img) { cover.image = img; } }];
        } else {
            [LGVideoPoster posterForURL:videoURL completion:^(UIImage *img) {
                if (img && cover.superview) { cover.image = img; }
            }];
        }
        UITapGestureRecognizer *vtap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(forumVideoTapped:)];
        [vbox addGestureRecognizer:vtap];
        vbox.tag = 7800;
        [card addSubview:vbox];
        y += vh + 10;
    }

    BOOL liked = [self.post[@"liked"] boolValue];
    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    like.frame = CGRectMake(8, y + 4, 56, 32);
    like.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [like setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    [like setTitle:[NSString stringWithFormat:@" %@", STR(self.post[@"likeCount"])] forState:UIControlStateNormal];
    [like setTitleColor:(liked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    like.tintColor = liked ? M3Primary() : M3Variant();
    [like addTarget:self action:@selector(postLikeTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:like];
    NSInteger coinCount = [self.post[@"coinCount"] integerValue];
    NSInteger myCoins = [self.post[@"myCoins"] integerValue];
    UIButton *coin = [UIButton buttonWithType:UIButtonTypeSystem];
    coin.frame = CGRectMake(66, y + 4, 64, 32);
    coin.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    UIColor *coinGold = [UIColor colorWithRed:0.92 green:0.66 blue:0.20 alpha:1];
    [coin setImage:[UIImage systemImageNamed:(myCoins > 0 ? @"bitcoinsign.circle.fill" : @"bitcoinsign.circle")] forState:UIControlStateNormal];
    [coin setTitle:[NSString stringWithFormat:@" %ld", (long)coinCount] forState:UIControlStateNormal];
    [coin setTitleColor:(myCoins > 0 ? coinGold : M3Variant()) forState:UIControlStateNormal];
    coin.tintColor = myCoins > 0 ? coinGold : M3Variant();
    coin.backgroundColor = [coinGold colorWithAlphaComponent:(myCoins > 0 ? 0.22 : 0.12)];
    coin.layer.cornerRadius = 16;
    coin.layer.cornerCurve = kCACornerCurveContinuous;
    coin.contentEdgeInsets = UIEdgeInsetsMake(0, 8, 0, 8);
    [coin addTarget:self action:@selector(postCoinTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:coin];
    UIButton *replyCount = [UIButton buttonWithType:UIButtonTypeSystem];
    replyCount.frame = CGRectMake(128, y + 4, 58, 32);
    replyCount.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [replyCount setImage:[UIImage systemImageNamed:@"bubble.left"] forState:UIControlStateNormal];
    [replyCount setTitle:[NSString stringWithFormat:@" %@", STR(self.post[@"replyCount"])] forState:UIControlStateNormal];
    [replyCount setTitleColor:M3Variant() forState:UIControlStateNormal];
    replyCount.tintColor = M3Variant();
    [card addSubview:replyCount];
}

- (void)postCoinTapped {
    NSInteger pid = [self.post[@"id"] integerValue];
    if (pid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    [LGForumCoinSheet presentFrom:self
                  totalCoins:[self.post[@"coinCount"] integerValue]
                     myCoins:[self.post[@"myCoins"] integerValue]
                      onPick:^(NSInteger count) {
        [weakSelf coinSendPid:pid count:count];
    }];
}

- (void)coinSendPid:(NSInteger)pid count:(NSInteger)count {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_coin" body:@{@"pid": @(pid), @"count": @(count)} completion:^(NSDictionary *json, NSError *error) {
        NSLog(@"forum_coin %@ %@", @(pid), json ?: error);
        if (error || [json[@"ok"] isEqual:@NO]) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSMutableDictionary *post = [self_.post mutableCopy];
            if (json[@"coinCount"] != nil) { post[@"coinCount"] = json[@"coinCount"]; }
            if (json[@"myCoins"] != nil) { post[@"myCoins"] = json[@"myCoins"]; }
            self_.post = post;
            LGKawaiiSound(@"kw_coin");
            [self_.table reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                for (UIView *view in self_.view.subviews) {
                    if (![view isKindOfClass:[UIButton class]] || view.tag != pid) { continue; }
                    [UIView animateWithDuration:0.12 animations:^{
                        view.transform = CGAffineTransformMakeScale(1.2, 1.2);
                    } completion:^(BOOL finished) {
                        [UIView animateWithDuration:0.3 delay:0 usingSpringWithDamping:0.5 initialSpringVelocity:0.8
                                            options:UIViewAnimationOptionCurveEaseOut animations:^{
                            view.transform = CGAffineTransformIdentity;
                        } completion:nil];
                    }];
                }
            });
        });
    }];
}

- (void)forumVideoTapped:(id)sender {
    NSString *url = LGForumVideoURL(self.post);
    if (!url.length) { return; }
    LGSimpleVideoViewController *player = [[LGSimpleVideoViewController alloc] init];
    player.videoURL = [NSURL URLWithString:url];
    player.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:player animated:YES completion:nil];
}

- (void)applyReplyLikeResponse:(NSDictionary *)json rid:(NSInteger)rid {
    if (![json isKindOfClass:[NSDictionary class]]) { return; }
    NSDictionary *src = [json[@"reply"] isKindOfClass:[NSDictionary class]] ? json[@"reply"] : json;
    if (src[@"likeCount"] == nil && src[@"liked"] == nil) { return; }
    for (NSInteger i = 0; i < (NSInteger)self.replies.count; i++) {
        if ([self.replies[i][@"id"] integerValue] != rid) { continue; }
        NSMutableDictionary *r = [self.replies[i] mutableCopy];
        if (src[@"likeCount"] != nil) { r[@"likeCount"] = src[@"likeCount"]; }
        if (src[@"liked"] != nil) { r[@"liked"] = @([src[@"liked"] boolValue]); }
        self.replies[i] = r;
        [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:i inSection:1]]
                          withRowAnimation:UITableViewRowAnimationNone];
        return;
    }
}

- (void)replyLikeTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    /* 先点亮，看着有反应，再等服务端 */
    BOOL nowLiked = (sender.tintColor != M3Primary());
    [sender setImage:[UIImage systemImageNamed:(nowLiked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    sender.tintColor = nowLiked ? M3Primary() : M3Variant();
    [sender setTitleColor:(nowLiked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    if (rid <= 0) {
        LGToast(@"这条评论还没编号，下拉刷新一下再点");
        return;
    }
    for (NSInteger i = 0; i < (NSInteger)self.replies.count; i++) {
        if ([self.replies[i][@"id"] integerValue] == rid) {
            NSMutableDictionary *reply = [self.replies[i] mutableCopy];
            BOOL liked = ![reply[@"liked"] boolValue];
            reply[@"liked"] = @(liked);
            reply[@"likeCount"] = @([reply[@"likeCount"] integerValue] + (liked ? 1 : -1));
            self.replies[i] = reply;
            [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:i inSection:1]]
                              withRowAnimation:UITableViewRowAnimationNone];
            NSInteger pid = [self.post[@"id"] integerValue];
            __weak typeof(self) weakSelf = self;
            [LGAPI post:@"/forum_reply_like" body:@{@"id": @(rid), @"rid": @(rid), @"pid": @(pid)} completion:^(NSDictionary *json, NSError *error) {
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                if (error) {
                    /* 服务端没有这个接口时退回老的 /forum_like（带 rid 表示点评论） */
                    [LGAPI post:@"/forum_like" body:@{@"pid": @(pid), @"rid": @(rid)} completion:nil];
                    return;
                }
                [self_ applyReplyLikeResponse:json rid:rid];
            }];
            return;
        }
    }
}

- (void)previewTapped:(UITapGestureRecognizer *)tap {
    UIImageView *iv = (UIImageView *)tap.view;
    LGPhotoViewer *viewer = [[LGPhotoViewer alloc] init];
    viewer.image = iv.image;
    NSUInteger idx = iv.tag >= 7700 ? (NSUInteger)(iv.tag - 7700) : 0;
    NSArray *images = [self.post[@"images"] isKindOfClass:[NSArray class]] ? self.post[@"images"] : @[];
    if (idx < images.count) { viewer.url = AbsoluteURL(images[idx]); }
    viewer.modalPresentationStyle = UIModalPresentationFullScreen;
    viewer.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    [self presentViewController:viewer animated:YES completion:nil];
}

- (void)playReplyVoiceView:(UITapGestureRecognizer *)tap {
    UIView *box = tap.view;
    NSInteger row = box.tag;
    if (row < 0 || row >= (NSInteger)self.rows.count) { return; }
    NSDictionary *reply = self.rows[row][@"reply"];
    NSString *url = LGForumReplyAudioURL(reply);
    if (!url.length) { return; }

    /* 同一段语音再点一下 = 停止 */
    if (self.replyVoiceBox == box && self.replyPlayer && self.replyPlayer.playing) {
        [self stopReplyVoicePlayback];
        return;
    }
    [self stopReplyVoicePlayback];
    self.replyVoiceBox = box;
    box.layer.borderWidth = 1.2;
    box.layer.borderColor = M3Primary().CGColor;
    UILabel *loading = [box viewWithTag:9102];
    loading.text = @"加载中";

    __weak typeof(self) weakSelf = self;
    LGLoadForumAudio(url, ^(AVAudioPlayer *player) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        UIView *target = self_.replyVoiceBox;
        if (!player) {
            UILabel *fail = [target viewWithTag:9102];
            NSDictionary *r = (row < (NSInteger)self_.rows.count) ? self_.rows[row][@"reply"] : nil;
            double d = [r[@"vdur"] doubleValue];
            fail.text = d > 0 ? [NSString stringWithFormat:@"%.0f″", ceil(d)] : @"语音";
            target.layer.borderWidth = 0;
            self_.replyVoiceBox = nil;
            LGToast(@"语音加载失败");
            return;
        }
        self_.replyPlayer = player;
        [player play];
        UIImageView *ic = [target viewWithTag:9101];
        ic.image = [UIImage systemImageNamed:@"pause.fill"];

        self_.replyTick = [NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *t) {
            typeof(self) s2 = weakSelf;
            if (!s2 || !s2.replyPlayer) { [t invalidate]; return; }
            AVAudioPlayer *p = s2.replyPlayer;
            UIView *vb = s2.replyVoiceBox;
            if (!vb) { [t invalidate]; return; }
            double dur = p.duration > 0 ? p.duration : 0;
            UILabel *lab = [vb viewWithTag:9102];
            lab.text = dur > 0 ? [NSString stringWithFormat:@"%.0f/%.0f″", p.currentTime, dur]
                               : [NSString stringWithFormat:@"%.0f″", p.currentTime];
            UIView *bars = [vb viewWithTag:9103];
            NSArray *baseHeights = @[@10, @16, @20, @13, @18, @11];
            for (NSInteger i = 0; i < (NSInteger)bars.subviews.count; i++) {
                UIView *bar = bars.subviews[i];
                CGFloat base = [baseHeights[i % 6] doubleValue];
                CGFloat k = 0.5 + 0.5 * fabs(sin(p.currentTime * 6.0 + i * 0.75));
                CGFloat hh = MAX(4, base * k);
                bar.frame = CGRectMake(bar.frame.origin.x, 22 - hh, bar.frame.size.width, hh);
            }
            if (!p.playing) { [s2 stopReplyVoicePlayback]; }
        }];
    });
}

- (void)stopReplyVoicePlayback {
    [self.replyTick invalidate];
    self.replyTick = nil;
    [self.replyPlayer stop];
    self.replyPlayer = nil;
    UIView *box = self.replyVoiceBox;
    if (!box) { return; }
    box.layer.borderWidth = 0;
    UIImageView *ic = [box viewWithTag:9101];
    ic.image = [UIImage systemImageNamed:@"play.fill"];
    NSInteger row = box.tag;
    double dur = 0;
    if (row >= 0 && row < (NSInteger)self.rows.count) {
        NSDictionary *r = self.rows[row][@"reply"];
        id araw = r[@"audio"];
        if ([araw isKindOfClass:[NSDictionary class]]) { dur = [((NSDictionary *)araw)[@"duration"] doubleValue]; }
        if (dur <= 0) { dur = [r[@"vdur"] doubleValue]; }
        if (dur <= 0) { dur = [r[@"audio_duration"] doubleValue]; }
        if (dur <= 0) { dur = [r[@"duration"] doubleValue]; }
    }
    UILabel *lab = [box viewWithTag:9102];
    lab.text = dur > 0 ? [NSString stringWithFormat:@"%.0f″", ceil(dur)] : @"语音";
    UIView *bars = [box viewWithTag:9103];
    NSArray *baseHeights = @[@10, @16, @20, @13, @18, @11];
    for (NSInteger i = 0; i < (NSInteger)bars.subviews.count; i++) {
        CGFloat base = [baseHeights[i % 6] doubleValue];
        UIView *bar = bars.subviews[i];
        bar.frame = CGRectMake(bar.frame.origin.x, 22 - base, bar.frame.size.width, base);
    }
    self.replyVoiceBox = nil;
}

- (void)playReplyVoice:(UIButton *)sender {
    LGPlayForumAudio(sender.accessibilityIdentifier);
}

- (void)postLikeTapped {
    NSDictionary *before = self.post;
    if ([self.post[@"id"] integerValue] <= 0) { LGToast(@"这条帖子还没编号，刷新一下再点"); return; }
    NSMutableDictionary *post = [self.post mutableCopy];
    BOOL liked = ![post[@"liked"] boolValue];
    post[@"liked"] = @(liked);
    post[@"likeCount"] = @([post[@"likeCount"] integerValue] + (liked ? 1 : -1));
    self.post = post;
    [self.table reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];

    __weak typeof(self) weakSelf = self;
    NSInteger pid = [self.post[@"id"] integerValue];
    [LGAPI post:@"/forum_like" body:@{@"pid": @(pid)} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) {
            /* 服务端没存上就把界面退回去，别显示假的 */
            self_.post = before;
            [self_.table reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];
            LGToast(@"点赞没成功，检查一下网络");
            return;
        }
        NSMutableDictionary *fresh = [self_.post mutableCopy];
        if (json[@"likeCount"] != nil) { fresh[@"likeCount"] = json[@"likeCount"]; }
        if (json[@"liked"] != nil) { fresh[@"liked"] = json[@"liked"]; }
        self_.post = fresh;
        [self_.table reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];
    }];
}

- (void)replyToTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    for (NSDictionary *reply in self.replies) {
        if ([reply[@"id"] integerValue] == rid) {
            self.replyParent = rid;
            self.replyToName = STR(reply[@"name"]);
            self.inputField.placeholder = [NSString stringWithFormat:@"回复 @%@", self.replyToName];
            self.replyTargetLabel.text = [NSString stringWithFormat:@"回复 @%@ · 点空白处取消", self.replyToName];
            [self.inputField becomeFirstResponder];
            return;
        }
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.replyParent = 0;
    self.replyToName = @"";
    self.replyTargetLabel.text = @"";
    self.inputField.placeholder = @"写评论…";
    [self.inputField resignFirstResponder];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    return YES;
}

- (void)voiceDown {
    if (![[LGRecorder shared] start]) { return; }
    self.voiceButton.backgroundColor = [UIColor colorWithRed:0.94 green:0.19 blue:0.24 alpha:0.15];
    self.voiceButton.tintColor = [UIColor colorWithRed:0.94 green:0.19 blue:0.24 alpha:1];
    [self showVoiceHUD];
}

- (void)showVoiceHUD {
    [self hideVoiceHUD];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIView *hud = [[UIView alloc] initWithFrame:CGRectMake((w - 190) / 2, h - 250, 190, 116)];
    hud.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.82];
    hud.layer.cornerRadius = 20;
    hud.layer.cornerCurve = kCACornerCurveContinuous;
    hud.tag = 7710;
    [self.view addSubview:hud];

    UILabel *sec = LBL(CGRectMake(0, 12, 190, 26), @"0.0″", 17, UIFontWeightSemibold, [UIColor whiteColor]);
    sec.textAlignment = NSTextAlignmentCenter;
    sec.tag = 7711;
    [hud addSubview:sec];

    NSMutableArray *bars = [NSMutableArray array];
    for (NSInteger i = 0; i < 9; i++) {
        UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(24 + i * 16, 70, 4, 8)];
        bar.backgroundColor = [UIColor whiteColor];
        bar.layer.cornerRadius = 2;
        bar.tag = 7720 + i;
        [hud addSubview:bar];
        [bars addObject:bar];
    }

    UILabel *tip = LBL(CGRectMake(0, 86, 190, 18), @"松开 发送", 11.5, UIFontWeightRegular,
                       [[UIColor whiteColor] colorWithAlphaComponent:0.6]);
    tip.textAlignment = NSTextAlignmentCenter;
    [hud addSubview:tip];

    NSTimeInterval start = CACurrentMediaTime();
    __weak typeof(self) weakSelf = self;
    self.voiceTimer = [NSTimer scheduledTimerWithTimeInterval:0.08 repeats:YES block:^(NSTimer *t) {
        typeof(self) self_ = weakSelf;
        UIView *h = [self_.view viewWithTag:7710];
        if (!self_ || !h) { [t invalidate]; return; }
        double elapsed = CACurrentMediaTime() - start;
        UILabel *sl = (UILabel *)[h viewWithTag:7711];
        sl.text = [NSString stringWithFormat:@"%.1f″", elapsed];
        for (NSInteger i = 0; i < 9; i++) {
            UIView *bar = [h viewWithTag:7720 + i];
            CGFloat base = 0.35 + 0.65 * fabs(sin(elapsed * 6.0 + i * 0.7));
            CGFloat hh = 6 + base * 26;
            bar.frame = CGRectMake(24 + i * 16, 78 - hh / 2 - 4, 4, hh);
        }
        if (elapsed >= 60) {
            UILabel *tl = (UILabel *)[h viewWithTag:7712];
            tl.text = @"最多 60 秒";
        }
    }];
    self.voiceTimerTag = 7710;
}

- (void)hideVoiceHUD {
    if (self.voiceTimer) { [self.voiceTimer invalidate]; self.voiceTimer = nil; }
    for (UIView *v in self.view.subviews) {
        if (v.tag == 7710) { [v removeFromSuperview]; }
    }
}

- (void)voiceUp {
    [self hideVoiceHUD];
    if (![[LGRecorder shared] recording]) {
        self.voiceButton.backgroundColor = [UIColor clearColor];
        self.voiceButton.tintColor = M3Primary();
        return;
    }
    double seconds = 0;
    NSData *data = [[LGRecorder shared] stopWithDuration:&seconds];
    self.voiceButton.backgroundColor = [UIColor clearColor];
    self.voiceButton.tintColor = M3Primary();
    if (!data.length || seconds < 0.6) { LGToast(@"说话时间太短"); return; }
    if (seconds > 60) { seconds = 60; }
    LGToast(@"语音上传中…");
    __weak typeof(self) weakSelf = self;
    LGUploadFile(data, @"forum.m4a", @"audio/m4a", ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!url.length) { LGToast(@"语音上传失败"); return; }
        NSString *typed = [[self_.inputField.text ?: @"" stringByTrimmingCharactersInSet:
                            [NSCharacterSet whitespaceAndNewlineCharacterSet]] copy];
        NSMutableDictionary *body = [@{@"pid": self_.post[@"id"] ?: @0, @"text": typed ?: @""} mutableCopy];
        body[@"audio"] = @{@"url": url, @"duration": @(ceil(MAX(1.0, seconds)))};
        if (self_.replyParent > 0) { body[@"parent"] = @(self_.replyParent); }
        self_.sendButton.enabled = NO;
        [LGAPI post:@"/forum_reply" body:body completion:^(NSDictionary *json, NSError *error) {
            typeof(self) self2 = weakSelf;
            if (!self2) { return; }
            self2.sendButton.enabled = YES;
            if (error || [json[@"ok"] isEqual:@NO]) {
                if (LGForumNeedAccountError(error)) { LGForumNeedAccount(self2, @"评论"); return; }
                NSString *msg = error.localizedDescription ?: STR(json[@"error"]);
                LGToast(msg.length ? msg : @"语音评论失败");
                return;
            }
            self2.replyParent = 0;
            self2.replyToName = @"";
            self2.replyTargetLabel.text = @"";
            self2.inputField.text = @"";
            self2.inputField.placeholder = @"写评论…";
            NSDictionary *fresh = [json[@"reply"] isKindOfClass:[NSDictionary class]] ? json[@"reply"] : nil;
            if (fresh) {
                NSMutableDictionary *fixed = [fresh mutableCopy];
                if (![fixed[@"audio"] isKindOfClass:[NSDictionary class]]) {
                    fixed[@"audio"] = @{@"url": url, @"duration": @(ceil(MAX(1.0, seconds)))};
                }
                if (!STR(fixed[@"text"]).length && typed.length) { fixed[@"text"] = typed; }
                fresh = fixed;
                [self2.replies addObject:fresh];
                [self2 rebuildRows];
                [self2.table reloadData];
                [self2 updateEmptyState];
            } else {
                [self2 loadDetail];
            }
            if (self2.onChanged) { self2.onChanged(); }
        }];
    });
}

- (NSString *)forumDraftKey {
    return [NSString stringWithFormat:@"lg.draft.forum.%@", STR(self.post[@"id"])];
}

- (void)forumDraftChanged {
    NSString *text = self.inputField.text ?: @"";
    if (text.length) {
        [[NSUserDefaults standardUserDefaults] setObject:text forKey:self.forumDraftKey];
    } else {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:self.forumDraftKey];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (self.isMovingFromParentViewController || self.isBeingDismissed) {
        [self forumDraftChanged];
    }
}

- (void)sendTapped {
    NSString *text = [self.inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { LGToast(@"说点什么吧"); return; }
    NSMutableDictionary *body = [@{@"pid": self.post[@"id"] ?: @0, @"text": text} mutableCopy];
    if (self.replyParent > 0) { body[@"parent"] = @(self.replyParent); }
    self.sendButton.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_reply" body:body completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.sendButton.enabled = YES;
        if (error || [json[@"ok"] isEqual:@NO]) {
            if (LGForumNeedAccountError(error)) { LGForumNeedAccount(self_, @"评论"); return; }
            NSString *msg = error.localizedDescription ?: STR(json[@"error"]);
            LGToast(msg.length ? msg : @"回复失败");
            return;
        }
        self_.inputField.text = @"";
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:self_.forumDraftKey];
        self_.replyParent = 0;
        self_.replyToName = @"";
        self_.replyTargetLabel.text = @"";
        self_.inputField.placeholder = @"写评论…";
        [self_.replyTargetLabel setText:@""];
        [self_.inputField resignFirstResponder];
        NSDictionary *fresh = [json[@"reply"] isKindOfClass:[NSDictionary class]] ? json[@"reply"] : nil;
        if (fresh) {
            [self_.replies addObject:fresh];
            NSInteger parentId = [fresh[@"parent"] integerValue];
            if (parentId > 0) { [self_.expanded addObject:@(parentId)]; }
            [self_ rebuildRows];
            [self_.table reloadData];
            [self_ updateEmptyState];
            NSInteger idx = (NSInteger)self_.rows.count - 1;
            if (idx >= 0) {
                [self_.table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:idx inSection:1]
                                   atScrollPosition:UITableViewScrollPositionBottom animated:YES];
            }
        } else {
            [self_ loadDetail];
        }
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)keyboardWillChange:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect inView = [self.view convertRect:frame fromView:nil];
    self.keyboardTop = MIN(inView.origin.y, self.view.bounds.size.height);
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

- (void)keyboardWillHide:(NSNotification *)note {
    self.keyboardTop = 0;
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

@end


@implementation ForumComposeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.imageURLs = [NSMutableArray array];
    self.imageViews = [NSMutableArray array];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    [self.view addSubview:LBL(CGRectMake(24, 62, w - 140, 30), @"发帖", 26, UIFontWeightBold, M3OnSurface())];
    UIButton *close = BTN(CGRectMake(w - 76, 60, 56, 32), @"取消", self, @selector(closeTapped));
    close.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:close];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 100, w, h - 100 - 92)];
    scroll.backgroundColor = [UIColor clearColor];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.contentSize = CGSizeMake(w, 430);
    [self.view addSubview:scroll];
    self.scroll = scroll;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 8, w - 32, 220)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:card];
    self.textView = [[UITextView alloc] initWithFrame:CGRectMake(12, 12, w - 56, 156)];
    self.textView.backgroundColor = [UIColor clearColor];
    self.textView.textColor = M3OnSurface();
    self.textView.font = [UIFont systemFontOfSize:15];
    self.textView.delegate = self;
    [card addSubview:self.textView];
    self.placeholder = LBL(CGRectMake(17, 19, w - 70, 20), @"聊点什么…（最多 2000 字，不能发视频）", 14, UIFontWeightRegular, M3Variant());
    [card addSubview:self.placeholder];
    self.countLabel = LBL(CGRectMake(w - 116, 178, 84, 16), @"0 / 2000", 11, UIFontWeightMedium, M3Variant());
    self.countLabel.textAlignment = NSTextAlignmentRight;
    [card addSubview:self.countLabel];


    /* 帖子草稿：进入时恢复 */
    NSString *postDraft = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.draft.post"];
    if (postDraft.length) { self.textView.text = postDraft; }
    [scroll addSubview:LBL(CGRectMake(20, 246, w - 40, 16), @"正文里写 #标签 就会自动标蓝，帖子最多带 2 张图片", 11, UIFontWeightRegular, M3Variant())];

    self.addImageButton = BTN(CGRectMake(16, 270, 108, 76), @"+ 加图片", self, @selector(addImageTapped));
    self.addImageButton.backgroundColor = M3High();
    self.addImageButton.layer.cornerRadius = 14;
    self.addImageButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.addImageButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    [scroll addSubview:self.addImageButton];

    self.addVideoButton = BTN(CGRectMake(132, 270, 108, 76), @"+ 加视频", self, @selector(addVideoTapped));
    self.addVideoButton.backgroundColor = M3High();
    self.addVideoButton.layer.cornerRadius = 14;
    self.addVideoButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.addVideoButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    [scroll addSubview:self.addVideoButton];

    self.publishButton = FILLED(CGRectMake(16, h - 80, w - 32, 52), @"发布帖子", self, @selector(publishTapped));
    [self.view addSubview:self.publishButton];

    /* 键盘：拖动列表或点空白都能收起，输入框上方给一个「完成」键 */
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tap.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tap];
    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    bar.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
                  [[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(dismissKeyboard)]];
    [bar sizeToFit];
    self.textView.inputAccessoryView = bar;


    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)dismissKeyboard { [self.view endEditing:YES]; }

- (void)keyboardWillChange:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect inView = [self.view convertRect:frame fromView:nil];
    CGFloat top = MIN(inView.origin.y, h);
    self.publishButton.frame = CGRectMake(16, top - 12 - 52, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 100, w, MAX(140, CGRectGetMinY(self.publishButton.frame) - 10 - 100));
}

- (void)keyboardWillHide:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.publishButton.frame = CGRectMake(16, h - 80, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 100, w, h - 100 - 92);
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)textViewDidChange:(UITextView *)textView {
    if (textView == self.textView) {
        NSRange keep = textView.selectedRange;
        textView.attributedText = LGAttributedTags(textView.text, [UIFont systemFontOfSize:15], M3OnSurface());
        textView.selectedRange = keep;
    }
    self.placeholder.hidden = textView.text.length > 0;
    NSUInteger count = textView.text.length;
    self.countLabel.text = [NSString stringWithFormat:@"%lu / 2000", (unsigned long)count];
    self.countLabel.textColor = count > 2000 ? [UIColor colorWithRed:0.86 green:0.2 blue:0.28 alpha:1] : M3Variant();
}

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)addVideoTapped {
    if (self.videoURLString.length) { LGToast(@"一个帖子只能带一个视频"); return; }
    if (self.uploading) { LGToast(@"还在上传，稍等"); return; }
    [self.view endEditing:YES];
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)addImageTapped {
    if (self.imageURLs.count >= 2) { LGToast(@"最多只能带 2 张图"); return; }
    if (self.uploading) { LGToast(@"图片还在上传"); return; }
    [self.view endEditing:YES];
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    picker.allowsEditing = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey,id> *)info {
    NSURL *movie = info[UIImagePickerControllerMediaURL];
    if (movie) {
        [picker dismissViewControllerAnimated:YES completion:nil];
        NSData *data = [NSData dataWithContentsOfURL:movie];
        if (!data.length) { LGToast(@"读不到这个视频"); return; }
        self.uploading = YES;
        [self.addVideoButton setTitle:@"上传中…" forState:UIControlStateNormal];
        __weak typeof(self) weakSelf = self;
        LGUploadFile(data, @"forum.mp4", @"video/mp4", ^(NSString *url) {
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.uploading = NO;
            [self_.addVideoButton setTitle:@"+ 加视频" forState:UIControlStateNormal];
            if (!url.length) { LGToast(@"视频上传失败"); return; }
            self_.videoURLString = url;
            [self_.addVideoButton setTitle:@"视频已选" forState:UIControlStateNormal];
            LGToast(@"视频已上传");
        });
        return;
    }
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!image) { return; }
    self.uploading = YES;
    [self.addImageButton setTitle:@"上传中…" forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    LGUploadImage(image, ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.uploading = NO;
        [self_.addImageButton setTitle:@"+ 加图片" forState:UIControlStateNormal];
        if (!url.length) { LGToast(@"图片上传失败"); return; }
        [self_.imageURLs addObject:url];
        [self_ refreshImageViews];
    });
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)refreshImageViews {
    for (UIView *v in self.imageViews) { [v removeFromSuperview]; }
    [self.imageViews removeAllObjects];
    CGFloat w = self.view.bounds.size.width;
    CGFloat x = 16;
    for (NSInteger i = 0; i < (NSInteger)self.imageURLs.count; i++) {
        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(x, 318, 108, 76)];
        iv.backgroundColor = M3High();
        iv.contentMode = UIViewContentModeScaleAspectFill;
        iv.clipsToBounds = YES;
        iv.layer.cornerRadius = 14;
        iv.layer.cornerCurve = kCACornerCurveContinuous;
        NSString *url = AbsoluteURL(self.imageURLs[i]);
        [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { iv.image = img; } }];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(removeImage:)];
        iv.userInteractionEnabled = YES;
        iv.tag = 9000 + i;
        [iv addGestureRecognizer:tap];
        [self.scroll addSubview:iv];
        [self.imageViews addObject:iv];
        x += 116;
    }
    if (self.imageURLs.count >= 2) {
        self.addImageButton.hidden = YES;
    } else {
        self.addImageButton.hidden = NO;
        self.addImageButton.frame = CGRectMake(x, 270, 108, 76);
        [self.scroll bringSubviewToFront:self.addImageButton];
    }
    (void)w;
}

- (void)removeImage:(UITapGestureRecognizer *)tap {
    NSInteger index = tap.view.tag - 9000;
    if (index >= 0 && index < (NSInteger)self.imageURLs.count) {
        [self.imageURLs removeObjectAtIndex:index];
        [self refreshImageViews];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    NSString *draft = [self.textView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [[NSUserDefaults standardUserDefaults] setObject:(draft.length ? draft : @"") forKey:@"lg.draft.post"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)publishTapped {
    NSString *text = [self.textView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { LGToast(@"写点内容再发"); return; }
    if (text.length > 2000) { LGToast(@"超过 2000 字，删一点"); return; }
    if (self.uploading) { LGToast(@"图片还在上传"); return; }
    /* 标签直接从正文里的 #话题 提取，不再单独填 */
    NSMutableArray *tags = [NSMutableArray array];
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"#([^\\s#]+)" options:0 error:nil];
    for (NSTextCheckingResult *m in [re matchesInString:text options:0 range:NSMakeRange(0, text.length)]) {
        NSString *t = [text substringWithRange:[m rangeAtIndex:1]];
        if (t.length && ![tags containsObject:t]) { [tags addObject:t]; }
        if (tags.count >= 5) { break; }
    }
    self.publishButton.enabled = NO;
    [self.publishButton setTitle:@"发布中…" forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    NSMutableDictionary *body = [@{@"text": text, @"tags": tags, @"images": [self.imageURLs copy]} mutableCopy];
    if (self.videoURLString.length) { body[@"video"] = self.videoURLString; }
    [LGAPI post:@"/forum_post" body:body completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.publishButton.enabled = YES;
        [self_.publishButton setTitle:@"发布帖子" forState:UIControlStateNormal];
        if (error || [json[@"ok"] isEqual:@NO]) {
            if (LGForumNeedAccountError(error)) { LGForumNeedAccount(self_, @"发帖"); return; }
            LGToast(error.localizedDescription ?: STR(json[@"error"]));
            return;
        }
        LGToast(@"已发布");
        self_.textView.text = @"";
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.draft.post"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        if (self_.onPublished) { self_.onPublished(); }
        [self_ dismissViewControllerAnimated:YES completion:nil];
    }];
}

@end
