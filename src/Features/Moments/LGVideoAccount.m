#import "LGUmbrella.h"

#pragma mark - 视频号注册

@implementation VaccViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    self.titleLabel = LBL(CGRectMake(24, 76, w - 48, 34), @"开通视频号", 26, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:self.titleLabel];
    [self.view addSubview:LBL(CGRectMake(24, 116, w - 48, 44),
                             @"发布视频和评论前，需要先注册一个视频号名字（全局唯一）。",
                             13, UIFontWeightRegular, M3Variant())];

    self.nameField = FIELD(CGRectMake(20, 180, w - 40, 50), @"视频号名字", NO);
    self.nameField.delegate = self;
    [self.view addSubview:self.nameField];

    self.bioField = FIELD(CGRectMake(20, 244, w - 40, 50), @"一句话简介（可留空）", NO);
    [self.view addSubview:self.bioField];

    self.actionButton = FILLED(CGRectMake(20, 316, w - 40, 50), @"创建视频号", self, @selector(createTapped));
    [self.view addSubview:self.actionButton];
    [self loadExisting];

    self.hint = LBL(CGRectMake(20, 380, w - 40, 60), @"", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.hint];

    UIButton *close = BTN(CGRectMake(w - 64, 44, 48, 36), @"关闭", self, @selector(closeTapped));
    [self.view addSubview:close];
    UIButton *refresh = BTN(CGRectMake(20, 446, w - 40, 40), @"我已经注册过视频号 · 刷新状态", self, @selector(refreshStatus));
    refresh.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:refresh];
    UIButton *home = BTN(CGRectMake(20, 496, w - 40, 40), @"进入我的视频号主页", self, @selector(openHome));
    home.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:home];
}

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)openHome {
    VaccHomeViewController *page = [[VaccHomeViewController alloc] initWithUid:[LGMeId() integerValue]];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)refreshStatus {
    self.hint.text = @"正在向服务端确认…";
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
            self_.hint.text = reason.length ? reason : @"查询失败";
            return;
        }
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (account && STR(account[@"name"]).length) {
            self_.existing = YES;
            self_.titleLabel.text = @"视频号资料";
            [self_.actionButton setTitle:@"保存资料" forState:UIControlStateNormal];
            self_.nameField.text = STR(account[@"name"]);
            self_.bioField.text = STR(account[@"bio"]);
            self_.hint.text = [NSString stringWithFormat:@"已确认：%@", STR(account[@"name"])];
            if (self_.onDone) { self_.onDone(); }
        } else {
            self_.hint.text = @"服务端没有查到你的视频号（账号存在但名字为空时也算未开通），请在上方填写名字完成开通。";
        }
    }];
}

- (void)createTapped {
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!self.existing && name.length < 2) { self.hint.text = @"名字至少 2 个字"; return; }
    __weak typeof(self) weakSelf = self;
    void (^submit)(void) = ^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *payload = self_.existing
            ? @{@"bio": self_.bioField.text ?: @""}
            : @{@"name": name, @"bio": self_.bioField.text ?: @""};
        [LGAPI post:@"/vacc" body:payload
          completion:^(NSDictionary *json, NSError *error) {
            typeof(self) self_2 = weakSelf;
            if (!self_2) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                NSString *msg = error ? error.localizedDescription : STR(json[@"error"]);
                if ([msg rangeOfString:@"占用"].location != NSNotFound) { msg = @"这个名字已被占用，换一个试试"; }
                self_2.hint.text = msg.length ? msg : @"保存失败，请重试";
                return;
            }
            BOOL wasNew = !self_2.existing;
            self_2.hint.text = wasNew ? @"视频号创建成功" : @"已保存";
            self_2.existing = YES;
            [self_2.titleLabel setText:@"视频号资料"];
            [self_2.actionButton setTitle:@"保存资料" forState:UIControlStateNormal];
            if (self_2.onDone) { self_2.onDone(); }
            if (wasNew) {
                VaccHomeViewController *home = [[VaccHomeViewController alloc] initWithUid:[LGMeId() integerValue]];
                UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:home];
                nav.navigationBarHidden = YES;
                nav.modalPresentationStyle = UIModalPresentationFullScreen;
                [self_2 presentViewController:nav animated:YES completion:nil];
            }
        }];
    };
    if (self.existing) { submit(); return; }
    /* 名字唯一性直接由 /vacc 创建接口校验，省掉 /vacc_check 这次容易超时的请求 */
    self.hint.text = @"正在创建视频号…";
    submit();
}

- (void)loadExisting {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (!account || !STR(account[@"name"]).length) { return; }
        self_.existing = YES;
        self_.titleLabel.text = @"视频号资料";
        [self_.actionButton setTitle:@"保存资料" forState:UIControlStateNormal];
        self_.nameField.text = STR(account[@"name"]);
        self_.nameField.userInteractionEnabled = NO;
        self_.nameField.alpha = 0.55;
        self_.nameField.placeholder = @"视频号名字（注册后不可修改）";
        self_.bioField.text = STR(account[@"bio"]);
        self_.hint.text = [NSString stringWithFormat:@"已开通：%@ · 名字不可修改，只保存简介", STR(account[@"name"])];
    }];
}


@end

@implementation LGKeyboardKeeper

+ (instancetype)keep:(UIView *)target gap:(CGFloat)gap {
    LGKeyboardKeeper *keeper = [[LGKeyboardKeeper alloc] init];
    keeper.target = target;
    keeper.gap = gap;
    [[NSNotificationCenter defaultCenter] addObserver:keeper selector:@selector(keyboard:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:keeper selector:@selector(keyboard:)
                                                 name:UIKeyboardWillHideNotification object:nil];
    return keeper;
}

- (void)keyboard:(NSNotification *)note {
    UIView *target = self.target;
    if (!target) { return; }
    UIWindow *window = target.window;
    if (!window) { return; }
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat keyboardTop = [note.name isEqualToString:UIKeyboardWillHideNotification]
        ? window.bounds.size.height
        : [window convertRect:frame fromWindow:nil].origin.y;
    CGFloat height = target.bounds.size.height;
    CGFloat y = keyboardTop - height - self.gap;
    if (y < 0) { y = 0; }
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{
        CGRect rect = target.frame;
        rect.origin.y = y;
        target.frame = rect;
    }];
}

@end

#pragma mark - 账号页
