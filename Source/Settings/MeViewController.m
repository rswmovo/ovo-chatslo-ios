#import "MeViewController.h"

@implementation MeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    [self.view addSubview:LBL(CGRectMake(24, 62, 200, 30), @"我的", 26, UIFontWeightBold, M3OnSurface())];

    
    CGFloat wTop = self.view.bounds.size.width;
    self.checkinButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.checkinButton.frame = CGRectMake(wTop - 112, 60, 96, 34);
    self.checkinButton.backgroundColor = M3Container();
    self.checkinButton.layer.cornerRadius = 17;
    self.checkinButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.checkinButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.checkinButton setImage:[UIImage systemImageNamed:@"calendar"] forState:UIControlStateNormal];
    [self.checkinButton setTitle:@" 签到" forState:UIControlStateNormal];
    [self.checkinButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    self.checkinButton.tintColor = M3Primary();
    [self.checkinButton addTarget:self action:@selector(checkinTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.checkinButton];
    [self refreshCheckinState];

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectMake(24, 118, 72, 72)];
    self.avatarView.backgroundColor = M3PrimaryContainer();
    self.avatarView.layer.cornerRadius = 36;
    self.avatarView.layer.cornerCurve = kCACornerCurveContinuous;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    [self.view addSubview:self.avatarView];

    NSDictionary *user = [LGSession user];
    NSString *name = STR(user[@"name"]);
    if (LGIsGuest()) { name = @"游客"; }
    else if (!name.length) { name = @"我"; }
    UILabel *initial = LBL(self.avatarView.bounds, name.length ? [name substringToIndex:1] : @"?",
                           28, UIFontWeightBold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 700;
    [self.avatarView addSubview:initial];

    self.nameLabel = LBL(CGRectMake(112, 128, self.view.bounds.size.width - 140, 26), name, 20, UIFontWeightSemibold, M3OnSurface());
    [self.view addSubview:self.nameLabel];
    self.idLabel = LBL(CGRectMake(112, 156, self.view.bounds.size.width - 140, 20),
                       [NSString stringWithFormat:@"UID %@", STR(user[@"id"])], 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.idLabel];

    self.statLabel = LBL(CGRectMake(24, 216, self.view.bounds.size.width - 48, 24), @"我的视频 · 加载中", 14, UIFontWeightMedium, M3OnSurface());
    [self.view addSubview:self.statLabel];
    self.vaccLabel = LBL(CGRectMake(24, 246, self.view.bounds.size.width - 48, 24), @"视频号 · 加载中", 13, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.vaccLabel];

    [self buildFeatureList];

    [self loadProfile];
}

- (void)refreshCheckinState {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/checkin_my" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *checkin = [json[@"checkin"] isKindOfClass:[NSDictionary class]] ? json[@"checkin"] : @{};
        [self_ applyCheckin:[checkin[@"today"] boolValue]];
    }];
}

- (void)applyCheckin:(BOOL)done {
    self.checkedInToday = done;
    if (done) {
        [self.checkinButton setImage:[UIImage systemImageNamed:@"calendar.badge.checkmark"] forState:UIControlStateNormal];
        [self.checkinButton setTitle:@" 已签到" forState:UIControlStateNormal];
        [self.checkinButton setTitleColor:M3Variant() forState:UIControlStateNormal];
        self.checkinButton.tintColor = M3Variant();
    } else {
        [self.checkinButton setImage:[UIImage systemImageNamed:@"calendar"] forState:UIControlStateNormal];
        [self.checkinButton setTitle:@" 签到" forState:UIControlStateNormal];
        [self.checkinButton setTitleColor:M3Primary() forState:UIControlStateNormal];
        self.checkinButton.tintColor = M3Primary();
    }
}

- (void)checkinTapped {
    if (self.checkedInToday) { LGToast(@"今天已经签过了"); return; }
    self.checkinButton.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/checkin" body:@{} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.checkinButton.enabled = YES;
        if (error || [json[@"ok"] isEqual:@NO]) {
            LGToast(error.localizedDescription ?: @"签到失败");
            return;
        }
        BOOL already = [json[@"already"] boolValue];
        [self_ applyCheckin:YES];
        LGToast(already ? @"今天已经签过了" : @"签到成功");
    }];
}

- (void)loadProfile {
    NSDictionary *user = [LGSession user];
    NSString *uid = STR(user[@"id"]);
    __weak typeof(self) weakSelf = self;

    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (!row) { return; }
        NSString *name = STR(row[@"name"]);
        if (name.length) { self_.nameLabel.text = name; }
        NSString *avatar = AbsoluteURL(row[@"avatar"]);
        if (avatar.length) {
            [LGMedia imageFor:avatar completion:^(UIImage *img) {
                typeof(self) self_2 = weakSelf;
                if (!self_2 || !img) { return; }
                self_2.avatarView.image = img;
                [[self_2.avatarView viewWithTag:700] removeFromSuperview];
            }];
        }
    }];

    [LGAPI get:[NSString stringWithFormat:@"/videos_of?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *videos = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        self_.statLabel.text = [NSString stringWithFormat:@"我的视频 · %lu 条", (unsigned long)videos.count];
    }];

    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if ([json[@"ok"] isEqual:@NO]) {
            self_.vaccLabel.text = @"视频号：未开通";
            return;
        }
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (!account) { self_.vaccLabel.text = @"视频号：未开通"; return; }
        NSString *vaccName = STR(account[@"name"]);
        self_.vaccLabel.text = [NSString stringWithFormat:@"视频号 · %@", vaccName.length ? vaccName : @"未命名"];
        NSString *avatar = AbsoluteURL(account[@"avatar"]);
        if (avatar.length) {
            [LGMedia imageFor:avatar completion:^(UIImage *img) {
                typeof(self) self_2 = weakSelf;
                if (!self_2 || !img) { return; }
                self_2.avatarView.image = img;
                [[self_2.avatarView viewWithTag:700] removeFromSuperview];
            }];
        }
    }];
}

- (void)buildFeatureList {
    CGFloat w = self.view.bounds.size.width;
    CGFloat top = 286;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, top, w, self.view.bounds.size.height - top)];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.contentInset = UIEdgeInsetsMake(0, 0, 120, 0);
    [self.view addSubview:scroll];

    NSArray *items = [self featureItems];
    CGFloat y = 8;
    for (NSDictionary *item in items) {
        UIControl *row = [[UIControl alloc] initWithFrame:CGRectMake(16, y, w - 32, 60)];
        row.backgroundColor = M3Container();
        row.layer.cornerRadius = 18;
        row.layer.cornerCurve = kCACornerCurveContinuous;
        row.tag = [items indexOfObject:item];
        [row addTarget:self action:@selector(featureRowTapped:) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:row];

        UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(14, 14, 32, 32)];
        icon.image = [UIImage systemImageNamed:STR(item[@"symbol"])];
        icon.tintColor = M3Primary();
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [row addSubview:icon];

        UILabel *title = LBL(CGRectMake(58, 12, w - 140, 22), LGT(STR(item[@"title"])), 15, UIFontWeightSemibold, M3OnSurface());
        [row addSubview:title];
        UILabel *desc = LBL(CGRectMake(58, 32, w - 140, 18), LGT(STR(item[@"desc"])), 12, UIFontWeightRegular, M3Variant());
        [row addSubview:desc];

        UIImageView *arrow = [[UIImageView alloc] initWithFrame:CGRectMake(w - 52, 22, 16, 16)];
        arrow.image = [UIImage systemImageNamed:@"chevron.right"];
        arrow.tintColor = M3Variant();
        [row addSubview:arrow];

        y += 68;
    }
    scroll.contentSize = CGSizeMake(w, y + 20);
}

- (NSArray *)featureItems {
    NSMutableArray *items = [@[
        @{@"title": @"我的资料", @"desc": @"昵称、头像、签名", @"symbol": @"person.crop.circle", @"cls": @"ProfileEditViewController"},
        @{@"title": @"我的二维码", @"desc": @"加好友扫码", @"symbol": @"qrcode", @"cls": @"ProfileQRCodeViewController"},
        @{@"title": @"授权管理", @"desc": @"查看已授权的 OVO 应用", @"symbol": @"checkmark.shield", @"cls": @"AuthCenterViewController"},
        @{@"title": @"我的视频号", @"desc": @"主页、作品、关注", @"symbol": @"play.rectangle.on.rectangle", @"cls": @"VaccHomeViewController"},
        @{@"title": @"发布动态 / 视频", @"desc": @"发一条动态或视频", @"symbol": @"square.and.arrow.up", @"cls": @"PublishViewController"},
        @{@"title": @"提到我的", @"desc": @"群里 @ 我的消息", @"symbol": @"at", @"cls": @"LGMentionsViewController"},
        @{@"title": @"好友", @"desc": @"好友房与新的好友请求", @"symbol": @"person.2.fill", @"cls": @"AddFriendViewController"},
        @{@"title": @"表情商店", @"desc": @"浏览、下载、上传表情", @"symbol": @"face.smiling", @"cls": @"StickerStoreViewController"},
        @{@"title": @"每日签到", @"desc": @"签到与排行榜", @"symbol": @"checkmark.seal", @"cls": @"CheckinViewController"},
        @{@"title": @"公告", @"desc": @"查看系统公告", @"symbol": @"megaphone", @"cls": @"AnnouncementViewController"},
        @{@"title": @"黑名单", @"desc": @"屏蔽与解除", @"symbol": @"hand.raised", @"cls": @"BlockListViewController"},
        @{@"title": @"界面美化", @"desc": @"悬浮底栏 / Flexible navigation bar", @"symbol": @"rectangle.bottomthird.inset.filled", @"cls": @"AppearanceViewController"},
        @{@"title": @"更换字体", @"desc": @"上传字体文件并全局切换", @"symbol": @"textformat.size", @"cls": @"FontSettingsViewController"},
        @{@"title": @"关于", @"desc": @"版本信息与官方 QQ 群", @"symbol": @"info.circle", @"cls": @"AboutViewController"},
        @{@"title": @"网络诊断", @"desc": @"服务器连通性与网速测试", @"symbol": @"wifi", @"cls": @"SpeedTestViewController"},
        @{@"title": @"相册与存储空间", @"desc": @"查看占用、清理缓存与聊天记录", @"symbol": @"internaldrive", @"cls": @"StorageViewController"},
        @{@"title": @"修改密码", @"desc": @"账号安全", @"symbol": @"lock.rotation", @"cls": @"ChangePasswordViewController"},

        @{@"title": @"二维码登录", @"desc": @"扫码登录其他设备", @"symbol": @"qrcode", @"cls": @"QRLoginViewController"},
        @{@"title": @"贡献者", @"desc": @"项目贡献名单", @"symbol": @"heart", @"cls": @"ContributorsViewController"}
    ] mutableCopy];
    if ([LGMeId() integerValue] == 1) {
        [items addObject:@{@"title": @"管理员", @"desc": @"封禁、下架、备份", @"symbol": @"shield.lefthalf.fill", @"cls": @"AdminViewController"}];
    }
    [items addObject:@{@"title": @"退出登录", @"desc": @"退出当前账号", @"symbol": @"rectangle.portrait.and.arrow.right", @"cls": @""}];
    return items;
}

- (void)featureRowTapped:(UIControl *)sender {
    NSArray *items = [self featureItems];
    NSInteger index = sender.tag;
    if (index < 0 || index >= (NSInteger)items.count) { return; }
    NSDictionary *item = items[index];
    NSString *cls = STR(item[@"cls"]);
    if (!cls.length) { [self logoutTapped]; return; }
    Class pageClass = NSClassFromString(cls);
    if (!pageClass) { LGToast(@"这个功能暂不可用"); return; }
    UIViewController *page = [[pageClass alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)featureTapped {
    FeatureHubViewController *page = [[FeatureHubViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)apiTapped {
    APICenterViewController *page = [[APICenterViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)friendsTapped {
    FriendsViewController *page = [[FriendsViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)logoutTapped {
    LGChatResetAll();
    [LGSession clear];
    if (self.onLogout) { self.onLogout(); }
    [LGAPI post:@"/logout" body:@{} completion:^(NSDictionary *json, NSError *error) { }];
}

@end
