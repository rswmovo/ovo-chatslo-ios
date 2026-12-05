#import "CreateGroupViewController.h"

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

    self.createButton = FILLED(CGRectMake(16, self.view.bounds.size.height - 64, w - 32, 48), @"创建群聊", self, @selector(createTapped));
    [self.view addSubview:self.createButton];
    self.keeper = [LGKeyboardKeeper keep:self.createButton gap:10];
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
            NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
            NSString *gid = STR(group[@"gid"] ?: group[@"id"]);
            if (!gid.length) { gid = STR(json[@"gid"] ?: json[@"id"]); }
            [[LGChatStore shared] refreshMeta];
            if (self_.onDone) { self_.onDone(gid); }
            [self_.navigationController popViewControllerAnimated:YES];
            if (gid.length) {
                ChatViewController *chat = [[ChatViewController alloc] initWithKey:[NSString stringWithFormat:@"g:%@", gid]];
                [self_.navigationController pushViewController:chat animated:YES];
            }
        });
    }];
}

@end
