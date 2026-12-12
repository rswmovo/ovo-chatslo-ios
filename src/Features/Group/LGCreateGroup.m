#import "LGUmbrella.h"

#pragma mark - 建群页

@implementation CreateGroupViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    self.selected = [NSMutableSet set];
    self.friends = @[];

    UIButton *back = BTN(CGRectMake(10, 52, 40, 40), @"", self, @selector(backTapped));
    [back setImage:LGIconImage(@"chevron.left", 22) forState:UIControlStateNormal];
    back.tintColor = M3Primary();
    [self.view addSubview:back];
    [self.view addSubview:LBL(CGRectMake(56, 54, w - 170, 32), @"选择群成员", 22, UIFontWeightBold, M3OnSurface())];

    self.createButton = FILLED(CGRectMake(w - 92, 53, 76, 34), @"创建", self, @selector(createTapped));
    self.createButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.createButton.alpha = 0.45;
    [self.view addSubview:self.createButton];

    self.nameField = FIELD(CGRectMake(16, 100, w - 32, 44), @"给群取个名字", NO);
    [self.nameField addTarget:self action:@selector(nameChanged) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:self.nameField];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 152, w, self.view.bounds.size.height - 152) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 62;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.contentInset = UIEdgeInsetsMake(0, 0, 40, 0);
    [self.view addSubview:self.table];

    [self loadFriends];
    [self refreshCreateState];
}

- (void)nameChanged { [self refreshCreateState]; }

- (void)refreshCreateState {
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    BOOL can = name.length > 0 && self.selected.count > 0;
    self.createButton.enabled = can;
    self.createButton.alpha = can ? 1.0 : 0.45;
    [self.createButton setTitle:self.selected.count ? [NSString stringWithFormat:@"创建 %lu", (unsigned long)self.selected.count] : @"创建"
                      forState:UIControlStateNormal];
}

- (void)loadFriends {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *users = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        NSMutableArray *list = [NSMutableArray array];
        NSMutableSet *seen = [NSMutableSet set];
        for (NSDictionary *user in users) {
            if (![user isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *uid = STR(user[@"id"]);
            if (!uid.length || [seen containsObject:uid]) { continue; }
            [seen addObject:uid];
            [list addObject:user];
        }
        self_.friends = list;
        [self_.table reloadData];
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 152, w, self.view.bounds.size.height - 152);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.friends.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"member"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"member"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *old in cell.contentView.subviews) { [old removeFromSuperview]; }

    NSDictionary *user = self.friends[indexPath.row];
    NSString *uid = STR(user[@"id"]);
    NSString *name = STR(user[@"name"]);
    NSString *rk = LGRemarkGet([user[@"id"] integerValue]);
    if (rk.length) { name = rk; }
    if (!name.length) { name = @"用户"; }
    BOOL picked = [self.selected containsObject:uid];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(16, 11, 40, 40)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = 20;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    UILabel *initial = LBL(avatar.bounds, [name substringToIndex:1], 16, UIFontWeightBold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 7600;
    [avatar addSubview:initial];
    [cell.contentView addSubview:avatar];
    NSString *avatarURL = AbsoluteURL(STR(user[@"avatar"]));
    if (avatarURL.length) {
        __weak UIImageView *weakAvatar = avatar;
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) {
            if (!img || !weakAvatar) { return; }
            weakAvatar.image = img;
            [[weakAvatar viewWithTag:7600] removeFromSuperview];
        }];
    }

    UILabel *nameLabel = LBL(CGRectMake(68, 10, self.view.bounds.size.width - 68 - 56, 22), name, 15, UIFontWeightMedium, M3OnSurface());
    [cell.contentView addSubview:nameLabel];
    UILabel *uidLabel = LBL(CGRectMake(68, 32, self.view.bounds.size.width - 68 - 56, 16),
                            [NSString stringWithFormat:@"UID %@", uid], 11, UIFontWeightRegular, M3Variant());
    [cell.contentView addSubview:uidLabel];

    CGFloat cw = self.view.bounds.size.width;
    UIView *circle = [[UIView alloc] initWithFrame:CGRectMake(cw - 16 - 26, 18, 26, 26)];
    circle.layer.cornerRadius = 13;
    circle.layer.cornerCurve = kCACornerCurveContinuous;
    circle.backgroundColor = picked ? M3Primary() : [UIColor clearColor];
    circle.layer.borderWidth = picked ? 0 : 1.5;
    circle.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.55].CGColor;
    if (picked) {
        UILabel *tick = LBL(circle.bounds, @"✓", 13, UIFontWeightBold, [UIColor whiteColor]);
        tick.textAlignment = NSTextAlignmentCenter;
        [circle addSubview:tick];
    }
    [cell.contentView addSubview:circle];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = STR(self.friends[indexPath.row][@"id"]);
    if ([self.selected containsObject:uid]) { [self.selected removeObject:uid]; }
    else { [self.selected addObject:uid]; }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
    [self refreshCreateState];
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
