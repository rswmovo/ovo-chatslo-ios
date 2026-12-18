#import "LGUmbrella.h"

#pragma mark - 加号下拉菜单


@implementation LGPlusMenuViewController {
    UIView *_card;
    NSArray *_titles;
    NSArray *_icons;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _titles = @[@"搜索好友", @"搜索聊天记录", @"扫一扫加入群聊", @"添加好友", @"创建群聊"];
        _icons = @[@"magnifyingglass", @"text.magnifyingglass", @"qrcode.viewfinder", @"person.badge.plus", @"person.3.fill"];
        self.modalPresentationStyle = UIModalPresentationOverFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.12];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissSelf)];
    [self.view addGestureRecognizer:tap];

    CGFloat cardW = 212;
    CGFloat rowH = 46;
    CGFloat cardH = rowH * _titles.count + 12;
    CGFloat x = MIN(MAX(12, CGRectGetMaxX(self.anchorRect) - cardW), self.view.bounds.size.width - cardW - 12);
    CGFloat y = CGRectGetMaxY(self.anchorRect) + 6;
    _card = [[UIView alloc] initWithFrame:CGRectMake(x, y, cardW, cardH)];
    _card.backgroundColor = M3Container();
    _card.layer.cornerRadius = 16;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    _card.layer.shadowColor = [UIColor blackColor].CGColor;
    _card.layer.shadowOpacity = 0.16;
    _card.layer.shadowRadius = 18;
    _card.layer.shadowOffset = CGSizeMake(0, 8);
    _card.userInteractionEnabled = YES;
    [_card addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:nil action:nil]];
    [self.view addSubview:_card];

    for (NSInteger i = 0; i < _titles.count; i++) {
        UIButton *row = [UIButton buttonWithType:UIButtonTypeSystem];
        row.frame = CGRectMake(6, 6 + i * rowH, cardW - 12, rowH - 4);
        row.tag = i;
        row.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        UIImage *ic = [UIImage systemImageNamed:_icons[i]];
        [row setImage:ic forState:UIControlStateNormal];
        [row setTitle:[NSString stringWithFormat:@"  %@", _titles[i]] forState:UIControlStateNormal];
        row.tintColor = M3Primary();
        row.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        [row setTitleColor:M3OnSurface() forState:UIControlStateNormal];
        row.layer.cornerRadius = 10;
        row.backgroundColor = [UIColor clearColor];
        UIImageView *iv = row.imageView;
        iv.contentMode = UIViewContentModeScaleAspectFit;
        [row addTarget:self action:@selector(rowTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_card addSubview:row];

        if (LGKawaiiOn()) {
            NSString *sticker = @[@"kw_act_usagi.png", @"kw_act_hachi.png", @"kw_act_chii.png"][i % 3];
            UIImage *img = LGKawaiiImage(sticker);
            if (img) {
                UIImageView *friend = [[UIImageView alloc] initWithImage:img];
                friend.frame = CGRectMake(cardW - 44, row.frame.origin.y + 2, 32, 26);
                friend.contentMode = UIViewContentModeScaleAspectFit;
                friend.userInteractionEnabled = NO;
                [_card addSubview:friend];
            }
        }
    }

    _card.transform = CGAffineTransformMakeScale(0.86, 0.86);
    _card.alpha = 0;
    _card.layer.anchorPoint = CGPointMake(1, 0);
    _card.center = CGPointMake(x + cardW, y);
    [UIView animateWithDuration:0.22 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0.4
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self->_card.transform = CGAffineTransformIdentity;
        self->_card.alpha = 1;
    } completion:nil];
}

- (void)rowTapped:(UIButton *)sender {
    NSInteger index = sender.tag;
    void (^pick)(NSInteger) = self.onPick;
    [self dismissViewControllerAnimated:NO completion:^{
        if (pick) { pick(index); }
    }];
}

- (void)dismissSelf {
    [UIView animateWithDuration:0.15 animations:^{
        self->_card.alpha = 0;
        self->_card.transform = CGAffineTransformMakeScale(0.9, 0.9);
    } completion:^(BOOL finished) { [self dismissViewControllerAnimated:NO completion:nil]; }];
}

@end

@implementation ChatListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UILabel *listTitle = LBL(CGRectMake(56, 60, w - 112, 28), @"加载中", 20, UIFontWeightBold, M3OnSurface());
    listTitle.textAlignment = NSTextAlignmentCenter;
    listTitle.adjustsFontSizeToFitWidth = YES;
    listTitle.minimumScaleFactor = 0.7;
    self.listTitleLabel = listTitle;
    listTitle.userInteractionEnabled = YES;
    UILongPressGestureRecognizer *titlePress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(titleLongPressed:)];
    titlePress.minimumPressDuration = 0.5;
    [listTitle addGestureRecognizer:titlePress];
    [self.view addSubview:listTitle];

    /* 右上只留一个入口，点开再选：扫一扫进群 / 加好友 / 建群聊 */
    UIButton *plus = BTN(CGRectMake(w - 54, 58, 38, 34), @"", self, @selector(plusTapped));
    [plus setImage:LGIconImage(@"plus", 20) forState:UIControlStateNormal];
    plus.tintColor = M3Primary();
    plus.tag = 7501;
    [self.view addSubview:plus];

    /* 好友页不再放「好友 / 联系人」切换，联系人统一走通讯录 */
    if (!self.segment) {
        self.segment = [[UISegmentedControl alloc] initWithItems:@[@"好友"]];
    }
    self.segment.selectedSegmentIndex = 0;

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 72;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.view addSubview:self.table];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(scheduleReloadLists)
                                                 name:@"LGChatDidChange" object:nil];

    UILongPressGestureRecognizer *press = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(rowLongPressed:)];
    press.minimumPressDuration = 0.45;
    [self.table addGestureRecognizer:press];

    [self reloadAll];
}

/* 长按左上角标题：一键全部已读 */
- (void)titleLongPressed:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) { return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"全部已读"
                                                                   message:@"确定把所有会话标为已读？"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSMutableDictionary *convs = [LGChatStore shared].conversations;
        for (NSString *key in convs) {
            NSMutableDictionary *conv = convs[key];
            if ([conv isKindOfClass:[NSMutableDictionary class]]) { conv[@"unread"] = @0; }
        }
        [[LGChatStore shared] save];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        LGToast(@"已全部标为已读");
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)rowLongPressed:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) { return; }
    CGPoint p = [g locationInView:self.table];
    NSIndexPath *path = [self.table indexPathForRowAtPoint:p];
    if (!path) { return; }
    BOOL contactsMode = (self.segment.selectedSegmentIndex == 1);
    NSInteger uid = 0;
    NSString *origin = nil;
    if (contactsMode) {
        NSArray *rows = [self filteredContacts];
        if (path.row >= (NSInteger)rows.count) { return; }
        NSDictionary *item = rows[path.row];
        uid = [item[@"id"] integerValue];
        origin = STR(item[@"name"]);
    } else {
        NSArray *rows = [self filteredConversations];
        if (path.row >= (NSInteger)rows.count) { return; }
        NSDictionary *item = rows[path.row];
        if (![STR(item[@"type"]) isEqualToString:@"u"]) { return; }
        uid = [item[@"peer"] integerValue];
        origin = [[LGChatStore shared] nameForConv:item];
    }
    if (uid <= 0) { return; }
    [self askRemarkFor:uid origin:origin];
}

- (void)askRemarkFor:(NSInteger)uid origin:(NSString *)origin {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"备注 %@", origin ?: @""]
                                                                  message:@"留空保存即恢复原名"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [sheet addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"备注名";
        field.text = LGRemarkGet(uid);
    }];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"清除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        LGRemarkSet(uid, nil);
        [self reloadAll];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        LGRemarkSet(uid, sheet.textFields.firstObject.text);
        [self reloadAll];
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 104, w, self.view.bounds.size.height - 104 - 110);
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadAll];
}

- (void)scheduleReloadLists {
    /* 服务器回来的内容和缓存不一样，直接重画，不排队等 */
    [self reloadLists];
}

- (void)reloadAll {
    if (!self.listsLoaded) { self.listTitleLabel.text = @"拉取中"; }
    [[LGChatStore shared] refreshMeta];
    [self reloadLists];
}

/** 标题 = 应用名，有未读就在后面带括号数量 */
- (void)updateTitleLabel {
    if (!self.listsLoaded) { return; }
    NSInteger n = [[LGChatStore shared] totalUnread] + (NSInteger)self.pendingList.count;
    NSString *app = [[[NSBundle mainBundle] localizedInfoDictionary] objectForKey:@"CFBundleDisplayName"];
    if (!app.length) { app = @"ovo-chatslo"; }
    self.listTitleLabel.text = n > 0 ? [NSString stringWithFormat:@"%@(%ld)", app, (long)n] : app;
    if (self.onUnread) { self.onUnread(n); }
}

- (void)reloadLists {
    LGChatStore *store = [LGChatStore shared];
    self.convList = [store sortedConversations];
    NSMutableArray *contacts = [store.people.allValues mutableCopy];
    [contacts sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [STR(a[@"name"]) localizedCompare:STR(b[@"name"])];
    }];
    /* 内容没变就不整表重画，轮询一次就抖一下的问题在这 */
    NSMutableString *sig = [NSMutableString string];
    for (NSDictionary *c in self.convList) {
        [sig appendFormat:@"%@|%@|%@|%@;", STR(c[@"key"]), c[@"lastTs"] ?: @0,
         c[@"unread"] ?: @0, STR(c[@"lastText"]).hash ? @(STR(c[@"lastText"]).hash) : @0];
    }
    for (NSDictionary *u in contacts) {
        [sig appendFormat:@"u%@:%lu:%lu;", STR(u[@"id"]), (unsigned long)STR(u[@"name"]).hash,
         (unsigned long)STR(u[@"avatar"]).hash];
    }
    [sig appendFormat:@"r%lu", (unsigned long)store.requests.count];
    for (NSDictionary *g in store.groups.allValues) {
        [sig appendFormat:@"g%@:%lu:%lu;", STR(g[@"id"]), (unsigned long)STR(g[@"name"]).hash,
         (unsigned long)STR(g[@"avatar"]).hash];
    }
    if (self.listSignature.length && [self.listSignature isEqualToString:sig]) {
        self.pendingList = store.requests ?: @[];
        self.listsLoaded = YES;
        [self updateTitleLabel];
        return;
    }
    self.listSignature = sig;
    self.contactList = contacts;
    self.pendingList = store.requests ?: @[];
    [self rebuildContactGroups];
    [self.table reloadData];
    self.listsLoaded = YES;
    [self updateTitleLabel];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)openMessageSearch {
    LGMessageSearchViewController *page = [[LGMessageSearchViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)segmentChanged {
    [self.table reloadData];
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    NSString *next = [textField.text stringByReplacingCharactersInRange:range withString:string];
    self.keyword = [next stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self rebuildContactGroups];
    [self.table reloadData];
    return YES;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

- (BOOL)textFieldShouldClear:(UITextField *)textField {
    self.keyword = @"";
    [self rebuildContactGroups];
    [self.table reloadData];
    return YES;
}

- (NSArray *)filteredConversations {
    NSString *keyword = self.keyword.length ? self.keyword : nil;
    if (!keyword) { return self.convList; }
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *conv in self.convList) {
        NSString *name = [[LGChatStore shared] nameForConv:conv];
        NSString *preview = STR(conv[@"lastText"]);
        if ([name rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [preview rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [list addObject:conv];
        }
    }
    return list;
}

- (void)rebuildContactGroups {
    NSArray *list = [self filteredContacts];
    NSMutableDictionary *bucket = [NSMutableDictionary dictionary];
    for (NSDictionary *user in list) {
        NSInteger uid = [user[@"id"] integerValue];
        NSString *name = LGRemarkGet(uid) ?: STR(user[@"name"]);
        if (!name.length) { name = STR(user[@"name"]); }
        NSString *letter = LGPinyinInitial(name);
        if (!bucket[letter]) { bucket[letter] = [NSMutableArray array]; }
        [bucket[letter] addObject:user];
    }
    NSMutableArray *letters = [[bucket.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        if ([a isEqualToString:@"#"]) { return NSOrderedDescending; }
        if ([b isEqualToString:@"#"]) { return NSOrderedAscending; }
        return [a compare:b];
    }] mutableCopy];
    NSMutableArray *groups = [NSMutableArray array];
    for (NSString *letter in letters) {
        [groups addObject:[bucket[letter] sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *x, NSDictionary *y) {
            NSString *nx = LGRemarkGet([x[@"id"] integerValue]) ?: STR(x[@"name"]);
            NSString *ny = LGRemarkGet([y[@"id"] integerValue]) ?: STR(y[@"name"]);
            return [nx localizedCompare:ny];
        }]];
    }
    self.contactLetters = letters;
    self.contactGroups = groups;
}

- (NSDictionary *)contactAtIndexPath:(NSIndexPath *)indexPath {
    NSInteger section = indexPath.section - (self.pendingList.count ? 1 : 0);
    if (self.pendingList.count == 0) { section = indexPath.section; }
    if (section < 0 || section >= (NSInteger)self.contactGroups.count) { return @{}; }
    NSArray *group = self.contactGroups[section];
    if (indexPath.row < 0 || indexPath.row >= (NSInteger)group.count) { return @{}; }
    return group[indexPath.row];
}

- (NSArray *)filteredContacts {
    NSString *keyword = self.keyword.length ? self.keyword : nil;
    if (!keyword) { return self.contactList; }
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *user in self.contactList) {
        NSString *name = STR(user[@"name"]);
        NSString *uid = STR(user[@"id"]);
        if ([name rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [uid rangeOfString:keyword].location != NSNotFound) {
            [list addObject:user];
        }
    }
    return list;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (self.segment.selectedSegmentIndex != 1) { return 1; }
    return (self.pendingList.count ? 1 : 0) + MAX(1, (NSInteger)self.contactGroups.count);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex != 1) { return [self filteredConversations].count; }
    if (self.pendingList.count && section == 0) { return self.pendingList.count; }
    NSInteger index = section - (self.pendingList.count ? 1 : 0);
    if (index < 0 || index >= (NSInteger)self.contactGroups.count) { return 0; }
    return [(NSArray *)self.contactGroups[index] count];
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex != 1) { return 0.1; }
    if (self.pendingList.count && section == 0) { return 34; }
    return 24;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex == 1 && self.pendingList.count && section == 0) {
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 34)];
        [header addSubview:LBL(CGRectMake(24, 6, 200, 22), @"新的朋友", 12, UIFontWeightSemibold, M3Variant())];
        NSInteger pendingCount = (NSInteger)self.pendingList.count;
        if (pendingCount > 0) {
            UILabel *dot = LBL(CGRectMake(96, 8, pendingCount > 9 ? 26 : 18, 18),
                               pendingCount > 99 ? @"99+" : [NSString stringWithFormat:@"%ld", (long)pendingCount],
                               10, UIFontWeightSemibold, [UIColor whiteColor]);
            dot.textAlignment = NSTextAlignmentCenter;
            dot.backgroundColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.4 alpha:1.0];
            dot.layer.cornerRadius = 9;
            dot.clipsToBounds = YES;
            [header addSubview:dot];
        }
        return header;
    }
    if (self.segment.selectedSegmentIndex == 1) {
        NSInteger index = section - (self.pendingList.count ? 1 : 0);
        if (index < 0 || index >= (NSInteger)self.contactLetters.count) { return nil; }
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 24)];
        header.backgroundColor = M3Surface();
        [header addSubview:LBL(CGRectMake(24, 2, 60, 20), self.contactLetters[index], 12, UIFontWeightSemibold, M3Variant())];
        return header;
    }
    return nil;
}

- (NSArray<NSString *> *)sectionIndexTitlesForTableView:(UITableView *)tableView {
    if (self.segment.selectedSegmentIndex != 1) { return nil; }
    return self.contactLetters;
}

- (NSInteger)tableView:(UITableView *)tableView sectionForSectionIndexTitle:(NSString *)title atIndex:(NSInteger)index {
    NSInteger offset = self.pendingList.count ? 1 : 0;
    NSInteger found = [self.contactLetters indexOfObject:title];
    return (found == NSNotFound ? 0 : found) + offset;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"chatrow"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"chatrow"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        UIView *selected = [[UIView alloc] initWithFrame:CGRectZero];
        selected.backgroundColor = M3High();
        cell.selectedBackgroundView = selected;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(20, 12, 44, 44)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 12;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    UILabel *initial = LBL(avatar.bounds, @"", 18, UIFontWeightSemibold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:initial];

    CGFloat w = self.view.bounds.size.width;

    if (self.segment.selectedSegmentIndex == 1 && self.pendingList.count && indexPath.section == 0) {
        NSDictionary *request = self.pendingList[indexPath.row];
        NSDictionary *user = [request[@"user"] isKindOfClass:[NSDictionary class]] ? request[@"user"] : @{};
        NSString *name = STR(user[@"name"]);
        initial.text = name.length ? [name substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(user[@"avatar"]);
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        UILabel *nameLabel = LBL(CGRectMake(76, 15, w - 200, 22), name.length ? name : @"新朋友", 15, UIFontWeightSemibold, M3OnSurface());
        [cell.contentView addSubview:nameLabel];
        UILabel *msgLabel = LBL(CGRectMake(76, 37, w - 200, 20), STR(request[@"msg"]).length ? STR(request[@"msg"]) : @"请求添加你为好友", 12, UIFontWeightRegular, M3Variant());
        [cell.contentView addSubview:msgLabel];

        UIButton *accept = FILLED(CGRectMake(w - 108, 19, 44, 32), @"接受", self, @selector(acceptTapped:));
        accept.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        accept.backgroundColor = M3PrimaryContainer();
        [cell.contentView addSubview:accept];
        UIButton *reject = BTN(CGRectMake(w - 58, 19, 44, 32), @"拒绝", self, @selector(rejectTapped:));
        [cell.contentView addSubview:reject];
        accept.tag = indexPath.row;
        reject.tag = indexPath.row;
        return cell;
    }

    BOOL contactsMode = (self.segment.selectedSegmentIndex == 1);
    NSDictionary *item = contactsMode ? [self contactAtIndexPath:indexPath] : [self filteredConversations][indexPath.row];
    if (contactsMode) {
        NSString *name = STR(item[@"name"]);
        NSString *rk = LGRemarkGet([item[@"id"] integerValue]);
        if (rk.length) { name = rk; }
        initial.text = name.length ? [name substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(item[@"avatar"]);
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        if ([item[@"online"] boolValue]) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(36, 8, 10, 10)];
            dot.backgroundColor = [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0];
            dot.layer.cornerRadius = 5;
            [avatar addSubview:dot];
        }
        [cell.contentView addSubview:LBL(CGRectMake(76, 17, w - 100, 22), name, 15, UIFontWeightSemibold, M3OnSurface())];
        [cell.contentView addSubview:LBL(CGRectMake(76, 39, w - 100, 20),
                                         [NSString stringWithFormat:@"UID %@", STR(item[@"id"])], 12, UIFontWeightRegular, M3Variant())];
        return cell;
    }

    LGChatStore *store = [LGChatStore shared];
    NSString *name = [store nameForConv:item];
    if ([STR(item[@"type"]) isEqualToString:@"u"]) {
        NSString *rk = LGRemarkGet([item[@"peer"] integerValue]);
        if (rk.length) { name = rk; }
    }
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *avatarURL = [store avatarForConv:item];
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (image) { avatar.image = image; initial.text = @""; }
        }];
    }
    NSString *type = STR(item[@"type"]);
    if ([type isEqualToString:@"g"]) {
        initial.textColor = M3Primary();
    }
    if ([type isEqualToString:@"u"]) {
        NSDictionary *person = store.people[STR(item[@"peer"])];
        if ([person[@"online"] boolValue]) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(36, 8, 10, 10)];
            dot.backgroundColor = [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0];
            dot.layer.cornerRadius = 5;
            [avatar addSubview:dot];
        }
    }
    [cell.contentView addSubview:LBL(CGRectMake(76, 16, w - 190, 22), name, 15, UIFontWeightSemibold, M3OnSurface())];
    NSString *preview = STR(item[@"lastText"]);
    if ([item[@"muted"] boolValue]) { preview = [@"[免打扰] " stringByAppendingString:preview]; }
    [cell.contentView addSubview:LBL(CGRectMake(76, 38, w - 150, 20), preview, 12, UIFontWeightRegular, M3Variant())];
    if ([item[@"pinned"] boolValue]) {
        UILabel *pin = LBL(CGRectMake(w - 112, 18, 18, 18), @"📌", 11, UIFontWeightRegular, M3Variant());
        [cell.contentView addSubview:pin];
    }

    NSString *time = LGTimeText([item[@"lastTs"] doubleValue]);
    UILabel *timeLabel = LBL(CGRectMake(w - 74, 16, 58, 18), time, 11, UIFontWeightRegular, M3Variant());
    timeLabel.textAlignment = NSTextAlignmentRight;
    [cell.contentView addSubview:timeLabel];

    NSInteger unread = [item[@"unread"] integerValue];
    if (unread > 0) {
        UILabel *badge = LBL(CGRectMake(w - 44, 38, 22, 22), unread > 99 ? @"99+" : [NSString stringWithFormat:@"%ld", (long)unread],
                             11, UIFontWeightSemibold, [UIColor whiteColor]);
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.4 alpha:1.0];
        badge.layer.cornerRadius = 11;
        badge.clipsToBounds = YES;
        if (unread > 9) { badge.frame = CGRectMake(w - 52, 38, 30, 22); }
        [cell.contentView addSubview:badge];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.segment.selectedSegmentIndex == 1 && self.pendingList.count && indexPath.section == 0) { return; }
    if (self.segment.selectedSegmentIndex == 1) {
        NSDictionary *user = [self contactAtIndexPath:indexPath];
        UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    NSDictionary *conv = [self filteredConversations][indexPath.row];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:STR(conv[@"key"])];
    [self.navigationController pushViewController:chat animated:YES];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.segment.selectedSegmentIndex == 1) { return nil; }
    NSDictionary *conv = [self filteredConversations][indexPath.row];
    NSString *key = STR(conv[@"key"]);
    __weak typeof(self) weakSelf = self;
    UIContextualAction *pin = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal
                                                                      title:[conv[@"pinned"] boolValue] ? @"取消置顶" : @"置顶"
                                                                    handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        NSMutableDictionary *c = [LGChatStore shared].conversations[key];
        c[@"pinned"] = @(![c[@"pinned"] boolValue]);
        [[LGChatStore shared] save];
        [weakSelf reloadAll];
        done(YES);
    }];
    pin.backgroundColor = M3Primary();
    UIContextualAction *mute = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal
                                                                      title:[conv[@"muted"] boolValue] ? @"恢复提醒" : @"免打扰"
                                                                    handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        NSMutableDictionary *c = [LGChatStore shared].conversations[key];
        c[@"muted"] = @(![c[@"muted"] boolValue]);
        [[LGChatStore shared] save];
        [weakSelf reloadAll];
        done(YES);
    }];
    mute.backgroundColor = [UIColor colorWithRed:0.45 green:0.45 blue:0.50 alpha:1.0];
    UIContextualAction *action = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive
                                                                         title:@"删除会话"
                                                                       handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        [[LGChatStore shared].conversations removeObjectForKey:key];
        [[LGChatStore shared] save];
        [self reloadAll];
        done(YES);
    }];
    return [UISwipeActionsConfiguration configurationWithActions:@[action, mute, pin]];
}

- (void)acceptTapped:(UIButton *)sender {
    NSDictionary *request = self.pendingList[sender.tag];
    NSString *from = STR(request[@"from"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_accept" body:@{@"from": @([from integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf reloadAll]; });
    }];
}

- (void)rejectTapped:(UIButton *)sender {
    NSDictionary *request = self.pendingList[sender.tag];
    NSString *from = STR(request[@"from"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_reject" body:@{@"from": @([from integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf reloadAll]; });
    }];
}

- (void)plusTapped {
    UIButton *button = [self.view viewWithTag:7501];
    CGRect anchor = button ? [button convertRect:button.bounds toView:self.view] : CGRectMake(self.view.bounds.size.width - 54, 58, 38, 34);
    LGPlusMenuViewController *menu = [[LGPlusMenuViewController alloc] init];
    menu.anchorRect = anchor;
    __weak typeof(self) weakSelf = self;
    menu.onPick = ^(NSInteger index) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (index == 0) {
            [self_ addFriendTapped];
        } else if (index == 1) {
            [self_ openMessageSearch];
        } else if (index == 2) {
            LGGroupScanViewController *scan = [[LGGroupScanViewController alloc] init];
            UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:scan];
            nav.modalPresentationStyle = UIModalPresentationFullScreen;
            [self_ presentViewController:nav animated:YES completion:nil];
        } else if (index == 3) {
            [self_ addFriendTapped];
        } else {
            [self_ newGroupTapped];
        }
    };
    [self presentViewController:menu animated:NO completion:nil];
}

- (void)addFriendTapped {
    AddFriendViewController *page = [[AddFriendViewController alloc] init];
    page.onDone = ^{ }; 
    [self.navigationController pushViewController:page animated:YES];
}

- (void)legacy_addFriendTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"添加好友"
                                                                  message:@"输入对方的 UID"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"例如 42"; field.keyboardType = UIKeyboardTypeNumberPad; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"验证消息（可留空）"; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *uid = alert.textFields.firstObject.text;
        NSString *msg = alert.textFields.lastObject.text ?: @"";
        if (!uid.length) { return; }
        [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": msg} completion:^(NSDictionary *json, NSError *error) {
            NSString *text = error ? @"网络错误" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送");
            UIAlertController *tip = [UIAlertController alertControllerWithTitle:nil message:text preferredStyle:UIAlertControllerStyleAlert];
            [tip addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            [weakSelf presentViewController:tip animated:YES completion:nil];
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)newGroupTapped {
    CreateGroupViewController *page = [[CreateGroupViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^(NSString *gid) {
        [weakSelf reloadAll];
        if (gid.length) {
            ChatViewController *chat = [[ChatViewController alloc] initWithKey:[NSString stringWithFormat:@"g:%@", gid]];
            [weakSelf.navigationController pushViewController:chat animated:YES];
        }
    };
    [self.navigationController pushViewController:page animated:YES];
}

- (void)legacy_newGroupTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新建群聊" message:@"给群取个名字" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"群名称"; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"下一步" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *name = alert.textFields.firstObject.text ?: @"群聊";
        PickFriendsViewController *pick = [[PickFriendsViewController alloc] init];
        pick.groupName = name;
        pick.modalPresentationStyle = UIModalPresentationPageSheet;
        [weakSelf presentViewController:pick animated:YES completion:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
