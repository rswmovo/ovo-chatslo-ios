#import "LGUmbrella.h"

#pragma mark - 字体（上传 / 全局切换）

NSString *LGSelectedFont(void) { return [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.fontName"] ?: @""; }

void LGFontRegisterAll(void) {
    NSArray *files = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFiles"] ?: @[];
    for (NSString *path in files) {
        if (![[NSFileManager defaultManager] fileExistsAtPath:path]) { continue; }
        CTFontManagerRegisterFontsForURL((__bridge CFURLRef)[NSURL fileURLWithPath:path], kCTFontManagerScopeProcess, NULL);
    }
}

NSString *LGResolveFontName(NSString *family) {
    if (!family.length) { return @""; }
    if ([UIFont fontWithName:family size:12]) { return family; }
    for (NSString *name in [UIFont fontNamesForFamilyName:family]) {
        if ([UIFont fontWithName:name size:12]) { return name; }
    }
    return @"";
}

UIFont *LGStyledFont(UIFont *base) {
    if (!base) { return base; }
    /* 3.0.8 起字体固定：全 App 强制站酷快乐体 */
    UIFont *forced = LGKawaiiFont(base.pointSize, base.fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold ? UIFontWeightBold : UIFontWeightRegular);
    if (forced) { return forced; }
    NSString *family = LGSelectedFont();
    /* 内置字体：不受皮肤默认字体影响，选了就一定生效 */
    if ([family isEqualToString:@"__system__"]) { return base; }
    if ([family isEqualToString:@"__sticker__"]) {
        UIFont *sticker = LGKawaiiFont(base.pointSize, base.fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold ? UIFontWeightBold : UIFontWeightRegular);
        return sticker ?: base;
    }
    if ([family isEqualToString:@"__rounded__"]) {
        UIFontDescriptor *rounded = [base.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
        UIFont *font = rounded ? [UIFont fontWithDescriptor:rounded size:base.pointSize] : nil;
        return font ?: base;
    }
    if (!family.length) {
        /* 吉伊卡哇版：优先用打进去的贴纸字体，缺字或无字体时回落圆体 */
        if (LGKawaiiOn()) {
            UIFont *sticker = LGKawaiiFont(base.pointSize, base.fontDescriptor.symbolicTraits & UIFontDescriptorTraitBold ? UIFontWeightBold : UIFontWeightRegular);
            if (sticker) { return sticker; }
        }
        /* 概念版：没上传自定义字体时，整套界面换圆体（拉丁与数字变圆，中文随系统） */
        if (!LGConceptUIEnabled() && !LGKawaiiOn()) { return base; }
        UIFontDescriptor *rounded = [base.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
        UIFont *font = rounded ? [UIFont fontWithDescriptor:rounded size:base.pointSize] : nil;
        return font ?: base;
    }
    NSString *resolved = LGResolveFontName(family);
    if (!resolved.length) { return base; }
    return [UIFont fontWithName:resolved size:base.pointSize] ?: base;
}

void LGApplyFontToView(UIView *view) {
    /* 字体已固定，每次都要铺 */
    if ([view isKindOfClass:[UILabel class]]) { ((UILabel *)view).font = LGStyledFont(((UILabel *)view).font); }
    else if ([view isKindOfClass:[UITextField class]]) { ((UITextField *)view).font = LGStyledFont(((UITextField *)view).font); }
    else if ([view isKindOfClass:[UITextView class]]) { ((UITextView *)view).font = LGStyledFont(((UITextView *)view).font); }
    else if ([view isKindOfClass:[UIButton class]]) { ((UIButton *)view).titleLabel.font = LGStyledFont(((UIButton *)view).titleLabel.font); }
    for (UIView *sub in view.subviews) { LGApplyFontToView(sub); }
}

void LGViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated) {
    ((void (*)(id, SEL, BOOL))gOrigViewDidAppear)(self, _cmd, animated);
    LGApplyFontToView(self.view);
}

@implementation FontSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"更换字体");
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 104, w - 32, 40),
                              @"上传 .ttf / .otf 字体文件后即可全 App 切换；随时可恢复系统字体。",
                              12, UIFontWeightRegular, M3Variant())];
    self.preview = LBL(CGRectMake(16, 148, w - 32, 44), @"预览：Luma 聊天 字体效果 0123 ABCabc",
                       20, UIFontWeightRegular, M3OnSurface());
    self.preview.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.preview];
    self.table = LGAddTable(self, self, CGRectMake(0, 200, w, self.view.bounds.size.height - 200));
    self.table.rowHeight = 56;
    [self.view addSubview:FILLED(CGRectMake(16, self.view.bounds.size.height - 62, (w - 44) / 2, 46), @"上传字体", self, @selector(uploadTapped))];
    [self.view addSubview:BTN(CGRectMake(36 + (w - 44) / 2, self.view.bounds.size.height - 62, (w - 44) / 2, 46), @"恢复系统字体", self, @selector(resetTapped))];
    [self reloadFonts];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)reloadFonts {
    NSArray *installed = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFamilies"] ?: @[];
    NSString *current = LGSelectedFont();
    NSMutableArray *rows = [NSMutableArray array];
    [rows addObject:@{@"title": @"系统默认", @"value": @"__system__", @"checked": @(current.length == 0 || [current isEqualToString:@"__system__"] || [current isEqualToString:@"__sticker__"] && !LGKawaiiOn())}];
    [rows addObject:@{@"title": @"站酷快乐体（贴纸字）", @"value": @"__sticker__", @"checked": @([current isEqualToString:@"__sticker__"] && LGKawaiiOn())}];
    [rows addObject:@{@"title": @"系统圆体", @"value": @"__rounded__", @"checked": @([current isEqualToString:@"__rounded__"])}];
    for (NSString *family in installed) {
        [rows addObject:@{@"title": family, @"value": family, @"checked": @([current isEqualToString:family])}];
    }
    self.fonts = rows;
    [self.table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.fonts.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"font"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"font"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSDictionary *row = self.fonts[indexPath.row];
    cell.textLabel.text = STR(row[@"title"]);
    cell.accessoryType = [row[@"checked"] boolValue] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    NSString *resolved = LGResolveFontName(STR(row[@"value"]));
    cell.textLabel.font = resolved.length ? ([UIFont fontWithName:resolved size:15] ?: [UIFont systemFontOfSize:15])
                                         : [UIFont systemFontOfSize:15];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *family = STR(self.fonts[indexPath.row][@"value"]);
    BOOL builtin = [family hasPrefix:@"__"];
    if (!builtin && family.length && !LGResolveFontName(family).length) {
        LGToast(@"这个字体没有注册成功，请重新上传字体文件");
        return;
    }
    if (family.length) { [[NSUserDefaults standardUserDefaults] setObject:family forKey:@"lg.fontName"]; }
    else { [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.fontName"]; }
    [[NSUserDefaults standardUserDefaults] synchronize];
    self.preview.font = LGStyledFont([UIFont systemFontOfSize:20]);
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        LGApplyFontToView(window);
        [window setNeedsLayout];
        [window layoutIfNeeded];
    }
    [self.table reloadData];
    LGToast(family.length ? [NSString stringWithFormat:@"已切换到 %@", family] : @"已切换字体");
}

- (void)uploadTapped {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[@"public.data"] inMode:UIDocumentPickerModeImport];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) { return; }
    NSString *ext = url.pathExtension.lowercaseString;
    if (!([ext isEqualToString:@"ttf"] || [ext isEqualToString:@"otf"] || [ext isEqualToString:@"ttc"])) {
        LGToast(@"只支持 ttf / otf / ttc 字体文件");
        return;
    }
    NSString *dir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dst = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"font-%@.%@", [[NSUUID UUID] UUIDString], ext]];
    NSError *copyError = nil;
    [[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:dst] error:&copyError];
    if (copyError) { LGToast(@"复制失败，请重试"); return; }
    NSArray *before = [UIFont familyNames];
    CFErrorRef cfError = NULL;
    BOOL ok = CTFontManagerRegisterFontsForURL((__bridge CFURLRef)[NSURL fileURLWithPath:dst], kCTFontManagerScopeProcess, &cfError);
    if (!ok) { LGToast(@"字体注册失败，文件可能损坏"); return; }
    NSMutableArray *newFamilies = [NSMutableArray array];
    for (NSString *family in [UIFont familyNames]) { if (![before containsObject:family]) { [newFamilies addObject:family]; } }
    NSMutableArray *stored = [[[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFamilies"] mutableCopy] ?: [NSMutableArray array];
    for (NSString *family in newFamilies) { if (![stored containsObject:family]) { [stored addObject:family]; } }
    [[NSUserDefaults standardUserDefaults] setObject:stored forKey:@"lg.fontFamilies"];
    NSMutableArray *files = [[[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFiles"] mutableCopy] ?: [NSMutableArray array];
    if (![files containsObject:dst]) { [files addObject:dst]; }
    [[NSUserDefaults standardUserDefaults] setObject:files forKey:@"lg.fontFiles"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self reloadFonts];
    LGToast(newFamilies.count ? [NSString stringWithFormat:@"已安装：%@", newFamilies.firstObject] : @"字体已安装");
}

@end


@implementation SpeedTestViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"网络诊断");
    self.rows = [@[
        @{@"name": @"服务器可达", @"value": @"未测试"},
        @{@"name": @"HTTP 状态", @"value": @"—"},
        @{@"name": @"平均延迟", @"value": @"—"},
        @{@"name": @"最低 / 最高", @"value": @"—"},
        @{@"name": @"抖动", @"value": @"—"},
        @{@"name": @"下载速度", @"value": @"—"},
        @{@"name": @"本次样本", @"value": @"—"}
    ] mutableCopy];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.runButton = FILLED(CGRectMake(20, h - 74 - self.view.safeAreaInsets.bottom, w - 40, 50),
                            @"开始测试", self, @selector(runTapped));
    [self.view addSubview:self.runButton];
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, h - 100 - 90 - self.view.safeAreaInsets.bottom));
    self.table.rowHeight = 60;
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rows.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"speed"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"speed"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Primary();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    NSDictionary *row = self.rows[indexPath.row];
    cell.textLabel.text = row[@"name"];
    cell.detailTextLabel.text = row[@"value"];
    return cell;
}

- (void)setValue:(NSString *)value at:(NSInteger)index {
    NSMutableDictionary *row = [self.rows[index] mutableCopy];
    row[@"value"] = value ?: @"—";
    self.rows[index] = row;
    [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:index inSection:0]]
                       withRowAnimation:UITableViewRowAnimationNone];
}

- (void)runTapped {
    if (self.running) { return; }
    self.running = YES;
    [self.runButton setTitle:@"测试中…" forState:UIControlStateNormal];
    [self setValue:@"连接中" at:0];
    [self setValue:@"—" at:1];
    [self setValue:@"测量中" at:2];
    [self setValue:@"—" at:3];
    [self setValue:@"—" at:4];
    [self setValue:@"测量中" at:5];
    [self setValue:@"—" at:6];

    NSMutableArray *samples = [NSMutableArray array];
    __weak typeof(self) weakSelf = self;
    [self pingRound:0 samples:samples finish:^(double minMs, double maxMs, double avgMs) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (avgMs <= 0) {
            [self_ setValue:@"不可达" at:0];
            [self_ setValue:@"—" at:2];
            [self_ finishTest];
            return;
        }
        [self_ setValue:[NSString stringWithFormat:@"正常（%d 次响应）", (int)samples.count] at:0];
        [self_ setValue:[NSString stringWithFormat:@"%.0f ms", avgMs] at:2];
        [self_ setValue:[NSString stringWithFormat:@"%.0f / %.0f ms", minMs, maxMs] at:3];
        double jitter = 0;
        if (samples.count > 1) {
            for (NSNumber *value in samples) { jitter += fabs([value doubleValue] - avgMs); }
            jitter /= samples.count;
        }
        [self_ setValue:[NSString stringWithFormat:@"%.0f ms", jitter] at:4];
        [self_ downloadTest];
    }];
}

- (void)pingRound:(NSInteger)round samples:(NSMutableArray *)samples finish:(void (^)(double, double, double))finish {
    if (round >= 5) {
        if (!samples.count) { finish(0, 0, 0); return; }
        double minV = [[samples valueForKeyPath:@"@min.doubleValue"] doubleValue];
        double maxV = [[samples valueForKeyPath:@"@max.doubleValue"] doubleValue];
        double avgV = [[samples valueForKeyPath:@"@avg.doubleValue"] doubleValue];
        finish(minV, maxV, avgV);
        return;
    }
    NSString *url = [kAPIBase stringByAppendingString:@"/announcement"];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL(url)]];
    request.timeoutInterval = 8;
    request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://a9dff57310a1c009a.app.workbuddy.host/" forHTTPHeaderField:@"Referer"];
    [request setValue:@"close" forHTTPHeaderField:@"Connection"];
    CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
    __weak typeof(self) weakSelf = self;
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    config.URLCache = nil;
    config.HTTPShouldUsePipelining = NO;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    NSURLSessionDataTask *task = [session dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            double cost = (CFAbsoluteTimeGetCurrent() - start) * 1000;
            typeof(self) self_ = weakSelf;
            NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]]
                ? ((NSHTTPURLResponse *)response).statusCode : 0;
            NSString *host = [(NSHTTPURLResponse *)response URL].host;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!error && status > 0) {
                    [samples addObject:@(cost)];
                    [self_ setValue:[NSString stringWithFormat:@"HTTP %ld · %@", (long)status, host.length ? host : @"a9dff57310a1c009a.app.workbuddy.host"] at:1];
                }
                [self_ pingRound:round + 1 samples:samples finish:finish];
            });
            [session finishTasksAndInvalidate];
        }];
    [task resume];
}

- (void)downloadTest {
    self.downloadBytes = 0;
    self.downloadRequests = 0;
    self.downloadStart = 0;
    [self downloadStep:0];
}

- (void)downloadStep:(NSInteger)step {
    if (step >= 12 || self.downloadBytes >= 400 * 1024 ||
        (self.downloadStart > 0 && CFAbsoluteTimeGetCurrent() - self.downloadStart > 7)) {
        [self finishDownload];
        return;
    }
    NSString *path = (step % 2 == 0) ? @"/announcement" : @"/sticker_list";
    NSString *url = [NSString stringWithFormat:@"%@%@%@cb=%ld", kAPIBase, path,
                     [path rangeOfString:@"?"].location == NSNotFound ? @"?" : @"&",
                     (long)([[NSDate date] timeIntervalSince1970] * 1000) + step];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL(url)]];
    request.timeoutInterval = 12;
    request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://a9dff57310a1c009a.app.workbuddy.host/" forHTTPHeaderField:@"Referer"];
    __weak typeof(self) weakSelf = self;
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    config.URLCache = nil;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    NSURLSessionDataTask *task = [session dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!error && data.length) {
                    if (self_.downloadStart <= 0) { self_.downloadStart = CFAbsoluteTimeGetCurrent(); }
                    self_.downloadBytes += data.length;
                    self_.downloadRequests += 1;
                    double elapsed = CFAbsoluteTimeGetCurrent() - self_.downloadStart;
                    if (elapsed > 0.15) {
                        double kbps = (self_.downloadBytes / 1024.0) / elapsed;
                        [self_ setValue:[NSString stringWithFormat:@"%.0f KB/s", kbps] at:5];
                        [self_ setValue:[NSString stringWithFormat:@"%lu 次请求 · %.0f KB · %.1f 秒",
                                      (unsigned long)self_.downloadRequests,
                                      self_.downloadBytes / 1024.0, elapsed] at:6];
                    }
                }
                [session finishTasksAndInvalidate];
                [self_ downloadStep:step + 1];
            });
        }];
    [task resume];
}

- (void)finishDownload {
    if (self.downloadBytes < 1024 || self.downloadStart <= 0) {
        [self setValue:@"未能测出（样本不足或超时）" at:5];
        [self setValue:@"0 KB" at:6];
    } else {
        double elapsed = CFAbsoluteTimeGetCurrent() - self.downloadStart;
        double kbps = (self.downloadBytes / 1024.0) / MAX(elapsed, 0.2);
        [self setValue:[NSString stringWithFormat:@"%.0f KB/s", kbps] at:5];
        NSString *note = self.downloadBytes < 60000 ? @"（站点接口较小，仅供参考）" : @"";
        [self setValue:[NSString stringWithFormat:@"%lu 次请求 · %.0f KB%@",
                      (unsigned long)self.downloadRequests, self.downloadBytes / 1024.0, note] at:6];
    }
    [self finishTest];
}

- (void)finishTest {
    self.running = NO;
    [self.runButton setTitle:@"重新测试" forState:UIControlStateNormal];
}

@end

unsigned long long LGDirectorySize(NSString *path) {
    NSFileManager *manager = [NSFileManager defaultManager];
    if (![manager fileExistsAtPath:path]) { return 0; }
    unsigned long long total = 0;
    NSDirectoryEnumerator *enumerator = [manager enumeratorAtPath:path];
    for (NSString *file in enumerator) {
        NSString *full = [path stringByAppendingPathComponent:file];
        NSDictionary *attrs = [manager attributesOfItemAtPath:full error:nil];
        if ([[attrs fileType] isEqualToString:NSFileTypeRegular]) {
            total += [attrs fileSize];
        }
    }
    return total;
}

NSString *LGSizeText(unsigned long long bytes) {
    if (bytes >= 1024ULL * 1024ULL * 1024ULL) {
        return [NSString stringWithFormat:@"%.2f GB", bytes / 1024.0 / 1024.0 / 1024.0];
    }
    if (bytes >= 1024ULL * 1024ULL) {
        return [NSString stringWithFormat:@"%.1f MB", bytes / 1024.0 / 1024.0];
    }
    if (bytes >= 1024ULL) { return [NSString stringWithFormat:@"%.0f KB", bytes / 1024.0]; }
    return [NSString stringWithFormat:@"%llu B", bytes];
}

NSString *LGChatMediaDir(void) {
    NSString *base = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
    return [base stringByAppendingPathComponent:@"LGMedia"];
}


@implementation StorageViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"相册与存储空间");
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.rows = [@[
        @{@"name": @"临时缓存", @"value": @"计算中…"},
        @{@"name": @"聊天媒体（图片/视频/语音）", @"value": @"计算中…"},
        @{@"name": @"聊天记录", @"value": @"计算中…"},
        @{@"name": @"合计占用", @"value": @"计算中…"}
    ] mutableCopy];
    /* 顶部一张总量卡：一眼看到占了多大 */
    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 104, w - 32, 108)];
    hero.backgroundColor = M3Container();
    hero.layer.cornerRadius = 24;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:hero];
    UILabel *heroCaption = LBL(CGRectMake(20, 18, w - 72, 18), @"本机占用", 12, UIFontWeightMedium, M3Variant());
    [hero addSubview:heroCaption];
    self.totalLabel = LBL(CGRectMake(20, 38, w - 72, 40), @"计算中…", 30, UIFontWeightBold, M3OnSurface());
    [hero addSubview:self.totalLabel];
    UILabel *heroTip = LBL(CGRectMake(20, 80, w - 72, 18), @"图片缓存 + 聊天媒体 + 聊天记录", 11, UIFontWeightRegular, M3Variant());
    [hero addSubview:heroTip];
    UIImageView *heroIcon = [[UIImageView alloc] initWithFrame:CGRectMake(w - 32 - 52, 28, 44, 44)];
    heroIcon.image = [UIImage systemImageNamed:@"internaldrive"];
    heroIcon.tintColor = M3Primary();
    heroIcon.contentMode = UIViewContentModeScaleAspectFit;
    [hero addSubview:heroIcon];

    self.table = LGAddTable(self, self, CGRectMake(0, 224, w, 232));
    self.table.rowHeight = 58;
    self.table.scrollEnabled = NO;
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;

    UIButton *clearCache = FILLED(CGRectMake(20, 476, w - 40, 48), @"清理缓存", self, @selector(clearCacheTapped));
    clearCache.layer.cornerRadius = 24;
    [self.view addSubview:clearCache];
    UIButton *clearChat = BTN(CGRectMake(20, 534, w - 40, 48), @"清理本地聊天记录", self, @selector(clearChatTapped));
    clearChat.backgroundColor = [UIColor colorWithRed:0.96 green:0.26 blue:0.30 alpha:1.0];
    clearChat.layer.cornerRadius = 24;
    [clearChat setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.view addSubview:clearChat];

    UILabel *foot = LBL(CGRectMake(24, 596, w - 48, 70),
                        @"清理缓存只删图片、视频、表情的临时文件，文字聊天不会丢。\n清理本地消息只清本机副本，好友和群都保留，服务器记录不受影响。",
                        11.5, UIFontWeightRegular, M3Variant());
    foot.numberOfLines = 0;
    foot.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:foot];
    (void)h;
    [self refreshSizes];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rows.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"storage"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"storage"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;

        UIView *card = [[UIView alloc] initWithFrame:CGRectZero];
        card.tag = 9901;
        card.backgroundColor = M3Container();
        card.layer.cornerRadius = 16;
        card.layer.cornerCurve = kCACornerCurveContinuous;
        [cell.contentView addSubview:card];

        UILabel *name = LBL(CGRectZero, @"", 14, UIFontWeightRegular, M3OnSurface());
        name.tag = 9902;
        [cell.contentView addSubview:name];
        UILabel *value = LBL(CGRectZero, @"", 14, UIFontWeightSemibold, M3Primary());
        value.tag = 9903;
        value.textAlignment = NSTextAlignmentRight;
        [cell.contentView addSubview:value];
    }
    UIView *card = [cell.contentView viewWithTag:9901];
    UILabel *name = (UILabel *)[cell.contentView viewWithTag:9902];
    UILabel *value = (UILabel *)[cell.contentView viewWithTag:9903];
    CGFloat w = tableView.bounds.size.width;
    card.frame = CGRectMake(16, 4, w - 32, 50);
    name.frame = CGRectMake(32, 4, w - 200, 50);
    value.frame = CGRectMake(w - 32 - 140, 4, 124, 50);
    NSDictionary *row = self.rows[indexPath.row];
    name.text = row[@"name"];
    value.text = row[@"value"];
    return cell;
}

- (void)refreshSizes {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        unsigned long long cache = LGDirectorySize(NSTemporaryDirectory());
        NSString *base = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
        cache += LGDirectorySize([base stringByAppendingPathComponent:@"com.hackemist.SDWebImageCache.default"]);
        unsigned long long media = LGDirectorySize(LGChatMediaDir());
        NSData *chatData = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.chat.convs"];
        unsigned long long db = chatData.length;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.cacheSize = cache;
            self.mediaSize = media;
            self.dbSize = db;
            [self applyRows];
        });
    });
}

- (void)applyRows {
    NSArray *values = @[LGSizeText(self.cacheSize), LGSizeText(self.mediaSize), LGSizeText(self.dbSize),
                        LGSizeText(self.cacheSize + self.mediaSize + self.dbSize)];
    NSMutableArray *fresh = [NSMutableArray array];
    for (NSInteger i = 0; i < values.count; i++) {
        NSMutableDictionary *row = [self.rows[i] mutableCopy];
        row[@"value"] = values[i];
        [fresh addObject:row];
    }
    self.rows = fresh;
    self.totalLabel.text = values.lastObject;
    [self.table reloadData];
}

- (void)clearCacheTapped {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"清理缓存"
                                                                  message:@"只删除图片、视频、表情的临时缓存，聊天记录不会受影响。清理后媒体需要重新下载。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"清理" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        /* 几百兆的目录在主线程一边删一边刷界面会卡死甚至被系统杀掉：丢到后台，删完再回主线程 */
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            NSFileManager *manager = [NSFileManager defaultManager];
            NSString *base = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
            NSString *tmp = NSTemporaryDirectory();
            NSArray *tmpFiles = [manager contentsOfDirectoryAtPath:tmp error:nil];
            for (NSString *file in tmpFiles) {
                if ([file hasPrefix:@"lg-upload"] || [file hasPrefix:@"lg_voice"] || [file hasPrefix:@"lg-avatar"]) {
                    [manager removeItemAtPath:[tmp stringByAppendingPathComponent:file] error:nil];
                }
            }
            NSString *webCache = [base stringByAppendingPathComponent:@"com.hackemist.SDWebImageCache.default"];
            [manager removeItemAtPath:webCache error:nil];
            /* 之前漏了这个大头：真正占空间的是 Caches/LGMedia，不删的话清完体积一点不变 */
            NSString *mediaDir = [base stringByAppendingPathComponent:@"LGMedia"];
            [manager removeItemAtPath:mediaDir error:nil];
            [LGMedia cancelFor:@""];
            dispatch_async(dispatch_get_main_queue(), ^{
                LGToast(@"缓存已清理");
                [self refreshSizes];
            });
        });
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)clearChatTapped {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"清理本地聊天记录"
                                                                  message:@"只清本机的消息、图片、视频与语音，好友和群不会消失；服务器上的记录不受影响，进会话会自动拉回来。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"清理本地消息" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        LGChatStore *store = [LGChatStore shared];
        /* 只清本地消息副本，会话和好友/群都留着；进会话会从服务器重新拉历史 */
        for (NSString *key in store.conversations.allKeys) {
            id rawConv = store.conversations[key];
            if (![rawConv isKindOfClass:[NSMutableDictionary class]]) { continue; }
            NSMutableDictionary *conv = (NSMutableDictionary *)rawConv;
            /* 从 JSON 读回来时 messages 可能是不可变数组，直接 removeAllObjects 会炸 */
            id rawMessages = conv[@"messages"];
            if ([rawMessages isKindOfClass:[NSMutableArray class]]) {
                [(NSMutableArray *)rawMessages removeAllObjects];
            } else {
                conv[@"messages"] = [NSMutableArray array];
            }
            conv[@"lastText"] = @"";
            conv[@"lastTs"] = @0;
            conv[@"unread"] = @0;
        }
        [store save];
        NSString *chatMedia = LGChatMediaDir();
        if (chatMedia.length) {
            [[NSFileManager defaultManager] removeItemAtPath:chatMedia error:nil];
        }
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        [self refreshSizes];
        LGToast(@"本地消息已清理，进会话会从服务器拉回来");
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}

@end


@implementation LGBiliView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.984 green:0.447 blue:0.600 alpha:1.0];
        self.layer.cornerRadius = 9;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.opaque = NO;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextSetLineWidth(ctx, 2.0);
    /* 电视外框 */
    CGRect tv = CGRectInset(rect, 6.5, 12.0);
    tv.size.height = rect.size.height - 19.0;
    UIBezierPath *box = [UIBezierPath bezierPathWithRoundedRect:tv cornerRadius:3.5];
    CGContextAddPath(ctx, box.CGPath);
    CGContextStrokePath(ctx);
    /* 两根天线 */
    CGPoint top = CGPointMake(CGRectGetMidX(tv), CGRectGetMinY(tv));
    CGContextMoveToPoint(ctx, top.x, top.y);
    CGContextAddLineToPoint(ctx, top.x - 6, top.y - 6);
    CGContextMoveToPoint(ctx, top.x, top.y);
    CGContextAddLineToPoint(ctx, top.x + 6, top.y - 6);
    CGContextStrokePath(ctx);
    /* 两只眼睛 */
    CGContextSetFillColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(CGRectGetMidX(tv) - 6.5, CGRectGetMidY(tv) - 1.6, 3.4, 3.4));
    CGContextFillEllipseInRect(ctx, CGRectMake(CGRectGetMidX(tv) + 3.0, CGRectGetMidY(tv) - 1.6, 3.4, 3.4));
    /* 微笑 */
    CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextSetLineWidth(ctx, 1.4);
    CGContextAddArc(ctx, CGRectGetMidX(tv), CGRectGetMidY(tv) + 1.5, 4.2, 0.25, M_PI - 0.25, NO);
    CGContextStrokePath(ctx);
}

@end

@implementation AboutViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"关于");
    CGFloat w = self.view.bounds.size.width;

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 100, w, self.view.bounds.size.height - 100)];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.contentInset = UIEdgeInsetsMake(0, 0, 60, 0);
    [self.view addSubview:scroll];

    /* 顶部：图标 + 名字 + 版本，整块居中 */
    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 8, w - 32, 190)];
    hero.backgroundColor = M3Container();
    hero.layer.cornerRadius = 28;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:hero];

    /* 用真实应用图标，不要拿字母代替 */
    UIImageView *mark = [[UIImageView alloc] initWithFrame:CGRectMake((w - 32 - 72) / 2, 24, 72, 72)];
    mark.layer.cornerRadius = 20;
    mark.layer.cornerCurve = kCACornerCurveContinuous;
    mark.clipsToBounds = YES;
    mark.contentMode = UIViewContentModeScaleAspectFill;
    UIImage *appIcon = [UIImage imageNamed:@"Icon-60@3x"];
    if (!appIcon) { appIcon = [UIImage imageNamed:@"Icon-60@2x"]; }
    if (!appIcon) {
        NSString *p3 = [[NSBundle mainBundle] pathForResource:@"Icon-60@3x" ofType:@"png"];
        NSString *p2 = [[NSBundle mainBundle] pathForResource:@"Icon-60@2x" ofType:@"png"];
        if (p3.length) { appIcon = [UIImage imageWithContentsOfFile:p3]; }
        else if (p2.length) { appIcon = [UIImage imageWithContentsOfFile:p2]; }
    }
    mark.image = appIcon;
    mark.backgroundColor = M3PrimaryContainer();
    [hero addSubview:mark];

    UILabel *name = LBL(CGRectMake(16, 108, w - 64, 28), @"ovo-chatslo", 21, UIFontWeightBold, M3OnSurface());
    name.textAlignment = NSTextAlignmentCenter;
    [hero addSubview:name];

    NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    NSString *build = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleVersion"];
    NSString *verText = [NSString stringWithFormat:@"版本 %@ · 构建 %@", version.length ? version : @"1.0", build.length ? build : @"1"];
    CGSize verSize = [verText sizeWithAttributes:@{NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightMedium]}];
    UIView *pill = [[UIView alloc] initWithFrame:CGRectMake((w - 32 - verSize.width - 28) / 2, 142, verSize.width + 28, 28)];
    pill.backgroundColor = M3High();
    pill.layer.cornerRadius = 14;
    [hero addSubview:pill];
    UILabel *pillText = LBL(CGRectMake(14, 4, verSize.width + 2, 20), verText, 12, UIFontWeightMedium, M3Primary());
    [pill addSubview:pillText];

    /* 支持：两个按钮放一张卡里，别东一个西一个 */
    UILabel *supportCaption = LBL(CGRectMake(24, 214, w - 48, 18), @"支持", 12, UIFontWeightSemibold, M3Variant());
    [scroll addSubview:supportCaption];

    UIView *supportCard = [[UIView alloc] initWithFrame:CGRectMake(16, 238, w - 32, 236)];
    supportCard.backgroundColor = M3Container();
    supportCard.layer.cornerRadius = 24;
    supportCard.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:supportCard];

    UIButton *qq = FILLED(CGRectMake(16, 16, w - 64, 48), @"进入官方 QQ 群 1125435355", self, @selector(qqTapped));
    qq.layer.cornerRadius = 24;
    qq.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [supportCard addSubview:qq];

    UIButton *afdian = [UIButton buttonWithType:UIButtonTypeCustom];
    afdian.frame = CGRectMake(16, 74, w - 64, 48);
    afdian.backgroundColor = M3High();
    afdian.layer.cornerRadius = 24;
    [afdian setImage:[UIImage systemImageNamed:@"bolt.fill"] forState:UIControlStateNormal];
    [afdian setTitle:@" 发电支持作者" forState:UIControlStateNormal];
    [afdian setTitleColor:M3Primary() forState:UIControlStateNormal];
    afdian.tintColor = M3Primary();
    afdian.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [afdian addTarget:self action:@selector(afdianTapped) forControlEvents:UIControlEventTouchUpInside];
    [supportCard addSubview:afdian];

    UIButton *platform = [UIButton buttonWithType:UIButtonTypeCustom];
    platform.frame = CGRectMake(16, 132, w - 64, 48);
    platform.backgroundColor = M3High();
    platform.layer.cornerRadius = 24;
    [platform setImage:[UIImage systemImageNamed:@"globe"] forState:UIControlStateNormal];
    [platform setTitle:@" 开放平台" forState:UIControlStateNormal];
    [platform setTitleColor:M3Primary() forState:UIControlStateNormal];
    platform.tintColor = M3Primary();
    platform.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [platform addTarget:self action:@selector(openPlatformTapped) forControlEvents:UIControlEventTouchUpInside];
    [supportCard addSubview:platform];

    UILabel *supportTip = LBL(CGRectMake(18, 190, w - 68, 32), @"官方群用于反馈问题；开放平台用内置浏览器打开。", 11, UIFontWeightRegular, M3Variant());
    supportTip.numberOfLines = 2;
    [supportCard addSubview:supportTip];

    /* 作者 */
    UILabel *authorCaption = LBL(CGRectMake(24, 490, w - 48, 18), @"作者", 12, UIFontWeightSemibold, M3Variant());
    [scroll addSubview:authorCaption];

    UIButton *author = [UIButton buttonWithType:UIButtonTypeCustom];
    author.frame = CGRectMake(16, 514, w - 32, 72);
    author.backgroundColor = M3Container();
    author.layer.cornerRadius = 22;
    author.layer.cornerCurve = kCACornerCurveContinuous;
    author.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [author addTarget:self action:@selector(biliTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:author];

    UIImageView *biliBadge = [[UIImageView alloc] initWithFrame:CGRectMake(16, 17, 38, 38)];
    biliBadge.backgroundColor = [UIColor colorWithRed:0.984 green:0.447 blue:0.600 alpha:1.0];
    biliBadge.layer.cornerRadius = 12;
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

    UILabel *authorName = LBL(CGRectMake(66, 14, w - 140, 24), @"活在空气里的小鱼", 15.5, UIFontWeightSemibold, M3OnSurface());
    authorName.userInteractionEnabled = NO;
    [author addSubview:authorName];
    UILabel *authorDesc = LBL(CGRectMake(66, 36, w - 140, 18), @"B 站主页 · 点击打开", 12, UIFontWeightRegular, M3Variant());
    authorDesc.userInteractionEnabled = NO;
    [author addSubview:authorDesc];
    UIImageView *chev = [[UIImageView alloc] initWithFrame:CGRectMake(w - 32 - 38, 27, 18, 18)];
    chev.image = LGIconImage(@"chevron.right", 16);
    chev.tintColor = M3Variant();
    chev.userInteractionEnabled = NO;
    [author addSubview:chev];

    UILabel *foot = LBL(CGRectMake(24, 602, w - 48, 40), @"纯原生客户端 · 不含网页套壳\n遇到问题先看公告，再来群里说", 11, UIFontWeightRegular, M3Variant());
    foot.numberOfLines = 0;
    foot.textAlignment = NSTextAlignmentCenter;
    [scroll addSubview:foot];

    scroll.contentSize = CGSizeMake(w, 664);
}

- (void)openPlatformTapped {
    LGOpenPlatformViewController *page = [[LGOpenPlatformViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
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
    /* 群卡片 scheme：不同 QQ 版本认的前缀不一样，逐个尝试；不做 canOpenURL 预检，避免白名单/系统判断误伤 */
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
    /* 直接再试一次“不带预检”的打开：有些系统在 canOpenURL 上误判 */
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

@implementation ContributorsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"贡献者");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.status = LBL(CGRectMake(16, 160, self.view.bounds.size.width - 32, 60), @"加载中…", 13, UIFontWeightRegular, M3Variant());
    self.status.textAlignment = NSTextAlignmentCenter;
    self.status.numberOfLines = 0;
    self.status.userInteractionEnabled = YES;
    [self.status addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(retryTapped)]];
    [self.view addSubview:self.status];
    [self loadContributors];
}

- (void)loadContributors {
    self.status.text = @"加载中…";
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/contributors" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                self_.items = @[];
                self_.status.text = [NSString stringWithFormat:@"加载失败：%@\n点这里重试", reason.length ? reason : @"网络异常"];
                [self_.table reloadData];
                return;
            }
            self_.items = [json[@"list"] isKindOfClass:[NSArray class]] ? json[@"list"] : @[];
            self_.status.text = self_.items.count ? @"" : @"还没有贡献者";
            [self_.table reloadData];
        });
    }];
}

- (void)retryTapped { [self loadContributors]; }

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"contrib"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"contrib"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(row[@"tag"]), STR(row[@"bio"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    NSString *avatar = AbsoluteURL(row[@"avatar"]);
    if (avatar.length) { [LGMedia imageFor:avatar completion:^(UIImage *img) { if (img) { cell.imageView.image = img; [cell setNeedsLayout]; } }]; }
    return cell;
}

@end
