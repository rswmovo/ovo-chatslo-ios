#import "LGUmbrella.h"

#pragma mark - 接收分享图片并发送给好友



@implementation LGShareToFriendViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat top = 54;

    [self.view addSubview:LBL(CGRectMake(20, top, w - 100, 30), @"分享给好友", 22, UIFontWeightBold, M3OnSurface())];
    UIButton *close = BTN(CGRectMake(w - 66, top, 52, 32), @"关闭", self, @selector(closeTapped));
    [self.view addSubview:close];

    UIImageView *preview = [[UIImageView alloc] initWithFrame:CGRectMake(20, top + 42, 84, 84)];
    preview.contentMode = UIViewContentModeScaleAspectFill;
    preview.clipsToBounds = YES;
    preview.layer.cornerRadius = 12;
    preview.backgroundColor = M3High();
    preview.image = self.image;
    [self.view addSubview:preview];

    [self.view addSubview:LBL(CGRectMake(116, top + 42, w - 136, 20), @"图片已就绪", 13, UIFontWeightSemibold, M3OnSurface())];
    [self.view addSubview:LBL(CGRectMake(116, top + 66, w - 136, 20), @"选一个好友直接发送", 12, UIFontWeightRegular, M3Variant())];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, top + 140, w, self.view.bounds.size.height - top - 140) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 60;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];

    [self loadFriends];
}

- (void)loadFriends {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *users = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        NSMutableArray *list = [NSMutableArray array];
        NSMutableSet *seen = [NSMutableSet set];
        for (NSDictionary *u in users) {
            if (![u isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *uid = STR(u[@"id"]);
            if (!uid.length || [seen containsObject:uid]) { continue; }
            [seen addObject:uid];
            [list addObject:u];
        }
        self_.friends = list;
        [self_.table reloadData];
    }];
}

- (void)closeTapped {
    if (self.navigationController) { [self.navigationController popViewControllerAnimated:YES]; }
    else { [self dismissViewControllerAnimated:YES completion:nil]; }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.friends.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"sharefriend"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"sharefriend"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *u = self.friends[indexPath.row];
    NSString *name = LGRemarkGet([u[@"id"] integerValue]) ?: STR(u[@"name"]);
    cell.textLabel.text = name.length ? name : @"未命名";
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(u[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *u = self.friends[indexPath.row];
    NSString *key = [NSString stringWithFormat:@"u:%@", STR(u[@"id"])];
    UIWindow *window = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) { if (w.isKeyWindow) { window = w; break; } }
    UIViewController *root = window.rootViewController;
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:key];
    UIImage *image = self.image;

    UINavigationController *nav = nil;
    if ([root isKindOfClass:[MainTabController class]]) {
        MainTabController *tab = (MainTabController *)root;
        [tab switchTo:0];
        /* 把刚才的分享页从栈里去掉，避免返回时又回到这一页 */
        NSMutableArray *stack = [tab.chatNav.viewControllers mutableCopy];
        [stack removeObject:self];
        tab.chatNav.viewControllers = stack;
        [tab.chatNav pushViewController:chat animated:YES];
    } else {
        nav = [[UINavigationController alloc] initWithRootViewController:chat];
        nav.navigationBarHidden = YES;
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        UIViewController *presenter = LGUpdateTopController();
        [self dismissViewControllerAnimated:NO completion:^{
            [presenter presentViewController:nav animated:YES completion:^{
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    [chat sendPickedMedia:@{@"kind": @"image", @"image": image}];
                });
            }];
        }];
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [chat sendPickedMedia:@{@"kind": @"image", @"image": image}];
    });
}

@end
