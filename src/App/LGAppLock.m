#import "LGUmbrella.h"

#pragma mark - 应用锁

BOOL LGAppLockOn(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.appLock"];
}

/* 一次前台只锁一次，避免被系统弹窗反复触发 */

void LGPrivacyBlurSet(BOOL on) {
    UIWindow *key = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) { if (w.isKeyWindow) { key = w; break; } }
    if (!key) { return; }
    UIView *old = [key viewWithTag:kBlurTag];
    if (on) {
        if (old) { return; }
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
        blur.tag = kBlurTag;
        blur.frame = key.bounds;
        blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [key addSubview:blur];
    } else if (old) {
        [old removeFromSuperview];
    }
}


@implementation LGAppLockViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake((w - 72) / 2, h / 2 - 120, 72, 72)];
    icon.image = [UIImage systemImageNamed:@"lock.shield.fill"];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.tintColor = M3Primary();
    [self.view addSubview:icon];

    UILabel *title = LBL(CGRectMake(24, h / 2 - 34, w - 48, 30), @"OVO 已锁定", 20, UIFontWeightBold, M3OnSurface());
    title.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:title];

    UILabel *tip = LBL(CGRectMake(24, h / 2 + 2, w - 48, 40), @"用面容 ID 或设备密码解锁", 13, UIFontWeightRegular, M3Variant());
    tip.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:tip];

    UIButton *unlock = FILLED(CGRectMake(40, h / 2 + 64, w - 80, 50), @"解锁", self, @selector(unlockTapped));
    [self.view addSubview:unlock];

    [self performSelector:@selector(unlockTapped) withObject:nil afterDelay:0.35];
}

- (void)unlockTapped {
    if (self.unlocking) { return; }
    self.unlocking = YES;
    LAContext *context = [[LAContext alloc] init];
    context.localizedFallbackTitle = @"使用设备密码";
    LAPolicy policy = LAPolicyDeviceOwnerAuthenticationWithBiometrics;
    NSError *bioError = nil;
    if (![context canEvaluatePolicy:policy error:&bioError]) {
        policy = LAPolicyDeviceOwnerAuthentication;
    }
    __weak typeof(self) weakSelf = self;
    [context evaluatePolicy:policy
            localizedReason:@"解锁 OVO"
                      reply:^(BOOL success, NSError *authError) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.unlocking = NO;
            if (success) {
                gLockUnlocked = YES;
                gLockShowing = NO;
                [self_ dismissViewControllerAnimated:YES completion:nil];
            } else if (authError.code != LAErrorUserCancel) {
                LGToast(@"解锁失败");
            }
        });
    }];
}

@end

void LGAppLockPresentIfNeeded(void) {
    if (!LGAppLockOn()) { gLockUnlocked = YES; return; }
    if (gLockUnlocked || gLockShowing) { return; }
    UIWindow *window = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) { if (w.isKeyWindow) { window = w; break; } }
    if (!window) { return; }
    UIViewController *root = window.rootViewController;
    if (!root) { return; }
    if ([root.presentedViewController isKindOfClass:[LGAppLockViewController class]]) { return; }
    if (root.presentedViewController) { return; }
    gLockShowing = YES;
    LGAppLockViewController *lock = [[LGAppLockViewController alloc] init];
    lock.modalPresentationStyle = UIModalPresentationFullScreen;
    [root presentViewController:lock animated:NO completion:nil];
}


@implementation LGAppLockSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"应用锁");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 104, w, self.view.bounds.size.height - 104));
    self.table.separatorInset = UIEdgeInsetsMake(0, 20, 0, 20);
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return 1; }

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) { return @"开启后每次打开或切回 OVO 都需要面容 ID / 设备密码，只在本机生效。"; }
    if (section == 2) { return @"切到后台时聊天内容自动虚化，多任务预览里看不到具体内容。"; }
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"lock"];
    cell.backgroundColor = M3Container();
    cell.textLabel.textColor = M3OnSurface();
    if (indexPath.section == 2) {
        cell.textLabel.text = @"后台自动虚化";
        cell.detailTextLabel.textColor = M3Variant();
        cell.detailTextLabel.text = @"切到后台时隐藏聊天内容";
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UISwitch *pv = [[UISwitch alloc] init];
        pv.onTintColor = M3Primary();
        pv.on = [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.privacyBlur"];
        [pv addTarget:self action:@selector(blurToggled:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = pv;
        return cell;
    }
    cell.textLabel.text = indexPath.section == 0 ? @"开启应用锁" : @"立即锁定";
    cell.detailTextLabel.textColor = M3Variant();
    cell.detailTextLabel.text = indexPath.section == 0 ? @"Face ID / 触控 ID / 设备密码" : @"点一下马上回到解锁页";
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    if (indexPath.section == 0) {
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.onTintColor = M3Primary();
        toggle.on = LGAppLockOn();
        [toggle addTarget:self action:@selector(lockToggled:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
    } else {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    return cell;
}

- (void)blurToggled:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.on forKey:@"lg.privacyBlur"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    LGToast(sender.on ? @"后台虚化已开启" : @"后台虚化已关闭");
}

- (void)lockToggled:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.on forKey:@"lg.appLock"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    LGToast(sender.on ? @"应用锁已开启" : @"应用锁已关闭");
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1) { LGAppLockPresentIfNeeded(); }
}

@end

/* ================= 崩溃日志：捕获 + 下次启动自绘展示 ================= */
NSString *LGCrashLogPath(void) {
    NSString *dir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    if (!dir.length) { dir = NSTemporaryDirectory(); }
    return [dir stringByAppendingPathComponent:@"ovo_crash.log"];
}

void LGCrashHandler(NSException *e) {
    @try {
        NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
        NSString *ver = STR(info[@"CFBundleShortVersionString"]);
        NSString *build = STR(info[@"CFBundleVersion"]);
        NSString *text = [NSString stringWithFormat:
                          @"时间：%@\n异常：%@\n原因：%@\n版本：%@ (%@)\n系统：%@ %@\n\n调用栈：\n%@",
                          [NSDate date], e.name ?: @"Unknown", e.reason ?: @"-",
                          ver, build, [[UIDevice currentDevice] systemName],
                          [[UIDevice currentDevice] systemVersion],
                          [[e callStackSymbols] componentsJoinedByString:@"\n"]];
        [text writeToFile:LGCrashLogPath() atomically:YES encoding:NSUTF8StringEncoding error:NULL];
    } @catch (NSException *ignored) {}
}


@implementation LGCrashLogViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.55];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat cardW = w - 40;
    CGFloat cardH = MIN(560, h - 120);

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(20, (h - cardH) / 2, cardW, cardH)];
    card.backgroundColor = M3Surface();
    card.layer.cornerRadius = 24;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.shadowColor = [UIColor blackColor].CGColor;
    card.layer.shadowOpacity = 0.28;
    card.layer.shadowRadius = 28;
    card.layer.shadowOffset = CGSizeMake(0, 14);
    [self.view addSubview:card];

    UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(22, 22, 34, 34)];
    icon.image = [UIImage systemImageNamed:@"exclamationmark.triangle.fill"];
    icon.tintColor = [UIColor systemRedColor];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    [card addSubview:icon];

    UILabel *title = LBL(CGRectMake(66, 20, cardW - 88, 24), @"上次崩溃了", 19, UIFontWeightBold, M3OnSurface());
    [card addSubview:title];
    UILabel *sub = LBL(CGRectMake(66, 44, cardW - 88, 18), @"日志留在本机，复制发给我就能定位", 12, UIFontWeightRegular, M3Variant());
    [card addSubview:sub];

    UIButton *closeTop = [UIButton buttonWithType:UIButtonTypeSystem];
    closeTop.frame = CGRectMake(cardW - 46, 18, 30, 30);
    [closeTop setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    closeTop.tintColor = M3Variant();
    [closeTop addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:closeTop];

    CGFloat textY = 78;
    CGFloat btnH = 48;
    UITextView *tv = [[UITextView alloc] initWithFrame:CGRectMake(18, textY, cardW - 36, cardH - textY - btnH - 34)];
    tv.text = self.logText ?: @"";
    tv.editable = NO;
    tv.selectable = YES;
    tv.backgroundColor = M3High();
    tv.textColor = M3OnSurface();
    tv.font = [UIFont fontWithName:@"Menlo" size:11.0] ?: [UIFont systemFontOfSize:11];
    tv.layer.cornerRadius = 12;
    tv.layer.cornerCurve = kCACornerCurveContinuous;
    tv.textContainerInset = UIEdgeInsetsMake(10, 10, 10, 10);
    [card addSubview:tv];

    CGFloat by = cardH - btnH - 18;
    UIButton *copy = [UIButton buttonWithType:UIButtonTypeSystem];
    copy.frame = CGRectMake(18, by, (cardW - 46) / 2, btnH);
    copy.backgroundColor = M3Primary();
    copy.layer.cornerRadius = 16;
    copy.layer.cornerCurve = kCACornerCurveContinuous;
    [copy setTitle:@"复制日志" forState:UIControlStateNormal];
    [copy setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    copy.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [copy addTarget:self action:@selector(copyTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:copy];

    UIButton *ok = [UIButton buttonWithType:UIButtonTypeSystem];
    ok.frame = CGRectMake(28 + (cardW - 46) / 2, by, (cardW - 46) / 2, btnH);
    ok.backgroundColor = M3High();
    ok.layer.cornerRadius = 16;
    ok.layer.cornerCurve = kCACornerCurveContinuous;
    [ok setTitle:@"知道了" forState:UIControlStateNormal];
    [ok setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    ok.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [ok addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:ok];
}

- (void)copyTapped {
    [UIPasteboard generalPasteboard].string = self.logText ?: @"";
    LGToast(@"日志已复制");
}

- (void)closeTapped {
    [[NSFileManager defaultManager] removeItemAtPath:LGCrashLogPath() error:NULL];
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
