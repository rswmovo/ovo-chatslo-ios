#import <UIKit/UIKit.h>

#pragma mark - 自动更新（GitHub Release）

static NSString *LGAppVersion(void) {
    NSString *v = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    return v.length ? v : @"1.0";
}

static BOOL LGVersionNewer(NSString *remote, NSString *local) {
    if (!remote.length) { return NO; }
    NSArray *a = [remote componentsSeparatedByString:@"."];
    NSArray *b = [(local.length ? local : @"0") componentsSeparatedByString:@"."];
    NSUInteger n = MAX(a.count, b.count);
    for (NSUInteger i = 0; i < n; i++) {
        NSInteger x = i < a.count ? [a[i] integerValue] : 0;
        NSInteger y = i < b.count ? [b[i] integerValue] : 0;
        if (x != y) { return x > y; }
    }
    return NO;
}

static UIViewController *LGUpdateTopController(void) {
    UIWindow *window = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w.isKeyWindow) { window = w; break; }
    }
    if (!window) { window = [UIApplication sharedApplication].windows.firstObject; }
    UIViewController *top = window.rootViewController;
    while (top) {
        if (top.presentedViewController) { top = top.presentedViewController; }
        else if ([top isKindOfClass:[UINavigationController class]]) { top = ((UINavigationController *)top).topViewController; }
        else if ([top isKindOfClass:[UITabBarController class]]) { top = ((UITabBarController *)top).selectedViewController; }
        else { break; }
    }
    return top;
}

static void LGUpdateCheck(void (^done)(NSString *tag, NSString *ipa, NSString *page, NSString *error)) {
    NSURL *url = [NSURL URLWithString:@"https://api.github.com/repos/rswmovo/ovo-chatslo-ios/releases/latest"];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    [req setTimeoutInterval:15];
    [req setValue:[NSString stringWithFormat:@"ovo-chatslo-ios/%@", LGAppVersion()] forHTTPHeaderField:@"User-Agent"];
    [req setValue:@"application/vnd.github+json" forHTTPHeaderField:@"Accept"];
    [[[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        if (err) { if (done) { done(nil, nil, nil, err.localizedDescription ?: @"网络错误"); } return; }
        NSInteger code = [(NSHTTPURLResponse *)resp statusCode];
        if (code != 200) { if (done) { done(nil, nil, nil, [NSString stringWithFormat:@"服务器返回 %ld", (long)code]); } return; }
        NSDictionary *json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        if (![json isKindOfClass:[NSDictionary class]]) { if (done) { done(nil, nil, nil, @"数据解析失败"); } return; }
        NSString *tag = STR(json[@"tag_name"]);
        if ([tag hasPrefix:@"v"] || [tag hasPrefix:@"V"]) { tag = [tag substringFromIndex:1]; }
        NSString *ipa = @"";
        for (NSDictionary *asset in json[@"assets"]) {
            if (![asset isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *name = [STR(asset[@"name"]) lowercaseString];
            if ([name hasSuffix:@".ipa"]) { ipa = STR(asset[@"browser_download_url"]); break; }
        }
        if (done) { done(tag, ipa, STR(json[@"html_url"]), nil); }
    }] resume];
}

static void LGUpdateAutoCheck(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults objectForKey:@"lg.autoUpdate"] && ![defaults boolForKey:@"lg.autoUpdate"]) { return; }
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (now - [defaults doubleForKey:@"lg.autoUpdateAt"] < 6 * 3600) { return; }
    [defaults setDouble:now forKey:@"lg.autoUpdateAt"];
    [defaults synchronize];
    LGUpdateCheck(^(NSString *tag, NSString *ipa, NSString *page, NSString *error) {
        if (error.length || !LGVersionNewer(tag, LGAppVersion())) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *target = ipa.length ? ipa : page;
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"发现新版本 %@", tag]
                                                                           message:@"已发布新版本，前往 GitHub 下载安装。"
                                                                    preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"稍后" style:UIAlertActionStyleCancel handler:nil]];
            [alert addAction:[UIAlertAction actionWithTitle:@"去下载" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                if (target.length) { [[UIApplication sharedApplication] openURL:[NSURL URLWithString:target] options:@{} completionHandler:nil]; }
            }]];
            UIViewController *top = LGUpdateTopController();
            if (top && !top.presentedViewController) { [top presentViewController:alert animated:YES completion:nil]; }
        });
    });
}

@interface LGUpdateViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSString *status;
@end

@implementation LGUpdateViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"自动更新");
    CGFloat w = self.view.bounds.size.width;
    self.status = [NSString stringWithFormat:@"当前版本 %@", LGAppVersion()];
    [self.view addSubview:LBL(CGRectMake(16, 108, w - 32, 34), self.status, 12, UIFontWeightRegular, M3Variant())];
    self.table = LGAddTable(self, self, CGRectMake(0, 152, w, self.view.bounds.size.height - 152));
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"更新设置" : @"版本";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : 2;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"upd"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"upd"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    if (indexPath.section == 0) {
        cell.textLabel.text = @"自动检查更新";
        cell.detailTextLabel.text = @"启动时自动检测，发现新版本提示下载";
        UISwitch *sw = [[UISwitch alloc] init];
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        sw.on = [defaults objectForKey:@"lg.autoUpdate"] ? [defaults boolForKey:@"lg.autoUpdate"] : YES;
        sw.onTintColor = M3Primary();
        [sw addTarget:self action:@selector(autoChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    } else if (indexPath.row == 0) {
        cell.textLabel.text = @"立即检查";
        cell.detailTextLabel.text = self.status;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    } else {
        cell.textLabel.text = @"更新源";
        cell.detailTextLabel.text = @"github.com/rswmovo/ovo-chatslo-ios";
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    return cell;
}

- (void)autoChanged:(UISwitch *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:sender.on forKey:@"lg.autoUpdate"];
    [defaults synchronize];
    LGToast(sender.on ? @"已开启自动更新" : @"已关闭自动更新");
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1 && indexPath.row == 1) {
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:@"https://github.com/rswmovo/ovo-chatslo-ios/releases"]
                                           options:@{} completionHandler:nil];
        return;
    }
    if (indexPath.section == 1 && indexPath.row == 0) {
        self.status = @"正在检查…";
        [tableView reloadData];
        LGUpdateCheck(^(NSString *tag, NSString *ipa, NSString *page, NSString *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error.length) {
                    self.status = [NSString stringWithFormat:@"检查失败：%@", error];
                    [self.table reloadData];
                    LGToast(@"检查失败，请检查网络");
                    return;
                }
                if (!LGVersionNewer(tag, LGAppVersion())) {
                    self.status = [NSString stringWithFormat:@"已是最新版本 %@", LGAppVersion()];
                    [self.table reloadData];
                    LGToast(@"已是最新版本");
                    return;
                }
                self.status = [NSString stringWithFormat:@"发现新版本 %@", tag];
                [self.table reloadData];
                NSString *target = ipa.length ? ipa : page;
                UIAlertController *alert = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"新版本 %@", tag]
                                                                               message:@"是否前往下载安装包？"
                                                                        preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
                [alert addAction:[UIAlertAction actionWithTitle:@"去下载" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                    if (target.length) { [[UIApplication sharedApplication] openURL:[NSURL URLWithString:target] options:@{} completionHandler:nil]; }
                }]];
                [self presentViewController:alert animated:YES completion:nil];
            });
        });
    }
}

@end
