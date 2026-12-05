#import "AboutViewController.h"

@implementation AboutViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"关于");
    CGFloat w = self.view.bounds.size.width;

    UILabel *logo = LBL(CGRectMake(0, 120, w, 40), @"ovo-chatslo", 28, UIFontWeightBold, M3Primary());
    logo.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:logo];

    NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    UILabel *sub = LBL(CGRectMake(0, 166, w, 22), [NSString stringWithFormat:@"版本 %@", version.length ? version : @"1.0"], 13, UIFontWeightRegular, M3Variant());
    sub.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:sub];

    UILabel *desc = LBL(CGRectMake(24, 220, w - 48, 60),
                        @"聊天、视频号与动态一体的客户端。\n使用中遇到问题，欢迎进官方 QQ 群反馈。",
                        13, UIFontWeightRegular, M3OnSurface());
    desc.numberOfLines = 0;
    [self.view addSubview:desc];

    UIButton *qq = FILLED(CGRectMake(24, 320, w - 48, 50), @"进入 QQ 群（1125435355）", self, @selector(qqTapped));
    [self.view addSubview:qq];

    UILabel *tip = LBL(CGRectMake(24, 382, w - 48, 40), @"点上方按钮会拉起 QQ 并打开群 1125435355；未安装 QQ 时会提示你先安装。", 12, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    [self.view addSubview:tip];

    UILabel *authorCaption = LBL(CGRectMake(24, 438, w - 48, 18), @"作者", 12, UIFontWeightSemibold, M3Variant());
    [self.view addSubview:authorCaption];

    UIButton *author = [UIButton buttonWithType:UIButtonTypeCustom];
    author.frame = CGRectMake(24, 462, w - 48, 64);
    author.backgroundColor = M3Container();
    author.layer.cornerRadius = 18;
    author.layer.cornerCurve = kCACornerCurveContinuous;
    author.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [author addTarget:self action:@selector(biliTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:author];

    UIImageView *biliBadge = [[UIImageView alloc] initWithFrame:CGRectMake(14, 15, 34, 34)];
    biliBadge.backgroundColor = [UIColor colorWithRed:0.984 green:0.447 blue:0.600 alpha:1.0];
    biliBadge.layer.cornerRadius = 9;
    biliBadge.layer.cornerCurve = kCACornerCurveContinuous;
    biliBadge.clipsToBounds = YES;
    biliBadge.contentMode = UIViewContentModeScaleAspectFill;
    biliBadge.userInteractionEnabled = NO;
    NSString *biliAvatar = @"https://i0.hdslb.com/bfs/face/7e8808f3f3b4282f60c9b83c77ceae3eeb9d235f.jpg@168w_168h_1c.webp";
    UIImage *biliLocal = [UIImage imageNamed:@"BiliAvatar.png"];
    if (!biliLocal) {
        NSString *path = [[NSBundle mainBundle] pathForResource:@"BiliAvatar" ofType:@"png"];
        if (path.length) { biliLocal = [UIImage imageWithContentsOfFile:path]; }
    }
    biliBadge.image = biliLocal;
    [LGMedia imageFor:biliAvatar completion:^(UIImage *img) {
        if (img) { biliBadge.image = img; }
    }];
    [author addSubview:biliBadge];

    UILabel *authorName = LBL(CGRectMake(60, 12, w - 130, 24), @"活在空气里的小鱼", 16, UIFontWeightSemibold, M3OnSurface());
    authorName.userInteractionEnabled = NO;
    [author addSubview:authorName];
    UILabel *authorDesc = LBL(CGRectMake(60, 34, w - 130, 18), @"B 站主页 · 点击打开", 12, UIFontWeightRegular, M3Variant());
    authorDesc.userInteractionEnabled = NO;
    [author addSubview:authorDesc];
    UIImageView *chev = [[UIImageView alloc] initWithFrame:CGRectMake(w - 48 - 30, 23, 18, 18)];
    chev.image = LGIconImage(@"chevron.right", 16);
    chev.tintColor = M3Variant();
    chev.userInteractionEnabled = NO;
    [author addSubview:chev];

    UIButton *afdian = [UIButton buttonWithType:UIButtonTypeCustom];
    afdian.frame = CGRectMake(24, 540, w - 48, 50);
    afdian.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    afdian.layer.cornerRadius = 16;
    afdian.layer.cornerCurve = kCACornerCurveContinuous;
    [afdian setTitle:@"⚡ 发电支持作者" forState:UIControlStateNormal];
    [afdian setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    afdian.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [afdian addTarget:self action:@selector(afdianTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:afdian];
    UILabel *afdianTip = LBL(CGRectMake(24, 598, w - 48, 20), @"爱发电 · afdian.com/a/rswmovo", 12, UIFontWeightRegular, M3Variant());
    afdianTip.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:afdianTip];
}

- (void)afdianTapped {
    NSURL *url = [NSURL URLWithString:@"https://afdian.com/a/rswmovo"];
    if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
}

- (void)biliTapped {
    NSURL *url = [NSURL URLWithString:@"https://bili2233.cn/CZLAUxH"];
    if (!url) { return; }
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)qqTapped {
    NSString *group = @"1125435355";
    
    NSArray *candidates = @[
        [NSString stringWithFormat:@"mqqapi://card/show_pslcard?src_type=internal&version=1&uin=%@&card_type=group&source=qrcode", group],
        [NSString stringWithFormat:@"mqqapi://card/show_pslcard?src_type=internal&version=1&uin=%@&card_type=group", group],
        [NSString stringWithFormat:@"mqq://card/show_pslcard?uin=%@&card_type=group", group],
        [NSString stringWithFormat:@"mqqwpa://im/chat?uin=%@", group]
    ];
    __weak typeof(self) weakSelf = self;
    for (NSString *text in candidates) {
        NSURL *url = [NSURL URLWithString:text];
        BOOL can = [[UIApplication sharedApplication] canOpenURL:url];
        if (!can) { continue; }
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:^(BOOL success) {
            if (success) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf showQQFallback:group]; });
        }];
        return;
    }
    
    NSURL *url = [NSURL URLWithString:candidates.firstObject];
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:^(BOOL success) {
        if (!success) { dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf showQQFallback:group]; }); }
    }];
}

- (void)showQQFallback:(NSString *)group {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"打开 QQ 加入群"
                                                                   message:[NSString stringWithFormat:@"没能在 QQ 里自动打开群卡片。请在 QQ 里搜索群号 %@ 加入，或复制群号后粘贴到 QQ 搜索框。", group]
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"复制群号" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [UIPasteboard generalPasteboard].string = group;
        LGToast(@"群号已复制");
    }]];
    UIAlertAction *open = [UIAlertAction actionWithTitle:@"打开 QQ" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSURL *qq = [NSURL URLWithString:@"mqq://"];
        [[UIApplication sharedApplication] openURL:qq options:@{} completionHandler:nil];
    }];
    [alert addAction:open];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
