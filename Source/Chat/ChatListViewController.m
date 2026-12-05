#import "ChatListViewController.h"

@implementation ChatListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    [self.view addSubview:LBL(CGRectMake(24, 58, 200, 32), @"聊天", 26, UIFontWeightBold, M3OnSurface())];

    UIButton *addFriend = BTN(CGRectMake(w - 96, 58, 38, 34), @"", self, @selector(addFriendTapped));
    [addFriend setImage:[UIImage systemImageNamed:@"person.badge.plus"] forState:UIControlStateNormal];
    addFriend.tintColor = M3Primary();
    [self.view addSubview:addFriend];

    UIButton *newGroup = BTN(CGRectMake(w - 54, 58, 38, 34), @"", self, @selector(newGroupTapped));
    [newGroup setImage:[UIImage systemImageNamed:@"person.3.fill"] forState:UIControlStateNormal];
    newGroup.tintColor = M3Primary();
    [self.view addSubview:newGroup];

    self.searchField = FIELD(CGRectMake(20, 100, w - 40, 42), @"搜索会话或联系人", NO);
    self.searchField.delegate = self;
    self.searchField.returnKeyType = UIReturnKeyDone;
    UIButton *searchAll = [UIButton buttonWithType:UIButtonTypeSystem];
    searchAll.frame = CGRectMake(0, 0, 40, 40);
    [searchAll setImage:[UIImage systemImageNamed:@"magnifyingglass"] forState:UIControlStateNormal];
    searchAll.tintColor = M3Primary();
    [searchAll addTarget:self action:@selector(openMessageSearch) forControlEvents:UIControlEventTouchUpInside];
    self.searchField.rightView = searchAll;
    self.searchField.rightViewMode = UITextFieldViewModeAlways;
    [self.view addSubview:self.searchField];

    self.segment = [[UISegmentedControl alloc] initWithItems:@[@"会话", @"未读", @"联系人"]];
    self.segment.frame = CGRectMake(20, 154, w - 40, 34);
    self.segment.selectedSegmentIndex = 0;
    self.segment.tintColor = M3Primary();
    [self.segment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.segment];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 72;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.view addSubview:self.table];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadAll)
                                                 name:@"LGChatDidChange" object:nil];
    [self reloadAll];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 198, w, self.view.bounds.size.height - 198 - 110);
    self.searchField.frame = CGRectMake(20, 100, w - 40, 42);
    self.segment.frame = CGRectMake(20, 154, w - 40, 34);
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadAll];
}

- (void)reloadAll {
    LGChatStore *store = [LGChatStore shared];
    [store refreshMeta];
    self.convList = [store sortedConversations];
    NSMutableArray *contacts = [store.people.allValues mutableCopy];
    [contacts sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [STR(a[@"name"]) localizedCompare:STR(b[@"name"])];
    }];
    self.contactList = contacts;
    self.pendingList = store.requests ?: @[];
    [self.table reloadData];
    if (self.onUnread) { self.onUnread([store totalUnread]); }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)openMessageSearch {
    LGMessageSearchViewController *page = [[LGMessageSearchViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)segmentChanged {
    [self.table reloadData];
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    NSString *next = [textField.text stringByReplacingCharactersInRange:range withString:string];
    self.keyword = [next stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self.table reloadData];
    return YES;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

- (BOOL)textFieldShouldClear:(UITextField *)textField {
    self.keyword = @"";
    [self.table reloadData];
    return YES;
}

- (NSArray *)filteredConversations {
    if (self.segment.selectedSegmentIndex == 1) {
        NSMutableArray *unread = [NSMutableArray array];
        for (NSDictionary *conv in self.convList) { if ([conv[@"unread"] integerValue] > 0) { [unread addObject:conv]; } }
        return unread;
    }
    NSString *keyword = self.keyword.length ? self.keyword : nil;
    if (!keyword) { return self.convList; }
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *conv in self.convList) {
        NSString *name = [[LGChatStore shared] nameForConv:conv];
        NSString *preview = STR(conv[@"lastText"]);
        if ([name rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [preview rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [list addObject:conv];
        }
    }
    return list;
}

- (NSArray *)filteredContacts {
    NSString *keyword = self.keyword.length ? self.keyword : nil;
    if (!keyword) { return self.contactList; }
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *user in self.contactList) {
        NSString *name = STR(user[@"name"]);
        NSString *uid = STR(user[@"id"]);
        if ([name rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [uid rangeOfString:keyword].location != NSNotFound) {
            [list addObject:user];
        }
    }
    return list;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (self.segment.selectedSegmentIndex != 2) { return 1; }
    return self.pendingList.count ? 2 : 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex != 2) { return [self filteredConversations].count; }
    if (self.pendingList.count && section == 0) { return self.pendingList.count; }
    return [self filteredContacts].count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex == 2 && self.pendingList.count && section == 0) { return 34; }
    return 0.1;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex == 2 && self.pendingList.count && section == 0) {
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 34)];
        [header addSubview:LBL(CGRectMake(24, 6, 200, 22), @"新的朋友", 12, UIFontWeightSemibold, M3Variant())];
        return header;
    }
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"chatrow"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"chatrow"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        UIView *selected = [[UIView alloc] initWithFrame:CGRectZero];
        selected.backgroundColor = M3High();
        cell.selectedBackgroundView = selected;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(20, 12, 44, 44)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 12;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    UILabel *initial = LBL(avatar.bounds, @"", 18, UIFontWeightSemibold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:initial];

    CGFloat w = self.view.bounds.size.width;

    if (self.segment.selectedSegmentIndex == 2 && self.pendingList.count && indexPath.section == 0) {
        NSDictionary *request = self.pendingList[indexPath.row];
        NSDictionary *user = [request[@"user"] isKindOfClass:[NSDictionary class]] ? request[@"user"] : @{};
        NSString *name = STR(user[@"name"]);
        initial.text = name.length ? [name substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(user[@"avatar"]);
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        UILabel *nameLabel = LBL(CGRectMake(76, 15, w - 200, 22), name.length ? name : @"新朋友", 15, UIFontWeightSemibold, M3OnSurface());
        [cell.contentView addSubview:nameLabel];
        UILabel *msgLabel = LBL(CGRectMake(76, 37, w - 200, 20), STR(request[@"msg"]).length ? STR(request[@"msg"]) : @"请求添加你为好友", 12, UIFontWeightRegular, M3Variant());
        [cell.contentView addSubview:msgLabel];

        UIButton *accept = FILLED(CGRectMake(w - 108, 19, 44, 32), @"接受", self, @selector(acceptTapped:));
        accept.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        accept.backgroundColor = M3PrimaryContainer();
        [cell.contentView addSubview:accept];
        UIButton *reject = BTN(CGRectMake(w - 58, 19, 44, 32), @"拒绝", self, @selector(rejectTapped:));
        [cell.contentView addSubview:reject];
        accept.tag = indexPath.row;
        reject.tag = indexPath.row;
        return cell;
    }

    BOOL contactsMode = (self.segment.selectedSegmentIndex == 2);
    NSDictionary *item = contactsMode ? [self filteredContacts][indexPath.row] : [self filteredConversations][indexPath.row];
    if (contactsMode) {
        NSString *name = STR(item[@"name"]);
        initial.text = name.length ? [name substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(item[@"avatar"]);
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        if ([item[@"online"] boolValue]) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(36, 8, 10, 10)];
            dot.backgroundColor = [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0];
            dot.layer.cornerRadius = 5;
            [avatar addSubview:dot];
        }
        [cell.contentView addSubview:LBL(CGRectMake(76, 17, w - 100, 22), name, 15, UIFontWeightSemibold, M3OnSurface())];
        [cell.contentView addSubview:LBL(CGRectMake(76, 39, w - 100, 20),
                                         [NSString stringWithFormat:@"UID %@", STR(item[@"id"])], 12, UIFontWeightRegular, M3Variant())];
        return cell;
    }

    LGChatStore *store = [LGChatStore shared];
    NSString *name = [store nameForConv:item];
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *avatarURL = [store avatarForConv:item];
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (image) { avatar.image = image; initial.text = @""; }
        }];
    }
    NSString *type = STR(item[@"type"]);
    if ([type isEqualToString:@"g"]) {
        initial.text = @"群";
        initial.textColor = M3Primary();
    }
    if ([type isEqualToString:@"u"]) {
        NSDictionary *person = store.people[STR(item[@"peer"])];
        if ([person[@"online"] boolValue]) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(36, 8, 10, 10)];
            dot.backgroundColor = [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0];
            dot.layer.cornerRadius = 5;
            [avatar addSubview:dot];
        }
    }
    [cell.contentView addSubview:LBL(CGRectMake(76, 16, w - 190, 22), name, 15, UIFontWeightSemibold, M3OnSurface())];
    NSString *preview = STR(item[@"lastText"]);
    if ([item[@"muted"] boolValue]) { preview = [@"[免打扰] " stringByAppendingString:preview]; }
    [cell.contentView addSubview:LBL(CGRectMake(76, 38, w - 150, 20), preview, 12, UIFontWeightRegular, M3Variant())];
    if ([item[@"pinned"] boolValue]) {
        UILabel *pin = LBL(CGRectMake(w - 112, 18, 18, 18), @"📌", 11, UIFontWeightRegular, M3Variant());
        [cell.contentView addSubview:pin];
    }

    NSString *time = LGTimeText([item[@"lastTs"] doubleValue]);
    UILabel *timeLabel = LBL(CGRectMake(w - 74, 16, 58, 18), time, 11, UIFontWeightRegular, M3Variant());
    timeLabel.textAlignment = NSTextAlignmentRight;
    [cell.contentView addSubview:timeLabel];

    NSInteger unread = [item[@"unread"] integerValue];
    if (unread > 0) {
        UILabel *badge = LBL(CGRectMake(w - 44, 38, 22, 22), unread > 99 ? @"99+" : [NSString stringWithFormat:@"%ld", (long)unread],
                             11, UIFontWeightSemibold, [UIColor whiteColor]);
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.4 alpha:1.0];
        badge.layer.cornerRadius = 11;
        badge.clipsToBounds = YES;
        if (unread > 9) { badge.frame = CGRectMake(w - 52, 38, 30, 22); }
        [cell.contentView addSubview:badge];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.segment.selectedSegmentIndex == 2 && self.pendingList.count && indexPath.section == 0) { return; }
    if (self.segment.selectedSegmentIndex == 2) {
        NSDictionary *user = [self filteredContacts][indexPath.row];
        UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    NSDictionary *conv = [self filteredConversations][indexPath.row];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:STR(conv[@"key"])];
    [self.navigationController pushViewController:chat animated:YES];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.segment.selectedSegmentIndex == 2) { return nil; }
    NSDictionary *conv = [self filteredConversations][indexPath.row];
    NSString *key = STR(conv[@"key"]);
    __weak typeof(self) weakSelf = self;
    UIContextualAction *pin = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal
                                                                      title:[conv[@"pinned"] boolValue] ? @"取消置顶" : @"置顶"
                                                                    handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        NSMutableDictionary *c = [LGChatStore shared].conversations[key];
        c[@"pinned"] = @(![c[@"pinned"] boolValue]);
        [[LGChatStore shared] save];
        [weakSelf reloadAll];
        done(YES);
    }];
    pin.backgroundColor = M3Primary();
    UIContextualAction *mute = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal
                                                                      title:[conv[@"muted"] boolValue] ? @"恢复提醒" : @"免打扰"
                                                                    handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        NSMutableDictionary *c = [LGChatStore shared].conversations[key];
        c[@"muted"] = @(![c[@"muted"] boolValue]);
        [[LGChatStore shared] save];
        [weakSelf reloadAll];
        done(YES);
    }];
    mute.backgroundColor = [UIColor colorWithRed:0.45 green:0.45 blue:0.50 alpha:1.0];
    UIContextualAction *action = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive
                                                                         title:@"删除会话"
                                                                       handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        [[LGChatStore shared].conversations removeObjectForKey:key];
        [[LGChatStore shared] save];
        [self reloadAll];
        done(YES);
    }];
    return [UISwipeActionsConfiguration configurationWithActions:@[action, mute, pin]];
}

- (void)acceptTapped:(UIButton *)sender {
    NSDictionary *request = self.pendingList[sender.tag];
    NSString *from = STR(request[@"from"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_accept" body:@{@"from": @([from integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf reloadAll]; });
    }];
}

- (void)rejectTapped:(UIButton *)sender {
    NSDictionary *request = self.pendingList[sender.tag];
    NSString *from = STR(request[@"from"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_reject" body:@{@"from": @([from integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf reloadAll]; });
    }];
}

- (void)addFriendTapped {
    AddFriendViewController *page = [[AddFriendViewController alloc] init];
    page.onDone = ^{ }; 
    [self.navigationController pushViewController:page animated:YES];
}

- (void)legacy_addFriendTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"添加好友"
                                                                  message:@"输入对方的 UID"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"例如 42"; field.keyboardType = UIKeyboardTypeNumberPad; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"验证消息（可留空）"; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *uid = alert.textFields.firstObject.text;
        NSString *msg = alert.textFields.lastObject.text ?: @"";
        if (!uid.length) { return; }
        [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": msg} completion:^(NSDictionary *json, NSError *error) {
            NSString *text = error ? @"网络错误" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送");
            UIAlertController *tip = [UIAlertController alertControllerWithTitle:nil message:text preferredStyle:UIAlertControllerStyleAlert];
            [tip addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            [weakSelf presentViewController:tip animated:YES completion:nil];
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)newGroupTapped {
    CreateGroupViewController *page = [[CreateGroupViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^(NSString *gid) {
        [weakSelf reloadAll];
        if (gid.length) {
            ChatViewController *chat = [[ChatViewController alloc] initWithKey:[NSString stringWithFormat:@"g:%@", gid]];
            [weakSelf.navigationController pushViewController:chat animated:YES];
        }
    };
    [self.navigationController pushViewController:page animated:YES];
}

- (void)legacy_newGroupTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新建群聊" message:@"给群取个名字" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"群名称"; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"下一步" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *name = alert.textFields.firstObject.text ?: @"群聊";
        PickFriendsViewController *pick = [[PickFriendsViewController alloc] init];
        pick.groupName = name;
        pick.modalPresentationStyle = UIModalPresentationPageSheet;
        [weakSelf presentViewController:pick animated:YES completion:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
