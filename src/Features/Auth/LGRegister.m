#import "LGUmbrella.h"

#pragma mark - 注册 / 找回密码（深色）


/* 让滚动页始终能滚到键盘上方，点空白收键盘 */
void LGAttachKeyboardScroll(UIScrollView *scroll, UIViewController *vc) {
    if (!scroll) { return; }
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.alwaysBounceVertical = YES;
    scroll.contentInset = UIEdgeInsetsMake(0, 0, 300, 0);
    scroll.scrollIndicatorInsets = scroll.contentInset;
    if (![vc respondsToSelector:@selector(lgEndEditing)]) { return; }
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:vc action:@selector(lgEndEditing)];
    tap.cancelsTouchesInView = NO;
    [scroll addGestureRecognizer:tap];
}

UITextField *LGAuthFieldMake(CGRect frame, NSString *hint, BOOL secure) {
    UITextField *field = [[UITextField alloc] initWithFrame:frame];
    field.backgroundColor = LGAuthField();
    field.layer.cornerRadius = 20;
    field.layer.cornerCurve = kCACornerCurveContinuous;
    field.textColor = LGAuthInk();
    field.font = [UIFont systemFontOfSize:15];
    field.secureTextEntry = secure;
    field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:hint attributes:@{
        NSForegroundColorAttributeName: LGAuthSub(),
        NSFontAttributeName: [UIFont systemFontOfSize:15]
    }];
    UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 16, 56)];
    field.leftView = pad;
    field.leftViewMode = UITextFieldViewModeAlways;
    return field;
}

@implementation LGRegisterViewController {
    UITextField *_email, *_code, *_name, *_pass;
    UIButton *_codeBtn, *_submit;
    UILabel *_status;
    NSInteger _countdown;
    NSTimer *_timer;
}

- (UIStatusBarStyle)preferredStatusBarStyle { return LGAuthStatusBar(self); }

- (void)viewDidLoad {
    [super viewDidLoad];
    CGFloat w = self.view.bounds.size.width;
    self.view.backgroundColor = LGAuthBG();
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.alwaysBounceVertical = YES;
    [self.view addSubview:scroll];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    back.frame = CGRectMake(22, 52, 120, 32);
    [back setTitle:@"←  返回" forState:UIControlStateNormal];
    back.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    back.titleLabel.font = [UIFont systemFontOfSize:14];
    [back setTitleColor:LGAuthSub() forState:UIControlStateNormal];
    [back addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:back];

    [scroll addSubview:LBL(CGRectMake(22, 92, w - 44, 38), @"注册新账号", 28, UIFontWeightBold, LGAuthInk())];
    [scroll addSubview:LBL(CGRectMake(22, 134, w - 44, 20), @"需要邮箱接收验证码，账号 ID 之后用于登录", 13, UIFontWeightRegular, LGAuthSub())];

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(22, 166, w - 44, 396)];
    card.backgroundColor = LGAuthCard();
    card.layer.cornerRadius = 28;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:card];

    [card addSubview:LBL(CGRectMake(16, 14, 160, 18), @"邮箱", 13.5, UIFontWeightRegular, LGAuthInk())];
    _email = LGAuthFieldMake(CGRectMake(16, 38, w - 76, 56), @"name@example.com", NO);
    _email.delegate = self;
    _email.keyboardType = UIKeyboardTypeEmailAddress;
    _email.autocapitalizationType = UITextAutocapitalizationTypeNone;
    [card addSubview:_email];

    [card addSubview:LBL(CGRectMake(16, 104, 160, 18), @"验证码", 13.5, UIFontWeightRegular, LGAuthInk())];
    _code = LGAuthFieldMake(CGRectMake(16, 128, w - 76 - 112, 56), @"6 位验证码", NO);
    _code.delegate = self;
    _code.keyboardType = UIKeyboardTypeNumberPad;
    [card addSubview:_code];

    _codeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    _codeBtn.frame = CGRectMake(w - 76 - 100, 128, 100, 56);
    [_codeBtn setTitle:@"获取验证码" forState:UIControlStateNormal];
    _codeBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [_codeBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _codeBtn.backgroundColor = LGAuthBlue();
    _codeBtn.layer.cornerRadius = 18;
    _codeBtn.layer.cornerCurve = kCACornerCurveContinuous;
    [_codeBtn addTarget:self action:@selector(sendCode) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:_codeBtn];

    [card addSubview:LBL(CGRectMake(16, 194, 160, 18), @"账号 ID", 13.5, UIFontWeightRegular, LGAuthInk())];
    _name = LGAuthFieldMake(CGRectMake(16, 218, w - 76, 56), @"4-20 位字母、数字或下划线", NO);
    _name.delegate = self;
    _name.autocapitalizationType = UITextAutocapitalizationTypeNone;
    [card addSubview:_name];

    [card addSubview:LBL(CGRectMake(16, 284, 160, 18), @"密码", 13.5, UIFontWeightRegular, LGAuthInk())];
    _pass = LGAuthFieldMake(CGRectMake(16, 308, w - 76, 56), @"至少 3 位", YES);
    _pass.delegate = self;
    [card addSubview:_pass];

    _submit = [UIButton buttonWithType:UIButtonTypeCustom];
    _submit.frame = CGRectMake(22, CGRectGetMaxY(card.frame) + 22, w - 44, 60);
    [_submit setTitle:@"→  注册" forState:UIControlStateNormal];
    [_submit setTitleColor:[UIColor colorWithWhite:0.045 alpha:1] forState:UIControlStateNormal];
    _submit.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    _submit.backgroundColor = LGAuthBlue();
    _submit.layer.cornerRadius = 30;
    _submit.layer.cornerCurve = kCACornerCurveContinuous;
    [_submit addTarget:self action:@selector(registerTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:_submit];

    _status = LBL(CGRectMake(22, CGRectGetMaxY(_submit.frame) + 12, w - 44, 60), @"", 12, UIFontWeightRegular, LGAuthSub());
    _status.numberOfLines = 0;
    _status.textAlignment = NSTextAlignmentCenter;
    [scroll addSubview:_status];
    scroll.contentSize = CGSizeMake(w, CGRectGetMaxY(_status.frame) + 40);
    LGAttachKeyboardScroll(scroll, self);
}

- (void)lgEndEditing { [self.view endEditing:YES]; }

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)sendCode {
    NSString *email = [_email.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (![email containsString:@"@"]) { _status.text = @"先填常用邮箱"; return; }
    _codeBtn.enabled = NO;
    [_codeBtn setTitle:@"发送中…" forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/email_code" body:@{@"email": email, @"scene": @"register"} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_->_status.text = error ? error.localizedDescription : STR(json[@"error"]);
            self_->_codeBtn.enabled = YES;
            [self_->_codeBtn setTitle:@"获取验证码" forState:UIControlStateNormal];
            return;
        }
        self_->_status.text = [NSString stringWithFormat:@"验证码已发到 %@", email];
        self_->_countdown = 60;
        [self_ tick];
    }];
}

- (void)tick {
    if (_countdown <= 0) {
        _codeBtn.enabled = YES;
        [_codeBtn setTitle:@"获取验证码" forState:UIControlStateNormal];
        return;
    }
    [_codeBtn setTitle:[NSString stringWithFormat:@"%ld 秒后重发", (long)_countdown] forState:UIControlStateNormal];
    _countdown--;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf tick];
    });
}

- (void)registerTapped {
    NSString *email = [_email.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSString *code = [_code.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSString *name = [_name.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSString *pass = _pass.text ?: @"";
    if (!email.length || !code.length) { _status.text = @"邮箱和验证码要填完整"; return; }
    NSCharacterSet *ok = [NSCharacterSet characterSetWithCharactersInString:
        @"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"];
    if (name.length < 4 || name.length > 20 ||
        [[name stringByTrimmingCharactersInSet:ok] length] > 0) {
        _status.text = @"账号 ID 需 4-20 位字母、数字或下划线";
        return;
    }
    if (pass.length < 3) { _status.text = @"密码至少 3 位"; return; }
    _status.text = @"正在注册…";
    _submit.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/register" body:@{@"email": email, @"code": code, @"name": name, @"password": pass}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { self_->_status.text = [NSString stringWithFormat:@"网络错误：%@", error.localizedDescription]; self_->_submit.enabled = YES; return; }
        if ([json[@"ok"] isEqual:@NO]) { self_->_status.text = STR(json[@"error"]); self_->_submit.enabled = YES; return; }
        NSString *token = STR(json[@"token"]);
        NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : @{@"name": name};
        if (!token.length) { self_->_status.text = @"注册响应异常"; self_->_submit.enabled = YES; return; }
        [LGSession saveToken:token user:user];
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"lg.pendingOnboarding"];
        UIWindow *window = self_.view.window;
        window.rootViewController = [[MainTabController alloc] init];
        [UIView transitionWithView:window duration:0.3 options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{ [window makeKeyAndVisible]; } completion:nil];
    }];
}

@end

@implementation LGForgotViewController {
    UITextField *_email, *_code, *_pass;
    UIButton *_codeBtn, *_submit;
    UILabel *_status;
    NSInteger _countdown;
}

- (UIStatusBarStyle)preferredStatusBarStyle { return LGAuthStatusBar(self); }

- (void)viewDidLoad {
    [super viewDidLoad];
    CGFloat w = self.view.bounds.size.width;
    self.view.backgroundColor = LGAuthBG();
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.alwaysBounceVertical = YES;
    [self.view addSubview:scroll];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    back.frame = CGRectMake(22, 52, 120, 32);
    [back setTitle:@"←  返回" forState:UIControlStateNormal];
    back.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    back.titleLabel.font = [UIFont systemFontOfSize:14];
    [back setTitleColor:LGAuthSub() forState:UIControlStateNormal];
    [back addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:back];

    [scroll addSubview:LBL(CGRectMake(22, 92, w - 44, 38), @"账号丢失", 28, UIFontWeightBold, LGAuthInk())];
    UILabel *hint = LBL(CGRectMake(22, 134, w - 44, 44), @"填绑定过的邮箱，收验证码后设新密码。账号 ID 忘了也能找回。", 13, UIFontWeightRegular, LGAuthSub());
    hint.numberOfLines = 0;
    [scroll addSubview:hint];

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(22, 186, w - 44, 260)];
    card.backgroundColor = LGAuthCard();
    card.layer.cornerRadius = 28;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:card];

    [card addSubview:LBL(CGRectMake(16, 14, 160, 18), @"绑定邮箱", 13.5, UIFontWeightRegular, LGAuthInk())];
    _email = LGAuthFieldMake(CGRectMake(16, 38, w - 76, 56), @"name@example.com", NO);
    _email.delegate = self;
    _email.keyboardType = UIKeyboardTypeEmailAddress;
    _email.autocapitalizationType = UITextAutocapitalizationTypeNone;
    [card addSubview:_email];

    [card addSubview:LBL(CGRectMake(16, 104, 160, 18), @"验证码", 13.5, UIFontWeightRegular, LGAuthInk())];
    _code = LGAuthFieldMake(CGRectMake(16, 128, w - 76 - 112, 56), @"6 位验证码", NO);
    _code.delegate = self;
    _code.keyboardType = UIKeyboardTypeNumberPad;
    [card addSubview:_code];

    _codeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    _codeBtn.frame = CGRectMake(w - 76 - 100, 128, 100, 56);
    [_codeBtn setTitle:@"获取验证码" forState:UIControlStateNormal];
    _codeBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [_codeBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _codeBtn.backgroundColor = LGAuthBlue();
    _codeBtn.layer.cornerRadius = 18;
    _codeBtn.layer.cornerCurve = kCACornerCurveContinuous;
    [_codeBtn addTarget:self action:@selector(sendCode) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:_codeBtn];

    [card addSubview:LBL(CGRectMake(16, 194, 160, 18), @"新密码", 13.5, UIFontWeightRegular, LGAuthInk())];
    _pass = LGAuthFieldMake(CGRectMake(16, 218, w - 76, 56), @"至少 3 位", YES);
    _pass.delegate = self;
    [card addSubview:_pass];

    _submit = [UIButton buttonWithType:UIButtonTypeCustom];
    _submit.frame = CGRectMake(22, CGRectGetMaxY(card.frame) + 22, w - 44, 60);
    [_submit setTitle:@"→  重置密码" forState:UIControlStateNormal];
    [_submit setTitleColor:[UIColor colorWithWhite:0.045 alpha:1] forState:UIControlStateNormal];
    _submit.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    _submit.backgroundColor = LGAuthBlue();
    _submit.layer.cornerRadius = 30;
    _submit.layer.cornerCurve = kCACornerCurveContinuous;
    [_submit addTarget:self action:@selector(resetTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:_submit];

    _status = LBL(CGRectMake(22, CGRectGetMaxY(_submit.frame) + 12, w - 44, 60), @"", 12, UIFontWeightRegular, LGAuthSub());
    _status.numberOfLines = 0;
    _status.textAlignment = NSTextAlignmentCenter;
    [scroll addSubview:_status];
    scroll.contentSize = CGSizeMake(w, CGRectGetMaxY(_status.frame) + 40);
    LGAttachKeyboardScroll(scroll, self);
}

- (void)lgEndEditing { [self.view endEditing:YES]; }

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)sendCode {
    NSString *email = [_email.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (![email containsString:@"@"]) { _status.text = @"先填绑定过的邮箱"; return; }
    _codeBtn.enabled = NO;
    [_codeBtn setTitle:@"发送中…" forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/email_code" body:@{@"email": email, @"scene": @"reset"} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_->_status.text = error ? error.localizedDescription : STR(json[@"error"]);
            self_->_codeBtn.enabled = YES;
            [self_->_codeBtn setTitle:@"获取验证码" forState:UIControlStateNormal];
            return;
        }
        self_->_status.text = [NSString stringWithFormat:@"验证码已发到 %@", email];
        self_->_countdown = 60;
        [self_ tick];
    }];
}

- (void)tick {
    if (_countdown <= 0) {
        _codeBtn.enabled = YES;
        [_codeBtn setTitle:@"获取验证码" forState:UIControlStateNormal];
        return;
    }
    [_codeBtn setTitle:[NSString stringWithFormat:@"%ld 秒后重发", (long)_countdown] forState:UIControlStateNormal];
    _countdown--;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf tick];
    });
}

- (void)resetTapped {
    NSString *email = [_email.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSString *code = [_code.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSString *pass = _pass.text ?: @"";
    if (!email.length || !code.length) { _status.text = @"邮箱和验证码要填完整"; return; }
    if (pass.length < 3) { _status.text = @"密码至少 3 位"; return; }
    _status.text = @"正在重置…";
    _submit.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/reset_password" body:@{@"email": email, @"code": code, @"password": pass}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_->_submit.enabled = YES;
        if (error) { self_->_status.text = [NSString stringWithFormat:@"网络错误：%@", error.localizedDescription]; return; }
        if ([json[@"ok"] isEqual:@NO]) { self_->_status.text = STR(json[@"error"]); return; }
        LGToast(@"密码已重置，用新密码登录");
        [self_ dismissViewControllerAnimated:YES completion:nil];
    }];
}

@end

@implementation LGContactCardViewController {
    NSDictionary *_card;
    UIImageView *_avatar;
}

- (instancetype)initWithCard:(NSDictionary *)card {
    self = [super initWithNibName:nil bundle:nil];
    if (self) { _card = [card copy] ?: @{}; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.45];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissSelf)];
    [self.view addGestureRecognizer:tap];

    BOOL isGroup = [STR(_card[@"kind"]) isEqualToString:@"group"];
    UIView *panel = [[UIView alloc] initWithFrame:CGRectZero];
    panel.backgroundColor = M3Surface();
    panel.layer.cornerRadius = 26;
    panel.layer.cornerCurve = kCACornerCurveContinuous;
    panel.tag = 9101;
    [self.view addSubview:panel];

    _avatar = [[UIImageView alloc] initWithFrame:CGRectZero];
    _avatar.layer.cornerRadius = 34;
    _avatar.clipsToBounds = YES;
    _avatar.backgroundColor = M3High();
    _avatar.contentMode = UIViewContentModeScaleAspectFill;
    _avatar.tag = 9102;
    [panel addSubview:_avatar];
    NSString *avatarURL = AbsoluteURL(STR(_card[@"avatar"]));
    if (avatarURL.length) {
        __weak UIImageView *weakAvatar = _avatar;
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (image) { weakAvatar.image = image; }
        }];
    } else {
        _avatar.image = nil;
        UILabel *initial = LBL(CGRectMake(0, 0, 68, 68), @"", 26, UIFontWeightSemibold, M3OnSurface());
        NSString *name = STR(_card[@"name"]);
        initial.text = name.length ? [name substringToIndex:1] : (isGroup ? @"群" : @"?");
        initial.textAlignment = NSTextAlignmentCenter;
        initial.tag = 9103;
        [_avatar addSubview:initial];
    }
    return;
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    CGFloat width = self.view.bounds.size.width;
    CGFloat panelW = MIN(width - 60, 320);
    CGFloat panelH = 336;
    UIView *panel = [self.view viewWithTag:9101];
    panel.frame = CGRectMake((width - panelW) / 2, (self.view.bounds.size.height - panelH) / 2, panelW, panelH);

    BOOL isGroup = [STR(_card[@"kind"]) isEqualToString:@"group"];
    _avatar.frame = CGRectMake((panelW - 68) / 2, 26, 68, 68);
    UILabel *initial = (UILabel *)[_avatar viewWithTag:9103];
    initial.frame = CGRectMake(0, 0, 68, 68);

    UILabel *kind = LBL(CGRectMake(0, 104, panelW, 16), isGroup ? @"群名片" : @"个人名片", 11, UIFontWeightMedium, M3Variant());
    kind.textAlignment = NSTextAlignmentCenter;
    if (![panel viewWithTag:9104]) { kind.tag = 9104; [panel addSubview:kind]; }

    UILabel *name = LBL(CGRectMake(20, 124, panelW - 40, 26), STR(_card[@"name"]), 19, UIFontWeightSemibold, M3OnSurface());
    name.textAlignment = NSTextAlignmentCenter;
    name.tag = 9105;
    if (![panel viewWithTag:9105]) { [panel addSubview:name]; }

    NSString *desc = STR(_card[@"desc"]);
    if (!desc.length) { desc = isGroup ? @"点击下方按钮加入群聊" : @"这个人很懒，什么都没写"; }
    UILabel *descLabel = LBL(CGRectMake(24, 156, panelW - 48, 34), desc, 12.5, UIFontWeightRegular, M3Variant());
    descLabel.textAlignment = NSTextAlignmentCenter;
    descLabel.numberOfLines = 2;
    descLabel.tag = 9106;
    if (![panel viewWithTag:9106]) { [panel addSubview:descLabel]; }

    NSString *uidText = isGroup ? [NSString stringWithFormat:@"群号 %@", STR(_card[@"id"])]
                                : [NSString stringWithFormat:@"UID %@", STR(_card[@"id"])];
    UILabel *uidLabel = LBL(CGRectMake(24, 196, panelW - 48, 18), uidText, 12, UIFontWeightRegular, M3Variant());
    uidLabel.textAlignment = NSTextAlignmentCenter;
    uidLabel.tag = 9107;
    if (![panel viewWithTag:9107]) { [panel addSubview:uidLabel]; }

    if (![panel viewWithTag:9108]) {
        UIButton *action = FILLED(CGRectMake(24, 236, panelW - 48, 46), isGroup ? @"加入群聊" : @"加好友", self, @selector(actionTapped));
        action.tag = 9108;
        action.layer.cornerRadius = 23;
        [panel addSubview:action];
        UIButton *close = BTN(CGRectMake(24, 290, panelW - 48, 30), @"关闭", self, @selector(dismissSelf));
        close.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [close setTitleColor:M3Variant() forState:UIControlStateNormal];
        [panel addSubview:close];
    }
}

- (void)dismissSelf {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)actionTapped {
    BOOL isGroup = [STR(_card[@"kind"]) isEqualToString:@"group"];
    NSInteger target = [STR(_card[@"id"]) integerValue];
    if (target <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    if (isGroup) {
        [LGAPI post:@"/group_join" body:@{@"gid": @(target)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error || [json[@"ok"] isEqual:@NO]) {
                    LGToast(STR(json[@"error"]).length ? STR(json[@"error"]) : @"加入失败");
                    return;
                }
                LGToast(@"已加入群聊");
                [weakSelf dismissViewControllerAnimated:YES completion:nil];
            });
        }];
        return;
    }
    NSDictionary *body = @{@"to": @(target), @"msg": @"通过名片加你为好友"};
    [LGAPI post:@"/friend_req" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求失败");
                return;
            }
            LGToast(@"好友请求已发送");
            [weakSelf dismissViewControllerAnimated:YES completion:nil];
        });
    }];
}

@end


@implementation LGBindEmailViewController {
    UITextField *_mail;
    UITextField *_code;
    UILabel *_state;
    UIButton *_send;
    NSInteger _left;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"绑定邮箱";
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    /* 这个页面是全屏弹出的，自己带一个返回键，不然退不出去 */
    UIButton *back = BTN(CGRectMake(8, 50, 56, 34), @"‹ 返回", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [self.view addSubview:back];
    UILabel *title = LBL(CGRectMake(0, 54, w, 26), @"绑定邮箱", 17, UIFontWeightSemibold, M3OnSurface());
    title.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:title];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];
    self.scroll = scroll;

    _state = LBL(CGRectMake(20, 96, w - 40, 20), @"正在读取…", 12, UIFontWeightRegular, M3Variant());
    [scroll addSubview:_state];

    _mail = FIELD(CGRectMake(20, 128, w - 40, 48), @"邮箱地址", NO);
    _mail.keyboardType = UIKeyboardTypeEmailAddress;
    _mail.autocapitalizationType = UITextAutocapitalizationTypeNone;
    [scroll addSubview:_mail];

    _code = FIELD(CGRectMake(20, 188, w - 148, 48), @"验证码", NO);
    _code.keyboardType = UIKeyboardTypeNumberPad;
    [scroll addSubview:_code];

    _send = BTN(CGRectMake(w - 124, 188, 104, 48), @"获取验证码", self, @selector(sendTapped));
    _send.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _send.backgroundColor = M3High();
    _send.layer.cornerRadius = 14;
    [_send setTitleColor:M3Primary() forState:UIControlStateNormal];
    [scroll addSubview:_send];

    UIButton *save = FILLED(CGRectMake(20, 252, w - 40, 48), @"绑定", self, @selector(saveTapped));
    save.layer.cornerRadius = 24;
    [scroll addSubview:save];

    LGAttachKeyboardScroll(scroll, self);

    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/email_my" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSString *mail = STR(json[@"email"]);
            self_->_state.text = mail.length ? [NSString stringWithFormat:@"当前已绑定 %@", mail] : @"当前未绑定邮箱";
        });
    }];
}

- (void)lgEndEditing { [self.view endEditing:YES]; }

- (void)backTapped {
    if (self.navigationController && self.navigationController.viewControllers.count > 1 &&
        [self.navigationController.viewControllers containsObject:self]) {
        [self.navigationController popViewControllerAnimated:YES];
        return;
    }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)sendTapped {
    if (_left > 0) { return; }
    NSString *mail = STR(_mail.text);
    if ([mail rangeOfString:@"@"].location == NSNotFound) { _state.text = @"先填完整邮箱"; return; }
    _state.text = @"正在发送验证码…";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/email_code" body:@{@"email": mail, @"scene": @"bind"} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                NSString *msg = STR(json[@"error"]);
                if (!msg.length) { msg = error ? error.localizedDescription : @"发送失败"; }
                self_->_state.text = msg;
                _left = 0;
                return;
            }
            self_->_state.text = [NSString stringWithFormat:@"验证码已发送到 %@，10 分钟内有效", mail];
            self_->_left = 60;
            [self_ tick];
        });
    }];
}

- (void)tick {
    if (_left <= 0) { [_send setTitle:@"获取验证码" forState:UIControlStateNormal]; return; }
    [_send setTitle:[NSString stringWithFormat:@"%ld 秒", (long)_left] forState:UIControlStateNormal];
    _left--;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf tick];
    });
}

- (void)saveTapped {
    NSString *mail = STR(_mail.text);
    NSString *code = STR(_code.text);
    if (!mail.length || !code.length) { LGToast(@"邮箱和验证码都要填"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/email_bind" body:@{@"email": mail, @"code": code} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(STR(json[@"error"]).length ? STR(json[@"error"]) : @"绑定失败");
                return;
            }
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            LGToast(@"邮箱已绑定");
            self_->_state.text = [NSString stringWithFormat:@"当前已绑定 %@", mail];
        });
    }];
}

@end

@implementation LGChatSearchViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"搜索聊天记录");
    self.results = [NSMutableArray array];
    UISearchBar *bar = [[UISearchBar alloc] initWithFrame:CGRectMake(12, 100, self.view.bounds.size.width - 24, 44)];
    bar.placeholder = @"输入关键词";
    bar.delegate = self;
    bar.searchBarStyle = UISearchBarStyleMinimal;
    bar.tintColor = M3Primary();
    [self.view addSubview:bar];

    self.table = LGAddTable(self, self, CGRectMake(0, 148, self.view.bounds.size.width, self.view.bounds.size.height - 148));
    self.table.rowHeight = 64;
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    [self.results removeAllObjects];
    NSString *q = [searchText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (q.length) {
        for (NSDictionary *m in self.messages) {
            NSString *text = STR(m[@"content"]);
            if (!text.length) { text = LGPreviewText(m); }
            if ([text rangeOfString:q options:NSCaseInsensitiveSearch].location != NSNotFound) {
                [self.results addObject:m];
            }
        }
    }
    [self.table reloadData];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar { [searchBar resignFirstResponder]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.results.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"s"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"s"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *m = self.results[indexPath.row];
    NSString *text = STR(m[@"content"]);
    if (!text.length) { text = LGPreviewText(m); }
    cell.textLabel.text = text;
    cell.textLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    cell.textLabel.numberOfLines = 2;
    cell.detailTextLabel.text = LGTimeText([m[@"ts"] doubleValue]);
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *m = self.results[indexPath.row];
    NSString *mid = STR(m[@"id"]);
    ChatViewController *chat = nil;
    for (UIViewController *vc in self.navigationController.viewControllers) {
        if ([vc isKindOfClass:[ChatViewController class]]) { chat = (ChatViewController *)vc; }
    }
    [self.navigationController popToViewController:chat ?: self animated:YES];
    if (chat && mid.length) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [chat jumpToMessageId:mid];
        });
    }
}

@end

@implementation LGMiniProfileViewController {
    UIView *_panel;
    UIImageView *_avatar;
    UILabel *_name;
    UILabel *_sign;
    UILabel *_uidLabel;
    UILabel *_empty;
    NSMutableArray *_posts;
    UITableView *_table;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.42];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeSelf)];
    tap.delegate = (id)self;
    [self.view addGestureRecognizer:tap];
    _posts = [NSMutableArray array];

    _panel = [[UIView alloc] initWithFrame:CGRectZero];
    _panel.backgroundColor = M3Surface();
    _panel.layer.cornerRadius = 26;
    _panel.layer.cornerCurve = kCACornerCurveContinuous;
    _panel.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner |
                                 kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    [self.view addSubview:_panel];

    UIView *miniCover = LGProfileCover(340, 118);
    miniCover.tag = 9790;
    miniCover.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [_panel addSubview:miniCover];

    _avatar = [[UIImageView alloc] initWithFrame:CGRectZero];
    _avatar.backgroundColor = M3High();
    _avatar.layer.cornerRadius = 38;
    _avatar.clipsToBounds = YES;
    _avatar.contentMode = UIViewContentModeScaleAspectFill;
    _avatar.layer.borderWidth = 3;
    _avatar.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.94].CGColor;
    [_panel addSubview:_avatar];
    NSString *av = AbsoluteURL(self.fallbackAvatar);
    if (av.length) {
        __weak UIImageView *weakAvatar = _avatar;
        [LGMedia imageFor:av completion:^(UIImage *image) { if (image) { weakAvatar.image = image; } }];
    }

    _name = LBL(CGRectZero, self.fallbackName.length ? self.fallbackName : @"用户", 18, UIFontWeightBold, M3OnSurface());
    _name.textAlignment = NSTextAlignmentCenter;
    [_panel addSubview:_name];
    _sign = LBL(CGRectZero, @"暂无简介", 12, UIFontWeightRegular, M3Variant());
    _sign.numberOfLines = 2;
    _sign.textAlignment = NSTextAlignmentCenter;
    [_panel addSubview:_sign];
    _uidLabel = LBL(CGRectZero, [NSString stringWithFormat:@"UID %ld", (long)self.uid], 11, UIFontWeightRegular, [M3Variant() colorWithAlphaComponent:0.8]);
    _uidLabel.textAlignment = NSTextAlignmentCenter;
    [_panel addSubview:_uidLabel];

    UIButton *addBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    addBtn.tag = 9700;
    [addBtn setTitle:@"加好友" forState:UIControlStateNormal];
    [addBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    addBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    addBtn.backgroundColor = M3Primary();
    addBtn.layer.cornerRadius = 16;
    [addBtn addTarget:self action:@selector(addFriendTapped) forControlEvents:UIControlEventTouchUpInside];
    [_panel addSubview:addBtn];

    if (self.uid == [LGMeId() integerValue]) {
        addBtn.hidden = YES;
    } else {
        __weak typeof(self) weakFriendSelf = self;
        LGResolveFriendState(self.uid, ^(BOOL isFriend) {
            typeof(self) self_ = weakFriendSelf;
            if (!self_) { return; }
            UIButton *btn = [self_->_panel viewWithTag:9700];
            if (!btn) { return; }
            [btn setTitle:(isFriend ? @"发消息" : @"加好友") forState:UIControlStateNormal];
            btn.tag = isFriend ? 9701 : 9700;
            [btn removeTarget:self_ action:@selector(addFriendTapped) forControlEvents:UIControlEventTouchUpInside];
            [btn addTarget:self_ action:(isFriend ? @selector(messageTapped) : @selector(addFriendTapped)) forControlEvents:UIControlEventTouchUpInside];
        });
    }

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.dataSource = self;
    _table.delegate = self;
    _table.rowHeight = 62;
    [_panel addSubview:_table];

    _empty = LBL(CGRectZero, @"还没有发布过动态", 12, UIFontWeightRegular, M3Variant());
    _empty.textAlignment = NSTextAlignmentCenter;
    [_panel addSubview:_empty];

    [self loadProfile];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    return !CGRectContainsPoint(_panel.frame, [touch locationInView:self.view]);
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat pw = MIN(340, w - 40);
    CGFloat ph = MIN(520, h * 0.66);
    _panel.frame = CGRectMake((w - pw) / 2, MAX(72, h * 0.14), pw, ph);
    CGFloat pad = 20;
    UIView *miniCover = [_panel viewWithTag:9790];
    miniCover.frame = CGRectMake(0, 0, pw, 118);
    _avatar.frame = CGRectMake((pw - 76) / 2, 78, 76, 76);
    _avatar.layer.cornerRadius = 38;
    _name.frame = CGRectMake(pad, 162, pw - pad * 2, 24);
    _sign.frame = CGRectMake(pad, 190, pw - pad * 2, 34);
    _uidLabel.frame = CGRectMake(pad, 228, pw - pad * 2, 16);
    UIButton *addBtn = (UIButton *)[_panel viewWithTag:9700];
    if (!addBtn) { addBtn = (UIButton *)[_panel viewWithTag:9701]; }
    addBtn.frame = CGRectMake((pw - 128) / 2, 252, 128, 34);
    CGFloat listTop = 298;
    _table.frame = CGRectMake(0, listTop, pw, MAX(60, ph - listTop - 16));
    _empty.frame = CGRectMake(0, listTop + 24, pw, 20);
}

- (void)loadProfile {
    __weak typeof(self) weakSelf = self;
    /* 群里点人：先吃本地已有资料，再重试拉一次，别一片空白 */
    NSDictionary *cached = [LGChatStore shared].people[[NSString stringWithFormat:@"%ld", (long)self.uid]];
    if (cached) {
        NSString *cn = STR(cached[@"name"]);
        if (cn.length) { _name.text = cn; }
        NSString *cs = STR(cached[@"signature"]);
        if (cs.length) { _sign.text = cs; }
    }
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%ld", (long)self.uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *name = STR(user[@"name"]);
            if (!name.length) { name = self_.fallbackName; }
            self_->_name.text = name;
            self_->_sign.text = STR(user[@"signature"]).length ? STR(user[@"signature"]) : @"这个人很懒，什么都没写";
            if (!user) { self_->_sign.text = @"简介加载失败，点右上角重进试试"; }
            NSString *avatar = AbsoluteURL(STR(user[@"avatar"]));
            if (avatar.length) {
                __weak UIImageView *weakAvatar = self_->_avatar;
                __weak UIView *weakPanel = self_->_panel;
                [LGMedia imageFor:avatar completion:^(UIImage *image) {
                    if (!image) { return; }
                    weakAvatar.image = image;
                    UIImageView *coverPhoto = (UIImageView *)[weakPanel viewWithTag:881];
                    if (coverPhoto) { coverPhoto.image = LGBlurImage(image, 24); }
                }];
            }
        });
    }];
    [LGAPI get:@"/moments" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *all = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        NSMutableArray *mine = [NSMutableArray array];
        for (NSDictionary *m in all) {
            if ([m[@"user_id"] integerValue] != self_.uid) { continue; }
            [mine addObject:m];
            if (mine.count >= 20) { break; }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [self_->_posts removeAllObjects];
            [self_->_posts addObjectsFromArray:mine];
            self_->_empty.hidden = mine.count > 0;
            [self_->_table reloadData];
        });
    }];
}

- (void)messageTapped {
    NSString *key = [NSString stringWithFormat:@"u:%ld", (long)self.uid];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:key];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:chat];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)addFriendTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_req" body:@{@"to": @(self.uid), @"msg": @"在群里加你为好友"} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求失败"));
                return;
            }
            LGToast(@"好友请求已发送");
            [weakSelf dismissViewControllerAnimated:YES completion:nil];
        });
    }];
}

- (void)closeSelf { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return _posts.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"mp"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"mp"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.detailTextLabel.textAlignment = NSTextAlignmentCenter;
    }
    NSDictionary *m = _posts[indexPath.row];
    NSString *text = STR(m[@"content"]);
    if (!text.length) { text = @"[图片]"; }
    cell.textLabel.text = text;
    cell.textLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightRegular];
    cell.textLabel.numberOfLines = 2;
    cell.detailTextLabel.text = LGTimeText([m[@"ts"] doubleValue]);
    cell.detailTextLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightRegular];
    return cell;
}

@end


@interface LGMentionPickerViewController () <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *search;
@property (nonatomic, strong) NSArray *filtered;
@end

@implementation LGMentionPickerViewController {
    UIView *_panel;
    UILabel *_count;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.35];
    _panel = [[UIView alloc] initWithFrame:CGRectZero];
    _panel.backgroundColor = M3Surface();
    _panel.layer.cornerRadius = 20;
    _panel.layer.cornerCurve = kCACornerCurveContinuous;
    _panel.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    [self.view addSubview:_panel];

    UIView *handle = [[UIView alloc] initWithFrame:CGRectMake((self.view.bounds.size.width - 36) / 2, 10, 36, 4)];
    handle.backgroundColor = [M3Variant() colorWithAlphaComponent:0.35];
    handle.layer.cornerRadius = 2;
    [_panel addSubview:handle];

    [_panel addSubview:LBL(CGRectMake(20, 30, 200, 22), @"提醒谁看", 16, UIFontWeightSemibold, M3OnSurface())];
    _count = LBL(CGRectMake(self.view.bounds.size.width - 70, 33, 50, 18), @"", 11.5, UIFontWeightMedium, M3Variant());
    _count.textAlignment = NSTextAlignmentRight;
    [_panel addSubview:_count];

    UIView *searchBox = [[UIView alloc] initWithFrame:CGRectMake(16, 62, self.view.bounds.size.width - 32, 38)];
    searchBox.backgroundColor = M3High();
    searchBox.layer.cornerRadius = 19;
    searchBox.layer.cornerCurve = kCACornerCurveContinuous;
    [_panel addSubview:searchBox];
    UIImageView *glass = [[UIImageView alloc] initWithFrame:CGRectMake(14, 11, 16, 16)];
    glass.image = [UIImage systemImageNamed:@"magnifyingglass"];
    glass.tintColor = M3Variant();
    [searchBox addSubview:glass];
    self.search = FIELD(CGRectMake(38, 0, searchBox.bounds.size.width - 50, 38), @"搜索成员", NO);
    self.search.backgroundColor = [UIColor clearColor];
    self.search.delegate = self;
    [self.search addTarget:self action:@selector(searchChanged) forControlEvents:UIControlEventEditingChanged];
    [searchBox addSubview:self.search];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 56;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [_panel addSubview:self.table];

    self.filtered = self.members;
    _count.text = [NSString stringWithFormat:@"%lu", (unsigned long)self.filtered.count];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat panelH = MIN(520, h * 0.62);
    _panel.frame = CGRectMake(0, h, w, panelH);
    self.table.frame = CGRectMake(0, 108, w, panelH - 108);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    CGFloat h = self.view.bounds.size.height;
    CGFloat panelH = MIN(520, h * 0.62);
    [UIView animateWithDuration:0.26 animations:^{
        self->_panel.frame = CGRectMake(0, h - panelH, self.view.bounds.size.width, panelH);
        self.table.frame = CGRectMake(0, 108, self.view.bounds.size.width, panelH - 108);
    }];
}

- (void)searchChanged {
    NSString *kw = [self.search.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].lowercaseString;
    if (!kw.length) { self.filtered = self.members; }
    else {
        NSMutableArray *out = [NSMutableArray array];
        for (NSDictionary *m in self.members) {
            if ([STR(m[@"name"]) lowercaseString].length && [[STR(m[@"name"]) lowercaseString] containsString:kw]) { [out addObject:m]; }
        }
        self.filtered = out;
    }
    _count.text = [NSString stringWithFormat:@"%lu", (unsigned long)self.filtered.count];
    [self.table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.filtered.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"mpick"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"mpick"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
    NSDictionary *member = self.filtered[indexPath.row];
    NSString *name = STR(member[@"name"]);
    NSString *avatar = AbsoluteURL(STR(member[@"avatar"]));
    UIImageView *av = [[UIImageView alloc] initWithFrame:CGRectMake(16, 9, 38, 38)];
    av.backgroundColor = M3High();
    av.layer.cornerRadius = 19;
    av.clipsToBounds = YES;
    av.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:av];
    UILabel *initial = LBL(av.bounds, name.length ? [name substringToIndex:1] : @"?", 15, UIFontWeightSemibold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    [av addSubview:initial];
    if (avatar.length) {
        __weak UIImageView *weakAv = av;
        __weak UILabel *weakInitial = initial;
        [LGMedia imageFor:avatar completion:^(UIImage *image) {
            if (!image) { return; }
            weakAv.image = image;
            weakInitial.hidden = YES;
        }];
    }
    UILabel *nameLabel = LBL(CGRectMake(65, 10, self.view.bounds.size.width - 150, 20), name, 14.5, UIFontWeightMedium, M3OnSurface());
    [cell.contentView addSubview:nameLabel];
    NSString *role = STR(member[@"role"]);
    if ([role isEqualToString:@"owner"] || [role isEqualToString:@"admin"]) {
        UILabel *badge = LBL(CGRectMake(65 + [name sizeWithAttributes:@{NSFontAttributeName: nameLabel.font}].width + 6, 11, 44, 16),
                             [role isEqualToString:@"owner"] ? @"群主" : @"管理员", 9, UIFontWeightSemibold, M3Primary());
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = M3PrimaryContainer();
        badge.layer.cornerRadius = 8;
        badge.clipsToBounds = YES;
        [cell.contentView addSubview:badge];
    }
    UIImageView *at = [[UIImageView alloc] initWithFrame:CGRectMake(self.view.bounds.size.width - 40, 18, 20, 20)];
    at.image = [UIImage systemImageNamed:@"at"];
    at.tintColor = M3Primary();
    [cell.contentView addSubview:at];
    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(65, 55.5, self.view.bounds.size.width - 65, 0.5)];
    line.backgroundColor = [M3Variant() colorWithAlphaComponent:0.18];
    [cell.contentView addSubview:line];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *member = self.filtered[indexPath.row];
    UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
    if (self.onPick) { self.onPick(member); }
    [self dismissViewControllerAnimated:NO completion:nil];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = touches.anyObject;
    if (touch && ![self.view.subviews containsObject:touch.view]) {
        [self dismissViewControllerAnimated:NO completion:nil];
    }
}

@end
