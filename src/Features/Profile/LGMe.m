#import "LGUmbrella.h"

/* 取同一色相的深色，做渐变卡的下半段 */
static UIColor *LGDeepen(UIColor *color, CGFloat k) {
    CGFloat r = 0.4, g = 0.28, b = 0.75, a = 1;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) { return color; }
    return [UIColor colorWithRed:r * k green:g * k blue:b * k alpha:a];
}

#pragma mark - 我的


#pragma mark - 硬币长条（已有的实心 + 空着的浅色，分开两段）


@implementation LGCoinBar

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.cap = 100;
        self.coins = 0;
        self.opaque = NO;
        self.contentMode = UIViewContentModeRedraw;
        if (LGKawaiiOn()) {
            UIView *peek = LGKawaiiPeekView(@"kw_act_usagi.png", 30);
            if (peek) { peek.tag = 7701; [self addSubview:peek]; }
        }
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    UIView *peek = [self viewWithTag:7701];
    if (peek) { peek.frame = CGRectMake(self.bounds.size.width - 32, 5, 30, 19); }
}

- (void)setCoins:(NSInteger)coins { _coins = coins; [self setNeedsDisplay]; }
- (void)setInfinite:(BOOL)infinite { _infinite = infinite; [self setNeedsDisplay]; }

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

- (void)drawRect:(CGRect)rect {
    CGFloat w = self.bounds.size.width;
    CGFloat gap = 6;
    CGFloat barH = 8;
    CGFloat barY = 18;

    NSDictionary *attrs = @{NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold],
                            NSForegroundColorAttributeName: [UIColor colorWithRed:0.60 green:0.42 blue:0.07 alpha:1.0]};
    NSString *label = self.infinite ? @"硬币 ∞" : [NSString stringWithFormat:@"硬币 %ld", (long)self.coins];
    [label drawAtPoint:CGPointMake(0, 1) withAttributes:attrs];

    CGFloat ratio = self.infinite ? 1.0 : MIN(1.0, (CGFloat)self.coins / (CGFloat)MAX((NSInteger)1, self.cap));
    CGFloat filledW = MAX(0, (w - gap) * ratio);
    if (self.coins > 0 && filledW < barH) { filledW = barH; }

    UIBezierPath *filled = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, barY, filledW, barH)
                                                     cornerRadius:barH / 2];
    [[UIColor colorWithRed:0.88 green:0.64 blue:0.18 alpha:1.0] setFill];
    [filled fill];

    CGFloat startX = MIN(w, filledW + (filledW > 0 ? gap : 0));
    if (w - startX > 1) {
        UIBezierPath *rest = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(startX, barY, w - startX, barH)
                                                       cornerRadius:barH / 2];
        [M3High() setFill];
        [rest fill];
    }
}

@end



@implementation ToolboxAuthSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"授权管理");
    CGFloat w = self.view.bounds.size.width;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 112, w - 32, 108)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];
    UIView *iconBox = [[UIView alloc] initWithFrame:CGRectMake(14, 18, 52, 52)];
    iconBox.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    iconBox.layer.cornerRadius = 15;
    iconBox.layer.cornerCurve = kCACornerCurveContinuous;
    [card addSubview:iconBox];
    UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(12, 12, 28, 28)];
    icon.image = [UIImage systemImageNamed:@"square.grid.2x2.fill"];
    icon.tintColor = [UIColor whiteColor];
    [iconBox addSubview:icon];
    [card addSubview:LBL(CGRectMake(80, 20, w - 130, 24), @"OVO 工具箱", 17, UIFontWeightSemibold, M3OnSurface())];
    self.stateLabel = LBL(CGRectMake(80, 46, w - 130, 20), @"", 12, UIFontWeightRegular, M3Variant());
    [card addSubview:self.stateLabel];

    self.actionButton = FILLED(CGRectMake(24, 252, w - 48, 50), @"", self, @selector(actionTapped));
    [self.view addSubview:self.actionButton];
    UILabel *tip = LBL(CGRectMake(24, 316, w - 48, 44), @"取消授权后，工具箱会立即退出登录，只保留前 63 个工具。重新授权需要从工具箱发起。",
                       12, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    [self.view addSubview:tip];
    [self refresh];
}

- (void)refresh {
    BOOL authorized = [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.toolbox.authorized"];
    self.stateLabel.text = authorized ? @"已授权 · 工具箱可使用全部工具" : @"未授权 · 工具箱仅开放前 63 个工具";
    [self.actionButton setTitle:(authorized ? @"取消对 OVO 工具箱的授权" : @"去工具箱重新授权") forState:UIControlStateNormal];
    self.actionButton.backgroundColor = authorized ? [UIColor colorWithRed:0.72 green:0.20 blue:0.25 alpha:1.0] : M3Primary();
}

- (void)actionTapped {
    BOOL authorized = [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.toolbox.authorized"];
    if (authorized) {
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"lg.toolbox.authorized"];
        NSURL *url = [NSURL URLWithString:@"ovotoolbox://auth?revoke=1"];
        if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
        [self refresh];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"已取消授权"
                                                                       message:@"OVO 工具箱已退出登录，只保留前 63 个工具。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    } else {
        NSURL *url = [NSURL URLWithString:@"ovotoolbox://auth?prompt=1"];
        if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
    }
}

@end


@implementation AuthCenterViewController

- (NSArray *)authorizedApps {
    NSMutableArray *apps = [NSMutableArray array];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults boolForKey:@"lg.toolbox.authorized"]) {
        [apps addObject:@{@"name": @"OVO 工具箱", @"bundle": @"ovotoolbox://", @"desc": @"全部工具已解锁"}];
    }
    NSArray *extra = [defaults arrayForKey:@"lg.auth.apps"];
    if ([extra isKindOfClass:[NSArray class]]) {
        for (NSDictionary *item in extra) {
            if (![item isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *name = STR(item[@"name"]);
            if (!name.length) { continue; }
            [apps addObject:@{@"name": name, @"bundle": STR(item[@"bundle"]), @"desc": STR(item[@"desc"])}];
        }
    }
    return apps;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"授权管理";
    self.view.backgroundColor = M3Surface();
    self.apps = [self authorizedApps];
    CGFloat w = self.view.bounds.size.width;
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, self.view.bounds.size.height) style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];

    if (!self.apps.count) {
        UILabel *empty = LBL(CGRectMake(32, 120, w - 64, 60), @"暂无已授权的应用", 15, UIFontWeightMedium, M3Variant());
        empty.textAlignment = NSTextAlignmentCenter;
        empty.numberOfLines = 2;
        [self.view addSubview:empty];
        self.table.hidden = YES;
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.apps.count; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.apps.count ? @"已授权的应用" : nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"auth"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"auth"]; }
    NSDictionary *app = self.apps[indexPath.row];
    cell.textLabel.text = STR(app[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3OnSurface();
    NSString *desc = STR(app[@"desc"]);
    NSString *bundle = STR(app[@"bundle"]);
    cell.detailTextLabel.text = desc.length ? [NSString stringWithFormat:@"%@ · %@", desc, bundle] : bundle;
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    cell.imageView.image = [UIImage systemImageNamed:@"checkmark.shield.fill"];
    cell.imageView.tintColor = M3Primary();
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    return cell;
}

@end

@implementation LGQRCodeViewController

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:NO];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIView *head = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 88)];
    head.backgroundColor = M3Surface();
    [self.view addSubview:head];
    UILabel *title = LBL(CGRectMake(0, 48, w, 26), self.titleText.length ? self.titleText : @"二维码",
                         18, UIFontWeightSemibold, M3OnSurface());
    title.textAlignment = NSTextAlignmentCenter;
    [head addSubview:title];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(w - 84, 44, 68, 34);
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    [close setTitle:@" 关闭" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [close setTitleColor:M3Primary() forState:UIControlStateNormal];
    close.tintColor = M3Primary();
    close.backgroundColor = M3Container();
    close.layer.cornerRadius = 17;
    close.layer.cornerCurve = kCACornerCurveContinuous;
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [head addSubview:close];

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(24, 112, w - 48, w - 48)];
    card.backgroundColor = LGConceptUIEnabled() ? M3Container() : [UIColor whiteColor];
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];
    self.qrView = [[UIImageView alloc] initWithFrame:CGRectInset(card.bounds, 18, 18)];
    self.qrView.contentMode = UIViewContentModeScaleAspectFit;
    [card addSubview:self.qrView];

    self.payloadLabel = LBL(CGRectMake(24, CGRectGetMaxY(card.frame) + 18, w - 48, 40),
                            self.payload ?: @"", 11.5, UIFontWeightRegular, M3Variant());
    self.payloadLabel.numberOfLines = 0;
    self.payloadLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.payloadLabel];

    [self reloadQR];
}

- (void)closeTapped {
    UINavigationController *nav = self.navigationController;
    if (nav && nav.viewControllers.count > 1) { [nav popViewControllerAnimated:YES]; return; }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)reloadQR {
    self.payloadLabel.text = self.qrCaption ?: @"";
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    [filter setValue:[(self.payload ?: @"") dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    [filter setValue:@"H" forKey:@"inputCorrectionLevel"];
    CIImage *output = filter.outputImage;
    if (output) {
        CGAffineTransform scale = CGAffineTransformMakeScale(10, 10);
        self.qrView.image = [UIImage imageWithCIImage:[output imageByApplyingTransform:scale]];
    }
}

@end

@implementation ProfileQRCodeViewController
- (void)viewDidLoad {
    self.payload = [NSString stringWithFormat:@"ovo-chatslo://user?id=%@", LGMeId()];
    self.titleText = @"我的二维码";
    [super viewDidLoad];
    self.qrCaption = [NSString stringWithFormat:@"UID %@", LGMeId()];
    [self reloadQR];
}
@end

@implementation GroupQRCodeViewController
- (void)viewDidLoad {
    self.payload = [NSString stringWithFormat:@"ovo-chatslo://group?gid=%ld", (long)self.gid];
    self.titleText = @"群二维码";
    [super viewDidLoad];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
        NSString *link = STR(group[@"join_link"]);
        if (link.length) {
            self_.payload = link;
            /* 二维码里画链接就够了，下面只写群号，绝对不能把服务器地址露出来 */
            self_.qrCaption = [NSString stringWithFormat:@"群号 %ld", (long)self_.gid];
            [self_ reloadQR];
        }
    }];
}
@end

@implementation MeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    [self.view addSubview:LBL(CGRectMake(24, 62, 200, 30), @"我的", 26, UIFontWeightBold, M3OnSurface())];

    if (LGKawaiiOn()) {
        /* 吉伊卡哇版：标题旁蹲一只乌萨奇，纯装饰不挡点击 */
        UIImageView *sticker = [[UIImageView alloc] initWithImage:LGKawaiiImage(@"kw_peek_usagi.png")];
        sticker.frame = CGRectMake(84, 52, 46, 46);
        sticker.contentMode = UIViewContentModeScaleAspectFit;
        sticker.userInteractionEnabled = NO;
        [self.view addSubview:sticker];
        CABasicAnimation *tilt = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        tilt.fromValue = @(-0.06); tilt.toValue = @0.06;
        tilt.duration = 1.6; tilt.autoreverses = YES; tilt.repeatCount = HUGE_VALF;
        tilt.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [sticker.layer addAnimation:tilt forKey:@"kawaiiTilt"];
    }

    /* 签到挪到右上角：一个日历图标，签到后图标中间打对号并显示「已签到」 */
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

    /* ── 渐变个人卡：头像 + 名字 + 签名 + UID ── */
    CGFloat mw = self.view.bounds.size.width;
    CGFloat cardW = mw - 32;
    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 104, cardW, 146)];
    hero.backgroundColor = LGAdaptive([UIColor whiteColor], [UIColor colorWithWhite:0.12 alpha:1]);
    hero.layer.cornerRadius = 22;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:hero];
    hero.userInteractionEnabled = YES;
    [hero addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(profileEditTapped)]];

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectMake(16, 22, 64, 64)];
    self.avatarView.backgroundColor = M3High();
    self.avatarView.layer.cornerRadius = 32;
    self.avatarView.layer.borderWidth = 1.5;
    self.avatarView.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.25].CGColor;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    [hero addSubview:self.avatarView];

    NSDictionary *user = [LGSession user];
    NSString *name = STR(user[@"name"]);
    if (LGIsGuest()) { name = @"游客"; }
    else if (!name.length) { name = @"我"; }
    UILabel *initial = LBL(self.avatarView.bounds, name.length ? [name substringToIndex:1] : @"?",
                           26, UIFontWeightBold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 700;
    [self.avatarView addSubview:initial];

    self.nameLabel = LBL(CGRectMake(92, 24, cardW - 130, 26), name, 20, UIFontWeightBold, M3OnSurface());
    [hero addSubview:self.nameLabel];

    /* 简介：一行，没有就写「这个人很安静」 */
    self.signLabel = LBL(CGRectMake(92, 52, cardW - 130, 18), @"这个人很安静", 11.5, UIFontWeightRegular, M3Variant());
    self.signLabel.numberOfLines = 1;
    [hero addSubview:self.signLabel];

    UIView *uidChip = [[UIView alloc] initWithFrame:CGRectMake(92, 78, 78, 21)];
    uidChip.backgroundColor = M3High();
    uidChip.layer.cornerRadius = 10.5;
    [hero addSubview:uidChip];
    self.idLabel = LBL(CGRectMake(0, 0, 78, 21),
                       [NSString stringWithFormat:@"UID %@", STR(user[@"id"])], 10.5, UIFontWeightSemibold,
                       M3Variant());
    self.idLabel.textAlignment = NSTextAlignmentCenter;
    [uidChip addSubview:self.idLabel];

    if ([LGMeId() integerValue] == 1) {
        UIView *tag = [[UIView alloc] initWithFrame:CGRectMake(176, 78, 52, 21)];
        tag.backgroundColor = [UIColor colorWithRed:0.878 green:0.639 blue:0.180 alpha:1.0];
        tag.layer.cornerRadius = 10.5;
        [hero addSubview:tag];
        UILabel *tagText = LBL(CGRectMake(0, 0, 52, 21), @"站长", 10.5, UIFontWeightSemibold, [UIColor whiteColor]);
        tagText.textAlignment = NSTextAlignmentCenter;
        [tag addSubview:tagText];
    }

    UIImageView *chev = [[UIImageView alloc] initWithFrame:CGRectMake(cardW - 36, 63, 20, 20)];
    chev.image = [UIImage systemImageNamed:@"chevron.right"];
    chev.tintColor = M3Variant();
    chev.contentMode = UIViewContentModeScaleAspectFit;
    [hero addSubview:chev];

    self.coinBar = [[LGCoinBar alloc] initWithFrame:CGRectMake((mw - 196) / 2, 258, 196, 30)];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(coinsChanged:)
                                                 name:LGCoinsChangedNote object:nil];
    [self.view addSubview:self.coinBar];

    /* ── 数据三宫格 ── */
    UIView *statCard = [[UIView alloc] initWithFrame:CGRectMake(16, 296, cardW, 72)];
    statCard.backgroundColor = LGAdaptive([UIColor whiteColor], [UIColor colorWithWhite:0.12 alpha:1]);
    statCard.layer.cornerRadius = 20;
    statCard.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:statCard];
    statCard.userInteractionEnabled = YES;
    [statCard addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(checkinCardTapped)]];

    NSArray *titles = @[@"连续签到", @"累计签到"];
    self.streakValueLabel = LBL(CGRectZero, @"0", 20, UIFontWeightBold, M3OnSurface());
    self.totalValueLabel = LBL(CGRectZero, @"0", 20, UIFontWeightBold, M3OnSurface());
    NSArray *values = @[self.streakValueLabel, self.totalValueLabel];
    CGFloat cellW = cardW / 2.0;
    for (NSInteger i = 0; i < 2; i++) {
        UILabel *v = values[i];
        v.frame = CGRectMake(cellW * i, 12, cellW, 26);
        v.textAlignment = NSTextAlignmentCenter;
        [statCard addSubview:v];
        UILabel *t = LBL(CGRectMake(cellW * i, 42, cellW, 16), titles[i], 10.5, UIFontWeightRegular, M3Variant());
        t.textAlignment = NSTextAlignmentCenter;
        [statCard addSubview:t];
        if (i > 0) {
            UIView *line = [[UIView alloc] initWithFrame:CGRectMake(cellW * i, 20, 1, 32)];
            line.backgroundColor = [M3Variant() colorWithAlphaComponent:0.22];
            [statCard addSubview:line];
        }
    }

    self.statLabel.hidden = YES;
    self.vaccLabel.hidden = YES;

    [self buildFeatureList];

    /* 先铺缓存，别等网络 */
    NSDictionary *cachedMe = LGCachedMeProfile();
    NSString *cachedName = STR(cachedMe[@"name"]);
    if (cachedName.length) { self.nameLabel.text = cachedName; }
    NSString *cachedSign = STR(cachedMe[@"signature"]);
    if (cachedSign.length) { self.signLabel.text = cachedSign; }
    NSString *cachedAvatar = AbsoluteURL(STR(cachedMe[@"avatar"]));
    if (cachedAvatar.length) {
        __weak typeof(self) weakCacheSelf = self;
        [LGMedia imageFor:cachedAvatar completion:^(UIImage *img) {
            if (!img || !weakCacheSelf) { return; }
            weakCacheSelf.avatarView.image = img;
            [[weakCacheSelf.avatarView viewWithTag:700] removeFromSuperview];
        }];
    }
    NSInteger cachedCoins = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.me.coins"];
    if (cachedCoins > 0 && LGCoinsValue < 0) {
        BOOL cachedInfinite = [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.me.coins.infinite"];
        LGCoinsValue = cachedCoins;
        LGCoinsInfiniteFlag = cachedInfinite;
        self.coinBar.coins = cachedCoins;
        self.coinBar.infinite = cachedInfinite || [LGMeId() integerValue] == 1;
    }
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(profileChanged:) name:LGMeProfileChangedNote object:nil];

    [self loadProfile];
}

- (void)profileChanged:(NSNotification *)note {
    NSDictionary *user = note.object;
    if (![user isKindOfClass:[NSDictionary class]]) { return; }
    NSString *name = STR(user[@"name"]);
    if (name.length) { self.nameLabel.text = name; }
    NSString *sign = STR(user[@"signature"]);
    self.signLabel.text = sign.length ? sign : @"这个人很安静";
    NSString *avatar = AbsoluteURL(STR(user[@"avatar"]));
    if (avatar.length) {
        /* 头像地址可能是同名覆盖，加个时间戳绕开本地图片缓存 */
        NSString *fresh = [avatar stringByAppendingFormat:@"%@t=%ld", [avatar rangeOfString:@"?"].location == NSNotFound ? @"?" : @"&", (long)[[NSDate date] timeIntervalSince1970]];
        __weak typeof(self) weakSelfAvatar = self;
        [LGMedia imageFor:fresh completion:^(UIImage *img) {
            if (!img || !weakSelfAvatar) { return; }
            weakSelfAvatar.avatarView.image = img;
            [[weakSelfAvatar.avatarView viewWithTag:700] removeFromSuperview];
        }];
    }
}

- (void)coinsChanged:(NSNotification *)note {
    if (LGCoinsValue < 0) { return; }
    self.coinBar.coins = LGCoinsValue;
    self.coinBar.infinite = LGCoinsInfiniteFlag || [LGMeId() integerValue] == 1;
}

- (void)refreshCheckinState {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/coin_my" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        BOOL inf = [json[@"infinite"] boolValue] || [LGMeId() integerValue] == 1;
        LGCoinsSet([json[@"coins"] integerValue], inf);
        LGCacheMeCoins([json[@"coins"] integerValue], inf);
        self_.coinBar.coins = [json[@"coins"] integerValue];
        self_.coinBar.infinite = inf;
    }];
    [LGAPI get:@"/checkin_my" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *checkin = [json[@"checkin"] isKindOfClass:[NSDictionary class]] ? json[@"checkin"] : @{};
        [self_ applyCheckin:[checkin[@"today"] boolValue]];
        self_.streakValueLabel.text = [NSString stringWithFormat:@"%ld", (long)[checkin[@"streak"] integerValue]];
        self_.totalValueLabel.text = [NSString stringWithFormat:@"%ld", (long)[checkin[@"total"] integerValue]];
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
        if (!already) { LGKawaiiSound(@"kw_success"); }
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
        LGCacheMeProfile(row);
        NSString *name = STR(row[@"name"]);
        if (name.length) { self_.nameLabel.text = name; }
        NSString *signature = STR(row[@"signature"]);
        self_.signLabel.text = signature.length ? signature : @"这个人很安静";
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

}

- (void)buildFeatureList {
    CGFloat w = self.view.bounds.size.width;
    CGFloat top = 374;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, top, w, self.view.bounds.size.height - top)];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.contentInset = UIEdgeInsetsMake(0, 0, 120, 0);
    [self.view addSubview:scroll];

    NSArray *items = [self featureItems];
    NSDictionary *groupOf = @{
        @"我的资料": @"账号", @"帖子主页": @"账号", @"好友": @"账号", @"多账号管理": @"账号",
        @"每日签到": @"互动", @"公告": @"互动", @"黑名单": @"互动",
        @"外观": @"外观与数据",
        @"吉伊卡哇音效": @"外观与数据", @"相册与存储空间": @"外观与数据",
        @"修改密码": @"安全与关于", @"绑定邮箱": @"安全与关于", @"应用锁": @"安全与关于",
        @"关于": @"更多", @"自动更新": @"更多",
        @"注销账号": @"账号操作", @"退出登录": @"账号操作"
    };
    CGFloat cardW = w - 32;
    CGFloat y = 10;
    NSString *lastGroup = nil;
    UIView *card = nil;
    CGFloat cardTop = 0, cardH = 0;
    for (NSDictionary *item in items) {
        NSString *g = groupOf[STR(item[@"title"])];
        if (!g.length) { continue; }
        if (card && ![g isEqualToString:lastGroup]) {
            card.frame = CGRectMake(16, cardTop, cardW, cardH);
            y = cardTop + cardH + 16;
            card = nil;
        }
        if (!card) {
            UILabel *hdr = LBL(CGRectMake(24, y, w - 48, 18), g, 11.5, UIFontWeightMedium, M3Variant());
            [scroll addSubview:hdr];
            y += 22;
            cardTop = y;
            cardH = 0;
            card = [[UIView alloc] initWithFrame:CGRectMake(16, cardTop, cardW, 0)];
            card.backgroundColor = LGAdaptive([UIColor whiteColor], [UIColor colorWithWhite:0.12 alpha:1]);
            card.layer.cornerRadius = 20;
            card.layer.cornerCurve = kCACornerCurveContinuous;
            card.clipsToBounds = YES;
            [scroll addSubview:card];
            lastGroup = g;
        }
        CGFloat rowY = cardH;
        UIControl *row = [[UIControl alloc] initWithFrame:CGRectMake(0, rowY, cardW, 60)];
        row.backgroundColor = [UIColor clearColor];
        row.tag = [items indexOfObject:item];
        [row addTarget:self action:@selector(featureRowTapped:) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:row];

        UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(14, 14, 32, 32)];
        icon.image = [UIImage systemImageNamed:STR(item[@"symbol"])];
        icon.tintColor = M3Primary();
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [row addSubview:icon];

        UILabel *title = LBL(CGRectMake(58, 12, cardW - 110, 22), LGT(STR(item[@"title"])), 15, UIFontWeightSemibold, M3OnSurface());
        [row addSubview:title];
        UILabel *desc = LBL(CGRectMake(58, 32, cardW - 110, 18), LGT(STR(item[@"desc"])), 12, UIFontWeightRegular, M3Variant());
        [row addSubview:desc];

        UIImageView *arrow = [[UIImageView alloc] initWithFrame:CGRectMake(cardW - 34, 22, 16, 16)];
        arrow.image = [UIImage systemImageNamed:@"chevron.right"];
        arrow.tintColor = M3Variant();
        [row addSubview:arrow];

        if (rowY > 0) {
            UIView *line = [[UIView alloc] initWithFrame:CGRectMake(58, rowY, cardW - 58, 0.5)];
            line.backgroundColor = [M3Variant() colorWithAlphaComponent:0.16];
            [card addSubview:line];
        }
        cardH += 60;
    }
    if (card) {
        card.frame = CGRectMake(16, cardTop, cardW, cardH);
        y = cardTop + cardH;
    }
    scroll.contentSize = CGSizeMake(w, y + 24);

    /* 退出登录作为列表最后一行，随列表滚动，不会被底栏挡住 */
}

- (NSArray *)featureItems {
    NSMutableArray *items = [@[
        @{@"title": @"我的资料", @"desc": @"昵称、头像、签名", @"symbol": @"person.crop.circle", @"cls": @"ProfileEditViewController"},
        @{@"title": @"帖子主页", @"desc": @"论坛里显示的名字、头像、背景图", @"symbol": @"person.text.rectangle", @"cls": @"LGForumAccountVC"},
        @{@"title": @"好友", @"desc": @"添加好友与新的好友请求", @"symbol": @"person.2.fill", @"cls": @"AddFriendViewController"},
        @{@"title": @"每日签到", @"desc": @"签到与排行榜", @"symbol": @"checkmark.seal", @"cls": @"CheckinViewController"},
        @{@"title": @"公告", @"desc": @"查看系统公告", @"symbol": @"megaphone", @"cls": @"AnnouncementViewController"},
        @{@"title": @"黑名单", @"desc": @"屏蔽与解除", @"symbol": @"hand.raised", @"cls": @"BlockListViewController"},
        @{@"title": @"外观", @"desc": (LGConceptUIEnabled() ? @"概念版 · 炫彩深色" : @"浅色 / 深色 / 跟随系统"), @"symbol": @"circle.lefthalf.filled", @"cls": @"LGAppearancePageController"},
        @{@"title": @"吉伊卡哇音效", @"desc": (LGKawaiiOn() ? (LGKawaiiSoundEnabled() ? @"当前：开启，点这里切换" : @"当前：关闭，点这里切换") : @"当前皮肤没有音效"), @"symbol": @"speaker.wave.2", @"cls": @"LGKawaiiSoundSettingsViewController"},
        @{@"title": @"关于", @"desc": @"版本信息与官方 QQ 群", @"symbol": @"info.circle", @"cls": @"AboutViewController"},
        @{@"title": @"自动更新", @"desc": @"从 GitHub 检查并下载新版本", @"symbol": @"arrow.triangle.2.circlepath", @"cls": @"LGUpdateViewController"},
        @{@"title": @"相册与存储空间", @"desc": @"查看占用、清理缓存与聊天记录", @"symbol": @"internaldrive", @"cls": @"StorageViewController"},
        @{@"title": @"修改密码", @"desc": @"账号安全", @"symbol": @"lock.rotation", @"cls": @"ChangePasswordViewController"},
        @{@"title": @"绑定邮箱", @"desc": @"用于找回账号与重置密码", @"symbol": @"envelope", @"cls": @"LGBindEmailViewController"},
        @{@"title": @"应用锁", @"desc": @"Face ID / 设备密码解锁", @"symbol": @"lock.shield", @"cls": @"LGAppLockSettingsViewController"},

    ] mutableCopy];
    [items addObject:@{@"title": @"注销账号", @"desc": @"永久删除账号，数据清空", @"symbol": @"person.crop.circle.badge.xmark", @"cls": @"LGAccountDeleteVC"}];
    [items addObject:@{@"title": @"退出登录", @"desc": @"退出当前账号", @"symbol": @"rectangle.portrait.and.arrow.right", @"cls": @""}];
    return items;
}

- (void)featureRowTapped:(UIControl *)sender {
    NSArray *items = [self featureItems];
    NSInteger index = sender.tag;
    if (index < 0 || index >= (NSInteger)items.count) { return; }
    NSDictionary *item = items[index];
    NSString *title = STR(item[@"title"]);
    if ([title isEqualToString:@"帖子主页"]) {
        LGForumAccountVC *page = [[LGForumAccountVC alloc] initWithUid:nil];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    if ([title isEqualToString:@"注销账号"]) {
        LGAccountDeleteVC *page = [[LGAccountDeleteVC alloc] init];
        page.onDeleted = ^{ [self logoutTapped]; };
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    NSString *cls = STR(item[@"cls"]);
    if (!cls.length) { [self logoutTapped]; return; }
    Class pageClass = NSClassFromString(cls);
    if (!pageClass) { LGToast(@"这个功能暂不可用"); return; }
    UIViewController *page = [[pageClass alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)profileEditTapped {
    ProfileEditViewController *page = [[ProfileEditViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)checkinCardTapped {
    CheckinViewController *page = [[CheckinViewController alloc] init];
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
    UIAlertController *ask = [UIAlertController alertControllerWithTitle:@"退出登录" message:@"退出后需要重新输入账号密码" preferredStyle:UIAlertControllerStyleAlert];
    [ask addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [ask addAction:[UIAlertAction actionWithTitle:@"退出" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) { [self doLogout]; }]];
    [self presentViewController:ask animated:YES completion:nil];
}

- (void)doLogout {
    LGChatResetAll();
    [LGSession clear];
    if (self.onLogout) { self.onLogout(); }
    [LGAPI post:@"/logout" body:@{} completion:^(NSDictionary *json, NSError *error) { }];
}

@end


#pragma mark - 吉伊卡哇音效开关

@interface LGKawaiiSoundSettingsViewController : UIViewController
@property (nonatomic, strong) UILabel *stateLabel;
@property (nonatomic, strong) UISwitch *toggle;
@end

@implementation LGKawaiiSoundSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"吉伊卡哇音效");
    CGFloat w = self.view.bounds.size.width;

    UILabel *tip = LBL(CGRectMake(16, 104, w - 32, 44),
                       @"点按钮、发消息、投币、签到的时候要不要出声音。关掉就全程安静。",
                       12, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    [self.view addSubview:tip];

    UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectMake(w - 16 - 51, 160, 51, 31)];
    toggle.onTintColor = M3Primary();
    toggle.on = LGKawaiiSoundEnabled();
    toggle.enabled = LGKawaiiOn();
    [toggle addTarget:self action:@selector(toggled:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:toggle];

    UILabel *label = LBL(CGRectMake(16, 160, w - 92, 31), @"音效", 16, UIFontWeightMedium, M3OnSurface());
    label.center = CGPointMake(label.center.x, toggle.center.y);
    [self.view addSubview:label];

    UILabel *state = LBL(CGRectMake(16, 200, w - 32, 20),
                         toggle.on ? @"已开启" : @"已关闭", 12, UIFontWeightRegular, M3Variant());
    state.tag = 7711;
    self.stateLabel = state;
    self.toggle = toggle;
    [self.view addSubview:state];

    if (!LGKawaiiOn()) {
        toggle.on = NO;
        state.text = @"当前不是吉伊卡哇皮肤，音效不生效";
    }
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)toggled:(UISwitch *)sender {
    BOOL on = sender.isOn;
    LGKawaiiSoundSet(on);
    self.stateLabel.text = on ? @"已开启" : @"已关闭";
    if (on) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGKawaiiSound(@"kw_click"); });
    }
}

@end
