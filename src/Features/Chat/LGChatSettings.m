#import "LGUmbrella.h"

#pragma mark - 聊天设置

@implementation GroupPollViewController

- (instancetype)initWithGid:(NSInteger)gid { self = [super init]; if (self) { _gid = gid; _polls = @[]; } return self; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"群投票";
    self.view.backgroundColor = M3Surface();
    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self; self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(createTapped)];
    [self loadPolls];
}

- (void)loadPolls {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_poll?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!error && [json[@"polls"] isKindOfClass:[NSArray class]]) weakSelf.polls = json[@"polls"];
            [weakSelf.table reloadData];
        });
    }];
}

- (void)createTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发起群投票" message:@"第一行主题，第二行选项用逗号分隔" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"投票主题"; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"选项1,选项2,选项3"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"创建" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        NSString *raw = alert.textFields.lastObject.text ?: @"";
        NSArray *opts = [raw componentsSeparatedByString:@","];
        if (!title.length || opts.count < 2) { LGToast(@"标题和至少两个选项都要填"); return; }
        [LGAPI post:@"/group_poll" body:@{@"gid": @(weakSelf.gid), @"action": @"create", @"title": title, @"options": opts} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadPolls]; });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.polls.count; }
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 86; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"poll"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"poll"]; }
    NSDictionary *poll = self.polls[indexPath.row];
    cell.textLabel.text = STR(poll[@"title"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSMutableArray *parts = [NSMutableArray array];
    for (NSDictionary *o in poll[@"options"]) {
        NSInteger count = [o[@"votes"] isKindOfClass:[NSArray class]] ? [o[@"votes"] count] : 0;
        [parts addObject:[NSString stringWithFormat:@"%@ %ld票", STR(o[@"text"]), (long)count]];
    }
    cell.detailTextLabel.text = [parts componentsJoinedByString:@"  ·  "];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    cell.detailTextLabel.numberOfLines = 2;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *poll = self.polls[indexPath.row];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:STR(poll[@"title"]) message:@"选择一项投票" preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (NSDictionary *opt in poll[@"options"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:STR(opt[@"text"]) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [LGAPI post:@"/group_poll" body:@{@"gid": @(weakSelf.gid), @"action": @"vote", @"id": STR(poll[@"id"]), @"options": @[STR(opt[@"id"])]} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadPolls]; });
            }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

@end

@implementation GroupTodoViewController

- (instancetype)initWithGid:(NSInteger)gid {
    self = [super init];
    if (self) { _gid = gid; _todos = @[]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"群待办";
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, self.view.bounds.size.height) style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];
    UIBarButtonItem *add = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addTapped)];
    self.navigationItem.rightBarButtonItem = add;
    [self loadTodos];
}

- (void)loadTodos {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_todo?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!error && [json[@"todos"] isKindOfClass:[NSArray class]]) { weakSelf.todos = json[@"todos"]; }
            [weakSelf.table reloadData];
        });
    }];
}

- (void)addTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新增群待办" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"待办内容"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"添加" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        if (!title.length) { return; }
        [LGAPI post:@"/group_todo" body:@{@"gid": @(weakSelf.gid), @"action": @"add", @"title": title} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.todos.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"todo"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"todo"]; }
    NSDictionary *todo = self.todos[indexPath.row];
    BOOL done = [todo[@"done"] boolValue];
    cell.textLabel.text = STR(todo[@"title"]);
    cell.textLabel.textColor = done ? M3Variant() : M3OnSurface();
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.text = done ? @"已完成" : @"待完成";
    cell.detailTextLabel.textColor = done ? M3Primary() : M3Variant();
    cell.imageView.image = [UIImage systemImageNamed:done ? @"checkmark.circle.fill" : @"circle"];
    cell.imageView.tintColor = done ? M3Primary() : M3Variant();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *todo = self.todos[indexPath.row];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_todo" body:@{@"gid": @(self.gid), @"action": @"toggle", @"id": STR(todo[@"id"])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
    }];
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle != UITableViewCellEditingStyleDelete) { return; }
    NSDictionary *todo = self.todos[indexPath.row];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_todo" body:@{@"gid": @(self.gid), @"action": @"delete", @"id": STR(todo[@"id"])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
    }];
}

@end

@interface ChatSettingsViewController () <PHPickerViewControllerDelegate>
@property (nonatomic, assign) BOOL lgPickingBg;
@end

@implementation ChatSettingsViewController

/* 聊天背景这一行在列表里的位置：群 3，单聊 4 */
- (NSInteger)bgRow { return self.isGroup ? 3 : 4; }

- (instancetype)initWithKey:(NSString *)key {
    self = [super init];
    if (self) { _convKey = [key copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"聊天设置");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    [self loadSettings];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (BOOL)isGroup { return [self.convKey hasPrefix:@"g:"]; }
- (NSInteger)gid { return [[self.convKey substringFromIndex:2] integerValue]; }

- (void)loadSettings {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/settings" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *settings = [json[@"settings"] isKindOfClass:[NSDictionary class]] ? json[@"settings"] : @{};
        self_.muteList = [settings[@"mute"] isKindOfClass:[NSArray class]] ? [settings[@"mute"] mutableCopy] : [NSMutableArray array];
        self_.pinList = [settings[@"pinned"] isKindOfClass:[NSArray class]] ? [settings[@"pinned"] mutableCopy] : [NSMutableArray array];
        [self_.table reloadData];
    }];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.isGroup ? 5 : 8; }

- (NSInteger)peerUid { return self.isGroup ? 0 : [[self.convKey substringFromIndex:2] integerValue]; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"set"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"set"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    NSArray *titles = self.isGroup ? @[@"群资料", @"消息免打扰", @"置顶会话", @"聊天背景", @"清除全部聊天记录"]
                                   : @[@"设置备注", @"查看对方资料", @"消息免打扰", @"置顶会话", @"聊天背景", @"拉入黑名单", @"删除好友", @"清除全部聊天记录"];
    NSInteger index = indexPath.row;
    cell.textLabel.text = titles[index];
    /* 复用回来的 cell 可能还带着上一行的红字，先归位 */
    cell.textLabel.textColor = M3OnSurface();
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    if (index == [self bgRow]) {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    if (self.isGroup && index == 0) { cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator; return cell; }
    if (index == (NSInteger)titles.count - 1) {
        cell.textLabel.textColor = [UIColor colorWithRed:0.85 green:0.20 blue:0.25 alpha:1.0];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    if (!self.isGroup && (index <= 1 || index == 5 || index == 6)) {
        cell.textLabel.textColor = index >= 5 ? [UIColor colorWithRed:0.85 green:0.20 blue:0.25 alpha:1.0] : M3OnSurface();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    NSInteger toggleIndex = self.isGroup ? index - 1 : index - 2;
    NSMutableArray *list = toggleIndex == 0 ? self.muteList : self.pinList;
    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.onTintColor = M3PrimaryContainer();
    toggle.on = [list containsObject:self.convKey];
    toggle.tag = toggleIndex;
    [toggle addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = toggle;
    return cell;
}

- (void)toggleChanged:(UISwitch *)sender {
    NSMutableArray *list = sender.tag == 0 ? self.muteList : self.pinList;
    if (sender.on) { if (![list containsObject:self.convKey]) { [list addObject:self.convKey]; } }
    else { [list removeObject:self.convKey]; }
    NSDictionary *body = @{@"mute": self.muteList ?: @[], @"pinned": self.pinList ?: @[]};
    [LGAPI post:@"/settings" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ if (error) { LGToast(@"保存失败"); } });
    }];
}

#pragma mark - 聊天背景

- (void)chatBgTapped {
    UIView *host = self.view.window ?: self.view;
    UITableViewCell *cell = [self.table cellForRowAtIndexPath:[NSIndexPath indexPathForRow:[self bgRow] inSection:0]];
    CGRect anchor = cell ? [cell convertRect:cell.bounds toView:host] : CGRectMake(20, 160, host.bounds.size.width - 40, 44);
    BOOL has = [LGChatBackground hasForConversation:self.convKey];
    NSMutableArray *items = [NSMutableArray array];
    [items addObject:@{@"title": has ? @"换一张背景" : @"从相册选一张", @"icon": @"photo"}];
    if (has) {
        [items addObject:@{@"title": @"应用到所有聊天", @"icon": @"square.on.square"}];
        [items addObject:@{@"title": @"恢复默认背景", @"icon": @"arrow.counterclockwise", @"danger": @YES}];
    }
    __weak typeof(self) weakSelf = self;
    [LGContextMenuView showInView:host anchor:anchor items:items handler:^(NSInteger index) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (index == 0) {
            [self_ pickChatBg];
        } else if (index == 1) {
            LGToast([LGChatBackground saveAsAllForConversation:self_.convKey] ? @"已应用到所有聊天" : @"先给这个会话设一张");
        } else if (index == 2) {
            [LGChatBackground clearForConversation:self_.convKey];
            LGToast(@"已恢复默认背景");
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatBgChanged" object:nil];
        }
    }];
}

- (void)pickChatBg {
    self.lgPickingBg = YES;
    if (@available(iOS 14.0, *)) {
        PHPickerConfiguration *config = [[PHPickerConfiguration alloc] init];
        config.selectionLimit = 1;
        config.filter = [PHPickerFilter imagesFilter];
        PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
        return;
    }
    self.lgPickingBg = NO;
    LGToast(@"系统版本太低，选不了图");
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!self.lgPickingBg) { return; }
    self.lgPickingBg = NO;
    PHPickerResult *r = results.firstObject;
    if (!r) { return; }
    __weak typeof(self) weakSelf = self;
    [r.itemProvider loadObjectOfClass:[UIImage class] completionHandler:^(UIImage *img, NSError *err) {
        if (![img isKindOfClass:[UIImage class]]) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if ([LGChatBackground saveImage:img forConversation:self_.convKey]) {
                LGToast(@"磨砂背景已应用");
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatBgChanged" object:nil];
            } else {
                LGToast(@"背景没存上，再试一次");
            }
        });
    }];
}

- (void)clearHistory {
    __weak typeof(self) weakSelf = self;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"清除全部聊天记录" message:@"只清空本机记录，对方那边不受影响" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"清除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [[LGChatStore shared] clearMessagesForKey:weakSelf.convKey];
        LGToast(@"聊天记录已清除");
        [weakSelf.navigationController popViewControllerAnimated:YES];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)askRemarkForPeer:(NSInteger)uid {
    NSString *peerName = STR([LGChatStore shared].people[STR(@(uid))][@"name"]);
    NSString *current = LGRemarkGet(uid);
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"备注 %@", peerName.length ? peerName : [NSString stringWithFormat:@"%ld", (long)uid]]
                                                                  message:@"留空保存即恢复原名"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [sheet addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"备注名";
        field.text = current;
    }];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"清除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        LGRemarkSet(uid, nil);
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        [self.navigationController popViewControllerAnimated:YES];
    }]];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        LGRemarkSet(uid, sheet.textFields.firstObject.text);
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        [weakSelf.navigationController popViewControllerAnimated:YES];
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.isGroup) {
        if (indexPath.row == 0) {
            GroupInfoViewController *page = [[GroupInfoViewController alloc] initWithGid:self.gid];
            [self.navigationController pushViewController:page animated:YES];
        } else if (indexPath.row == 3) {
            [self chatBgTapped];
        } else if (indexPath.row == 4) {
            [self clearHistory];
        }
        return;
    }
    NSInteger uid = [self peerUid];
    if (uid <= 0) { return; }
    if (indexPath.row == 0) {
        [self askRemarkForPeer:uid];
        return;
    }
    if (indexPath.row == 1) {
        NSDictionary *person = [LGChatStore shared].people[STR(@(uid))];
        if (!person) { person = [LGChatStore shared].people[@(uid)]; }
        NSMutableDictionary *user = person ? [person mutableCopy] : [NSMutableDictionary dictionary];
        user[@"id"] = @(uid);
        UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    if (indexPath.row == 4) { [self chatBgTapped]; return; }
    if (indexPath.row == 7) { [self clearHistory]; return; }
    if (indexPath.row == 5) {
        __weak typeof(self) weakSelf = self;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"拉入黑名单"
                                                                       message:@"拉黑后对方无法再给你发消息，可在「黑名单」里解除。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"确定拉黑" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [LGAPI post:@"/block" body:@{@"uid": @(uid)} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    LGToast(error ? error.localizedDescription : @"已拉入黑名单");
                    if (!error) { [weakSelf.navigationController popViewControllerAnimated:YES]; }
                });
            }];
        }]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    if (indexPath.row == 6) {
        __weak typeof(self) weakSelf = self;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"删除好友"
                                                                       message:@"删除后聊天记录会保留，对方将从好友列表移除。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [LGAPI post:@"/friend_delete" body:@{@"uid": @(uid)} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    LGToast(error ? error.localizedDescription : @"已删除好友");
                    [[LGChatStore shared] refreshMeta];
                    if (!error) { [weakSelf.navigationController popViewControllerAnimated:YES]; }
                });
            }];
        }]];
        [self presentViewController:alert animated:YES completion:nil];
    }
}

@end
