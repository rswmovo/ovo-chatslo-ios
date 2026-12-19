#import "LGUmbrella.h"

#pragma mark - 签到

/* 取同色相的深色，做渐变卡下半段 */
static UIColor *LGCheckinDeepen(UIColor *color, CGFloat k) {
    CGFloat r = 0.4, g = 0.28, b = 0.75, a = 1;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) { return color; }
    return [UIColor colorWithRed:r * k green:g * k blue:b * k alpha:a];
}

static UIColor *LGGoldColor(void)  { return [UIColor colorWithRed:0.914 green:0.725 blue:0.286 alpha:1]; }
static UIColor *LGGoldDeep(void)   { return [UIColor colorWithRed:0.788 green:0.573 blue:0.165 alpha:1]; }
static UIColor *LGSilverColor(void){ return [UIColor colorWithRed:0.718 green:0.753 blue:0.808 alpha:1]; }
static UIColor *LGSilverDeep(void) { return [UIColor colorWithRed:0.557 green:0.600 blue:0.663 alpha:1]; }
static UIColor *LGBronzeColor(void){ return [UIColor colorWithRed:0.776 green:0.541 blue:0.357 alpha:1]; }
static UIColor *LGBronzeDeep(void) { return [UIColor colorWithRed:0.635 green:0.420 blue:0.247 alpha:1]; }

@implementation CheckinViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"每日签到");

    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 92, w, h - 92)];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.contentInset = UIEdgeInsetsMake(0, 0, 40, 0);
    scroll.tag = 8800;
    [self.view addSubview:scroll];

    CGFloat y = 6;
    CGFloat cardW = w - 32;

    /* ── 签到卡 ── */
    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, y, cardW, 178)];
    hero.layer.cornerRadius = 24;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    hero.clipsToBounds = YES;
    [scroll addSubview:hero];

    CAGradientLayer *grad = [CAGradientLayer layer];
    grad.frame = hero.bounds;
    grad.colors = @[(id)M3Primary().CGColor, (id)LGCheckinDeepen(M3Primary(), 0.60).CGColor];
    grad.startPoint = CGPointMake(0, 0);
    grad.endPoint = CGPointMake(1, 1);
    grad.cornerRadius = 24;
    [hero.layer insertSublayer:grad atIndex:0];

    UIImageView *cal = [[UIImageView alloc] initWithFrame:CGRectMake(18, 18, 18, 18)];
    cal.image = [UIImage systemImageNamed:@"calendar"];
    cal.tintColor = [UIColor whiteColor];
    cal.contentMode = UIViewContentModeScaleAspectFit;
    [hero addSubview:cal];
    UILabel *calLabel = LBL(CGRectMake(42, 17, 120, 20), @"签到日历", 12, UIFontWeightMedium,
                            [[UIColor whiteColor] colorWithAlphaComponent:0.86]);
    [hero addSubview:calLabel];

    UIView *coinChip = [[UIView alloc] initWithFrame:CGRectMake(cardW - 108, 15, 92, 24)];
    coinChip.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22];
    coinChip.layer.cornerRadius = 12;
    [hero addSubview:coinChip];
    self.coinChipLabel = LBL(CGRectMake(0, 0, 92, 24), @"硬币 0", 11.5, UIFontWeightSemibold, [UIColor whiteColor]);
    self.coinChipLabel.textAlignment = NSTextAlignmentCenter;
    [coinChip addSubview:self.coinChipLabel];

    self.bigStreakLabel = LBL(CGRectMake(18, 44, 140, 46), @"0", 40, UIFontWeightBold, [UIColor whiteColor]);
    [hero addSubview:self.bigStreakLabel];
    UILabel *unit = LBL(CGRectMake(96, 66, 120, 20), @"天连续签到", 12, UIFontWeightRegular,
                        [[UIColor whiteColor] colorWithAlphaComponent:0.86]);
    [hero addSubview:unit];

    self.totalLabel = LBL(CGRectMake(18, 100, 120, 34), @"0", 17, UIFontWeightBold, [UIColor whiteColor]);
    [hero addSubview:self.totalLabel];
    [hero addSubview:LBL(CGRectMake(18, 118, 120, 16), @"累计签到", 11, UIFontWeightRegular,
                         [[UIColor whiteColor] colorWithAlphaComponent:0.82])];
    self.bestLabel = LBL(CGRectMake(140, 100, 120, 34), @"0", 17, UIFontWeightBold, [UIColor whiteColor]);
    [hero addSubview:self.bestLabel];
    [hero addSubview:LBL(CGRectMake(140, 118, 120, 16), @"最长连续", 11, UIFontWeightRegular,
                         [[UIColor whiteColor] colorWithAlphaComponent:0.82])];

    self.checkButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.checkButton.frame = CGRectMake(18, 138, cardW - 36, 30);
    self.checkButton.backgroundColor = [UIColor whiteColor];
    self.checkButton.layer.cornerRadius = 15;
    self.checkButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.checkButton setTitle:@"立即签到 · 硬币 +1" forState:UIControlStateNormal];
    [self.checkButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    [self.checkButton addTarget:self action:@selector(checkinTapped) forControlEvents:UIControlEventTouchUpInside];
    [hero addSubview:self.checkButton];

    y += 178 + 20;

    /* ── 排行榜标题 ── */
    UILabel *title = LBL(CGRectMake(22, y, 160, 22), @"签到排行榜", 17, UIFontWeightBold, M3OnSurface());
    [scroll addSubview:title];
    UILabel *sub = LBL(CGRectMake(w - 150, y + 4, 128, 18), @"按连续天数", 11, UIFontWeightRegular, M3Variant());
    sub.textAlignment = NSTextAlignmentRight;
    [scroll addSubview:sub];
    y += 30;

    /* ── 领奖台 ── */
    UIView *podium = [[UIView alloc] initWithFrame:CGRectMake(16, y, cardW, 170)];
    podium.backgroundColor = M3Container();
    podium.layer.cornerRadius = 22;
    podium.layer.cornerCurve = kCACornerCurveContinuous;
    podium.clipsToBounds = YES;
    podium.tag = 8801;
    [scroll addSubview:podium];
    y += 170 + 12;

    /* ── 第四名起的列表 ── */
    UIView *list = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 0)];
    list.tag = 8802;
    [scroll addSubview:list];

    scroll.contentSize = CGSizeMake(w, y + 120);

    self.statLabel = LBL(CGRectZero, @"", 1, UIFontWeightRegular, [UIColor clearColor]);
    self.statLabel.hidden = YES;
    [self.view addSubview:self.statLabel];

    [self loadData];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)renderCheckin:(NSDictionary *)checkin {
    self.bigStreakLabel.text = STR(checkin[@"streak"]).length ? STR(checkin[@"streak"]) : @"0";
    self.totalLabel.text = STR(checkin[@"total"]).length ? STR(checkin[@"total"]) : @"0";
    self.bestLabel.text = STR(checkin[@"best"]).length ? STR(checkin[@"best"]) : @"0";
}

- (void)loadData {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/checkin_my" completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *checkin = [json[@"checkin"] isKindOfClass:[NSDictionary class]] ? json[@"checkin"] : @{};
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            [self_ renderCheckin:checkin];
            BOOL done = [checkin[@"today"] boolValue];
            [self_.checkButton setTitle:(done ? @"今天已签到 · 硬币 +1 已到账" : @"立即签到 · 硬币 +1")
                               forState:UIControlStateNormal];
            [self_.checkButton setTitleColor:(done ? M3Variant() : M3Primary()) forState:UIControlStateNormal];
            BOOL inf = [json[@"infinite"] boolValue] || [LGMeId() integerValue] == 1;
            NSInteger coins = [checkin[@"coins"] integerValue] ?: [json[@"coins"] integerValue];
            self_.coinChipLabel.text = inf ? @"硬币 ∞" : [NSString stringWithFormat:@"硬币 %ld", (long)coins];
        });
    }];
    [LGAPI get:@"/checkin_rank" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSArray *rank = [json[@"rank"] isKindOfClass:[NSArray class]] ? json[@"rank"] : @[];
            self_.rank = rank;
            [self_ renderRank:rank];
        });
    }];
}

- (void)checkinTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/checkin" body:@{} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast([json[@"already"] boolValue] ? @"今天已经签过了" : @"签到成功");
            [weakSelf loadData];
        });
    }];
}

#pragma mark - 领奖台与列表

- (void)renderRank:(NSArray *)rank {
    UIScrollView *scroll = (UIScrollView *)[self.view viewWithTag:8800];
    UIView *podium = [scroll viewWithTag:8801];
    UIView *list = [scroll viewWithTag:8802];
    if (!scroll || !podium || !list) { return; }
    for (UIView *v in [podium.subviews copy]) { [v removeFromSuperview]; }
    for (UIView *v in [list.subviews copy]) { [v removeFromSuperview]; }

    if (rank.count == 0) {
        UILabel *empty = LBL(CGRectMake(0, 0, podium.bounds.size.width, 170), @"还没有人签到，第一名就是你",
                             13, UIFontWeightRegular, M3Variant());
        empty.textAlignment = NSTextAlignmentCenter;
        [podium addSubview:empty];
        scroll.contentSize = CGSizeMake(scroll.bounds.size.width, CGRectGetMaxY(list.frame) + 80);
        return;
    }

    CGFloat cw = podium.bounds.size.width / 3.0;
    NSArray *places = @[@2, @1, @3];
    NSArray *indexes = @[@1, @0, @2];
    for (NSInteger i = 0; i < 3; i++) {
        NSInteger place = [places[i] integerValue];
        NSInteger idx = [indexes[i] integerValue];
        NSDictionary *entry = (idx < (NSInteger)rank.count && [rank[idx] isKindOfClass:[NSDictionary class]]) ? rank[idx] : nil;
        UIView *col = [self podiumColumn:entry place:place width:cw];
        col.frame = CGRectMake(cw * i, 0, cw, 170);
        [podium addSubview:col];
    }

    CGFloat rowY = 0;
    CGFloat w = scroll.bounds.size.width;
    for (NSInteger i = 3; i < (NSInteger)rank.count; i++) {
        NSDictionary *row = [rank[i] isKindOfClass:[NSDictionary class]] ? rank[i] : nil;
        if (!row) { continue; }
        UIView *line = [self rankRow:row place:i + 1 width:w];
        line.frame = CGRectMake(16, rowY, w - 32, 64);
        [list addSubview:line];
        rowY += 64 + 6;
    }
    list.frame = CGRectMake(0, list.frame.origin.y, w, MAX(1, rowY));
    scroll.contentSize = CGSizeMake(w, CGRectGetMaxY(list.frame) + 60);
}

- (UIView *)podiumColumn:(NSDictionary *)entry place:(NSInteger)place width:(CGFloat)width {
    UIView *col = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 170)];
    UIColor *ring = place == 1 ? LGGoldColor() : (place == 2 ? LGSilverColor() : LGBronzeColor());
    UIColor *stepTop = ring;
    UIColor *stepBottom = place == 1 ? LGGoldDeep() : (place == 2 ? LGSilverDeep() : LGBronzeDeep());

    CGFloat av = place == 1 ? 70 : 56;
    CGFloat avY = place == 1 ? 6 : 40;
    CGFloat nameY = place == 1 ? 78 : 100;
    CGFloat daysY = place == 1 ? 96 : 118;
    CGFloat stepY = place == 1 ? 114 : 136;
    CGFloat stepH = 170 - stepY;

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake((width - av) / 2.0, avY, av, av)];
    avatar.backgroundColor = M3Surface();
    avatar.layer.cornerRadius = av / 2.0;
    avatar.layer.borderWidth = 3;
    avatar.layer.borderColor = ring.CGColor;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [col addSubview:avatar];

    NSString *name = STR(entry[@"name"]);
    UILabel *initial = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?",
                           av * 0.36, UIFontWeightBold, M3Variant());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 710;
    avatar.userInteractionEnabled = YES;
    [avatar addSubview:initial];

    NSString *avatarURL = AbsoluteURL(STR(entry[@"avatar"]));
    if (avatarURL.length) {
        __weak UIImageView *weakAvatar = avatar;
        __weak UILabel *weakInitial = initial;
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (!image) { return; }
            weakAvatar.image = image;
            [weakInitial removeFromSuperview];
        }];
    }

    UILabel *nameLabel = LBL(CGRectMake(4, nameY, width - 8, 17),
                             name.length ? name : @"虚位以待", 12, UIFontWeightSemibold,
                             name.length ? M3OnSurface() : M3Variant());
    nameLabel.textAlignment = NSTextAlignmentCenter;
    nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [col addSubview:nameLabel];

    UILabel *days = LBL(CGRectMake(4, daysY, width - 8, 14),
                        [NSString stringWithFormat:@"连续 %@ 天", STR(entry[@"streak"]).length ? STR(entry[@"streak"]) : @"0"],
                        10, UIFontWeightRegular, M3Variant());
    days.textAlignment = NSTextAlignmentCenter;
    [col addSubview:days];

    UIView *step = [[UIView alloc] initWithFrame:CGRectMake(8, stepY, width - 16, stepH)];
    step.layer.cornerRadius = 10;
    step.layer.cornerCurve = kCACornerCurveContinuous;
    step.clipsToBounds = YES;
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = step.bounds;
    g.colors = @[(id)stepTop.CGColor, (id)stepBottom.CGColor];
    g.startPoint = CGPointMake(0, 0);
    g.endPoint = CGPointMake(0, 1);
    [step.layer insertSublayer:g atIndex:0];
    [col addSubview:step];

    UILabel *num = LBL(step.bounds, [NSString stringWithFormat:@"%ld", (long)place], 15, UIFontWeightBold,
                       place == 1 ? [UIColor colorWithRed:0.42 green:0.29 blue:0 alpha:1] : [UIColor whiteColor]);
    num.textAlignment = NSTextAlignmentCenter;
    [step addSubview:num];

    return col;
}

- (UIView *)rankRow:(NSDictionary *)row place:(NSInteger)place width:(CGFloat)width {
    BOOL mine = [STR(row[@"id"]) isEqualToString:LGMeId()];
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(16, 0, width - 32, 64)];
    box.backgroundColor = mine ? [M3Primary() colorWithAlphaComponent:0.12] : M3Container();
    box.layer.cornerRadius = 16;
    box.layer.cornerCurve = kCACornerCurveContinuous;

    UILabel *num = LBL(CGRectMake(8, 24, 26, 18), [NSString stringWithFormat:@"%ld", (long)place],
                       13, UIFontWeightSemibold, M3Variant());
    num.textAlignment = NSTextAlignmentCenter;
    [box addSubview:num];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(38, 13, 38, 38)];
    avatar.backgroundColor = M3Surface();
    avatar.layer.cornerRadius = 19;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [box addSubview:avatar];

    NSString *name = STR(row[@"name"]);
    UILabel *initial = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?",
                           14, UIFontWeightBold, M3Variant());
    initial.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:initial];
    NSString *avatarURL = AbsoluteURL(STR(row[@"avatar"]));
    if (avatarURL.length) {
        __weak UIImageView *weakAvatar = avatar;
        __weak UILabel *weakInitial = initial;
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (!image) { return; }
            weakAvatar.image = image;
            [weakInitial removeFromSuperview];
        }];
    }

    UILabel *nameLabel = LBL(CGRectMake(86, 14, width - 200, 18), name.length ? name : @"用户",
                             14, UIFontWeightSemibold, M3OnSurface());
    nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [box addSubview:nameLabel];

    NSInteger totalTimes = [row[@"total"] integerValue];
    UILabel *sub = LBL(CGRectMake(86, 33, width - 200, 14),
                       totalTimes > 0 ? [NSString stringWithFormat:@"累计 %ld 次", (long)totalTimes] : @"",
                       10.5, UIFontWeightRegular, M3Variant());
    [box addSubview:sub];

    UILabel *days = LBL(CGRectMake(width - 130, 23, 90, 18),
                        [NSString stringWithFormat:@"%@ 天", STR(row[@"streak"]).length ? STR(row[@"streak"]) : @"0"],
                        13, UIFontWeightSemibold, M3Primary());
    days.textAlignment = NSTextAlignmentRight;
    [box addSubview:days];

    return box;
}

@end
