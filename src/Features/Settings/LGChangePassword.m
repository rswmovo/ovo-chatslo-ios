#import "LGUmbrella.h"

#pragma mark - 修改密码

@implementation ChangePasswordViewController {
    UITextField *_confirmField;
    UIView *_strengthBar;
    UIView *_strengthFill;
    UILabel *_strengthLabel;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"修改密码");
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 96, w, h - 96)];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.contentInset = UIEdgeInsetsMake(0, 0, 40, 0);
    [self.view addSubview:scroll];
    LGAttachKeyboardScroll(scroll, self);

    CGFloat y = 8;
    UILabel *hint = LBL(CGRectMake(24, y, w - 48, 18), @"修改成功后当前账号会自动退出登录", 12, UIFontWeightRegular, M3Variant());
    [scroll addSubview:hint];
    y += 26;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, y, w - 32, 0)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;
    [scroll addSubview:card];

    CGFloat cardW = w - 32;
    CGFloat cy = 14;
    self.oldField = [self fieldWithTitle:@"原密码" placeholder:@"请输入当前密码" top:cy width:cardW card:card];
    cy += 76;
    UIView *line1 = [[UIView alloc] initWithFrame:CGRectMake(16, cy - 14, cardW - 32, 0.5)];
    line1.backgroundColor = [M3Variant() colorWithAlphaComponent:0.14];
    [card addSubview:line1];
    self.freshField = [self fieldWithTitle:@"新密码" placeholder:@"至少 6 位" top:cy width:cardW card:card];
    cy += 76;
    UIView *line2 = [[UIView alloc] initWithFrame:CGRectMake(16, cy - 14, cardW - 32, 0.5)];
    line2.backgroundColor = [M3Variant() colorWithAlphaComponent:0.14];
    [card addSubview:line2];
    _confirmField = [self fieldWithTitle:@"确认新密码" placeholder:@"再输入一次" top:cy width:cardW card:card];
    cy += 70;
    card.frame = CGRectMake(16, y, cardW, cy);
    y += cy + 18;

    /* 强度条：三段，按长度与字符种类点亮 */
    _strengthBar = [[UIView alloc] initWithFrame:CGRectMake(24, y, w - 48, 4)];
    _strengthBar.backgroundColor = M3High();
    _strengthBar.layer.cornerRadius = 2;
    [scroll addSubview:_strengthBar];
    _strengthFill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, 4)];
    _strengthFill.layer.cornerRadius = 2;
    _strengthFill.backgroundColor = M3Primary();
    [_strengthBar addSubview:_strengthFill];
    y += 12;
    _strengthLabel = LBL(CGRectMake(24, y, w - 48, 16), @"建议字母加数字，避免与其他平台相同", 11.5, UIFontWeightRegular, M3Variant());
    [scroll addSubview:_strengthLabel];
    y += 30;

    UIButton *save = FILLED(CGRectMake(16, y, w - 32, 48), @"保存", self, @selector(saveTapped));
    save.layer.cornerRadius = 24;
    save.tag = 8907;
    [scroll addSubview:save];

    [self.oldField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];
    [self.freshField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];
    [_confirmField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];
    [self textChanged];
}

- (UITextField *)fieldWithTitle:(NSString *)title placeholder:(NSString *)placeholder
                            top:(CGFloat)top width:(CGFloat)cardW card:(UIView *)card {
    UILabel *label = LBL(CGRectMake(16, top, cardW - 32, 16), title, 11.5, UIFontWeightMedium, M3Variant());
    [card addSubview:label];
    UITextField *field = FIELD(CGRectMake(16, top + 20, cardW - 78, 42), placeholder, YES);
    field.returnKeyType = UIReturnKeyNext;
    [card addSubview:field];
    UIButton *eye = BTN(CGRectMake(cardW - 56, top + 20, 40, 42), @"显示", self, @selector(eyeTapped:));
    eye.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [eye setTitleColor:M3Primary() forState:UIControlStateNormal];
    eye.tag = 8900 + (NSInteger)card.subviews.count;
    [card addSubview:eye];
    objc_setAssociatedObject(field, "lgEye", eye, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(eye, "lgField", field, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return field;
}

- (void)lgEndEditing { [self.view endEditing:YES]; }

- (void)eyeTapped:(UIButton *)sender {
    UITextField *field = objc_getAssociatedObject(sender, "lgField");
    if (!field) { return; }
    field.secureTextEntry = !field.secureTextEntry;
    [sender setTitle:field.secureTextEntry ? @"显示" : @"隐藏" forState:UIControlStateNormal];
    /* 切换后光标容易跳到开头，补一次定位 */
    NSString *text = field.text;
    field.text = @"";
    field.text = text;
}

- (void)textChanged {
    NSString *fresh = self.freshField.text ?: @"";
    NSInteger score = 0;
    if (fresh.length >= 6) { score = 1; }
    BOOL hasDigit = [fresh rangeOfCharacterFromSet:[NSCharacterSet decimalDigitCharacterSet]].location != NSNotFound;
    BOOL hasAlpha = [fresh rangeOfCharacterFromSet:[NSCharacterSet letterCharacterSet]].location != NSNotFound;
    if (fresh.length >= 8 && hasDigit && hasAlpha) { score = 2; }
    if (fresh.length >= 12 && hasDigit && hasAlpha) { score = 3; }
    CGFloat total = self.view.bounds.size.width - 48;
    UIColor *color = score <= 1 ? [UIColor colorWithRed:0.85 green:0.45 blue:0.15 alpha:1]
                    : (score == 2 ? M3Primary() : [UIColor colorWithRed:0.20 green:0.62 blue:0.35 alpha:1]);
    _strengthFill.backgroundColor = color;
    _strengthFill.frame = CGRectMake(0, 0, total * (score / 3.0), 4);
    NSArray *words = @[@"建议字母加数字，避免与其他平台相同", @"强度偏弱", @"强度中等", @"强度不错"];
    _strengthLabel.text = words[score];
    UIButton *save = [self.view viewWithTag:8907];
    BOOL ready = self.oldField.text.length > 0 && fresh.length >= 6 && [_confirmField.text isEqualToString:fresh];
    save.alpha = ready ? 1.0 : 0.45;
    save.enabled = ready;
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)saveTapped {
    if (self.freshField.text.length < 6) { LGToast(@"新密码至少 6 位"); return; }
    if (![_confirmField.text isEqualToString:self.freshField.text]) { LGToast(@"两次输入的新密码不一致"); return; }
    if ([self.oldField.text isEqualToString:self.freshField.text]) { LGToast(@"新密码不能和原密码相同"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/change_password" body:@{@"old_password": self.oldField.text ?: @"", @"new_password": self.freshField.text}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"密码已修改"));
            if (!error && [json[@"ok"] isEqual:@YES]) {
                (void)weakSelf;
                /* 服务端改密后旧登录态失效，直接回登录页 */
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.7 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    LGChatResetAll();
                    [LGSession clear];
                    UIWindow *win = UIApplication.sharedApplication.windows.firstObject ?: UIApplication.sharedApplication.keyWindow;
                    if (win) {
                        Class ac = NSClassFromString(@"AccountViewController");
                        id rootVC = nil;
                        if (ac) { rootVC = ((id (*)(id, SEL))objc_msgSend)(((id (*)(id, SEL))objc_msgSend)((id)ac, @selector(alloc)), @selector(init)); }
                        if (rootVC) { win.rootViewController = (UIViewController *)rootVC; }
                        [UIView transitionWithView:win duration:0.3 options:UIViewAnimationOptionTransitionCrossDissolve
                                        animations:^{ [win makeKeyAndVisible]; } completion:nil];
                    }
                });
            }
        });
    }];
}

@end
