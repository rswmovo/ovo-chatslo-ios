#import "GroupInfoViewController.h"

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
    NSDictionary *cached = LGGroupCached(self.gid);
    if (cached) {
        self.group = cached;
        self.title = STR(cached[@"name"]);
        [self.table reloadData];
    }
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
        LGGroupStore(self_.gid, json[@"group"]);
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
    if (section == 1) {
        NSString *role = STR(self.group[@"my_role"]);
        NSString *roleText = [role isEqualToString:@"owner"] ? @"我：群主" : ([role isEqualToString:@"admin"] ? @"我：管理员" : @"我：成员");
        return [NSString stringWithFormat:@"成员（%lu）· %@", (unsigned long)[self members].count, roleText];
    }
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
    NSArray *actions = @[@"邀请好友入群", @"修改群公告", @"设置群头像", @"群二维码", @"群待办", @"群投票", @"发起接龙", @"退出群聊", @"解散群聊"];
    cell.textLabel.text = actions[indexPath.row];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = @"";
    cell.textLabel.textColor = (indexPath.row >= 7) ? [UIColor colorWithRed:1 green:0.45 blue:0.45 alpha:1] : M3OnSurface();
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
        GroupQRCodeViewController *page = [[GroupQRCodeViewController alloc] init];
        page.gid = self.gid;
        [self.navigationController pushViewController:page animated:YES];
    } else if (indexPath.row == 4) {
        GroupTodoViewController *page = [[GroupTodoViewController alloc] initWithGid:self.gid];
        [self.navigationController pushViewController:page animated:YES];
    } else if (indexPath.row == 5) {
        GroupPollViewController *page = [[GroupPollViewController alloc] initWithGid:self.gid];
        [self.navigationController pushViewController:page animated:YES];
    } else if (indexPath.row == 6) {
        [self startChainTapped];
    } else if (indexPath.row == 7) {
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

- (void)startChainTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发起接龙" message:@"会 @ 全群成员" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"接龙主题，例如：周末聚餐报名"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"发起" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        if (!title.length) { return; }
        NSMutableDictionary *body = [NSMutableDictionary dictionary];
        body[@"gid"] = @(weakSelf.gid);
        body[@"type"] = @"chain";
        body[@"content"] = [NSString stringWithFormat:@"接龙：%@", title];
        body[@"chain"] = @{@"title": title, @"items": @[]};
        body[@"mentions"] = @[@"all"];
        [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"发起失败"); }
                else { LGToast(@"已发起接龙"); }
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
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
        LGUploadAvatarImage(image, ^(NSString *url) {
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
