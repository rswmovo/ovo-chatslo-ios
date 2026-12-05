#import "StorageViewController.h"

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
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, 220));
    self.table.rowHeight = 58;
    self.table.scrollEnabled = NO;

    UIButton *clearCache = FILLED(CGRectMake(20, 336, w - 40, 48), @"清理缓存", self, @selector(clearCacheTapped));
    [self.view addSubview:clearCache];
    UIButton *clearChat = BTN(CGRectMake(20, 396, w - 40, 48), @"清理全部聊天记录", self, @selector(clearChatTapped));
    clearChat.backgroundColor = [UIColor colorWithRed:0.96 green:0.26 blue:0.30 alpha:1.0];
    [clearChat setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.view addSubview:clearChat];
    [self.view addSubview:LBL(CGRectMake(20, 456, w - 40, 60),
                              @"清理缓存只删除图片、视频、表情的临时缓存，聊天文字不会丢失；清理聊天记录会删除本机的全部会话与媒体，服务器上的消息不受影响。",
                              12, UIFontWeightRegular, M3Variant())];
    (void)h;
    [self refreshSizes];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rows.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"storage"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"storage"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        cell.textLabel.font = [UIFont systemFontOfSize:14];
        cell.detailTextLabel.textColor = M3Primary();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    NSDictionary *row = self.rows[indexPath.row];
    cell.textLabel.text = row[@"name"];
    cell.detailTextLabel.text = row[@"value"];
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
    [self.table reloadData];
}

- (void)clearCacheTapped {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"清理缓存"
                                                                  message:@"只删除图片、视频、表情的临时缓存，聊天记录不会受影响。清理后媒体需要重新下载。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"清理" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSFileManager *manager = [NSFileManager defaultManager];
        NSString *base = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
        NSString *tmp = NSTemporaryDirectory();
        for (NSString *file in [manager contentsOfDirectoryAtPath:tmp error:nil]) {
            if ([file hasPrefix:@"lg-upload"] || [file hasPrefix:@"lg_voice"]) {
                [manager removeItemAtPath:[tmp stringByAppendingPathComponent:file] error:nil];
            }
        }
        NSString *webCache = [base stringByAppendingPathComponent:@"com.hackemist.SDWebImageCache.default"];
        [manager removeItemAtPath:webCache error:nil];
        [LGMedia cancelFor:@""];
        LGToast(@"缓存已清理");
        [self refreshSizes];
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)clearChatTapped {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"清理全部聊天记录"
                                                                  message:@"将删除本机的所有会话、文字、图片、视频与语音。服务器上的消息不会被删除，重新登录后仍可拉取。此操作不可撤销。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"全部删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        LGChatStore *store = [LGChatStore shared];
        [store.conversations removeAllObjects];
        store.requests = @[];
        [store save];
        [[NSFileManager defaultManager] removeItemAtPath:LGChatMediaDir() error:nil];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        LGToast(@"聊天记录已清理");
        [self refreshSizes];
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}

@end
