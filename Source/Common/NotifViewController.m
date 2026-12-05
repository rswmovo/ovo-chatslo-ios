#import "NotifViewController.h"

@implementation NotifViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    
    UIButton *back = BTN(CGRectMake(16, 60, 44, 34), @"返回", self, @selector(notifBackTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:back];
    [self.view addSubview:LBL(CGRectMake(68, 62, 200, 30), @"消息", 24, UIFontWeightBold, M3OnSurface())];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 76;
    [self.view addSubview:self.table];

    self.emptyLabel = LBL(CGRectZero, @"暂时没有新消息", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];

    self.items = @[];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.table.frame = CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100);
    self.emptyLabel.frame = CGRectMake(20, 180, self.view.bounds.size.width - 40, 30);
}

- (void)notifBackTapped {
    if (self.navigationController) { [self.navigationController popViewControllerAnimated:YES]; }
}

- (void)loadNotifs {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vnotif" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.emptyLabel.text = error ? @"网络错误" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"加载失败");
            self_.emptyLabel.hidden = NO;
            return;
        }
        NSArray *list = nil;
        for (NSString *key in @[@"notifs", @"notices", @"list", @"items", @"data"]) {
            if ([json[key] isKindOfClass:[NSArray class]]) { list = json[key]; break; }
        }
        self_.items = list ?: @[];
        self_.emptyLabel.hidden = self_.items.count > 0;
        [self_.table reloadData];
        NSInteger unread = 0;
        for (NSDictionary *item in self_.items) {
            if ([item isKindOfClass:[NSDictionary class]] && [item[@"read"] boolValue] == NO) { unread++; }
        }
        if (self_.onLoaded) { self_.onLoaded(unread); }
        if (self_.items.count) {
            [LGAPI post:@"/vnotif" body:@{@"all": @YES} completion:^(NSDictionary *json, NSError *error) { }];
        }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"notif"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"notif"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }
    NSDictionary *item = self.items[indexPath.row];
    if (![item isKindOfClass:[NSDictionary class]]) { item = @{}; }
    NSString *from = STR(item[@"fromName"]);
    if (!from.length) { from = STR(item[@"user_name"]); }
    if (!from.length) { from = STR(item[@"from"]); }
    if (!from.length) { from = @"有人"; }
    NSString *text = STR(item[@"text"]);
    if (!text.length) { text = STR(item[@"summary"]); }
    NSString *kind = STR(item[@"type"]);
    NSString *title = [from stringByAppendingString:@" "];
    if ([kind isEqualToString:@"like"]) { title = [from stringByAppendingString:@" 赞了你的视频"]; }
    else if ([kind isEqualToString:@"reply"]) { title = [from stringByAppendingString:@" 回复了你的评论"]; }
    else if ([kind isEqualToString:@"comment_like"]) { title = [from stringByAppendingString:@" 赞了你的评论"]; }
    else if ([kind isEqualToString:@"follow"]) { title = [from stringByAppendingString:@" 关注了你"]; }
    else { title = [from stringByAppendingString:@" 评论了你"]; }

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 5, self.view.bounds.size.width - 32, 66)];
    card.backgroundColor = M3High();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];
    [card addSubview:LBL(CGRectMake(14, 12, card.bounds.size.width - 28, 20), title, 13, UIFontWeightSemibold, M3Primary())];
    [card addSubview:LBL(CGRectMake(14, 34, card.bounds.size.width - 28, 22), text, 12, UIFontWeightRegular, M3OnSurface())];
    return cell;
}

@end
