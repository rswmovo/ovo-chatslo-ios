#import "LGUmbrella.h"

#pragma mark - 管理员

@implementation AdminViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"内容管理");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.table.rowHeight = 72;
    self.videos = @[]; self.comments = @[]; self.stickers = @[]; self.banned = @[]; self.admins = @[];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/admin_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.videos = [json[@"videos"] isKindOfClass:[NSArray class]] ? json[@"videos"] : @[];
        self_.comments = [json[@"comments"] isKindOfClass:[NSArray class]] ? json[@"comments"] : @[];
        self_.stickers = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        [self_.table reloadData];
    }];
    [LGAPI get:@"/admin_banned" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.banned = [json[@"banned"] isKindOfClass:[NSArray class]] ? json[@"banned"] : @[];
        [self_.table reloadData];
    }];
}

- (NSArray *)rowsForSection:(NSInteger)section {
    if (section == 0) { return self.videos; }
    if (section == 1) { return self.comments; }
    if (section == 2) { return self.stickers; }
    if (section == 3) { return self.banned; }
    return @[];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 5; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 4) { return 2; }
    return MAX(1, (NSInteger)[self rowsForSection:section].count);
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) { return [NSString stringWithFormat:@"视频（%lu）", (unsigned long)self.videos.count]; }
    if (section == 1) { return [NSString stringWithFormat:@"评论（%lu）", (unsigned long)self.comments.count]; }
    if (section == 2) { return [NSString stringWithFormat:@"表情（%lu）", (unsigned long)self.stickers.count]; }
    if (section == 3) { return [NSString stringWithFormat:@"已封禁用户（%lu）", (unsigned long)self.banned.count]; }
    return @"其他操作";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"admin"];
    cell.backgroundColor = M3Container();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.textColor = M3OnSurface();
    cell.detailTextLabel.textColor = M3Variant();

    if (indexPath.section == 4) {
        cell.textLabel.text = indexPath.row == 0 ? @"执行备份" : @"封禁用户（按 UID）";
        cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        cell.detailTextLabel.text = indexPath.row == 0 ? @"把当前数据打包备份" : @"输入对方 UID 进行封禁";
        cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
        return cell;
    }

    NSArray *rows = [self rowsForSection:indexPath.section];
    if (!rows.count) {
        cell.textLabel.text = @"暂无内容";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
        return cell;
    }
    NSDictionary *row = rows[indexPath.row];
    if (indexPath.section == 0) {
        NSString *content = STR(row[@"content"]);
        cell.textLabel.text = content.length ? content : [NSString stringWithFormat:@"视频 #%@", STR(row[@"id"])];
        cell.detailTextLabel.text = [NSString stringWithFormat:@"作者：%@ · ID %@", STR(row[@"author"]), STR(row[@"id"])];
    } else if (indexPath.section == 1) {
        cell.textLabel.text = STR(row[@"content"]);
        cell.detailTextLabel.text = [NSString stringWithFormat:@"作者：%@ · 所属动态 %@", STR(row[@"author"]), STR(row[@"moment_id"])];
    } else if (indexPath.section == 2) {
        cell.textLabel.text = STR(row[@"name"]);
        cell.detailTextLabel.text = [NSString stringWithFormat:@"作者：%@ · SID %@", STR(row[@"author"]), STR(row[@"sid"])];
    } else {
        cell.textLabel.text = STR(row[@"name"]);
        cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(row[@"id"])];
    }
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];

    UIButton *action = [UIButton buttonWithType:UIButtonTypeSystem];
    action.frame = CGRectMake(0, 0, 64, 32);
    action.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [action setTitle:(indexPath.section == 3 ? @"解封" : @"下架") forState:UIControlStateNormal];
    [action setTitleColor:[UIColor colorWithRed:0.92 green:0.28 blue:0.32 alpha:1] forState:UIControlStateNormal];
    action.layer.borderColor = [UIColor colorWithRed:0.92 green:0.28 blue:0.32 alpha:0.5].CGColor;
    action.layer.borderWidth = 1;
    action.layer.cornerRadius = 16;
    action.tag = indexPath.section * 1000 + indexPath.row;
    [action addTarget:self action:(indexPath.section == 3 ? @selector(unbanTapped:) : @selector(takedownTapped:))
      forControlEvents:UIControlEventTouchUpInside];
    cell.accessoryView = action;
    return cell;
}

- (void)takedownTapped:(UIButton *)sender {
    NSInteger section = sender.tag / 1000;
    NSInteger row = sender.tag % 1000;
    NSArray *rows = [self rowsForSection:section];
    if (row < 0 || row >= (NSInteger)rows.count) { return; }
    NSDictionary *item = rows[row];
    NSString *kind = section == 0 ? @"video" : (section == 1 ? @"comment" : @"sticker");
    NSString *ident = section == 2 ? STR(item[@"sid"]) : STR(item[@"id"]);
    if (!ident.length) { LGToast(@"这条内容没有可用的 ID"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/admin_takedown" body:@{@"kind": kind, @"id": ident, @"reason": @"违规"}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            LGToast(error ? error.localizedDescription : STR(json[@"error"]));
            return;
        }
        LGToast(@"已下架");
        [self_ load];
    }];
}

- (void)unbanTapped:(UIButton *)sender {
    NSInteger row = sender.tag % 1000;
    if (row < 0 || row >= (NSInteger)self.banned.count) { return; }
    NSDictionary *user = self.banned[row];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/admin_ban" body:@{@"uid": STR(user[@"id"]), @"on": @NO}
      completion:^(NSDictionary *json, NSError *error) {
        if (error) { LGToast(error.localizedDescription); return; }
        LGToast(@"已解封");
        [weakSelf load];
    }];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != 4) { return; }
    __weak typeof(self) weakSelf = self;
    if (indexPath.row == 0) {
        [LGAPI post:@"/backup" body:@{} completion:^(NSDictionary *json, NSError *error) {
            LGToast(error ? error.localizedDescription : @"备份完成");
        }];
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"封禁用户" message:@"输入要封禁的用户 UID"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"UID";
        field.keyboardType = UIKeyboardTypeNumberPad;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"封禁" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSString *uid = alert.textFields.firstObject.text;
        if (!uid.length) { return; }
        [LGAPI post:@"/admin_ban" body:@{@"uid": uid, @"on": @YES} completion:^(NSDictionary *json, NSError *error) {
            if (error) { LGToast(error.localizedDescription); return; }
            LGToast(@"已封禁");
            [weakSelf load];
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
