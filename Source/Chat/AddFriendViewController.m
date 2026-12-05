#import "AddFriendViewController.h"

@implementation AddFriendViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 220, 34), @"好友", 24, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    [self.view addSubview:FILLED(CGRectMake(16, 104, w - 32, 46), @"添加好友", self, @selector(addFriendTapped))];

    [self.view addSubview:LBL(CGRectMake(16, 168, w - 32, 18), @"好友房", 13, UIFontWeightSemibold, M3Variant())];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 194, w, self.view.bounds.size.height - 194) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 56;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
    self.candidates = @[];
    [self loadCandidates];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 194, w, self.view.bounds.size.height - 194);
}

- (void)addFriendTapped {
    FriendRequestViewController *page = [[FriendRequestViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)loadCandidates {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *users = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        NSMutableArray *list = [NSMutableArray array];
        for (NSDictionary *user in users) {
            if (![user isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *uid = STR(user[@"id"]);
            if (!uid.length) { continue; }
            [list addObject:user];
        }
        self_.candidates = list;
        [self_.table reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.candidates.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cand"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"cand"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *user = self.candidates[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *user = self.candidates[indexPath.row];
    self.uidField.text = STR(user[@"id"]);
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)sendTapped {
    NSString *uid = self.uidField.text;
    if (!uid.length) { LGToast(@"先填对方 UID"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": self.msgField.text ?: @""}
      completion:^(NSDictionary *json, NSError *error) {
        NSString *text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送");
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(text);
            if (!error && [json[@"ok"] isEqual:@YES]) {
                [weakSelf.navigationController popViewControllerAnimated:YES];
                if (weakSelf.onDone) { weakSelf.onDone(); }
            }
        });
    }];
}

@end
