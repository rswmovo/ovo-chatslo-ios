#import "SpeedTestViewController.h"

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
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    request.timeoutInterval = 8;
    request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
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
                    [self_ setValue:[NSString stringWithFormat:@"HTTP %ld · %@", (long)status, host.length ? host : @"chatluo.rf.gd"] at:1];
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
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    request.timeoutInterval = 12;
    request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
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
