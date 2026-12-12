static void LGToast(NSString *text) {
    if (!text.length) { return; }
    UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
    UILabel *label = LBL(CGRectMake(24, window.bounds.size.height - 160, window.bounds.size.width - 48, 40), text, 13, UIFontWeightMedium, [UIColor whiteColor]);
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 2;
    label.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.95];
    label.layer.cornerRadius = 14;
    label.layer.cornerCurve = kCACornerCurveContinuous;
    label.clipsToBounds = YES;
    label.alpha = 0;
    [window addSubview:label];
    [UIView animateWithDuration:0.2 animations:^{ label.alpha = 1; } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.25 delay:2.0 options:UIViewAnimationOptionCurveEaseIn animations:^{ label.alpha = 0; }
                         completion:^(BOOL finished) { [label removeFromSuperview]; }];
    }];
}

#pragma mark - 接口中心

@implementation APICenterViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 90, 34), @"接口中心", 24, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:LBL(CGRectMake(16, 88, w - 32, 20),
                             [NSString stringWithFormat:@"后端 0.php 全部 %lu 个接口，点进去填参数即可真实调用", (unsigned long)APICatalog().count],
                             11, UIFontWeightRegular, M3Variant())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 112, w, self.view.bounds.size.height - 112) style:UITableViewStylePlain];
    table.backgroundColor = [UIColor clearColor];
    table.separatorStyle = UITableViewCellSeparatorStyleNone;
    table.dataSource = self;
    table.delegate = self;
    table.rowHeight = 56;
    table.tag = 800;
    [self.view addSubview:table];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (NSArray *)groups {
    NSMutableArray *groups = [NSMutableArray array];
    for (NSString *name in @[@"消息", @"好友", @"群聊", @"视频与动态", @"表情", @"账号与系统", @"插件", @"素材与管理"]) {
        NSMutableArray *rows = [NSMutableArray array];
        for (NSDictionary *entry in APICatalog()) {
            if ([STR(entry[@"group"]) isEqualToString:name]) { [rows addObject:entry]; }
        }
        if (rows.count) { [groups addObject:@{@"name": name, @"rows": rows}]; }
    }
    return groups;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return [self groups].count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [[self groups][section][@"rows"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    NSDictionary *group = [self groups][section];
    return [NSString stringWithFormat:@"%@（%lu）", STR(group[@"name"]), (unsigned long)[group[@"rows"] count]];
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    UITableViewHeaderFooterView *header = (UITableViewHeaderFooterView *)view;
    header.textLabel.textColor = M3Primary();
    header.textLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"api"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"api"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *entry = [self groups][indexPath.section][@"rows"][indexPath.row];
    cell.textLabel.text = STR(entry[@"path"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSArray *fields = entry[@"fields"];
    cell.detailTextLabel.text = fields.count ? [NSString stringWithFormat:@"参数：%@", [fields componentsJoinedByString:@", "]] : @"无参数";
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *entry = [self groups][indexPath.section][@"rows"][indexPath.row];
    APIRequestViewController *page = [[APIRequestViewController alloc] initWithEntry:entry];
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 单个接口调用页

@implementation APIRequestViewController

- (instancetype)initWithEntry:(NSDictionary *)entry {
    self = [super init];
    if (self) { _entry = [entry copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.tag = 801;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scroll];

    UIButton *back = BTN(CGRectMake(6, 48, 44, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [scroll addSubview:back];
    [scroll addSubview:LBL(CGRectMake(52, 54, w - 120, 30), STR(self.entry[@"path"]), 20, UIFontWeightBold, M3OnSurface())];

    UISegmentedControl *method = [[UISegmentedControl alloc] initWithItems:@[@"GET", @"POST"]];
    method.frame = CGRectMake(16, 96, 140, 32);
    method.selectedSegmentIndex = [self.entry[@"get"] boolValue] ? 0 : 1;
    method.tag = 802;
    [scroll addSubview:method];

    CGFloat y = 142;
    self.fields = [NSMutableArray array];
    NSArray *names = self.entry[@"fields"];
    if (!names.count) {
        [scroll addSubview:LBL(CGRectMake(16, y, w - 32, 20), @"该接口不需要参数", 12, UIFontWeightRegular, M3Variant())];
        y += 34;
    }
    for (NSString *name in names) {
        UILabel *label = LBL(CGRectMake(16, y, w - 32, 16), name, 11, UIFontWeightSemibold, M3Primary());
        [scroll addSubview:label];
        UITextField *field = FIELD(CGRectMake(16, y + 18, w - 32, 42), [NSString stringWithFormat:@"%@（可留空）", name], NO);
        field.tag = 900 + self.fields.count;
        field.delegate = self;
        [scroll addSubview:field];
        [self.fields addObject:@{@"name": name, @"field": field}];
        y += 70;
    }

    UIButton *run = FILLED(CGRectMake(16, y, w - 32, 48), @"执行请求", self, @selector(runTapped));
    [scroll addSubview:run];
    y += 64;

    UILabel *resultTitle = LBL(CGRectMake(16, y, w - 32, 20), @"返回结果", 12, UIFontWeightSemibold, M3Variant());
    [scroll addSubview:resultTitle];
    y += 24;

    UITextView *output = [[UITextView alloc] initWithFrame:CGRectMake(12, y, w - 24, 320)];
    output.tag = 803;
    output.backgroundColor = M3Container();
    output.textColor = M3OnSurface();
    output.font = [UIFont fontWithName:@"Menlo" size:11] ?: [UIFont systemFontOfSize:11];
    output.text = @"等待执行…";
    output.editable = NO;
    output.layer.cornerRadius = 16;
    output.layer.cornerCurve = kCACornerCurveContinuous;
    output.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [scroll addSubview:output];
    y += 332;
    scroll.contentSize = CGSizeMake(w, y + 40);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self.view viewWithTag:801].frame = self.view.bounds;
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)runTapped {
    [self.view endEditing:YES];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    for (NSDictionary *item in self.fields) {
        NSString *text = [item[@"field"] text];
        if (!text.length) { continue; }
        NSString *name = item[@"name"];
        if ([name isEqualToString:@"ids"] || [name isEqualToString:@"members"] || [name isEqualToString:@"mentions"]) {
            NSMutableArray *list = [NSMutableArray array];
            for (NSString *part in [text componentsSeparatedByString:@","]) {
                NSString *trimmed = [part stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if (!trimmed.length) { continue; }
                [list addObject:@([trimmed integerValue])];
            }
            body[name] = list;
        } else if ([name isEqualToString:@"all"] || [name isEqualToString:@"force"] || [name isEqualToString:@"ok"] || [name isEqualToString:@"on"]) {
            body[name] = @([text boolValue]);
        } else if ([name isEqualToString:@"gid"] || [name isEqualToString:@"to"] || [name isEqualToString:@"uid"] || [name isEqualToString:@"id"] ||
                   [name isEqualToString:@"mid"] || [name isEqualToString:@"pid"] || [name isEqualToString:@"cid"] ||
                   [name isEqualToString:@"fid"] || [name isEqualToString:@"comment_id"] || [name isEqualToString:@"reply_to"] ||
                   [name isEqualToString:@"packId"] || [name isEqualToString:@"packid"]) {
            body[name] = @([text integerValue]);
        } else if ([name isEqualToString:@"share"] || [name isEqualToString:@"settings"] || [name isEqualToString:@"permissions"] ||
                   [name isEqualToString:@"stickers"] || [name isEqualToString:@"urls"] || [name isEqualToString:@"mute"] ||
                   [name isEqualToString:@"pinned"]) {
            id json = [NSJSONSerialization JSONObjectWithData:[text dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
            body[name] = json ? json : text;
        } else {
            body[name] = text;
        }
    }
    UISegmentedControl *method = (UISegmentedControl *)[self.view viewWithTag:802];
    NSString *path = STR(self.entry[@"path"]);
    UITextView *output = (UITextView *)[self.view viewWithTag:803];
    output.text = @"请求中…";
    __weak typeof(self) weakSelf = self;
    void (^done)(NSDictionary *, NSError *) = ^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) {
                output.text = [NSString stringWithFormat:@"请求失败\n%@", error.localizedDescription];
                return;
            }
            NSData *data = [NSJSONSerialization dataWithJSONObject:json ?: @{} options:NSJSONWritingPrettyPrinted error:nil];
            NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            output.text = text.length ? text : @"(空响应)";
        });
    };
    if (method.selectedSegmentIndex == 0) { [LGAPI get:path completion:done]; }
    else { [LGAPI post:path body:body completion:done]; }
}

@end

#pragma mark - 加好友页

@implementation AddFriendViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 160, 34), @"添加好友", 24, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    [self.view addSubview:LBL(CGRectMake(16, 100, w - 32, 16), @"对方 UID", 11, UIFontWeightSemibold, M3Primary())];
    self.uidField = FIELD(CGRectMake(16, 118, w - 32, 44), @"例如 42", NO);
    self.uidField.keyboardType = UIKeyboardTypeNumberPad;
    [self.view addSubview:self.uidField];

    [self.view addSubview:LBL(CGRectMake(16, 172, w - 32, 16), @"验证消息", 11, UIFontWeightSemibold, M3Primary())];
    self.msgField = FIELD(CGRectMake(16, 190, w - 32, 44), @"我是…", NO);
    [self.view addSubview:self.msgField];

    [self.view addSubview:FILLED(CGRectMake(16, 250, w - 32, 46), @"发送好友请求", self, @selector(sendTapped))];

    [self.view addSubview:LBL(CGRectMake(16, 312, w - 32, 18), @"可能认识的人", 12, UIFontWeightSemibold, M3Variant())];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 336, w, self.view.bounds.size.height - 380) style:UITableViewStylePlain];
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
    self.table.frame = CGRectMake(0, 336, w, self.view.bounds.size.height - 380);
}

- (void)loadCandidates {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/users" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *users = [json[@"users"] isKindOfClass:[NSArray class]] ? json[@"users"] : @[];
        NSString *me = LGMeId();
        NSMutableArray *list = [NSMutableArray array];
        for (NSDictionary *user in users) {
            if (![user isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *uid = STR(user[@"id"]);
            if (!uid.length || [uid isEqualToString:me]) { continue; }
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

#pragma mark - 建群页

@implementation CreateGroupViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 120, 34), @"新建群聊", 24, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    [self.view addSubview:LBL(CGRectMake(16, 100, w - 32, 16), @"群名称", 11, UIFontWeightSemibold, M3Primary())];
    self.nameField = FIELD(CGRectMake(16, 118, w - 32, 44), @"给群取个名字", NO);
    [self.view addSubview:self.nameField];

    [self.view addSubview:LBL(CGRectMake(16, 172, w - 32, 16), @"选择成员", 11, UIFontWeightSemibold, M3Primary())];
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 196, w, self.view.bounds.size.height - 268) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 56;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];

    [self.view addSubview:FILLED(CGRectMake(16, self.view.bounds.size.height - 64, w - 32, 48), @"创建群聊", self, @selector(createTapped))];
    self.selected = [NSMutableSet set];
    self.friends = [LGChatStore shared].people.allValues ?: @[];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 196, w, self.view.bounds.size.height - 268);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.friends.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"member"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"member"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.tintColor = M3Primary();
    }
    NSDictionary *user = self.friends[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    cell.accessoryType = [self.selected containsObject:STR(user[@"id"])] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = STR(self.friends[indexPath.row][@"id"]);
    if ([self.selected containsObject:uid]) { [self.selected removeObject:uid]; }
    else { [self.selected addObject:uid]; }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)createTapped {
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!name.length) { LGToast(@"先填群名称"); return; }
    NSMutableArray *members = [NSMutableArray array];
    for (NSString *uid in self.selected) { [members addObject:@([uid integerValue])]; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_create" body:@{@"name": name, @"members": members} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(error ? error.localizedDescription : STR(json[@"error"]));
                return;
            }
            NSString *gid = STR(json[@"gid"] ?: json[@"id"]);
            [[LGChatStore shared] refreshMeta];
            [self_.navigationController popViewControllerAnimated:YES];
            if (self_.onDone) { self_.onDone(gid); }
        });
    }];
}

@end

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
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reload)
                                                 name:@"LGChatDidChange" object:nil];
    [self reload];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)reload {
    [self.table reloadData];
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
    return section == 0 ? store.requests.count : store.people.count;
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
    NSArray *people = store.people.allValues;
    NSDictionary *user = people[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    return cell;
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
    NSArray *people = [LGChatStore shared].people.allValues;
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
    NSDictionary *user = [LGChatStore shared].people.allValues[indexPath.row];
    UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 用户资料页

@implementation UserProfileViewController

- (instancetype)initWithUser:(NSDictionary *)user {
    self = [super init];
    if (self) { _user = [user copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIButton *back = BTN(CGRectMake(8, 50, 44, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [self.view addSubview:back];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake((w - 96) / 2, 96, 96, 96)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 24;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.tag = 870;
    [self.view addSubview:avatar];

    UILabel *initial = LBL(avatar.bounds, @"", 30, UIFontWeightBold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 871;
    [avatar addSubview:initial];

    self.nameLabel = LBL(CGRectMake(24, 204, w - 48, 30), @"", 22, UIFontWeightBold, M3OnSurface());
    self.nameLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.nameLabel];

    self.signLabel = LBL(CGRectMake(24, 236, w - 48, 40), @"", 13, UIFontWeightRegular, M3Variant());
    self.signLabel.textAlignment = NSTextAlignmentCenter;
    self.signLabel.numberOfLines = 2;
    [self.view addSubview:self.signLabel];

    self.idLabel = LBL(CGRectMake(24, 280, w - 48, 18), @"", 12, UIFontWeightRegular, M3Variant());
    self.idLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.idLabel];

    [self.view addSubview:FILLED(CGRectMake(24, 320, w - 48, 48), @"发消息", self, @selector(messageTapped))];
    [self.view addSubview:BTN(CGRectMake(24, 380, (w - 60) / 2, 44), @"添加好友", self, @selector(addTapped))];
    [self.view addSubview:BTN(CGRectMake(36 + (w - 60) / 2, 380, (w - 60) / 2, 44), @"拉黑", self, @selector(blockTapped))];
    [self.view addSubview:BTN(CGRectMake(24, 436, w - 48, 44), @"删除好友", self, @selector(deleteTapped))];

    [self applyUser:self.user];
    [self reloadProfile];
}

- (void)applyUser:(NSDictionary *)user {
    NSString *name = STR(user[@"name"]);
    NSString *uid = STR(user[@"id"]);
    self.nameLabel.text = name.length ? name : @"未命名";
    self.signLabel.text = STR(user[@"signature"]);
    self.idLabel.text = [NSString stringWithFormat:@"UID %@", uid];
    UIImageView *avatar = (UIImageView *)[self.view viewWithTag:870];
    UILabel *initial = (UILabel *)[self.view viewWithTag:871];
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *url = AbsoluteURL(user[@"avatar"]);
    if (url.length) {
        [LGMedia imageFor:url completion:^(UIImage *image) {
            if (image) { avatar.image = image; initial.text = @""; }
        }];
    }
}

- (void)reloadProfile {
    NSString *uid = STR(self.user[@"id"]);
    if (!uid.length) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (row) { self_.user = row; [self_ applyUser:row]; }
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)messageTapped {
    NSString *key = [NSString stringWithFormat:@"u:%@", STR(self.user[@"id"])];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:key];
    [self.navigationController pushViewController:chat animated:YES];
}

- (void)addTapped {
    NSString *uid = STR(self.user[@"id"]);
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": @"你好"} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送"));
        });
    }];
}

- (void)blockTapped {
    NSString *uid = STR(self.user[@"id"]);
    [LGAPI post:@"/block" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已加入黑名单"); });
    }];
}

- (void)deleteTapped {
    NSString *uid = STR(self.user[@"id"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_delete" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            LGToast(@"已删除好友");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end
