#import "ChatSettingsViewController.h"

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
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.isGroup ? 3 : 5; }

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
    NSArray *titles = self.isGroup ? @[@"群资料", @"消息免打扰", @"置顶会话"]
                                   : @[@"查看对方资料", @"消息免打扰", @"置顶会话", @"拉入黑名单", @"删除好友"];
    NSInteger index = indexPath.row;
    cell.textLabel.text = titles[index];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    if (self.isGroup && index == 0) { cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator; return cell; }
    if (!self.isGroup && (index == 0 || index >= 3)) {
        cell.textLabel.textColor = index >= 3 ? [UIColor colorWithRed:0.85 green:0.20 blue:0.25 alpha:1.0] : M3OnSurface();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    NSInteger toggleIndex = self.isGroup ? index - 1 : index - 1;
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
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.isGroup) {
        if (indexPath.row == 0) {
            GroupInfoViewController *page = [[GroupInfoViewController alloc] initWithGid:self.gid];
            [self.navigationController pushViewController:page animated:YES];
        }
        return;
    }
    NSInteger uid = [self peerUid];
    if (uid <= 0) { return; }
    if (indexPath.row == 0) {
        NSDictionary *person = [LGChatStore shared].people[@(uid)];
        NSDictionary *user = person ?: @{@"id": @(uid)};
        UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    if (indexPath.row == 3) {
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
    if (indexPath.row == 4) {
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
