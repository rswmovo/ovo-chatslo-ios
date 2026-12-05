#import "AppDelegate.h"

@implementation AppDelegate

- (UIInterfaceOrientationMask)application:(UIApplication *)application supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    return gForceLandscape ? UIInterfaceOrientationMaskLandscape : UIInterfaceOrientationMaskPortrait;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback
                                    withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    LGFontRegisterAll();
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    center.delegate = self;
    [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge)
                          completionHandler:^(BOOL granted, NSError *error) {
        if (granted) { dispatch_async(dispatch_get_main_queue(), ^{ [[UIApplication sharedApplication] registerForRemoteNotifications]; }); }
    }];
    if (LGDynamicColor()) { LGRefreshSeedFromAvatar(); }
    if (LGMatIconsEnabled()) { LGMaterialIconsRegister(); }
    Method appear = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
    if (appear) {
        gOrigViewDidAppear = method_getImplementation(appear);
        method_setImplementation(appear, (IMP)LGViewDidAppearHook);
    }
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    NSInteger theme = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.theme"];
    self.window.overrideUserInterfaceStyle = (theme == 1) ? UIUserInterfaceStyleLight
                                        : (theme == 2) ? UIUserInterfaceStyleDark : UIUserInterfaceStyleUnspecified;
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
        
        weakSelf.window.rootViewController = [[MainTabController alloc] init];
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
    if (!LGLegalAgreed()) { [self showLegalGate]; }
    [LGAPI get:@"/health" completion:^(NSDictionary *json, NSError *error) { }];
    return YES;
}

- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey,id> *)options {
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
            UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
            [window.rootViewController presentViewController:alert animated:YES completion:nil];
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

- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notification
       withCompletionHandler:(void (^)(UNNotificationPresentationOptions options))completionHandler {
    completionHandler(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionSound | UNNotificationPresentationOptionBadge);
}

@end
