#import "LGUmbrella.h"

/* 文件级辅助函数（原在类体内） */
UIViewController *LGTopVisibleController(void) {
    UIWindow *key = nil;
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        if (w.isKeyWindow) { key = w; break; }
    }
    if (!key) {
        for (UIWindow *w in UIApplication.sharedApplication.windows) {
            if (w.rootViewController) { key = w; break; }
        }
    }
    UIViewController *vc = key.rootViewController;
    if ([vc isKindOfClass:UITabBarController.class]) {
        vc = [(UITabBarController *)vc selectedViewController] ?: vc;
    }
    while (vc.presentedViewController) {
        vc = vc.presentedViewController;
    }
    return vc;
}

@implementation AppDelegate

- (UIInterfaceOrientationMask)application:(UIApplication *)application supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    /* 允许竖屏兜底，避免 present 只支持横屏的页面时没有共同方向而崩溃 */
    return gForceLandscape ? (UIInterfaceOrientationMaskLandscape | UIInterfaceOrientationMaskPortrait)
                           : UIInterfaceOrientationMaskPortrait;
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"lg.privacyBlur"]) {
        LGPrivacyBlurSet(YES);
    }
    if (LGAppLockOn()) { gLockUnlocked = NO; gLockArmed = YES; gLockShowing = NO; }
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    LGPrivacyBlurSet(NO);
    if (!LGLegalAgreed()) { return; }
    if (gLockArmed) { gLockArmed = NO; }
    LGAppLockPresentIfNeeded();
}

- (void)application:(UIApplication *)application performActionForShortcutItem:(UIApplicationShortcutItem *)shortcutItem
 completionHandler:(void (^)(BOOL))completionHandler {
    NSString *type = shortcutItem.type;
    UIViewController *root = self.window.rootViewController;
    if ([root isKindOfClass:[MainTabController class]]) {
        MainTabController *tab = (MainTabController *)root;
        if ([type hasSuffix:@".ai"]) { [tab switchTo:2]; }
        else { [tab switchTo:0]; }
        completionHandler(YES);
        return;
    }
    completionHandler(NO);
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    NSURL *launchURL = launchOptions[UIApplicationLaunchOptionsURLKey];
    if (launchURL.isFileURL) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self handleSharedFileURL:launchURL];
        });
    }
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback
                                    withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    LGFontRegisterAll();
    /* 给桌面小组件准备数据（没有 App Group 权限时自己跳过） */
    [LGWigetBridge start];
    /* 签名时勾了液态玻璃才铺玻璃外观，普通签名保持原样 */
    LGLiquidGlassInstall();
    LGKawaiiPrepare();
    if (LGKawaiiOn()) {
        [UIView appearance].tintColor = LGKawaiiColor(3);
        [UISwitch appearance].onTintColor = LGKawaiiColor(3);
        [UISlider appearance].minimumTrackTintColor = LGKawaiiColor(3);
        [UISegmentedControl appearance].selectedSegmentTintColor = LGKawaiiColor(4);
        [UIActivityIndicatorView appearance].color = LGKawaiiColor(3);
        [UITableView appearance].separatorColor = [[UIColor colorWithRed:0.85 green:0.79 blue:0.76 alpha:1] colorWithAlphaComponent:0.55];
        [UINavigationBar appearance].tintColor = LGKawaiiColor(3);
    }
    if (LGConceptUIEnabled()) {
        /* 概念版：把系统控件的强调色一起染成霓虹，别留系统绿和系统蓝 */
        [UIView appearance].tintColor = M3Primary();
        [UISwitch appearance].onTintColor = M3Primary();
        [UISwitch appearance].thumbTintColor = [UIColor whiteColor];
        [UISlider appearance].minimumTrackTintColor = M3Primary();
        [UISegmentedControl appearance].selectedSegmentTintColor = [M3Primary() colorWithAlphaComponent:0.42];
        [UIActivityIndicatorView appearance].color = M3Primary();
        [UITableView appearance].separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
        [UIToolbar appearance].barTintColor = M3Container();
        [UINavigationBar appearance].tintColor = M3Primary();
    }
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    center.delegate = self;
    UNTextInputNotificationAction *replyAction = [UNTextInputNotificationAction
        actionWithIdentifier:@"OVO_REPLY"
                       title:@"回复"
                     options:UNNotificationActionOptionAuthenticationRequired
        textInputButtonTitle:@"发送"
        textInputPlaceholder:@"输入回复…"];
    UNNotificationCategory *msgCategory = [UNNotificationCategory categoryWithIdentifier:@"OVO_MSG"
                                                                               actions:@[replyAction]
                                                                     intentIdentifiers:@[]
                                                                               options:UNNotificationCategoryOptionNone];
    [center setNotificationCategories:[NSSet setWithObject:msgCategory]];
    [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge)
                          completionHandler:^(BOOL granted, NSError *error) {
        if (granted) { LGToast(@"通知已开启"); }
    }];
    LGChallengePreflight();
    if (LGDynamicColor()) { LGRefreshSeedFromAvatar(); }
    if (LGMatIconsEnabled()) { LGMaterialIconsRegister(); }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        LGUpdateAutoCheck();
    });
    Method appear = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
    if (appear) {
        gOrigViewDidAppear = method_getImplementation(appear);
        method_setImplementation(appear, (IMP)LGViewDidAppearHook);
    }
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    NSInteger theme = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.theme"];
    self.window.overrideUserInterfaceStyle = (theme == 2) ? UIUserInterfaceStyleDark
                                        : (theme == 1 ? UIUserInterfaceStyleLight : UIUserInterfaceStyleUnspecified);
    if (LGKawaiiOn()) {
        self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
        self.window.backgroundColor = LGKawaiiColor(0);
    }
    if (LGConceptUIEnabled()) {
        /* 概念版永远是深色：状态栏白字、系统控件深色，跟设置里的浅色选择无关 */
        self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        self.window.backgroundColor = [UIColor colorWithRed:0.024 green:0.016 blue:0.047 alpha:1.0];
    }
    self.window.semanticContentAttribute = [LGLanguage() isEqualToString:@"ar"]
        ? UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
    SplashViewController *splash = [[SplashViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    splash.onReady = ^{
        BOOL logged = [LGSession token].length > 0;
        if (!logged) {
            weakSelf.window.rootViewController = [[AccountViewController alloc] init];
            return;
        }
        if ([[NSUserDefaults standardUserDefaults] boolForKey:@"lg.pendingOnboarding"]) {
            OnboardingViewController *onboarding = [[OnboardingViewController alloc] initWithUser:[LGSession user]];
            onboarding.onFinished = ^(BOOL completed) {
                weakSelf.window.rootViewController = [[MainTabController alloc] init];
                [weakSelf performSelector:@selector(showAnnouncementIfNeeded) withObject:nil afterDelay:1.0];
            };
            weakSelf.window.rootViewController = onboarding;
            return;
        }
        /* 关键：不再等 /profile 返回才进主界面，先渲染，登录态在后台静默校验（启动快 0.5s+） */
        weakSelf.window.rootViewController = [[MainTabController alloc] init];
        LGWarmupSocial();
        [weakSelf performSelector:@selector(showAnnouncementIfNeeded) withObject:nil afterDelay:1.0];

        NSString *uid = STR([LGSession user][@"id"]);
        if (!uid.length) { return; }
        [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
            if (!error) { return; }
            NSString *reason = error.localizedDescription ?: @"";
            if ([reason rangeOfString:@"401"].location == NSNotFound &&
                [reason rangeOfString:@"403"].location == NSNotFound) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (![weakSelf.window.rootViewController isKindOfClass:[MainTabController class]]) { return; }
                [LGSession clear];
                weakSelf.window.rootViewController = [[AccountViewController alloc] init];
            });
        }];
    };
    self.window.rootViewController = splash;
    [self.window makeKeyAndVisible];
    gLockUnlocked = !LGAppLockOn();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        LGAppLockPresentIfNeeded();
    });
    if (!LGLegalAgreed()) { [self showLegalGate]; }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self showCrashLogIfNeeded];
    });
    [LGAPI get:@"/health" completion:^(NSDictionary *json, NSError *error) { }];
    return YES;
}

- (void)showCrashLogIfNeeded {
    static BOOL shown = NO;
    if (shown) { return; }
    NSString *text = [NSString stringWithContentsOfFile:LGCrashLogPath() encoding:NSUTF8StringEncoding error:NULL];
    if (!text.length) { return; }
    UIViewController *root = self.window.rootViewController;
    if (!root || root.presentedViewController) { return; }
    shown = YES;
    LGCrashLogViewController *page = [[LGCrashLogViewController alloc] init];
    page.logText = text;
    page.modalPresentationStyle = UIModalPresentationOverFullScreen;
    page.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    [root presentViewController:page animated:YES completion:nil];
}

- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey,id> *)options {
    if (url.isFileURL) { [self handleSharedFileURL:url]; return YES; }
    if (![[url.scheme lowercaseString] isEqualToString:@"ovo-chatslo"]) { return NO; }
    if (![[url.host lowercaseString] isEqualToString:@"auth"]) { return NO; }
    NSString *callback = @"ovotoolbox";
    NSString *state = @"";
    NSURLComponents *comp = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    for (NSURLQueryItem *item in comp.queryItems) {
        if ([item.name isEqualToString:@"callback"] && item.value.length) {
            NSString *safe = [[item.value lowercaseString] stringByTrimmingCharactersInSet:
                              [[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789"] invertedSet]];
            if (safe.length) { callback = safe; }
        }
        if ([item.name isEqualToString:@"state"]) { state = item.value ?: @""; }
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self presentToolboxAuthForCallback:callback state:state attempts:0];
    });
    return YES;
}

- (void)handleSharedFileURL:(NSURL *)url {
    NSData *data = [NSData dataWithContentsOfURL:url];
    UIImage *image = data.length ? [UIImage imageWithData:data] : nil;
    if (!image) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            LGToast(@"这个文件不是图片，无法分享");
        });
        return;
    }
    /* 等主界面就绪再弹分享页 */
    [self presentSharePageWithImage:image attempts:0];
}

- (void)presentSharePageWithImage:(UIImage *)image attempts:(NSInteger)attempts {
    UIWindow *window = self.window;
    if (!window || !window.isKeyWindow) {
        for (UIWindow *w in UIApplication.sharedApplication.windows) { if (w.isKeyWindow) { window = w; break; } }
    }
    UIViewController *root = window.rootViewController;
    if ((!root || [root isKindOfClass:NSClassFromString(@"SplashViewController")]) && attempts < 25) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self presentSharePageWithImage:image attempts:attempts + 1];
        });
        return;
    }
    if (!root) { return; }

    LGShareToFriendViewController *page = [[LGShareToFriendViewController alloc] init];
    page.image = image;
    if ([root isKindOfClass:[MainTabController class]]) {
        MainTabController *tab = (MainTabController *)root;
        [tab switchTo:0];
        [tab.chatNav pushViewController:page animated:YES];
        return;
    }
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [LGUpdateTopController() presentViewController:nav animated:YES completion:nil];
}

- (void)showLegalGate {
    if (self.legalWindow) { return; }
    UIWindow *win = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    win.windowLevel = UIWindowLevelAlert + 1;
    win.backgroundColor = M3Surface();
    LGLegalViewController *page = [[LGLegalViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onAgree = ^{
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kLGLegalAgreedKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [weakSelf closeLegalGate];
    };
    page.onDecline = ^{ [weakSelf closeLegalGate]; exit(0); };
    win.rootViewController = page;
    win.hidden = NO;
    self.legalWindow = win;
}

- (void)closeLegalGate {
    self.legalWindow.hidden = YES;
    self.legalWindow = nil;
}

- (UIViewController *)lgTopViewController {
    UIWindow *win = self.window;
    if (!win || !win.isKeyWindow) {
        for (UIWindow *w in UIApplication.sharedApplication.windows) { if (w.isKeyWindow) { win = w; break; } }
    }
    UIViewController *top = win.rootViewController;
    while (top.presentedViewController) { top = top.presentedViewController; }
    return top;
}

- (void)presentToolboxAuthForCallback:(NSString *)callback state:(NSString *)state attempts:(NSInteger)attempts {
    UIViewController *top = [self lgTopViewController];
    if ((!top || [top isKindOfClass:NSClassFromString(@"SplashViewController")]) && attempts < 20) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self presentToolboxAuthForCallback:callback state:state attempts:attempts + 1];
        });
        return;
    }
    if (!top) { return; }
    BOOL guest = LGIsGuest() || ![LGSession token].length;
    NSDictionary *user = [LGSession user];
    NSString *name = guest ? @"游客" : (STR(user[@"name"]).length ? STR(user[@"name"]) : @"当前账号");
    NSString *avatar = guest ? @"" : AbsoluteURL(STR(user[@"avatar"]));
    ToolboxAuthViewController *page = [[ToolboxAuthViewController alloc] init];
    page.userName = name;
    page.avatarURL = avatar;
    page.guest = guest;
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    page.onDecision = ^(BOOL allow) {
        if (allow) { [weakSelf finishToolboxAuthCallback:callback state:state]; }
        else { [weakSelf cancelToolboxAuthCallback:callback state:state]; }
    };
    [top presentViewController:page animated:YES completion:nil];
}

- (NSString *)lgEncode:(NSString *)value {
    return [value stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]] ?: @"";
}

- (void)finishToolboxAuthCallback:(NSString *)callback state:(NSString *)state {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"lg.toolbox.authorized"];
    BOOL guest = LGIsGuest() || ![LGSession token].length;
    NSDictionary *user = [LGSession user];
    NSString *uid = guest ? @"0" : STR(user[@"id"]);
    NSString *name = guest ? @"游客" : STR(user[@"name"]);
    NSString *avatar = guest ? @"" : AbsoluteURL(STR(user[@"avatar"]));
    [self openToolboxCallback:callback state:state name:name uid:uid avatar:avatar guest:guest];
    if (!guest && uid.length) {
        [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
            NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            NSString *fresh = row ? AbsoluteURL(STR(row[@"avatar"])) : @"";
            NSString *freshName = row ? STR(row[@"name"]) : @"";
            if (!fresh.length || [fresh isEqualToString:avatar]) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                [self openToolboxCallback:callback state:state
                                      name:(freshName.length ? freshName : name) uid:uid avatar:fresh guest:NO];
            });
        }];
    }
}

- (void)cancelToolboxAuthCallback:(NSString *)callback state:(NSString *)state {
    NSURLComponents *cb = [[NSURLComponents alloc] init];
    cb.scheme = callback;
    cb.host = @"auth";
    cb.queryItems = @[
        [NSURLQueryItem queryItemWithName:@"cancel" value:@"1"],
        [NSURLQueryItem queryItemWithName:@"state" value:state ?: @""]
    ];
    if (cb.URL) { [[UIApplication sharedApplication] openURL:cb.URL options:@{} completionHandler:nil]; }
}

- (void)openToolboxCallback:(NSString *)callback state:(NSString *)state name:(NSString *)name uid:(NSString *)uid avatar:(NSString *)avatar guest:(BOOL)guest {
    NSURLComponents *cb = [[NSURLComponents alloc] init];
    cb.scheme = callback;
    cb.host = @"auth";
    cb.queryItems = @[
        [NSURLQueryItem queryItemWithName:@"name" value:name ?: @""],
        [NSURLQueryItem queryItemWithName:@"avatar" value:avatar ?: @""],
        [NSURLQueryItem queryItemWithName:@"uid" value:uid ?: @""],
        [NSURLQueryItem queryItemWithName:@"guest" value:(guest ? @"1" : @"0")],
        [NSURLQueryItem queryItemWithName:@"state" value:state ?: @""]
    ];
    NSURL *url = cb.URL;
    if (!url) { return; }
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

/* 当前最顶层可见控制器，避免对无宿主/正在过渡的控制器 present 导致崩溃 */

- (void)showAnnouncementIfNeeded {
    [LGAPI get:@"/announcement" completion:^(NSDictionary *json, NSError *error) {
        if (error) { return; }
        NSDictionary *notice = [json[@"notice"] isKindOfClass:[NSDictionary class]] ? json[@"notice"] : nil;
        NSString *text = STR(notice[@"text"]);
        if (!text.length) { text = STR(json[@"text"]); }
        if (!text.length) { return; }
        NSInteger ver = [notice[@"ver"] integerValue];
        BOOL force = [notice[@"force"] boolValue];
        NSString *seenKey = [NSString stringWithFormat:@"lg.ann.seen.%ld", (long)ver];
        BOOL seen = [[NSUserDefaults standardUserDefaults] boolForKey:seenKey];
        if (seen && !force) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"公告" message:text
                                                                            preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
            if (!force) {
                [alert addAction:[UIAlertAction actionWithTitle:@"不再提示" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
                    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:seenKey];
                }]];
            }
            /* 启动瞬间窗口可能还在过渡、或已弹着别的弹窗；直接取 firstObject 会崩，这里取最顶层可见控制器 */
            UIViewController *top = LGTopVisibleController();
            if (!top || !top.view.window || top.isBeingPresented || top.isBeingDismissed) { return; }
            if (top.presentedViewController) { return; }
            [top presentViewController:alert animated:YES completion:nil];
        });
    }];
}

- (void)application:(UIApplication *)application didRegisterForRemoteNotificationsWithDeviceToken:(NSData *)deviceToken {
    NSMutableString *hex = [NSMutableString string];
    const unsigned char *bytes = deviceToken.bytes;
    for (NSUInteger i = 0; i < deviceToken.length; i++) { [hex appendFormat:@"%02x", bytes[i]]; }
    [[NSUserDefaults standardUserDefaults] setObject:hex forKey:@"lg.push.token"];
    if ([LGSession token].length) {
        [LGAPI post:@"/push_register" body:@{@"token": hex, @"platform": @"ios"} completion:^(NSDictionary *json, NSError *error) { }];
    }
}

- (void)application:(UIApplication *)application didFailToRegisterForRemoteNotificationsWithError:(NSError *)error {
    NSLog(@"APNs register failed: %@", error);
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
didReceiveNotificationResponse:(UNNotificationResponse *)response
         withCompletionHandler:(void (^)(void))completionHandler {
    NSString *convKey = STR(response.notification.request.content.userInfo[@"convKey"]);
    if ([response.actionIdentifier isEqualToString:@"OVO_REPLY"] && [response isKindOfClass:[UNTextInputNotificationResponse class]]) {
        NSString *text = [((UNTextInputNotificationResponse *)response).userText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (text.length && convKey.length) {
            BOOL group = [convKey hasPrefix:@"g:"];
            NSInteger ident = [[convKey substringFromIndex:2] integerValue];
            NSMutableDictionary *body = [NSMutableDictionary dictionary];
            body[@"content"] = text;
            body[@"type"] = @"text";
            if (group) { body[@"gid"] = @(ident); } else { body[@"to"] = @(ident); }
            [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"通知回复发送失败"); }
                });
            }];
            [[UNUserNotificationCenter currentNotificationCenter] removeDeliveredNotificationsWithIdentifiers:@[convKey]];
        }
        completionHandler();
        return;
    }
    completionHandler();
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notification
       withCompletionHandler:(void (^)(UNNotificationPresentationOptions options))completionHandler {
    completionHandler(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionSound | UNNotificationPresentationOptionBadge);
}

@end
