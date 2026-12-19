#import "LGUmbrella.h"

#pragma mark - 长按底栏弹出的半屏未读面板

@interface LGUnreadSheet : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, weak) UINavigationController *nav;
@property (nonatomic, strong) UIView *dim;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *rows;
@end

@implementation LGUnreadSheet

+ (void)presentIn:(UINavigationController *)nav {
    if (!nav) { return; }
    UIViewController *host = nav.topViewController;
    if (!host || host.presentedViewController) { return; }
    LGUnreadSheet *sheet = [[LGUnreadSheet alloc] initWithNibName:nil bundle:nil];
    sheet.nav = nav;
    sheet.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [host presentViewController:sheet animated:NO completion:nil];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat panelH = h * 0.46;

    self.dim = [[UIView alloc] initWithFrame:self.view.bounds];
    self.dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    self.dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.dim];
    [self.dim addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(close)]];

    self.panel = [[UIView alloc] initWithFrame:CGRectMake(0, h, w, panelH)];
    self.panel.backgroundColor = M3Surface();
    self.panel.layer.cornerRadius = 20;
    self.panel.layer.cornerCurve = kCACornerCurveContinuous;
    self.panel.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    self.panel.layer.masksToBounds = YES;
    [self.view addSubview:self.panel];

    UIView *grabber = [[UIView alloc] initWithFrame:CGRectMake((w - 36) / 2, 8, 36, 4)];
    grabber.backgroundColor = [UIColor colorWithWhite:0 alpha:0.20];
    grabber.layer.cornerRadius = 2;
    [self.panel addSubview:grabber];

    self.rows = [self collectRows];
    NSString *titleText = self.rows.count ? [NSString stringWithFormat:@"未读消息 (%lu)", (unsigned long)self.rows.count] : @"未读消息";
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(20, 22, w - 120, 22)];
    title.text = titleText;
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    title.textColor = M3OnSurface();
    [self.panel addSubview:title];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(w - 76, 18, 60, 30);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:13];
    [close setTitleColor:M3Variant() forState:UIControlStateNormal];
    [close addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [self.panel addSubview:close];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 56, w, panelH - 56) style:UITableViewStylePlain];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorInset = UIEdgeInsetsMake(0, 64, 0, 16);
    self.table.rowHeight = 62;
    self.table.tableFooterView = [[UIView alloc] init];
    [self.panel addSubview:self.table];

    if (!self.rows.count) {
        UILabel *empty = [[UILabel alloc] initWithFrame:CGRectMake(0, 56, w, 90)];
        empty.text = @"没有未读的消息";
        empty.textAlignment = NSTextAlignmentCenter;
        empty.font = [UIFont systemFontOfSize:13];
        empty.textColor = M3Variant();
        [self.panel addSubview:empty];
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    CGFloat h = self.view.bounds.size.height;
    CGFloat panelH = h * 0.46;
    self.dim.alpha = 0;
    [UIView animateWithDuration:0.26 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.dim.alpha = 1;
        self.panel.frame = CGRectMake(0, h - panelH, self.view.bounds.size.width, panelH);
    } completion:nil];
}

- (void)close {
    CGFloat h = self.view.bounds.size.height;
    [UIView animateWithDuration:0.2 animations:^{
        self.dim.alpha = 0;
        self.panel.frame = CGRectMake(0, h, self.view.bounds.size.width, self.panel.bounds.size.height);
    } completion:^(BOOL finished) {
        [self dismissViewControllerAnimated:NO completion:nil];
    }];
}

/** 本地会话里挑出未读数 > 0 的，按最后一条时间倒序 */
- (NSArray *)collectRows {
    NSMutableArray *out = [NSMutableArray array];
    LGChatStore *store = [LGChatStore shared];
    for (NSString *key in store.conversations) {
        NSDictionary *conv = store.conversations[key];
        if ([conv[@"unread"] integerValue] <= 0) { continue; }
        NSString *name = [store nameForConv:conv];
        if (!name.length) { name = [key hasPrefix:@"g:"] ? @"群聊" : @"用户"; }
        NSString *last = STR(conv[@"lastText"]);
        [out addObject:@{@"key": key, @"name": name, @"last": last ?: @"", @"ts": conv[@"lastTs"] ?: @0,
                         @"unread": conv[@"unread"] ?: @0}];
    }
    [out sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [b[@"ts"] compare:a[@"ts"]];
    }];
    return out;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.rows.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"unreadrow";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    NSDictionary *row = self.rows[indexPath.row];
    NSString *name = STR(row[@"name"]);
    cell.textLabel.text = name;
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3OnSurface();
    NSString *last = STR(row[@"last"]);
    cell.detailTextLabel.text = last.length ? last : @"有未读消息";
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
    cell.detailTextLabel.textColor = M3Variant();

    /* 左侧首字头像 */
    UIView *old = [cell.contentView viewWithTag:701];
    [old removeFromSuperview];
    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake(16, 11, 40, 40)];
    avatar.tag = 701;
    avatar.backgroundColor = [UIColor colorWithRed:0.906 green:0.871 blue:1 alpha:1];
    avatar.layer.cornerRadius = 20;
    avatar.layer.masksToBounds = YES;
    UILabel *letter = [[UILabel alloc] initWithFrame:avatar.bounds];
    letter.text = name.length ? [name substringToIndex:1] : @"?";
    letter.textAlignment = NSTextAlignmentCenter;
    letter.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    letter.textColor = M3Primary();
    [avatar addSubview:letter];
    [cell.contentView addSubview:avatar];
    cell.indentationWidth = 52;
    cell.indentationLevel = 1;

    UILabel *dot = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 34, 18)];
    dot.text = @"未读";
    dot.textAlignment = NSTextAlignmentCenter;
    dot.font = [UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
    dot.textColor = [UIColor whiteColor];
    dot.backgroundColor = [UIColor colorWithRed:0.94 green:0.19 blue:0.24 alpha:1];
    dot.layer.cornerRadius = 9;
    dot.layer.masksToBounds = YES;
    cell.accessoryView = dot;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = self.rows[indexPath.row];
    NSString *key = STR(row[@"key"]);
    UINavigationController *nav = self.nav;
    [[LGChatStore shared] markRead:key];
    [self dismissViewControllerAnimated:NO completion:^{
        ChatViewController *chat = [[ChatViewController alloc] initWithKey:key];
        [nav pushViewController:chat animated:YES];
    }];
}

@end

void LGUnreadSheetPresent(UINavigationController *nav) {
    [LGUnreadSheet presentIn:nav];
}
