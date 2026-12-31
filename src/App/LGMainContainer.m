#import "LGUmbrella.h"
#import "ACore.h"

#pragma mark - 主容器






@implementation LGLineBadgeView
- (instancetype)initWithFrame:(CGRect)frame atIcon:(BOOL)atIcon {
    self = [super initWithFrame:frame];
    if (self) { _atIcon = atIcon; self.backgroundColor = [UIColor clearColor]; }
    return self;
}
- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithWhite:0.62 alpha:1].CGColor);
    CGContextSetLineWidth(ctx, 1.6);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGFloat cx = CGRectGetMidX(rect), cy = CGRectGetMidY(rect), r = 7.0;
    if (self.atIcon) {
        CGContextAddArc(ctx, cx, cy, r, -50 * M_PI / 180, 280 * M_PI / 180, 0);
        CGContextStrokePath(ctx);
        CGContextAddEllipseInRect(ctx, CGRectMake(cx - r * 0.34, cy - r * 0.34, r * 0.68, r * 0.68));
        CGContextStrokePath(ctx);
        CGContextMoveToPoint(ctx, cx + 0.4, cy + r * 0.34);
        CGContextAddLineToPoint(ctx, cx + 0.4, cy + r);
        CGContextStrokePath(ctx);
    } else {
        CGRect body = CGRectMake(cx - r, cy - r * 0.15, r * 2, r * 1.15);
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:body cornerRadius:2.4];
        [path stroke];
        CGContextAddArc(ctx, cx, cy - r * 0.15, r * 0.62, M_PI, 2 * M_PI, 0);
        CGContextStrokePath(ctx);
    }
}
@end






@implementation LGContactsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UILabel *title = LBL(CGRectMake(24, 52, 200, 32), @"通讯录", 26, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 92, w, self.view.bounds.size.height - 92)
                                              style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 60;
    [self.view addSubview:self.table];
    [self reload];
}

- (void)reload {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSArray *users = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
            NSMutableArray *list = [NSMutableArray array];
            NSMutableArray *urls = [NSMutableArray array];
            for (NSDictionary *u in users) {
                if (![u isKindOfClass:[NSDictionary class]]) { continue; }
                [list addObject:u];
                NSString *avatar = AbsoluteURL(STR(u[@"avatar"]));
                if (avatar.length) { [urls addObject:avatar]; }
            }
            self_.friends = list;

            [self_.table reloadData];
        });
    }];
    [LGAPI get:@"/notifications" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSArray *items = [json[@"notifications"] isKindOfClass:[NSArray class]] ? json[@"notifications"] : nil;
            NSInteger unread = 0;
            for (NSDictionary *n in items) { if (![n[@"read"] boolValue]) { unread++; } }
            self_.notifUnread = unread;
            [self_.table reloadData];
            if (self_.onNotifyLoaded) { self_.onNotifyLoaded(unread); }
        });
    }];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 5 : (NSInteger)self.friends.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section { return 34; }

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *head = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 34)];
    UILabel *label = LBL(CGRectMake(20, 8, 200, 20), section == 0 ? @"入口" : @"好友", 12, UIFontWeightSemibold, M3Variant());
    [head addSubview:label];
    return head;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    CGFloat w = tableView.bounds.size.width;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 2, w - 32, 56)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    if (indexPath.section == 0) {
        BOOL forumRow = indexPath.row == 0;
        BOOL reqRow = indexPath.row == 1;
        BOOL newYearRow = indexPath.row == 3;
        BOOL aiRow = indexPath.row == 4;
        NSString *rowIcon = forumRow ? @"text.bubble.fill"
                          : (reqRow ? @"person.badge.plus"
                          : (newYearRow ? @"calendar" : (aiRow ? @"sparkles" : @"bell.fill")));
        if (aiRow) {
            /* AI 用渐变徽标，不再是灰扑扑的小图标 */
            UIView *badge = [[UIView alloc] initWithFrame:CGRectMake(12, 9, 36, 36)];
            badge.layer.cornerRadius = 13;
            badge.layer.cornerCurve = kCACornerCurveContinuous;
            badge.clipsToBounds = YES;
            CAGradientLayer *g = [CAGradientLayer layer];
            g.frame = badge.bounds;
            g.colors = @[ (id)[UIColor colorWithRed:0.49 green:0.36 blue:0.96 alpha:1.0].CGColor,
                          (id)[UIColor colorWithRed:0.26 green:0.64 blue:1.00 alpha:1.0].CGColor ];
            g.startPoint = CGPointMake(0, 0);
            g.endPoint = CGPointMake(1, 1);
            [badge.layer addSublayer:g];
            UIImageView *sp = [[UIImageView alloc] initWithFrame:CGRectMake(9, 9, 18, 18)];
            sp.image = LGIconImage(@"sparkles", 18);
            sp.tintColor = [UIColor whiteColor];
            sp.contentMode = UIViewContentModeScaleAspectFit;
            [badge addSubview:sp];
            [card addSubview:badge];
        } else {
            UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(14, 18, 20, 20)];
            icon.image = LGIconImage(rowIcon, 18);
            icon.tintColor = M3Primary();
            icon.contentMode = UIViewContentModeScaleAspectFit;
            [card addSubview:icon];
        }
        NSString *rowTitle = forumRow ? @"论坛" : (reqRow ? @"好友请求" : (newYearRow ? @"跨年倒计时" : (aiRow ? @"AI" : @"消息")));
        UILabel *name = LBL(aiRow ? CGRectMake(58, 11, w - 110, 20) : CGRectMake(44, 17, w - 160, 22),
                            rowTitle, aiRow ? 16 : 15, aiRow ? UIFontWeightSemibold : UIFontWeightMedium, M3OnSurface());
        [card addSubview:name];
        if (aiRow) {
            UILabel *desc = LBL(CGRectMake(58, 30, w - 110, 16), @"小欧 · 聊天 / 发帖 / 改设置都能干", 11, UIFontWeightRegular, M3Variant());
            [card addSubview:desc];
        }
        if (newYearRow) {
            UILabel *tag = LBL(CGRectMake(w - 118, 17, 58, 22), @"2027", 11, UIFontWeightBold, [UIColor whiteColor]);
            tag.textAlignment = NSTextAlignmentCenter;
            tag.backgroundColor = [UIColor colorWithRed:0.90 green:0.19 blue:0.24 alpha:1];
            tag.layer.cornerRadius = 11;
            tag.clipsToBounds = YES;
            [card addSubview:tag];
        }
        if (!forumRow && !reqRow && !newYearRow && !aiRow && self.notifUnread > 0) {
            UILabel *badge = LBL(CGRectMake(w - 100, 19, 26, 18), [NSString stringWithFormat:@"%ld", (long)self.notifUnread],
                                 10.5, UIFontWeightSemibold, [UIColor whiteColor]);
            badge.textAlignment = NSTextAlignmentCenter;
            badge.backgroundColor = M3Primary();
            badge.layer.cornerRadius = 9;
            badge.clipsToBounds = YES;
            [card addSubview:badge];
        }
        UILabel *arrow = LBL(CGRectMake(w - 64, 18, 20, 20), @"›", 18, UIFontWeightRegular, M3Variant());
        arrow.textAlignment = NSTextAlignmentCenter;
        [card addSubview:arrow];
    } else {
        NSDictionary *user = self.friends[indexPath.row];
        UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(12, 8, 40, 40)];
        avatar.backgroundColor = M3High();
        avatar.layer.cornerRadius = 20;
        avatar.clipsToBounds = YES;
        avatar.contentMode = UIViewContentModeScaleAspectFill;
        [card addSubview:avatar];
        NSString *uid = STR(user[@"id"]);
        NSString *name = LGRemarkGet([uid integerValue]) ?: STR(user[@"name"]);
        UILabel *initial = LBL(CGRectMake(12, 8, 40, 40), name.length ? [name substringToIndex:1] : @"?",
                               15, UIFontWeightSemibold, M3Primary());
        initial.textAlignment = NSTextAlignmentCenter;
        [card addSubview:initial];
        NSString *avatarURL = AbsoluteURL(STR(user[@"avatar"]));
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        UILabel *label = LBL(CGRectMake(64, 10, w - 120, 20), name, 15, UIFontWeightMedium, M3OnSurface());
        [card addSubview:label];
        NSString *metaText = STR(user[@"signature"]);
        if (!metaText.length) { metaText = [NSString stringWithFormat:@"UID %@", uid]; }
        UILabel *meta = LBL(CGRectMake(64, 30, w - 120, 16), metaText, 11, UIFontWeightRegular, M3Variant());
        [card addSubview:meta];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        if (indexPath.row == 0) { if (self.onOpenForum) { self.onOpenForum(); } }
        else if (indexPath.row == 1) {
            [self.navigationController pushViewController:[[LGRequestsViewController alloc] init] animated:YES];
        }
        else if (indexPath.row == 4) {
            AChatController *page = [[AChatController alloc] init];
            page.embedded = YES;
            [self.navigationController pushViewController:page animated:YES];
        }
        else if (indexPath.row == 3) {
            LGNewYearViewController *page = [[LGNewYearViewController alloc] init];
            page.modalPresentationStyle = UIModalPresentationFullScreen;
            gForceLandscape = YES;
            [self presentViewController:page animated:YES completion:nil];
        }
        else { if (self.onOpenNotif) { self.onOpenNotif(); } }
        return;
    }
    NSDictionary *user = self.friends[indexPath.row];
    [self.navigationController pushViewController:[[UserProfileViewController alloc] initWithUser:user] animated:YES];
}

@end



@implementation SplashViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;

    if (LGKawaiiOn()) {
        UIImage *hero = LGKawaiiImage(@"kw_big_hug.png");
        if (hero) {
            UIImageView *view = [[UIImageView alloc] initWithImage:hero];
            view.frame = CGRectMake(w / 2 - 78, h / 2 - 178, 156, 156);
            view.contentMode = UIViewContentModeScaleAspectFit;
            [self.view addSubview:view];
            CABasicAnimation *bob = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
            bob.fromValue = @0; bob.toValue = @(-7);
            bob.duration = 1.1; bob.autoreverses = YES; bob.repeatCount = HUGE_VALF;
            bob.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
            [view.layer addAnimation:bob forKey:@"kawaiiBob"];
        }
    }
    UIImage *appIcon = LGKawaiiOn() ? nil : [UIImage imageNamed:@"Icon-60@3x.png"];
    if (!appIcon && !LGKawaiiOn()) { appIcon = [UIImage imageNamed:@"Icon-60@2x.png"]; }
    if (!appIcon && !LGKawaiiOn()) {
        appIcon = [UIImage imageWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"Icon-60@3x" ofType:@"png"]];
    }
    if (!appIcon && LGKawaiiOn()) {
        /* 吉伊卡哇版不摆 App 图标，中间留给角色 */
    } else if (appIcon) {
        UIImageView *logo = [[UIImageView alloc] initWithFrame:CGRectMake(w / 2 - 44, h / 2 - 120, 88, 88)];
        logo.image = appIcon;
        logo.contentMode = UIViewContentModeScaleAspectFill;
        logo.clipsToBounds = YES;
        logo.layer.cornerRadius = 22;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
    } else {
        UIView *logo = [[UIView alloc] initWithFrame:CGRectMake(w / 2 - 44, h / 2 - 120, 88, 88)];
        logo.backgroundColor = [UIColor colorWithRed:0.31 green:0.22 blue:0.55 alpha:1.0];
        logo.layer.cornerRadius = 24;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
        UILabel *mark = LBL(logo.bounds, @"L", 44, UIFontWeightBold, [UIColor whiteColor]);
        mark.textAlignment = NSTextAlignmentCenter;
        [logo addSubview:mark];
    }

    UILabel *title = LBL(CGRectMake(24, LGKawaiiOn() ? h / 2 - 6 : h / 2 - 20, w - 48, 34),
                         LGKawaiiOn() ? @"ovo-chatslo 吉伊卡哇版" : @"ovo-chatslo",
                         LGKawaiiOn() ? 20 : 24, UIFontWeightBold, M3OnSurface());
    title.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:title];

    UILabel *status = LBL(CGRectMake(24, h / 2 + 14, w - 48, 20), @"正在检查登录状态…", 13, UIFontWeightRegular, M3Variant());
    status.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:status];

    if (LGIsM3()) {
        NSArray *tones = @[M3Primary(), M3PrimaryContainer(), M3Variant()];
        for (NSInteger i = 0; i < 3; i++) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
            dot.center = CGPointMake(w / 2 + (i - 1) * 20, h / 2 + 70);
            dot.backgroundColor = tones[i % tones.count];
            dot.layer.cornerRadius = 5;
            dot.tag = 8800 + i;
            [self.view addSubview:dot];
            CABasicAnimation *scale = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
            scale.fromValue = @0.6; scale.toValue = @1.15;
            scale.duration = 0.55; scale.autoreverses = YES; scale.repeatCount = HUGE_VALF;
            scale.beginTime = CACurrentMediaTime() + i * 0.16;
            [dot.layer addAnimation:scale forKey:@"pulse"];
        }
    } else {
        UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
        spinner.center = CGPointMake(w / 2, h / 2 + 70);
        spinner.color = [UIColor colorWithWhite:1 alpha:0.7];
        [spinner startAnimating];
        [self.view addSubview:spinner];
    }

    /* 启动提速：0.5 秒即进入，不再白等 5 秒；后续数据在后台并行加载 */
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.onReady) { self.onReady(); }
    });
}

@end
