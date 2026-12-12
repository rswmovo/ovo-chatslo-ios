#import "LGUmbrella.h"

#pragma mark - 发送名片选择页

@implementation LGContactCardPickerViewController {
    UITableView *_table;
    UITextField *_search;
    NSArray *_groups;
    NSArray *_friends;
    NSArray *_shownGroups;
    NSArray *_shownFriends;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 92)];
    bar.backgroundColor = M3Surface();
    [self.view addSubview:bar];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.frame = CGRectMake(12, 46, 60, 36);
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
    [cancel setTitleColor:[UIColor systemBlueColor] forState:UIControlStateNormal];
    [cancel addTarget:self action:@selector(cancelTapped) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:cancel];

    UILabel *title = LBL(CGRectMake((w - 160) / 2, 48, 160, 30), @"发送名片", 17, UIFontWeightSemibold, M3OnSurface());
    title.textAlignment = NSTextAlignmentCenter;
    [bar addSubview:title];

    UIView *searchBox = [[UIView alloc] initWithFrame:CGRectMake(16, 96, w - 32, 44)];
    searchBox.backgroundColor = M3High();
    searchBox.layer.cornerRadius = 14;
    searchBox.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:searchBox];
    UIImageView *glass = [[UIImageView alloc] initWithFrame:CGRectMake(12, 13, 18, 18)];
    glass.image = LGIconImage(@"magnifyingglass", 16);
    glass.tintColor = M3Variant();
    [searchBox addSubview:glass];
    _search = [[UITextField alloc] initWithFrame:CGRectMake(38, 6, w - 32 - 50, 32)];
    _search.placeholder = @"搜索好友或群聊";
    _search.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    _search.textColor = M3OnSurface();
    _search.delegate = self;
    _search.clearButtonMode = UITextFieldViewModeWhileEditing;
    _search.returnKeyType = UIReturnKeySearch;
    [_search addTarget:self action:@selector(filterChanged) forControlEvents:UIControlEventEditingChanged];
    [searchBox addSubview:_search];

    _table = [[UITableView alloc] initWithFrame:CGRectMake(0, 152, w, self.view.bounds.size.height - 152) style:UITableViewStyleInsetGrouped];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorColor = [M3Variant() colorWithAlphaComponent:0.16];
    _table.dataSource = self;
    _table.delegate = self;
    _table.rowHeight = 66;
    _table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    _table.contentInset = UIEdgeInsetsMake(0, 0, 40, 0);
    [self.view addSubview:_table];

    [self loadData];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    _table.frame = CGRectMake(0, 152, w, self.view.bounds.size.height - 152);
}

- (void)loadData {
    NSMutableArray *groupList = [NSMutableArray array];
    for (NSDictionary *g in [LGChatStore shared].groups.allValues) {
        NSInteger gid = [STR(g[@"id"]) integerValue];
        if (gid <= 0 || gid == 114514) { continue; }
        NSString *name = STR(g[@"name"]);
        if (!name.length) { name = @"群聊"; }
        NSInteger count = [g[@"member_count"] integerValue] ?: [g[@"members"] integerValue];
        [groupList addObject:@{@"kind": @"group", @"id": @(gid), @"name": name,
                               @"avatar": AbsoluteURL(STR(g[@"avatar"])) ?: @"",
                               @"desc": [NSString stringWithFormat:@"%ld 名成员", (long)count]}];
    }
    [groupList sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [STR(a[@"name"]) localizedCompare:STR(b[@"name"])];
    }];
    _groups = groupList;
    _shownGroups = groupList;
    _friends = @[];
    _shownFriends = @[];
    [_table reloadData];

    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *list = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        NSMutableArray *built = [NSMutableArray array];
        NSInteger meUid = [LGMeId() integerValue];
        for (NSDictionary *u in list) {
            if (![u isKindOfClass:[NSDictionary class]]) { continue; }
            NSInteger uid = [STR(u[@"id"]) integerValue];
            if (uid <= 0 || uid == meUid) { continue; }
            NSString *name = STR(u[@"name"]);
            NSString *remark = uid > 0 ? LGRemarkGet(uid) : nil;
            if (remark.length) { name = remark; }
            if (!name.length) { name = @"未命名"; }
            [built addObject:@{@"kind": @"user", @"id": @(uid), @"name": name,
                               @"avatar": AbsoluteURL(STR(u[@"avatar"])) ?: @"",
                               @"desc": STR(u[@"signature"]),
                               @"handle": [NSString stringWithFormat:@"@%@", STR(u[@"username"]).length ? STR(u[@"username"]) : STR(u[@"id"])]}];
        }
        [built sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            return [STR(a[@"name"]) localizedCompare:STR(b[@"name"])];
        }];
        self_->_friends = built;
        [self_ filterChanged];
    }];
}

- (void)filterChanged {
    NSString *key = [_search.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!key.length) {
        _shownGroups = _groups;
        _shownFriends = _friends;
    } else {
        NSMutableArray *gs = [NSMutableArray array];
        for (NSDictionary *g in _groups) {
            if ([STR(g[@"name"]) rangeOfString:key options:NSCaseInsensitiveSearch].location != NSNotFound) { [gs addObject:g]; }
        }
        NSMutableArray *us = [NSMutableArray array];
        for (NSDictionary *u in _friends) {
            BOOL hit = [STR(u[@"name"]) rangeOfString:key options:NSCaseInsensitiveSearch].location != NSNotFound
                    || [STR(u[@"handle"]) rangeOfString:key options:NSCaseInsensitiveSearch].location != NSNotFound;
            if (hit) { [us addObject:u]; }
        }
        _shownGroups = gs;
        _shownFriends = us;
    }
    [_table reloadData];
}

- (void)cancelTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? _shownGroups.count : _shownFriends.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) {
        if (!_shownGroups.count) { return nil; }
        return [NSString stringWithFormat:@"群聊  %lu", (unsigned long)_shownGroups.count];
    }
    if (!_shownFriends.count) { return nil; }
    return [NSString stringWithFormat:@"好友  %lu", (unsigned long)_shownFriends.count];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    NSString *text = [self tableView:tableView titleForHeaderInSection:section];
    if (!text.length) { return nil; }
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 30)];
    UILabel *label = LBL(CGRectMake(32, 4, tableView.bounds.size.width - 64, 20), text, 13, UIFontWeightSemibold, M3Variant());
    [box addSubview:label];
    return box;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    NSString *text = [self tableView:tableView titleForHeaderInSection:section];
    return text.length ? 30 : 8;
}

- (NSDictionary *)itemAt:(NSIndexPath *)indexPath {
    return indexPath.section == 0 ? _shownGroups[indexPath.row] : _shownFriends[indexPath.row];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"cardpick";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cellId];
        cell.backgroundColor = M3Container();
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
    NSDictionary *item = [self itemAt:indexPath];
    BOOL group = [STR(item[@"kind"]) isEqualToString:@"group"];
    CGFloat h = 66;

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(14, (h - 40) / 2, 40, 40)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = group ? 10 : 20;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    NSString *av = STR(item[@"avatar"]);
    if (av.length) {
        __weak UIImageView *weakAvatar = avatar;
        [LGMedia imageFor:av completion:^(UIImage *image) { if (image) { weakAvatar.image = image; } }];
    }

    CGFloat rowWidth = tableView.bounds.size.width - 40;
    UILabel *name = LBL(CGRectMake(66, 12, rowWidth - 66 - 52, 20), STR(item[@"name"]), 15, UIFontWeightSemibold, M3OnSurface());
    [cell.contentView addSubview:name];
    NSString *sub = group ? STR(item[@"desc"]) : STR(item[@"handle"]);
    UILabel *subLabel = LBL(CGRectMake(66, 34, rowWidth - 66 - 52, 18), sub, 12, UIFontWeightRegular, M3Variant());
    [cell.contentView addSubview:subLabel];

    UIButton *send = [UIButton buttonWithType:UIButtonTypeSystem];
    send.frame = CGRectMake(rowWidth - 46, (h - 34) / 2, 34, 34);
    [send setImage:LGIconImage(@"paperplane.fill", 19) forState:UIControlStateNormal];
    send.tintColor = [UIColor systemBlueColor];
    send.userInteractionEnabled = NO;
    [cell.contentView addSubview:send];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *item = [self itemAt:indexPath];
    NSMutableDictionary *card = [NSMutableDictionary dictionary];
    card[@"kind"] = STR(item[@"kind"]);
    card[@"id"] = item[@"id"] ?: @0;
    card[@"name"] = STR(item[@"name"]);
    card[@"avatar"] = STR(item[@"avatar"]);
    card[@"desc"] = STR(item[@"desc"]);
    void (^pick)(NSDictionary *) = self.onPick;
    /* 先发再关，避免关闭动画期间会话状态断掉 */
    if (pick) { pick(card); }
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
