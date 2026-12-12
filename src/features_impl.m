static void LGAddHeader(id target, UIViewController *vc, NSString *title) {
    CGFloat w = vc.view.bounds.size.width;
    [vc.view addSubview:LBL(CGRectMake(16, 54, w - 130, 34), title, 24, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(6, 48, 40, 34), @"‹", target, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [vc.view addSubview:back];
}

static UITableView *LGAddTable(UIViewController *vc, id source, CGRect frame) {
    UITableView *table = [[UITableView alloc] initWithFrame:frame style:UITableViewStylePlain];
    table.backgroundColor = [UIColor clearColor];
    table.separatorStyle = UITableViewCellSeparatorStyleNone;
    table.rowHeight = 64;
    table.dataSource = source;
    table.delegate = source;
    [vc.view addSubview:table];
    return table;
}

static void LGUploadImage(UIImage *image, void (^done)(NSString *url)) {
    if (!image) { return; }
    NSData *data = UIImageJPEGRepresentation(image, 0.85);
    NSString *boundary = @"----LGBoundaryLuma";
    NSMutableData *body = [NSMutableData data];
    [body appendData:[[NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"file\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [body appendData:data];
    [body appendData:[[NSString stringWithFormat:@"\r\n--%@--\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:[kAPIBase stringByAppendingString:@"/api/upload"]]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 40;
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    request.HTTPBody = body;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
            id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
            NSString *url = [json isKindOfClass:[NSDictionary class]] ? STR(json[@"url"]) : @"";
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!url.length) { LGToast(error ? error.localizedDescription : @"上传失败"); return; }
                if (done) { done(url); }
            });
        }];
    [task resume];
}

#pragma mark - 功能中心

@implementation FeatureHubViewController

- (NSArray *)entries {
    return @[
        @{@"title": @"表情商店", @"desc": @"表情包浏览 / 下载 / 上传", @"cls": @"StickerStoreViewController"},
        @{@"title": @"发布动态和视频", @"desc": @"/moments 发布，含图片、视频、可见范围", @"cls": @"PublishViewController"},
        @{@"title": @"视频号资料", @"desc": @"名字、头像、简介（/vacc）", @"cls": @"VaccViewController"},
        @{@"title": @"我的资料", @"desc": @"昵称、头像、签名（/profile）", @"cls": @"ProfileEditViewController"},
        @{@"title": @"公告", @"desc": @"/announcement，管理员可发布", @"cls": @"AnnouncementViewController"},
        @{@"title": @"每日签到", @"desc": @"签到、连续天数、排行榜", @"cls": @"CheckinViewController"},
        @{@"title": @"黑名单", @"desc": @"/blocks /block /unblock", @"cls": @"BlockListViewController"},
        @{@"title": @"修改密码", @"desc": @"/change_password", @"cls": @"ChangePasswordViewController"},
        @{@"title": @"插件广场", @"desc": @"列表 / 我的 / 上传 / 审核", @"cls": @"PluginsViewController"},
        @{@"title": @"投稿", @"desc": @"/buddy_list /buddy_upload /buddy_mine", @"cls": @"BuddyViewController"},
        @{@"title": @"字体", @"desc": @"/font_list /font_upload", @"cls": @"FontViewController"},
        @{@"title": @"二维码登录", @"desc": @"/qr_new /qr_poll /qr_cancel", @"cls": @"QRLoginViewController"},
        @{@"title": @"贡献者", @"desc": @"/contributors", @"cls": @"ContributorsViewController"},
        @{@"title": @"管理员", @"desc": @"封禁 / 下架 / 备份", @"cls": @"AdminViewController"}
    ];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"功能中心");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self entries].count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"hub"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"hub"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *entry = [self entries][indexPath.row];
    cell.textLabel.text = STR(entry[@"title"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = STR(entry[@"desc"]);
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *cls = STR([self entries][indexPath.row][@"cls"]);
    Class klass = NSClassFromString(cls);
    if (!klass) { LGToast(@"页面不存在"); return; }
    UIViewController *page = [[klass alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 群资料

@implementation GroupInfoViewController

- (instancetype)initWithGid:(NSInteger)gid {
    self = [super init];
    if (self) { _gid = gid; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"群资料");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    [self loadGroup];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadGroup {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || ![json[@"group"] isKindOfClass:[NSDictionary class]]) {
            LGToast(error ? error.localizedDescription : STR(json[@"error"]));
            return;
        }
        self_.group = json[@"group"];
        self_.title = STR(self_.group[@"name"]);
        [self_.table reloadData];
    }];
}

- (NSArray *)members { return [self.group[@"members"] isKindOfClass:[NSArray class]] ? self.group[@"members"] : @[]; }
- (BOOL)isOwner { return [STR(self.group[@"my_role"]) isEqualToString:@"owner"]; }
- (BOOL)canManage { return [self isOwner] || [STR(self.group[@"my_role"]) isEqualToString:@"admin"]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) { return @"群公告"; }
    if (section == 1) { return [NSString stringWithFormat:@"成员（%lu）", (unsigned long)[self members].count]; }
    return @"群设置";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) { return 1; }
    if (section == 1) { return [self members].count; }
    return 5;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return indexPath.section == 0 ? 90 : 64;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"gi"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"gi"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    for (UIView *sub in cell.contentView.subviews) { if (sub.tag == 950 || sub.tag == 951) { [sub removeFromSuperview]; } }

    if (indexPath.section == 0) {
        NSString *notice = STR(self.group[@"notice"]);
        UILabel *label = LBL(CGRectMake(16, 8, tableView.bounds.size.width - 120, 64), notice.length ? notice : @"还没有群公告", 13, UIFontWeightRegular, M3OnSurface());
        label.numberOfLines = 3;
        label.tag = 950;
        [cell.contentView addSubview:label];
        if (notice.length && [self.group[@"notice_acked"] boolValue] == NO) {
            UIButton *ack = FILLED(CGRectMake(tableView.bounds.size.width - 96, 28, 68, 30), @"收到", self, @selector(ackNotice));
            ack.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
            ack.tag = 951;
            [cell.contentView addSubview:ack];
        }
        return cell;
    }
    if (indexPath.section == 1) {
        NSDictionary *member = [self members][indexPath.row];
        NSString *role = STR(member[@"role"]);
        cell.textLabel.text = STR(member[@"name"]);
        cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        NSString *roleText = [role isEqualToString:@"owner"] ? @"群主" : ([role isEqualToString:@"admin"] ? @"管理员" : @"");
        cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@  %@", STR(member[@"id"]), roleText];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
        cell.accessoryType = UITableViewCellAccessoryNone;
        return cell;
    }
    NSArray *actions = @[@"邀请好友入群", @"修改群公告", @"设置群头像", @"退出群聊", @"解散群聊"];
    cell.textLabel.text = actions[indexPath.row];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = @"";
    cell.textLabel.textColor = (indexPath.row >= 3) ? [UIColor colorWithRed:1 green:0.45 blue:0.45 alpha:1] : M3OnSurface();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1) {
        NSDictionary *member = [self members][indexPath.row];
        NSString *uid = STR(member[@"id"]);
        if (![uid isEqualToString:LGMeId()] && [self canManage]) {
            [self memberActionFor:uid name:STR(member[@"name"]) role:STR(member[@"role"])];
        }
        return;
    }
    if (indexPath.section != 2) { return; }
    if (indexPath.row == 0) { [self inviteTapped]; }
    else if (indexPath.row == 1) {
        if (![self canManage]) { LGToast(@"仅群主/管理员可改公告"); return; }
        GroupNoticeViewController *page = [[GroupNoticeViewController alloc] initWithGid:self.gid notice:STR(self.group[@"notice"])];
        __weak typeof(self) weakSelf = self;
        page.onDone = ^{ [weakSelf loadGroup]; };
        [self.navigationController pushViewController:page animated:YES];
    } else if (indexPath.row == 2) {
        [self avatarTapped];
    } else if (indexPath.row == 3) {
        __weak typeof(self) weakSelf = self;
        [LGAPI post:@"/group_quit" body:@{@"gid": @(self.gid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[LGChatStore shared] refreshMeta];
                [weakSelf.navigationController popToRootViewControllerAnimated:YES];
            });
        }];
    } else {
        if (![self isOwner]) { LGToast(@"仅群主可解散"); return; }
        __weak typeof(self) weakSelf = self;
        [LGAPI post:@"/group_delete" body:@{@"gid": @(self.gid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[LGChatStore shared] refreshMeta];
                [weakSelf.navigationController popToRootViewControllerAnimated:YES];
            });
        }];
    }
}

- (void)ackNotice {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_notice_ack" body:@{@"gid": @(self.gid)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadGroup]; });
    }];
}

- (void)memberActionFor:(NSString *)uid name:(NSString *)name role:(NSString *)role {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:name message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    if ([role isEqualToString:@"member"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"设为管理员" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_set_admin" uid:uid]; }]];
    } else if ([role isEqualToString:@"admin"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"取消管理员" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_unset_admin" uid:uid]; }]];
    }
    if ([self isOwner]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"转让群主" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_transfer" uid:uid]; }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"移出群聊" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_remove" uid:uid]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)groupOp:(NSString *)path uid:(NSString *)uid {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:path body:@{@"gid": @(self.gid), @"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            [[LGChatStore shared] refreshMeta];
            [weakSelf loadGroup];
        });
    }];
}

- (void)inviteTapped {
    MemberPickerViewController *page = [[MemberPickerViewController alloc] init];
    page.gid = self.gid;
    [self.navigationController pushViewController:page animated:YES];
}

- (void)avatarTapped {
    if (![self canManage]) { LGToast(@"仅群主/管理员可改头像"); return; }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadImage(image, ^(NSString *url) {
            [LGAPI post:@"/group_avatar" body:@{@"gid": @(weakSelf.gid), @"avatar": url} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [[LGChatStore shared] refreshMeta];
                    [weakSelf loadGroup];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - 群公告编辑

@implementation GroupNoticeViewController

- (instancetype)initWithGid:(NSInteger)gid notice:(NSString *)notice {
    self = [super init];
    if (self) { _gid = gid; _notice = [notice copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"群公告");
    CGFloat w = self.view.bounds.size.width;
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(16, 110, w - 32, 220)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont systemFontOfSize:14];
    text.text = self.notice ?: @"";
    text.layer.cornerRadius = 16;
    text.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:text];
    self.textView = text;
    [self.view addSubview:FILLED(CGRectMake(16, 348, w - 32, 48), @"保存公告", self, @selector(saveTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)saveTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_notice" body:@{@"gid": @(self.gid), @"notice": self.textView.text ?: @""} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            LGToast(@"公告已更新");
            if (weakSelf.onDone) { weakSelf.onDone(); }
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

#pragma mark - 邀请入群

@implementation MemberPickerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"邀请好友");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.friends = [LGChatStore shared].people.allValues ?: @[];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.friends.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pickm"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"pickm"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *user = self.friends[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = STR(self.friends[indexPath.row][@"id"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_add" body:@{@"gid": @(self.gid), @"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : @"已邀请");
            [[LGChatStore shared] refreshMeta];
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

#pragma mark - 聊天设置

@implementation ChatSettingsViewController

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
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.isGroup ? 3 : 2; }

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
    NSArray *titles = self.isGroup ? @[@"群资料", @"消息免打扰", @"置顶会话"] : @[@"消息免打扰", @"置顶会话"];
    NSInteger index = indexPath.row;
    cell.textLabel.text = titles[index];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    if (self.isGroup && index == 0) { cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator; return cell; }
    NSInteger toggleIndex = self.isGroup ? index - 1 : index;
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

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.isGroup && indexPath.row == 0) {
        GroupInfoViewController *page = [[GroupInfoViewController alloc] initWithGid:self.gid];
        [self.navigationController pushViewController:page animated:YES];
    }
}

@end

#pragma mark - 表情商店

@implementation StickerStoreViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"表情商店");
    CGFloat w = self.view.bounds.size.width;
    self.segment = [[UISegmentedControl alloc] initWithItems:@[@"表情包", @"我的"]];
    self.segment.frame = CGRectMake(16, 100, 170, 32);
    self.segment.selectedSegmentIndex = 0;
    [self.segment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.segment];
    UIButton *upload = BTN(CGRectMake(w - 110, 100, 94, 32), @"上传表情", self, @selector(uploadTapped));
    upload.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:upload];
    self.table = LGAddTable(self, self, CGRectMake(0, 144, w, self.view.bounds.size.height - 144));
    [self loadPacks];
    [self loadMine];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)segmentChanged { [self.table reloadData]; }

- (void)loadPacks {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_pack_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        self_.packs = [json[@"packs"] isKindOfClass:[NSArray class]] ? json[@"packs"] : @[];
        [self_.table reloadData];
    }];
}

- (void)loadMine {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_mine" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *packs = [json[@"packs"] isKindOfClass:[NSArray class]] ? json[@"packs"] : @[];
        NSArray *stickers = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        self_.mine = packs.count ? packs : stickers;
        [self_.table reloadData];
    }];
}

- (NSArray *)current {
    return self.segment.selectedSegmentIndex == 0 ? (self.packs ?: @[]) : (self.mine ?: @[]);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return [self current].count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pack"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"pack"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *item = [self current][indexPath.row];
    NSString *name = STR(item[@"name"]);
    cell.textLabel.text = name.length ? name : STR(item[@"sid"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · 下载 %@ · %@ 张",
                                 STR(item[@"authorName"] ?: item[@"author"]), STR(item[@"downloads"]), STR(item[@"count"] ?: item[@"total"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    if ([STR(item[@"kind"]) isEqualToString:@"sticker"] || STR(item[@"sid"]).length) {
        NSString *url = AbsoluteURL(item[@"url"]);
        if (url.length) {
            [LGMedia imageFor:url completion:^(UIImage *image) {
                if (image) { cell.imageView.image = image; [cell setNeedsLayout]; }
            }];
        }
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *item = [self current][indexPath.row];
    if (self.segment.selectedSegmentIndex == 0) {
        StickerPackViewController *page = [[StickerPackViewController alloc] initWithPack:item];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    NSString *sid = STR(item[@"sid"] ?: item[@"id"]);
    NSString *url = AbsoluteURL(item[@"url"]);
    if (sid.length && url.length) { LGStickerURLForSid(sid); gStickerURLs[sid] = url; LGToast(@"已加入可用表情"); }
}

- (void)uploadTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"上传表情" message:@"填写名字和图片地址" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"表情名"; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"图片 URL（可先上传图片）"; }];
    UIAlertAction *pick = [UIAlertAction actionWithTitle:@"选图片上传" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        UIImagePickerController *picker = [[UIImagePickerController alloc] init];
        picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
    }];
    [alert addAction:pick];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"提交" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *name = alert.textFields.firstObject.text ?: @"表情";
        NSString *url = alert.textFields.lastObject.text ?: @"";
        if (!url.length) { LGToast(@"需要图片地址"); return; }
        [LGAPI post:@"/sticker_upload" body:@{@"name": name, @"type": @"image", @"url": url} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                LGToast(error ? error.localizedDescription : @"已提交，等待审核");
                [weakSelf loadMine];
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadImage(image, ^(NSString *url) {
            [LGAPI post:@"/sticker_upload" body:@{@"name": @"我的表情", @"type": @"image", @"url": url} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已提交，等待审核"); });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - 表情包详情

@implementation StickerPackViewController

- (instancetype)initWithPack:(NSDictionary *)pack {
    self = [super init];
    if (self) { _pack = [pack copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, STR(self.pack[@"name"]).length ? STR(self.pack[@"name"]) : @"表情包");
    CGFloat w = self.view.bounds.size.width;
    self.info = LBL(CGRectMake(16, 100, w - 32, 40),
                    [NSString stringWithFormat:@"作者 %@ · 下载 %@", STR(self.pack[@"authorName"]), STR(self.pack[@"downloads"])],
                    12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.info];
    self.grid = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 140, w, self.view.bounds.size.height - 210)];
    [self.view addSubview:self.grid];
    [self.view addSubview:FILLED(CGRectMake(16, self.view.bounds.size.height - 64, w - 32, 48), @"下载并添加", self, @selector(downloadTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)downloadTapped {
    NSString *sid = STR(self.pack[@"id"] ?: self.pack[@"sid"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/sticker_download" body:@{@"sid": sid} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            NSArray *urls = [json[@"urls"] isKindOfClass:[NSArray class]] ? json[@"urls"] : @[];
            [self_ renderURLs:urls];
            LGToast([NSString stringWithFormat:@"已添加 %lu 张表情", (unsigned long)urls.count]);
        });
    }];
}

- (void)renderURLs:(NSArray *)urls {
    for (UIView *sub in self.grid.subviews) { [sub removeFromSuperview]; }
    CGFloat size = (self.view.bounds.size.width - 64) / 3;
    for (NSUInteger i = 0; i < urls.count; i++) {
        UIImageView *image = [[UIImageView alloc] initWithFrame:CGRectMake(16 + (i % 3) * (size + 8), 8 + (i / 3) * (size + 8), size, size)];
        image.backgroundColor = M3High();
        image.layer.cornerRadius = 14;
        image.layer.cornerCurve = kCACornerCurveContinuous;
        image.clipsToBounds = YES;
        image.contentMode = UIViewContentModeScaleAspectFill;
        [self.grid addSubview:image];
        NSString *url = AbsoluteURL(urls[i]);
        [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }];
    }
    self.grid.contentSize = CGSizeMake(self.view.bounds.size.width, 8 + ((urls.count + 2) / 3) * (size + 8));
}

@end

#pragma mark - 发布动态/视频

@implementation PublishViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"发布动态");
    CGFloat w = self.view.bounds.size.width;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 96, w, self.view.bounds.size.height - 96)];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scroll];

    self.contentView = [[UITextView alloc] initWithFrame:CGRectMake(16, 8, w - 32, 120)];
    self.contentView.backgroundColor = M3Container();
    self.contentView.textColor = M3OnSurface();
    self.contentView.font = [UIFont systemFontOfSize:14];
    self.contentView.layer.cornerRadius = 16;
    self.contentView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [scroll addSubview:self.contentView];
    [self.contentView addSubview:LBL(CGRectMake(14, 10, 200, 20), @"说点什么…", 13, UIFontWeightRegular, M3Variant())];

    self.imageField = FIELD(CGRectMake(16, 140, w - 120, 44), @"图片地址（可留空）", NO);
    [scroll addSubview:self.imageField];
    UIButton *pickImage = BTN(CGRectMake(w - 100, 140, 84, 44), @"选图片", self, @selector(pickImage));
    pickImage.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [scroll addSubview:pickImage];

    self.videoField = FIELD(CGRectMake(16, 196, w - 32, 44), @"视频地址（可留空）", NO);
    [scroll addSubview:self.videoField];

    self.visibility = [[UISegmentedControl alloc] initWithItems:@[@"公开", @"仅好友"]];
    self.visibility.frame = CGRectMake(16, 252, w - 32, 32);
    self.visibility.selectedSegmentIndex = 0;
    [scroll addSubview:self.visibility];

    [scroll addSubview:FILLED(CGRectMake(16, 300, w - 32, 48), @"发布", self, @selector(publishTapped))];

    [scroll addSubview:LBL(CGRectMake(16, 364, w - 32, 18), @"视频号资料（/vacc）", 12, UIFontWeightSemibold, M3Variant())];
    self.vaccName = FIELD(CGRectMake(16, 386, w - 32, 44), @"视频号名字", NO);
    [scroll addSubview:self.vaccName];
    self.vaccBio = FIELD(CGRectMake(16, 442, w - 32, 44), @"一句话简介", NO);
    [scroll addSubview:self.vaccBio];
    [scroll addSubview:BTN(CGRectMake(16, 498, (w - 44) / 2, 44), @"检查重名", self, @selector(checkName))];
    [scroll addSubview:FILLED(CGRectMake(36 + (w - 44) / 2, 498, (w - 44) / 2, 44), @"保存资料", self, @selector(saveVacc))];
    scroll.contentSize = CGSizeMake(w, 570);

    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.vaccName.text = STR(account[@"name"]);
            self.vaccBio.text = STR(account[@"bio"]);
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)pickImage {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadImage(image, ^(NSString *url) { weakSelf.imageField.text = url; LGToast(@"图片已上传"); });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)publishTapped {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"content"] = self.contentView.text ?: @"";
    body[@"visibility"] = self.visibility.selectedSegmentIndex == 0 ? @"public" : @"friends";
    NSString *image = [self.imageField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *video = [self.videoField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (image.length) { body[@"image"] = image; }
    if (video.length) { body[@"video"] = @{@"url": video}; }
    if (!image.length && !video.length && ![(NSString *)body[@"content"] length]) { LGToast(@"至少写点内容"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/moments" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(error ? error.localizedDescription : STR(json[@"error"]));
                return;
            }
            LGToast(@"已发布");
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFeedLoaded" object:nil];
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

- (void)checkName {
    NSString *name = self.vaccName.text;
    if (!name.length) { LGToast(@"先填名字"); return; }
    [LGAPI post:@"/vacc_check" body:@{@"name": name} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"这个名字可以用"));
        });
    }];
}

- (void)saveVacc {
    NSString *name = self.vaccName.text;
    if (!name.length) { LGToast(@"先填名字"); return; }
    [LGAPI post:@"/vacc" body:@{@"name": name, @"bio": self.vaccBio.text ?: @""} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"视频号已保存"));
        });
    }];
}

@end

#pragma mark - 我的资料

@implementation ProfileEditViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"我的资料");
    CGFloat w = self.view.bounds.size.width;
    NSDictionary *user = [LGSession user];
    self.nameField = FIELD(CGRectMake(16, 110, w - 32, 44), @"昵称", NO);
    self.nameField.text = STR(user[@"name"]);
    [self.view addSubview:self.nameField];
    self.signField = FIELD(CGRectMake(16, 166, w - 32, 44), @"签名", NO);
    [self.view addSubview:self.signField];
    self.avatarField = FIELD(CGRectMake(16, 222, w - 132, 44), @"头像地址", NO);
    [self.view addSubview:self.avatarField];
    UIButton *pick = BTN(CGRectMake(w - 108, 222, 92, 44), @"选头像", self, @selector(pickAvatar));
    pick.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:pick];
    [self.view addSubview:FILLED(CGRectMake(16, 286, w - 32, 48), @"保存", self, @selector(saveTapped))];
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", LGMeId()] completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.signField.text = STR(row[@"signature"]);
            self.avatarField.text = STR(row[@"avatar"]);
            if (!self.nameField.text.length) { self.nameField.text = STR(row[@"name"]); }
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)pickAvatar {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadImage(image, ^(NSString *url) { weakSelf.avatarField.text = url; LGToast(@"头像已上传"); });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = self.nameField.text ?: @"";
    body[@"signature"] = self.signField.text ?: @"";
    if (self.avatarField.text.length) { body[@"avatar"] = self.avatarField.text; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/profile" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            if (user) { [LGSession saveToken:[LGSession token] user:user]; }
            LGToast(@"已保存");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

#pragma mark - 修改密码

@implementation ChangePasswordViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"修改密码");
    CGFloat w = self.view.bounds.size.width;
    self.oldField = FIELD(CGRectMake(16, 110, w - 32, 44), @"原密码", YES);
    [self.view addSubview:self.oldField];
    self.freshField = FIELD(CGRectMake(16, 166, w - 32, 44), @"新密码", YES);
    [self.view addSubview:self.freshField];
    [self.view addSubview:FILLED(CGRectMake(16, 230, w - 32, 48), @"保存", self, @selector(saveTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)saveTapped {
    if (self.freshField.text.length < 3) { LGToast(@"新密码至少 3 位"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/change_password" body:@{@"old_password": self.oldField.text ?: @"", @"new_password": self.freshField.text}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"密码已修改"));
            if (!error && [json[@"ok"] isEqual:@YES]) { [weakSelf.navigationController popViewControllerAnimated:YES]; }
        });
    }];
}

@end

#pragma mark - 黑名单

@implementation BlockListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"黑名单");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 200));
    self.uidField = FIELD(CGRectMake(16, self.view.bounds.size.height - 92, w - 130, 44), @"UID", NO);
    self.uidField.keyboardType = UIKeyboardTypeNumberPad;
    [self.view addSubview:self.uidField];
    UIButton *add = FILLED(CGRectMake(w - 106, self.view.bounds.size.height - 92, 90, 44), @"拉黑", self, @selector(addTapped));
    add.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:add];
    [self loadBlocks];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadBlocks {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/blocks" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        self_.blocks = [json[@"blocks"] isKindOfClass:[NSArray class]] ? json[@"blocks"] : @[];
        [self_.table reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.blocks.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"block"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"block"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSString *uid = STR(self.blocks[indexPath.row]);
    NSDictionary *user = [LGChatStore shared].people[uid];
    cell.textLabel.text = [NSString stringWithFormat:@"%@（UID %@）", STR(user[@"name"]).length ? STR(user[@"name"]) : @"用户", uid];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = STR(self.blocks[indexPath.row]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/unblock" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已解除"); [weakSelf loadBlocks]; });
    }];
}

- (void)addTapped {
    NSString *uid = self.uidField.text;
    if (!uid.length) { LGToast(@"先填 UID"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/block" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            self.uidField.text = @"";
            LGToast(@"已拉黑");
            [weakSelf loadBlocks];
        });
    }];
}

@end

#pragma mark - 签到

@implementation CheckinViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"每日签到");
    CGFloat w = self.view.bounds.size.width;
    self.statLabel = LBL(CGRectMake(16, 100, w - 32, 60), @"加载中…", 14, UIFontWeightRegular, M3OnSurface());
    self.statLabel.numberOfLines = 3;
    [self.view addSubview:self.statLabel];
    [self.view addSubview:FILLED(CGRectMake(16, 168, w - 32, 46), @"签到", self, @selector(checkinTapped))];
    [self.view addSubview:LBL(CGRectMake(16, 224, w - 32, 18), @"连续签到榜", 12, UIFontWeightSemibold, M3Variant())];
    self.table = LGAddTable(self, self, CGRectMake(0, 248, w, self.view.bounds.size.height - 248));
    self.table.rowHeight = 52;
    [self loadData];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadData {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/checkin_my" completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *checkin = [json[@"checkin"] isKindOfClass:[NSDictionary class]] ? json[@"checkin"] : @{};
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.statLabel.text = [NSString stringWithFormat:@"当前连续 %@ 天 · 最长 %@ 天 · 累计 %@ 次\n今天%@签到",
                                    STR(checkin[@"streak"]), STR(checkin[@"best"]), STR(checkin[@"total"]),
                                    [checkin[@"today"] boolValue] ? @"已" : @"还没"];
        });
    }];
    [LGAPI get:@"/checkin_rank" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSArray *rank = [json[@"rank"] isKindOfClass:[NSArray class]] ? json[@"rank"] : @[];
            self_.rank = rank;
            [self_.table reloadData];
        });
    }];
}

- (void)checkinTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/checkin" body:@{} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast([json[@"already"] boolValue] ? @"今天已经签过了" : @"签到成功");
            [weakSelf loadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rank.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"rank"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"rank"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.rank[indexPath.row];
    cell.textLabel.text = [NSString stringWithFormat:@"%ld. %@", (long)(indexPath.row + 1), STR(row[@"name"])];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"连续 %@ 天 · 累计 %@ 次", STR(row[@"streak"]), STR(row[@"total"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

@end

#pragma mark - 公告

@implementation AnnouncementViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"公告");
    CGFloat w = self.view.bounds.size.width;
    self.textView = [[UITextView alloc] initWithFrame:CGRectMake(16, 104, w - 32, 160)];
    self.textView.backgroundColor = M3Container();
    self.textView.textColor = M3OnSurface();
    self.textView.font = [UIFont systemFontOfSize:14];
    self.textView.editable = NO;
    self.textView.layer.cornerRadius = 16;
    self.textView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:self.textView];
    [LGAPI get:@"/announcement" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *text = STR(json[@"announcement"] ?: json[@"text"]);
            self.textView.text = text.length ? text : @"暂无公告";
        });
    }];

    self.editField = FIELD(CGRectMake(16, 282, w - 32, 44), @"管理员可在此发布公告", NO);
    [self.view addSubview:self.editField];
    [self.view addSubview:FILLED(CGRectMake(16, 340, w - 32, 46), @"发布公告（管理员）", self, @selector(setTapped))];
    [self.view addSubview:BTN(CGRectMake(16, 400, w - 32, 44), @"刷新", self, @selector(refreshTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)refreshTapped {
    [LGAPI get:@"/announcement" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *text = STR(json[@"announcement"] ?: json[@"text"]);
            self.textView.text = text.length ? text : @"暂无公告";
        });
    }];
}

- (void)setTapped {
    if (!self.editField.text.length) { LGToast(@"先写公告内容"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/announcement_set" body:@{@"text": self.editField.text, @"force": @NO} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"已发布"));
            [weakSelf refreshTapped];
        });
    }];
}

@end

#pragma mark - 贡献者

@implementation ContributorsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"贡献者");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/contributors" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.items = [json[@"contributors"] isKindOfClass:[NSArray class]] ? json[@"contributors"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"contrib"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"contrib"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(row[@"tag"]), STR(row[@"bio"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

@end

#pragma mark - 插件

@implementation PluginsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"插件广场");
    CGFloat w = self.view.bounds.size.width;
    self.mode = 0;
    UISegmentedControl *segment = [[UISegmentedControl alloc] initWithItems:@[@"广场", @"我的"]];
    segment.frame = CGRectMake(16, 100, 160, 32);
    segment.selectedSegmentIndex = 0;
    [segment addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:segment];
    UIButton *upload = BTN(CGRectMake(w - 100, 100, 84, 32), @"上传插件", self, @selector(uploadTapped));
    upload.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:upload];
    self.table = LGAddTable(self, self, CGRectMake(0, 144, w, self.view.bounds.size.height - 144));
    [self loadMode];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)segmentChanged:(UISegmentedControl *)sender {
    self.mode = sender.selectedSegmentIndex;
    [self loadMode];
}

- (void)loadMode {
    NSString *path = self.mode == 0 ? @"/plugin_list" : @"/plugin_mine";
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.items = [json[@"plugins"] isKindOfClass:[NSArray class]] ? json[@"plugins"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"plugin"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"plugin"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · v%@ · %@", STR(row[@"author"]), STR(row[@"version"]), STR(row[@"desc"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = self.items[indexPath.row];
    NSString *pid = STR(row[@"pid"] ?: row[@"id"]);
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:STR(row[@"name"]) message:STR(row[@"desc"]) preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"下载代码" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [LGAPI get:[NSString stringWithFormat:@"/plugin_download?pid=%@", pid] completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已获取插件代码"); [weakSelf showJSON:json]; });
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"反馈" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        UIAlertController *tip = [UIAlertController alertControllerWithTitle:@"反馈" message:nil preferredStyle:UIAlertControllerStyleAlert];
        [tip addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"问题或建议"; }];
        [tip addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *b) {
            [LGAPI post:@"/plugin_feedback" body:@{@"pid": pid, @"content": tip.textFields.firstObject.text ?: @""} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"反馈已发送"); });
            }];
        }]];
        [weakSelf presentViewController:tip animated:YES completion:nil];
    }]];
    if (self.mode == 1) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"删除插件" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [LGAPI post:@"/plugin_delete" body:@{@"pid": pid, @"id": pid} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已删除"); [weakSelf loadMode]; });
            }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)showJSON:(NSDictionary *)json {
    UIViewController *page = [[UIViewController alloc] init];
    page.view.backgroundColor = M3Surface();
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(16, 80, self.view.bounds.size.width - 32, 400)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont fontWithName:@"Menlo" size:11];
    NSData *data = [NSJSONSerialization dataWithJSONObject:json ?: @{} options:NSJSONWritingPrettyPrinted error:nil];
    text.text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    text.editable = NO;
    text.layer.cornerRadius = 16;
    [page.view addSubview:text];
    [self presentViewController:page animated:YES completion:nil];
}

- (void)uploadTapped {
    PluginUploadViewController *page = [[PluginUploadViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^{ [weakSelf loadMode]; };
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 上传插件

@implementation PluginUploadViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"上传插件");
    CGFloat w = self.view.bounds.size.width;
    self.nameField = FIELD(CGRectMake(16, 100, w - 32, 44), @"插件名", NO);
    [self.view addSubview:self.nameField];
    self.versionField = FIELD(CGRectMake(16, 156, w - 32, 44), @"版本，如 1.0.0", NO);
    [self.view addSubview:self.versionField];
    self.codeView = [[UITextView alloc] initWithFrame:CGRectMake(16, 214, w - 32, 260)];
    self.codeView.backgroundColor = M3Container();
    self.codeView.textColor = M3OnSurface();
    self.codeView.font = [UIFont fontWithName:@"Menlo" size:11];
    self.codeView.layer.cornerRadius = 16;
    self.codeView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:self.codeView];
    [self.view addSubview:FILLED(CGRectMake(16, 486, w - 32, 48), @"提交审核", self, @selector(submitTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)submitTapped {
    if (!self.nameField.text.length || !self.codeView.text.length) { LGToast(@"名字和代码都要填"); return; }
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = self.nameField.text;
    body[@"version"] = self.versionField.text.length ? self.versionField.text : @"1.0.0";
    body[@"lang"] = @"cpl";
    body[@"code"] = self.codeView.text;
    body[@"desc"] = @"";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/plugin_upload" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : @"已提交审核");
            if (!error && weakSelf.onDone) { weakSelf.onDone(); [weakSelf.navigationController popViewControllerAnimated:YES]; }
        });
    }];
}

@end

#pragma mark - 投稿

@implementation BuddyViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"投稿");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 200));
    [self.view addSubview:FILLED(CGRectMake(16, self.view.bounds.size.height - 92, w - 32, 46), @"我要投稿", self, @selector(uploadTapped))];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/buddy_list" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.items = [json[@"buddies"] isKindOfClass:[NSArray class]] ? json[@"buddies"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"buddy"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"buddy"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"tagline"]);
    cell.textLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = STR(row[@"tags"]);
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)uploadTapped {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadImage(image, ^(NSString *url) {
            [LGAPI post:@"/buddy_upload" body:@{@"tagline": @"我的投稿", @"tags": @"自荐", @"image": url}
              completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    LGToast(error ? error.localizedDescription : @"投稿成功");
                    [weakSelf load];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - 字体

@implementation FontViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"字体");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/font_list" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.items = [json[@"fonts"] isKindOfClass:[NSArray class]] ? json[@"fonts"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"font"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"font"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(row[@"family"]), STR(row[@"author"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

@end

#pragma mark - 二维码登录

@implementation QRLoginViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"二维码登录");
    CGFloat w = self.view.bounds.size.width;
    self.codeLabel = LBL(CGRectMake(16, 130, w - 32, 60), @"", 28, UIFontWeightBold, M3Primary());
    self.codeLabel.textAlignment = NSTextAlignmentCenter;
    self.codeLabel.numberOfLines = 2;
    [self.view addSubview:self.codeLabel];
    self.statusLabel = LBL(CGRectMake(16, 200, w - 32, 22), @"", 13, UIFontWeightRegular, M3Variant());
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];
    [self.view addSubview:FILLED(CGRectMake(16, 250, w - 32, 48), @"生成登录码", self, @selector(newCode))];
    [self.view addSubview:BTN(CGRectMake(16, 310, w - 32, 44), @"查询状态", self, @selector(pollStatus))];
    [self.view addSubview:BTN(CGRectMake(16, 368, w - 32, 44), @"取消登录", self, @selector(cancelCode))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)newCode {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/qr_new" body:@{} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.codeLabel.text = STR(json[@"qr"]);
            self_.statusLabel.text = @"等待扫码…";
        });
    }];
}

- (void)pollStatus {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/qr_poll" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) weakSelf_ = weakSelf;
            if (!weakSelf_) { return; }
            weakSelf_.statusLabel.text = [NSString stringWithFormat:@"状态：%@", STR(json[@"status"])];
        });
    }];
}

- (void)cancelCode {
    [LGAPI post:@"/qr_cancel" body:@{} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已取消"); });
    }];
}

@end

#pragma mark - 管理员

@implementation AdminViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"管理员");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 100));
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/admin_list" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.admins = [json[@"admins"] isKindOfClass:[NSArray class]] ? json[@"admins"] : @[];
            [self_.table reloadData];
        });
    }];
    [LGAPI get:@"/admin_banned" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.banned = [json[@"banned"] isKindOfClass:[NSArray class]] ? json[@"banned"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return 5; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"admin"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"admin"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSArray *titles = @[@"封禁用户", @"解封用户", @"下架内容", @"执行备份", @"管理员列表"];
    cell.textLabel.text = titles[indexPath.row];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    if (indexPath.row == 4) {
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu 位管理员 · %lu 个封禁", (unsigned long)self.admins.count, (unsigned long)self.banned.count];
    } else {
        cell.detailTextLabel.text = @"";
    }
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.row == 4) { LGToast([NSString stringWithFormat:@"管理员 %lu 位，封禁 %lu 个", (unsigned long)self.admins.count, (unsigned long)self.banned.count]); return; }
    if (indexPath.row == 3) {
        [LGAPI post:@"/backup" body:@{} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(error ? error.localizedDescription : @"备份完成"); });
        }];
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@[@"封禁用户", @"解封用户", @"下架内容"][indexPath.row]
                                                                  message:@"填写用户 UID" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"UID"; f.keyboardType = UIKeyboardTypeNumberPad; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        NSString *uid = alert.textFields.firstObject.text;
        if (!uid.length) { return; }
        if (indexPath.row == 2) {
            [LGAPI post:@"/admin_takedown" body:@{@"kind": @"moment", @"id": @([uid integerValue]), @"reason": @"违规"} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已下架"); });
            }];
            return;
        }
        BOOL on = indexPath.row == 0;
        [LGAPI post:@"/admin_ban" body:@{@"uid": @([uid integerValue]), @"on": @(on)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                LGToast(error ? error.localizedDescription : (on ? @"已封禁" : @"已解封"));
                [weakSelf.table reloadData];
            });
        }];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
