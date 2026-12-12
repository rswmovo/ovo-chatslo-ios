#import "LGUmbrella.h"

#pragma mark - 好友页

@implementation FriendsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 120, 34), @"好友", 24, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 100, w, self.view.bounds.size.height - 100) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 64;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(scheduleReload)
                                                 name:@"LGChatDidChange" object:nil];
    [self reload];
}

- (void)scheduleReload {
    if (self.reloadScheduled) { return; }
    self.reloadScheduled = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.reloadScheduled = NO;
        [self_ reload];
    });
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)reload {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!error && [json[@"friends"] isKindOfClass:[NSArray class]]) {
            self_.friends = json[@"friends"];
        }
        [self_.table reloadData];
    }];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"新的朋友" : @"我的好友";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    LGChatStore *store = [LGChatStore shared];
    return section == 0 ? store.requests.count : (self.friends ? self.friends.count : store.people.count);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"friend"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"friend"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    LGChatStore *store = [LGChatStore shared];
    if (indexPath.section == 0) {
        NSDictionary *request = store.requests[indexPath.row];
        NSDictionary *user = [request[@"user"] isKindOfClass:[NSDictionary class]] ? request[@"user"] : @{};
        cell.textLabel.text = STR(user[@"name"]).length ? STR(user[@"name"]) : @"新朋友";
        cell.detailTextLabel.text = STR(request[@"msg"]);
        NSString *from = STR(request[@"from"]);
        UIButton *accept = FILLED(CGRectMake(0, 0, 44, 30), @"接受", self, @selector(acceptTapped:));
        accept.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        accept.tag = [from integerValue];
        accept.frame = CGRectMake(tableView.bounds.size.width - 104, 16, 44, 30);
        [cell.contentView addSubview:accept];
        UIButton *reject = BTN(CGRectMake(tableView.bounds.size.width - 56, 16, 44, 30), @"拒绝", self, @selector(rejectTapped:));
        reject.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        reject.tag = [from integerValue];
        [cell.contentView addSubview:reject];
        return cell;
    }
    NSArray *people = self.friends.count ? self.friends : store.people.allValues;
    NSDictionary *user = people[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    for (UIView *v in cell.contentView.subviews) {
        if ([v.accessibilityIdentifier isEqualToString:@"friendMore"]) { [v removeFromSuperview]; }
    }
    UIButton *more = BTN(CGRectMake(tableView.bounds.size.width - 52, 14, 40, 34), @"⋯", self, @selector(friendMoreTapped:));
    more.accessibilityIdentifier = @"friendMore";
    more.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightSemibold];
    more.tag = [STR(user[@"id"]) integerValue];
    [cell.contentView addSubview:more];
    return cell;
}

- (void)friendMoreTapped:(UIButton *)sender {
    NSInteger uid = sender.tag;
    if (!uid) { return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"拉入黑名单" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [LGAPI post:@"/block" body:@{@"uid": @(uid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                LGToast(error ? error.localizedDescription : @"已拉入黑名单");
                [weakSelf reload];
            });
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"删除好友" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [LGAPI post:@"/friend_delete" body:@{@"uid": @(uid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[LGChatStore shared] refreshMeta];
                [weakSelf reload];
            });
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)acceptTapped:(UIButton *)sender {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_accept" body:@{@"from": @(sender.tag)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            [weakSelf reload];
        });
    }];
}

- (void)rejectTapped:(UIButton *)sender {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_reject" body:@{@"from": @(sender.tag)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            [weakSelf reload];
        });
    }];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) { return nil; }
    NSArray *people = self.friends.count ? self.friends : [LGChatStore shared].people.allValues;
    NSString *uid = STR(people[indexPath.row][@"id"]);
    UIContextualAction *action = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"删除好友"
        handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        [LGAPI post:@"/friend_delete" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[LGChatStore shared] refreshMeta];
                [self reload];
            });
        }];
        done(YES);
    }];
    return [UISwipeActionsConfiguration configurationWithActions:@[action]];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) { return; }
    NSArray *people = self.friends.count ? self.friends : [LGChatStore shared].people.allValues;
    NSDictionary *user = people[indexPath.row];
    UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
    [self.navigationController pushViewController:page animated:YES];
}

@end
