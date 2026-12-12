#import "LGUmbrella.h"

#pragma mark - 加好友页

@implementation FriendRequestViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 200, 34), @"添加好友", 24, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped))];

    [self.view addSubview:LBL(CGRectMake(16, 116, w - 32, 16), @"对方 UID", 11, UIFontWeightSemibold, M3Primary())];
    self.uidField = FIELD(CGRectMake(16, 136, w - 32, 46), @"例如 42", NO);
    self.uidField.keyboardType = UIKeyboardTypeNumberPad;
    [self.view addSubview:self.uidField];

    [self.view addSubview:LBL(CGRectMake(16, 194, w - 32, 16), @"验证消息", 11, UIFontWeightSemibold, M3Primary())];
    self.msgField = FIELD(CGRectMake(16, 214, w - 32, 46), @"我是…", NO);
    [self.view addSubview:self.msgField];

    self.sendButton = FILLED(CGRectMake(16, 282, w - 32, 46), @"发送好友请求", self, @selector(sendTapped));
    [self.view addSubview:self.sendButton];
    self.keeper = [LGKeyboardKeeper keep:self.sendButton gap:12];
    self.hint = LBL(CGRectMake(16, 344, w - 32, 40), @"", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.hint];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)sendTapped {
    NSString *uid = [self.uidField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (uid.length < 1) { self.hint.text = @"请填写对方 UID"; return; }
    if ([uid isEqualToString:LGMeId()]) { self.hint.text = @"不能添加自己"; return; }
    self.hint.text = @"正在发送…";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": self.msgField.text ?: @""}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.hint.text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发送失败");
            return;
        }
        self_.hint.text = @"请求已发送，等待对方同意";
        [[LGChatStore shared] refreshMeta];
    }];
}

@end

@implementation AddFriendViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIButton *back = BTN(CGRectMake(10, 52, 40, 40), @"", self, @selector(backTapped));
    [back setImage:LGIconImage(@"chevron.left", 22) forState:UIControlStateNormal];
    back.tintColor = M3Primary();
    [self.view addSubview:back];
    [self.view addSubview:LBL(CGRectMake(56, 54, w - 120, 32), @"添加好友", 22, UIFontWeightBold, M3OnSurface())];

    UIView *searchBox = [[UIView alloc] initWithFrame:CGRectMake(16, 100, w - 32, 42)];
    searchBox.backgroundColor = M3High();
    searchBox.layer.cornerRadius = 21;
    searchBox.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:searchBox];
    UIImageView *mag = [[UIImageView alloc] initWithFrame:CGRectMake(14, 12, 18, 18)];
    mag.image = LGIconImage(@"magnifyingglass", 17);
    mag.tintColor = M3Variant();
    [searchBox addSubview:mag];
    self.uidField = FIELD(CGRectMake(40, 0, w - 32 - 48, 42), @"搜索昵称或 UID", NO);
    self.uidField.backgroundColor = [UIColor clearColor];
    self.uidField.delegate = self;
    [self.uidField addTarget:self action:@selector(queryChanged) forControlEvents:UIControlEventEditingChanged];
    [searchBox addSubview:self.uidField];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 152, w, self.view.bounds.size.height - 152) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 64;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];

    UILabel *hint = LBL(CGRectMake(16, 200, w - 32, 40), @"输入昵称或 UID 搜索用户", 13, UIFontWeightRegular, M3Variant());
    hint.textAlignment = NSTextAlignmentCenter;
    hint.tag = 8301;
    [self.view addSubview:hint];

    self.candidates = @[];
    [self loadUsers];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 152, w, self.view.bounds.size.height - 152);
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField { [textField resignFirstResponder]; return YES; }

- (void)queryChanged {
    NSString *q = [self.uidField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    UIView *hint = [self.view viewWithTag:8301];
    hint.hidden = q.length > 0;
    [self.table reloadData];
}

- (void)loadUsers {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/users" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *users = [json[@"users"] isKindOfClass:[NSArray class]] ? json[@"users"] : @[];
        NSMutableArray *list = [NSMutableArray array];
        NSInteger me = [STR(LGMeId()) integerValue];
        for (NSDictionary *user in users) {
            if (![user isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *uid = STR(user[@"id"]);
            if (!uid.length || [uid integerValue] == me) { continue; }
            [list addObject:user];
        }
        self_.candidates = list;
        [self_.table reloadData];
    }];
}

- (NSArray *)filtered {
    NSString *q = [[self.uidField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    if (!q.length) { return @[]; }
    NSMutableArray *out = [NSMutableArray array];
    for (NSDictionary *user in self.candidates) {
        NSString *name = STR(user[@"name"]);
        NSString *uid = STR(user[@"id"]);
        if ([[name lowercaseString] containsString:q] || [uid containsString:q]) { [out addObject:user]; }
    }
    return out;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self filtered].count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"friendSearch"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"friendSearch"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *old in cell.contentView.subviews) { [old removeFromSuperview]; }
    NSDictionary *user = [self filtered][indexPath.row];
    NSString *name = STR(user[@"name"]);
    if (!name.length) { name = @"用户"; }

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(16, 12, 40, 40)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = 20;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    NSString *av = AbsoluteURL(STR(user[@"avatar"]));
    if (av.length) {
        [LGMedia imageFor:av completion:^(UIImage *image) { if (image) { avatar.image = image; } }];
    } else {
        UILabel *initial = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?", 17, UIFontWeightSemibold, M3Primary());
        initial.textAlignment = NSTextAlignmentCenter;
        [avatar addSubview:initial];
    }

    [cell.contentView addSubview:LBL(CGRectMake(68, 12, tableView.bounds.size.width - 160, 20), name, 15, UIFontWeightMedium, M3OnSurface())];
    [cell.contentView addSubview:LBL(CGRectMake(68, 33, tableView.bounds.size.width - 160, 16), [NSString stringWithFormat:@"UID %@", STR(user[@"id"])], 11, UIFontWeightRegular, M3Variant())];

    UIButton *add = FILLED(CGRectMake(tableView.bounds.size.width - 88, 16, 72, 32), @"添加", self, @selector(addTapped:));
    add.tag = [STR(user[@"id"]) integerValue];
    add.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    [cell.contentView addSubview:add];
    return cell;
}

- (void)addTapped:(UIButton *)sender {
    NSInteger uid = sender.tag;
    if (uid <= 0) { return; }
    sender.enabled = NO;
    [LGAPI post:@"/friend_req" body:@{@"to": @(uid), @"msg": @""} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            sender.enabled = YES;
            BOOL ok = !error && [json[@"ok"] boolValue] != NO;
            LGToast(ok ? @"请求已发送" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发送失败"));
            if (ok) { [sender setTitle:@"已发送" forState:UIControlStateNormal]; sender.alpha = 0.5; }
        });
    }];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)sendTapped {}

@end
