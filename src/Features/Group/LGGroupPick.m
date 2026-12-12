#import "LGUmbrella.h"

#pragma mark - 选好友建群

@implementation PickFriendsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.selected = [NSMutableSet set];
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(24, 22, w - 140, 28), @"选择群成员", 22, UIFontWeightBold, M3OnSurface())];
    UIButton *done = FILLED(CGRectMake(w - 96, 20, 76, 34), @"创建", self, @selector(createTapped));
    done.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:done];
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 62, w, self.view.bounds.size.height - 100) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 60;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [LGChatStore shared].people.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pick"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"pick"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSDictionary *user = [LGChatStore shared].people.allValues[indexPath.row];
    NSString *name = STR(user[@"name"]);
    NSString *uid = STR(user[@"id"]);
    cell.textLabel.text = [NSString stringWithFormat:@"%@  ·  UID %@", name.length ? name : @"未命名", uid];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.imageView.image = nil;
    cell.accessoryType = [self.selected containsObject:uid] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    cell.tintColor = M3Primary();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *user = [LGChatStore shared].people.allValues[indexPath.row];
    NSString *uid = STR(user[@"id"]);
    if ([self.selected containsObject:uid]) { [self.selected removeObject:uid]; }
    else { [self.selected addObject:uid]; }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)createTapped {
    if (!self.selected.count) { return; }
    NSMutableArray *members = [NSMutableArray array];
    for (NSString *uid in self.selected) { [members addObject:@([uid integerValue])]; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_create" body:@{@"name": self.groupName ?: @"群聊", @"members": members}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            [[LGChatStore shared] refreshMeta];
            [self_ dismissViewControllerAnimated:YES completion:^{
                NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
                NSString *gid = STR(group[@"gid"] ?: group[@"id"]);
                if (gid.length) {
                    [[LGChatStore shared] convForKey:[NSString stringWithFormat:@"g:%@", gid] create:YES];
                    [[LGChatStore shared] save];
                    NSNotification *note = [NSNotification notificationWithName:@"LGChatOpenGroup" object:gid];
                    [[NSNotificationCenter defaultCenter] postNotification:note];
                }
            }];
        });
    }];
}

@end
