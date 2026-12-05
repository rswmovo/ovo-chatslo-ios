#import "AccountViewController.h"

@implementation AccountViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIImage *appIcon = [UIImage imageNamed:@"Icon-60@3x.png"];
    if (!appIcon) { appIcon = [UIImage imageNamed:@"Icon-60@2x.png"]; }
    if (appIcon) {
        UIImageView *logo = [[UIImageView alloc] initWithFrame:CGRectMake(24, 110, 56, 56)];
        logo.image = appIcon;
        logo.contentMode = UIViewContentModeScaleAspectFill;
        logo.clipsToBounds = YES;
        logo.layer.cornerRadius = 14;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
    } else {
        UIView *logo = [[UIView alloc] initWithFrame:CGRectMake(24, 110, 56, 56)];
        logo.backgroundColor = M3PrimaryContainer();
        logo.layer.cornerRadius = 16;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
        UILabel *mark = LBL(logo.bounds, @"▶", 24, UIFontWeightBold, M3Primary());
        mark.textAlignment = NSTextAlignmentCenter;
        [logo addSubview:mark];
    }

    [self.view addSubview:LBL(CGRectMake(90, 118, w - 110, 34), @"ovo-chatslo", 22, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:LBL(CGRectMake(20, 176, w - 40, 22), LGT(@"更方便、更安全的聊天"), 13, UIFontWeightRegular, M3Variant())];

    self.nameField = FIELD(CGRectMake(20, 220, w - 40, 52), @"账号", NO);
    self.nameField.delegate = self;
    self.nameField.returnKeyType = UIReturnKeyNext;
    [self.view addSubview:self.nameField];

    self.passwordField = FIELD(CGRectMake(20, 284, w - 40, 52), @"密码", YES);
    self.passwordField.delegate = self;
    self.passwordField.returnKeyType = UIReturnKeyGo;
    [self.view addSubview:self.passwordField];

    self.primary = FILLED(CGRectMake(20, 356, w - 40, 52), @"登录", self, @selector(primaryTapped));
    [self.view addSubview:self.primary];

    UIButton *guest = BTN(CGRectMake(w - 116, 46, 96, 34), @"游客模式", self, @selector(guestTapped));
    guest.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    guest.backgroundColor = M3Container();
    guest.layer.cornerRadius = 16;
    guest.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:guest];

    self.legalCheck = BTN(CGRectMake(20, 424, 24, 24), @"", self, @selector(legalToggle));
    self.legalCheck.backgroundColor = M3Container();
    self.legalCheck.layer.cornerRadius = 6;
    self.legalCheck.layer.borderWidth = 1.1;
    self.legalCheck.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.5].CGColor;
    self.legalCheck.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    [self.view addSubview:self.legalCheck];

    UIButton *legalText = BTN(CGRectMake(50, 422, w - 118, 28), @"我已阅读并同意《用户守则》和《隐私政策》", self, @selector(legalToggle));
    legalText.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    legalText.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    [legalText setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [self.view addSubview:legalText];

    UIButton *look = BTN(CGRectMake(w - 66, 422, 46, 28), @"查看", self, @selector(legalOpen));
    look.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    [look setTitleColor:M3Primary() forState:UIControlStateNormal];
    [self.view addSubview:look];
    [self refreshLegalCheck];

    self.switchMode = BTN(CGRectMake(20, 458, w - 40, 44), @"还没有账号？去注册", self, @selector(toggleMode));
    [self.view addSubview:self.switchMode];

    self.status = LBL(CGRectMake(20, 506, w - 40, 60), @"", 12, UIFontWeightRegular, M3Variant());
    self.status.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.status];

    if ([LGSession token].length) {
        self.status.text = @"检测到已登录，正在进入…";
        [self continueAfterAuth];
    }
}

- (void)legalToggle {
    self.legalChecked = !self.legalChecked;
    [self refreshLegalCheck];
}

- (void)refreshLegalCheck {
    [self.legalCheck setTitle:(self.legalChecked ? @"✓" : @"") forState:UIControlStateNormal];
    [self.legalCheck setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.legalCheck.backgroundColor = self.legalChecked ? M3Primary() : M3Container();
    self.legalCheck.layer.borderColor = (self.legalChecked ? M3Primary() : [M3Variant() colorWithAlphaComponent:0.5]).CGColor;
}

- (void)legalOpen {
    [LGLegalTextPresenter presentFrom:self];
}

- (void)legalToggleForHint {
    self.legalChecked = !self.legalChecked;
    [self refreshLegalCheck];
    CABasicAnimation *shake = [CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    shake.duration = 0.07;
    shake.repeatCount = 3;
    shake.autoreverses = YES;
    shake.fromValue = @(-6);
    shake.toValue = @(6);
    [self.legalCheck.layer addAnimation:shake forKey:@"shake"];
}

- (void)guestTapped {
    if (!self.legalChecked) {
        self.status.text = @"请先勾选并同意《用户守则》和《隐私政策》";
        [self legalToggleForHint];
        return;
    }
    gGuestMode = YES;
    LGSeedPreviewData();
    UIWindow *window = self.view.window;
    window.rootViewController = [[MainTabController alloc] init];
    [UIView transitionWithView:window duration:0.3 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [window makeKeyAndVisible]; } completion:nil];
}

- (void)toggleMode {
    if (self.busy) { return; }
    self.registerMode = !self.registerMode;
    [self.primary setTitle:(self.registerMode ? @"注册并登录" : @"登录") forState:UIControlStateNormal];
    [self.switchMode setTitle:(self.registerMode ? @"已有账号？去登录" : @"还没有账号？去注册")
                      forState:UIControlStateNormal];
    self.status.text = @"";
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.nameField) { [self.passwordField becomeFirstResponder]; }
    else { [self primaryTapped]; }
    return YES;
}

- (void)primaryTapped {
    if (self.busy) { return; }
    if (!self.legalChecked) {
        self.status.text = @"请先勾选并同意《用户守则》和《隐私政策》";
        [self legalToggleForHint];
        return;
    }
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *password = self.passwordField.text ?: @"";
    if (name.length < 2) { self.status.text = @"账号至少 2 个字"; return; }
    if (password.length < 3) { self.status.text = @"密码至少 3 位"; return; }
    [self.view endEditing:YES];
    self.busy = YES;
    self.status.text = self.registerMode ? @"正在注册…" : @"正在登录…";

    NSString *path = self.registerMode ? @"/register" : @"/login";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:path body:@{@"name": name, @"password": password}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.busy = NO;
        if (error) { self_.status.text = [NSString stringWithFormat:@"网络错误：%@", error.localizedDescription]; return; }
        if ([json[@"ok"] isEqual:@NO]) {
            NSString *message = STR(json[@"error"]);
            self_.status.text = message.length ? message : @"登录失败";
            return;
        }
        NSString *token = STR(json[@"token"]);
        if (!token.length) { self_.status.text = @"登录响应缺少 token"; return; }
        NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        NSString *oldUid = STR([LGSession user][@"id"]);
        BOOL serverTold = json[@"is_new"] != nil;
        BOOL isNew = serverTold ? [json[@"is_new"] boolValue]
                                : (self_.registerMode && oldUid.length == 0);
        if (isNew) { [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"lg.pendingOnboarding"]; }
        if (user) { [LGSession saveToken:token user:user]; }
        else { [LGSession saveToken:token user:@{@"name": name}]; }
        self_.status.text = isNew ? @"正在准备你的个人主页…" : @"登录成功，正在检查视频号…";
        [self_ continueAfterAuth];
    }];
}

- (void)continueAfterAuth {
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"lg.pendingOnboarding"]) {
        [self showOnboarding];
        return;
    }
    [self enterMain];
}

- (void)showOnboarding {
    OnboardingViewController *onboarding = [[OnboardingViewController alloc] initWithUser:[LGSession user]];
    __weak typeof(self) weakSelf = self;
    onboarding.onFinished = ^(BOOL completed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf dismissViewControllerAnimated:NO completion:^{ [weakSelf enterMain]; }];
        });
    };
    onboarding.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:onboarding animated:YES completion:nil];
}

- (void)enterMain {
    UIWindow *window = self.view.window;
    MainTabController *main = [[MainTabController alloc] init];
    id delegate = UIApplication.sharedApplication.delegate;
    if ([delegate respondsToSelector:@selector(showAnnouncementIfNeeded)]) {
        [delegate performSelector:@selector(showAnnouncementIfNeeded) withObject:nil afterDelay:1.0];
    }
    window.rootViewController = main;
    [UIView transitionWithView:window duration:0.35 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [window makeKeyAndVisible]; } completion:nil];
}

@end
