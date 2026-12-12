#import "LGUmbrella.h"

#pragma mark - 2027 跨年


#pragma mark - 跨年半屏群聊

#pragma mark - 跨年半屏群聊


@implementation LGNyChatPanel

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.075 green:0.07 blue:0.09 alpha:1.0];
        self.layer.cornerRadius = 22;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMinXMaxYCorner;
        self.clipsToBounds = YES;
        self.messages = [NSMutableArray array];

        UIButton *collapse = [UIButton buttonWithType:UIButtonTypeSystem];
        collapse.frame = CGRectMake(10, 10, 40, 32);
        [collapse setImage:[UIImage systemImageNamed:@"chevron.down"] forState:UIControlStateNormal];
        collapse.tintColor = [UIColor whiteColor];
        collapse.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
        collapse.layer.cornerRadius = 14;
        [collapse addTarget:self action:@selector(collapseTapped) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:collapse];

        UILabel *title = LBL(CGRectMake(56, 10, frame.size.width - 220, 32), @"2027 跨年群 · 114514", 14, UIFontWeightSemibold, [UIColor whiteColor]);
        title.textAlignment = NSTextAlignmentCenter;
        title.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [self addSubview:title];

        UILabel *note = LBL(CGRectMake(frame.size.width - 178, 16, 168, 20), @"2027-01-07 解散", 11, UIFontWeightRegular,
                            [[UIColor whiteColor] colorWithAlphaComponent:0.45]);
        note.textAlignment = NSTextAlignmentRight;
        note.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
        [self addSubview:note];

        self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 48, frame.size.width, frame.size.height - 48 - 56)
                                                   style:UITableViewStylePlain];
        self.table.backgroundColor = [UIColor clearColor];
        self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
        self.table.dataSource = self;
        self.table.delegate = self;
        self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
        self.table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:self.table];

        UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, frame.size.height - 56, frame.size.width, 56)];
        bar.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.06];
        bar.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
        [self addSubview:bar];

        self.input = [[UITextField alloc] initWithFrame:CGRectMake(14, 10, frame.size.width - 28, 36)];
        self.input.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
        self.input.layer.cornerRadius = 18;
        self.input.layer.cornerCurve = kCACornerCurveContinuous;
        self.input.borderStyle = UITextBorderStyleNone;
        self.input.textColor = [UIColor whiteColor];
        self.input.font = [UIFont systemFontOfSize:14];
        self.input.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"说点什么…" attributes:@{
            NSForegroundColorAttributeName: [[UIColor whiteColor] colorWithAlphaComponent:0.35]
        }];
        self.input.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 36)];
        self.input.leftViewMode = UITextFieldViewModeAlways;
        self.input.returnKeyType = UIReturnKeySend;
        self.input.delegate = self;
        self.input.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [bar addSubview:self.input];
        [self.input addTarget:self action:@selector(nyDraftChanged) forControlEvents:UIControlEventEditingChanged];
        NSString *nyDraft = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.draft.ny"];
        if (nyDraft.length) { self.input.text = nyDraft; }

        UIButton *send = [UIButton buttonWithType:UIButtonTypeSystem];
        send.frame = CGRectMake(frame.size.width - 52, 12, 40, 32);
        send.backgroundColor = LGConceptUIEnabled() ? M3Container() : [UIColor whiteColor];
        send.layer.cornerRadius = 16;
        [send setTitle:@"发送" forState:UIControlStateNormal];
        [send setTitleColor:(LGConceptUIEnabled() ? [UIColor whiteColor] : [UIColor blackColor]) forState:UIControlStateNormal];
        send.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        [send addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
        send.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
        [bar addSubview:send];

        [self reloadFromStore];
        __weak typeof(self) weakPanel = self;
        [NSTimer scheduledTimerWithTimeInterval:2.0 repeats:YES block:^(NSTimer *t) {
            typeof(self) strong = weakPanel;
            if (!strong) { [t invalidate]; return; }
            [strong reloadFromStore];
        }];
        [self pullFromServer];
    }
    return self;
}

- (void)collapseTapped {
    if (self.onCollapse) { self.onCollapse(); }
}

- (void)pullFromServer {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/history?gid=114514&limit=400" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error || ![json isKindOfClass:[NSDictionary class]]) { return; }
        NSArray *list = [json[@"messages"] isKindOfClass:[NSArray class]] ? json[@"messages"] : nil;
        if (!list.count) { return; }
        for (NSDictionary *m in list) { [[LGChatStore shared] ingest:m]; }
        [[LGChatStore shared] save];
        dispatch_async(dispatch_get_main_queue(), ^{ [self_ reloadFromStore]; });
    }];
}

- (void)reloadFromStore {
    NSMutableDictionary *conv = [[LGChatStore shared] convForKey:@"g:114514" create:NO];
    NSArray *raw = conv[@"messages"] ?: @[];
    NSMutableArray *list = [NSMutableArray array];
    /* 本地刚发还没回执的消息先记下来，否则被服务端列表一覆盖就“发出去就没了” */
    NSMutableArray *pending = [NSMutableArray array];
    for (NSDictionary *m in self.messages) {
        if ([m[@"pending"] boolValue]) { [pending addObject:m]; }
    }
    for (NSDictionary *m in raw) {
        NSString *type = STR(m[@"type"]);
        if (type.length && ![type isEqualToString:@"text"]) { continue; }
        NSString *text = STR(m[@"content"]);
        if (!text.length) { text = LGPreviewText(m); }
        if (!text.length) { continue; }
        NSMutableDictionary *cp = [m mutableCopy];
        cp[@"_text"] = text;
        [list addObject:cp];
    }
    [list addObjectsFromArray:pending];
    if (list.count == self.messages.count) {
        BOOL same = YES;
        for (NSInteger i = 0; i < (NSInteger)list.count; i++) {
            if (![STR(list[i][@"id"]) isEqualToString:STR(self.messages[i][@"id"])]) { same = NO; break; }
        }
        if (same) { return; }
    }
    self.messages = list;
    [self.table reloadData];
    if (self.messages.count) {
        [self.table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0]
                          atScrollPosition:UITableViewScrollPositionBottom animated:NO];
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.messages.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *m = self.messages[indexPath.row];
    CGFloat textH = LGForumTextH(STR(m[@"_text"]), tableView.bounds.size.width - 156, [UIFont systemFontOfSize:14], 0);
    return 34 + MAX(20, textH) + 10;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ny"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"ny"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectZero];
        avatar.tag = 9104;
        avatar.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12];
        avatar.layer.cornerRadius = 16;
        avatar.layer.cornerCurve = kCACornerCurveContinuous;
        avatar.clipsToBounds = YES;
        avatar.contentMode = UIViewContentModeScaleAspectFill;
        [cell.contentView addSubview:avatar];
        UILabel *initial = LBL(CGRectZero, @"", 13, UIFontWeightSemibold, [UIColor whiteColor]);
        initial.textAlignment = NSTextAlignmentCenter;
        initial.tag = 9105;
        [avatar addSubview:initial];
        UILabel *name = LBL(CGRectZero, @"", 11, UIFontWeightMedium, [[UIColor whiteColor] colorWithAlphaComponent:0.45]);
        name.tag = 9101;
        [cell.contentView addSubview:name];
        UIView *bubble = [[UIView alloc] initWithFrame:CGRectZero];
        bubble.tag = 9102;
        bubble.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12];
        bubble.layer.cornerRadius = 12;
        bubble.layer.cornerCurve = kCACornerCurveContinuous;
        [cell.contentView addSubview:bubble];
        UILabel *body = LBL(CGRectZero, @"", 14, UIFontWeightRegular, [UIColor whiteColor]);
        body.numberOfLines = 0;
        body.tag = 9103;
        [cell.contentView addSubview:body];
    }
    NSDictionary *m = self.messages[indexPath.row];
    NSString *from = STR(m[@"from"]);
    NSString *name = STR(m[@"from_name"]);
    if (!name.length) { name = [[LGChatStore shared].people[from][@"name"] description]; }
    if (!name.length) { name = [from isEqualToString:LGMeId()] ? @"我" : ([from isEqualToString:@"0"] ? @"官方" : [NSString stringWithFormat:@"用户 %@", from]); }
    UIImageView *avatar = [cell.contentView viewWithTag:9104];
    avatar.frame = CGRectMake(12, 16, 32, 32);
    UILabel *initial = [avatar viewWithTag:9105];
    initial.frame = avatar.bounds;
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    avatar.image = nil;
    NSString *avatarURL = AbsoluteURL(STR(m[@"from_avatar"]));
    if (!avatarURL.length) { avatarURL = AbsoluteURL(STR(m[@"avatar"])); }
    if (!avatarURL.length) { avatarURL = AbsoluteURL(STR([LGChatStore shared].people[from][@"avatar"])); }
    if (!avatarURL.length && [from isEqualToString:LGMeId()]) {
        avatarURL = AbsoluteURL(STR([LGSession user][@"avatar"]));
    }
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) {
            if (img) { avatar.image = img; initial.hidden = YES; }
        }];
    }

    UILabel *nameLab = [cell.contentView viewWithTag:9101];
    nameLab.frame = CGRectMake(52, 2, tableView.bounds.size.width - 68, 14);
    nameLab.text = name;
    CGFloat textW = tableView.bounds.size.width - 156;
    CGFloat textH = LGForumTextH(STR(m[@"_text"]), textW, [UIFont systemFontOfSize:14], 0);
    UIView *bubble = [cell.contentView viewWithTag:9102];
    bubble.frame = CGRectMake(52, 20, MIN(tableView.bounds.size.width - 84, textW + 24), MAX(20, textH) + 12);
    UILabel *body = [cell.contentView viewWithTag:9103];
    body.frame = CGRectInset(bubble.frame, 12, 6);
    body.text = STR(m[@"_text"]);
    return cell;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    [textField resignFirstResponder];
    return YES;
}

- (void)nyDraftChanged {
    NSString *text = self.input.text ?: @"";
    if (text.length) {
        [[NSUserDefaults standardUserDefaults] setObject:text forKey:@"lg.draft.ny"];
    } else {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.draft.ny"];
    }
}

- (void)sendTapped {
    NSString *text = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { return; }
    self.input.text = @"";
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.draft.ny"];
    [self.input resignFirstResponder];
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    NSMutableDictionary *local = [@{
        @"id": [NSString stringWithFormat:@"tmp-%lld", (long long)(now * 1000)],
        @"type": @"text",
        @"content": text,
        @"from": LGMeId() ?: @"",
        @"from_name": @"我",
        @"gid": @114514,
        @"ts": @(now),
        @"pending": @YES,
        @"_text": text
    } mutableCopy];
    [self.messages addObject:local];
    [self.table reloadData];
    [self.table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0]
                      atScrollPosition:UITableViewScrollPositionBottom animated:YES];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:@{@"gid": @114514, @"type": @"text", @"content": text} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            local[@"pending"] = @NO;
            if (error || [json[@"ok"] isEqual:@NO]) {
                NSString *msg = error.localizedDescription ?: STR(json[@"error"]);
                LGToast(msg.length ? msg : @"发送失败");
            } else {
                NSString *sid = STR(json[@"id"]);
                if (sid.length) { local[@"id"] = sid; }
                NSDictionary *echo = [json[@"message"] isKindOfClass:[NSDictionary class]] ? json[@"message"] : nil;
                NSMutableDictionary *toIngest = echo ? [echo mutableCopy] : [local mutableCopy];
                [toIngest removeObjectForKey:@"pending"];
                [toIngest removeObjectForKey:@"_text"];
                if (!toIngest[@"gid"]) { toIngest[@"gid"] = @114514; }
                if (!STR(toIngest[@"content"]).length) { toIngest[@"content"] = text; }
                if (!STR(toIngest[@"from"]).length) { toIngest[@"from"] = LGMeId() ?: @""; }
                if (!toIngest[@"ts"]) { toIngest[@"ts"] = @(now); }
                [[LGChatStore shared] ingest:toIngest];
                [[LGChatStore shared] save];
                local[@"pending"] = @NO;
            }
            [self_.table reloadData];
        });
    }];
}

@end

@implementation LGNewYearViewController {
    UILabel *_dayLabel, *_hourLabel, *_minLabel, *_secLabel, *_watchLabel, *_titleLabel, *_hintLabel;
    UIView *_dayBox, *_hourBox, *_minBox, *_secBox;
    NSArray *_capLabels;
    UIButton *_back, *_sendBtn, *_chatBtn;
    UIView *_syncView;
    LGNyChatPanel *_panel;
    BOOL _panelOpen;
    NSArray *_syncDots;
    UILabel *_syncLabel;
    NSTimer *_syncTimer, *_tick, *_poll;
    BOOL _synced;
    NSInteger _latestId;
    NSTimeInterval _targetTs;
    NSTimeInterval _serverTs;
    NSTimeInterval _serverBase;
    NSMutableSet *_shown;
    BOOL _sending;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    _shown = [NSMutableSet set];

    _back = BTN(CGRectZero, @"", self, @selector(closeSelf));
    [_back setImage:LGIconImage(@"chevron.left", 18) forState:UIControlStateNormal];
    _back.tintColor = [UIColor whiteColor];
    [self.view addSubview:_back];

    _titleLabel = LBL(CGRectZero, @"2027 跨年", 17, UIFontWeightBold, [UIColor whiteColor]);
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:_titleLabel];

    _sendBtn = BTN(CGRectZero, @"发送弹幕", self, @selector(composeTapped));
    [_sendBtn setTitleColor:(LGConceptUIEnabled() ? [UIColor whiteColor] : [UIColor blackColor]) forState:UIControlStateNormal];
    _sendBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _sendBtn.backgroundColor = LGConceptUIEnabled() ? M3Container() : [UIColor whiteColor];
    _sendBtn.layer.cornerRadius = 16;
    [self.view addSubview:_sendBtn];

    _chatBtn = BTN(CGRectZero, @"看看大家在说什么", self, @selector(toggleChatPanel));
    [_chatBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _chatBtn.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    _chatBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
    _chatBtn.layer.cornerRadius = 16;
    [self.view addSubview:_chatBtn];

    _hintLabel = LBL(CGRectZero, @"距离 2027 还有", 12, UIFontWeightRegular,
                     [[UIColor whiteColor] colorWithAlphaComponent:0.55]);
    _hintLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:_hintLabel];

    _dayBox = [[UIView alloc] initWithFrame:CGRectZero];
    _hourBox = [[UIView alloc] initWithFrame:CGRectZero];
    _minBox = [[UIView alloc] initWithFrame:CGRectZero];
    _secBox = [[UIView alloc] initWithFrame:CGRectZero];
    for (UIView *box in @[_dayBox, _hourBox, _minBox, _secBox]) {
        box.backgroundColor = LGConceptUIEnabled() ? M3Container() : [UIColor whiteColor];
        box.layer.cornerRadius = 14;
        box.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:box];
    }
    _dayLabel = [self digitLabel];
    _hourLabel = [self digitLabel];
    _minLabel = [self digitLabel];
    _secLabel = [self digitLabel];
    [_dayBox addSubview:_dayLabel];
    [_hourBox addSubview:_hourLabel];
    [_minBox addSubview:_minLabel];
    [_secBox addSubview:_secLabel];

    NSMutableArray *caps = [NSMutableArray array];
    for (NSString *cap in @[@"天", @"时", @"分", @"秒"]) {
        UILabel *l = LBL(CGRectZero, cap, 11, UIFontWeightRegular, [[UIColor whiteColor] colorWithAlphaComponent:0.5]);
        l.textAlignment = NSTextAlignmentCenter;
        [self.view addSubview:l];
        [caps addObject:l];
    }
    _capLabels = caps;

    _watchLabel = LBL(CGRectZero, @"0 人正在观看", 12, UIFontWeightMedium, [UIColor whiteColor]);
    [self.view addSubview:_watchLabel];

    [self buildSyncView];
    [self loadInfo];
    _tick = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *t) { [self tick]; }];
    _poll = [NSTimer scheduledTimerWithTimeInterval:3.0 repeats:YES block:^(NSTimer *t) { [self pollMessages]; }];
}

- (void)buildSyncView {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    _syncView = [[UIView alloc] initWithFrame:self.view.bounds];
    _syncView.backgroundColor = [UIColor blackColor];
    _syncView.userInteractionEnabled = NO;
    [self.view addSubview:_syncView];
    /* 同步完成前先不显示倒计时数字，只留加载动画 */
    for (UIView *v in @[_hintLabel, _dayBox, _hourBox, _minBox, _secBox, _watchLabel]) { v.hidden = YES; }
    for (UILabel *cap in _capLabels) { cap.hidden = YES; }
    [self.view bringSubviewToFront:_back];
    [self.view bringSubviewToFront:_titleLabel];
    [self.view bringSubviewToFront:_sendBtn];

    _syncLabel = LBL(CGRectMake(30, 0, w - 60, 20), @"服务器正在同步中", 13, UIFontWeightRegular,
                     [[UIColor whiteColor] colorWithAlphaComponent:0.7]);
    _syncLabel.textAlignment = NSTextAlignmentCenter;
    _syncLabel.center = CGPointMake(w / 2, h / 2 - 18);
    _syncLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [_syncView addSubview:_syncLabel];

    NSMutableArray *dots = [NSMutableArray array];
    for (NSInteger i = 0; i < 3; i++) {
        UILabel *dot = LBL(CGRectZero, @"●", 8, UIFontWeightRegular, [UIColor whiteColor]);
        dot.textAlignment = NSTextAlignmentCenter;
        dot.alpha = 0.2;
        dot.frame = CGRectMake(w / 2 - 21 + i * 16, h / 2 + 8, 12, 12);
        dot.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
                               UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
        [_syncView addSubview:dot];
        [dots addObject:dot];
    }
    _syncDots = dots;

    __block NSInteger phase = 0;
    _syncTimer = [NSTimer scheduledTimerWithTimeInterval:0.35 repeats:YES block:^(NSTimer *t) {
        for (NSInteger i = 0; i < dots.count; i++) {
            UILabel *dot = dots[i];
            dot.alpha = (i == phase % 3) ? 1.0 : 0.2;
        }
        phase++;
    }];
}

- (void)hideSyncView {
    _synced = YES;
    [_syncTimer invalidate];
    _syncTimer = nil;
    [_syncView removeFromSuperview];
    _syncView = nil;
    for (UIView *v in @[_hintLabel, _dayBox, _hourBox, _minBox, _secBox, _watchLabel]) { v.hidden = NO; }
    for (UILabel *cap in _capLabels) { cap.hidden = NO; }
}

- (UILabel *)digitLabel {
    UILabel *l = LBL(CGRectZero, @"--", 38, UIFontWeightHeavy,
                     LGConceptUIEnabled() ? [UIColor whiteColor] : [UIColor blackColor]);
    l.textAlignment = NSTextAlignmentCenter;
    return l;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    gForceLandscape = YES;
    LGSetDeviceOrientation(UIInterfaceOrientationLandscapeRight);
    if ([self respondsToSelector:NSSelectorFromString(@"setNeedsUpdateOfSupportedInterfaceOrientations")]) {
        [self performSelectorOnMainThread:NSSelectorFromString(@"setNeedsUpdateOfSupportedInterfaceOrientations") withObject:nil waitUntilDone:NO];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    if (w < h) { return; }

    _back.frame = CGRectMake(16, 16, 38, 38);
    _titleLabel.frame = CGRectMake(0, 22, w, 24);
    _sendBtn.frame = CGRectMake(w - 108, 16, 92, 32);
    _chatBtn.frame = CGRectMake(w - 108 - 134, 16, 126, 32);
    if (_panelOpen) { _panel.frame = CGRectMake(w - w * 0.44, 0, w * 0.44, h); }

    CGFloat boxW = MIN(104, (w - 140) / 4.0);
    CGFloat boxH = 84;
    CGFloat gap = 14;
    CGFloat total = boxW * 4 + gap * 3;
    CGFloat left = (w - total) / 2;
    CGFloat top = h * 0.30;
    NSArray *boxes = @[_dayBox, _hourBox, _minBox, _secBox];
    NSArray *nums = @[_dayLabel, _hourLabel, _minLabel, _secLabel];
    for (NSInteger i = 0; i < 4; i++) {
        UIView *box = boxes[i];
        box.frame = CGRectMake(left + i * (boxW + gap), top, boxW, boxH);
        ((UILabel *)nums[i]).frame = box.bounds;
        UILabel *cap = _capLabels[i];
        cap.frame = CGRectMake(left + i * (boxW + gap), top + boxH + 6, boxW, 16);
    }
    _hintLabel.frame = CGRectMake(0, top - 28, w, 20);
    _watchLabel.frame = CGRectMake(24, h - 36, 220, 20);
}

- (void)closeSelf {
    [_syncTimer invalidate];
    [_tick invalidate];
    [_poll invalidate];
    [self dismissViewControllerAnimated:YES completion:^{
        gForceLandscape = NO;
        LGSetDeviceOrientation(UIInterfaceOrientationPortrait);
    }];
}

- (void)loadInfo {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/newyear" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error || ![json isKindOfClass:[NSDictionary class]]) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            NSDictionary *target = [json[@"target"] isKindOfClass:[NSDictionary class]] ? json[@"target"] : nil;
            NSTimeInterval ts = [target[@"ts"] doubleValue];
            if (ts > 0) { self_->_targetTs = ts; }
            NSDictionary *server = [json[@"server"] isKindOfClass:[NSDictionary class]] ? json[@"server"] : nil;
            NSTimeInterval sts = [server[@"ts"] doubleValue];
            if (sts > 0) {
                self_->_serverTs = sts;
                self_->_serverBase = CACurrentMediaTime();
            }
            NSInteger watchers = [json[@"watchers"] integerValue];
            self_->_watchLabel.text = [NSString stringWithFormat:@"%ld 人正在观看", (long)watchers];
            NSArray *msgs = [json[@"messages"] isKindOfClass:[NSArray class]] ? json[@"messages"] : @[];
            for (NSDictionary *m in msgs) {
                NSInteger mid = [[m[@"id"] description] integerValue];
                if (mid > self_->_latestId) { self_->_latestId = mid; }
                [self_ flyMessage:m];
            }
            [self_ tick];
            [self_ hideSyncView];
        });
    }];
}

- (void)tick {
    /* 以服务器时间为准，本地只用单调时钟计时，改系统时间不影响 */
    NSTimeInterval now = _serverTs > 0 ? (_serverTs + (CACurrentMediaTime() - _serverBase)) : [[NSDate date] timeIntervalSince1970];
    NSInteger left = (NSInteger)MAX(0, _targetTs - now);
    if (_targetTs <= 0) { left = 0; }
    _dayLabel.text = [NSString stringWithFormat:@"%ld", (long)(left / 86400)];
    _hourLabel.text = [NSString stringWithFormat:@"%02ld", (long)((left % 86400) / 3600)];
    _minLabel.text = [NSString stringWithFormat:@"%02ld", (long)((left % 3600) / 60)];
    _secLabel.text = [NSString stringWithFormat:@"%02ld", (long)(left % 60)];
}

- (void)pollMessages {
    __weak typeof(self) weakSelf = self;
    NSString *path = [NSString stringWithFormat:@"/newyear_messages?after=%ld&limit=50", (long)_latestId];
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error || ![json isKindOfClass:[NSDictionary class]]) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            NSArray *msgs = [json[@"messages"] isKindOfClass:[NSArray class]] ? json[@"messages"] : @[];
            for (NSDictionary *m in msgs) {
                [self_ flyMessage:m];
                NSInteger mid = [[m[@"id"] description] integerValue];
                if (mid > self_->_latestId) { self_->_latestId = mid; }
            }
            NSInteger watchers = [json[@"watchers"] integerValue];
            if (watchers >= 0) { self_->_watchLabel.text = [NSString stringWithFormat:@"%ld 人正在观看", (long)watchers]; }
        });
    }];
}

- (void)flyMessage:(NSDictionary *)m {
    NSString *text = STR(m[@"text"]);
    if (!text.length) { return; }
    NSString *key = STR(m[@"id"]);
    if (key.length && [_shown containsObject:key]) { return; }
    if (key.length) { [_shown addObject:key]; }

    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    UILabel *label = LBL(CGRectZero, text, 15, UIFontWeightSemibold, [UIColor whiteColor]);
    label.textAlignment = NSTextAlignmentCenter;
    label.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
    label.layer.cornerRadius = 13;
    label.clipsToBounds = YES;
    unsigned int hex = 0;
    NSString *color = STR(m[@"color"]);
    if (color.length == 7) {
        NSScanner *sc = [NSScanner scannerWithString:[color substringFromIndex:1]];
        [sc scanHexInt:&hex];
        label.textColor = [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                                          green:((hex >> 8) & 0xFF) / 255.0
                                           blue:(hex & 0xFF) / 255.0 alpha:1];
    }
    CGSize size = [text sizeWithAttributes:@{NSFontAttributeName: label.font}];
    label.frame = CGRectMake(w, 0, size.width + 26, 28);
    CGFloat laneY = h * 0.64 + (CGFloat)(arc4random_uniform(4)) * 32;
    label.center = CGPointMake(w + label.bounds.size.width / 2, laneY);
    [self.view addSubview:label];
    [UIView animateWithDuration:9.0 delay:0 options:UIViewAnimationOptionCurveLinear animations:^{
        label.center = CGPointMake(-label.bounds.size.width, laneY);
    } completion:^(BOOL finished) { [label removeFromSuperview]; }];
}

- (void)toggleChatPanel {
    if (_panelOpen) { [self hideChatPanel]; return; }
    [self showChatPanel];
}

- (NSArray *)timerContentViews {
    NSMutableArray *list = [NSMutableArray array];
    if (_hintLabel) { [list addObject:_hintLabel]; }
    for (UIView *b in @[_dayBox, _hourBox, _minBox, _secBox]) { if (b) { [list addObject:b]; } }
    for (UILabel *cap in _capLabels) { [list addObject:cap]; }
    if (_watchLabel) { [list addObject:_watchLabel]; }
    return list;
}

- (void)showChatPanel {
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    CGFloat panelW = w * 0.44;
    if (!_panel) {
        _panel = [[LGNyChatPanel alloc] initWithFrame:CGRectMake(w, 0, panelW, h)];
        __weak typeof(self) weakSelf = self;
        _panel.onCollapse = ^{ [weakSelf hideChatPanel]; };
        [self.view addSubview:_panel];
    }
    _panelOpen = YES;
    [self.view bringSubviewToFront:_panel];
    [UIView animateWithDuration:0.32 delay:0 usingSpringWithDamping:0.92 initialSpringVelocity:0.4
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self->_panel.frame = CGRectMake(w - panelW, 0, panelW, h);
        for (UIView *v in [self timerContentViews]) {
            v.transform = CGAffineTransformConcat(CGAffineTransformMakeScale(0.72, 0.72),
                                                  CGAffineTransformMakeTranslation(-w * 0.14, 0));
        }
    } completion:nil];
}

- (void)hideChatPanel {
    if (!_panel) { return; }
    _panelOpen = NO;
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    CGFloat panelW = w * 0.44;
    [UIView animateWithDuration:0.28 animations:^{
        self->_panel.frame = CGRectMake(w, 0, panelW, h);
        for (UIView *v in [self timerContentViews]) { v.transform = CGAffineTransformIdentity; }
    } completion:^(BOOL finished) {
        [self->_panel removeFromSuperview];
        self->_panel = nil;
    }];
}

- (void)composeTapped {
    if (_sending) { return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发弹幕" message:@"说点什么，大家都能看到"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"最多 60 字";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSString *text = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!text.length) { return; }
        if (text.length > 60) { text = [text substringToIndex:60]; }
        self_->_sending = YES;
        [LGAPI post:@"/newyear_msg" body:@{@"text": text, @"cid": [[NSUUID UUID] UUIDString]} completion:^(NSDictionary *json, NSError *error) {
            typeof(self) self2 = weakSelf;
            if (!self2) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                self2->_sending = NO;
                if (error || [json[@"ok"] isEqual:@NO]) {
                    LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发送失败"));
                    return;
                }
                NSDictionary *msg = [json[@"message"] isKindOfClass:[NSDictionary class]] ? json[@"message"] : nil;
                if (msg) {
                    NSInteger mid = [[msg[@"id"] description] integerValue];
                    if (mid > self2->_latestId) { self2->_latestId = mid; }
                    [self2 flyMessage:msg];
                }
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [_tick invalidate];
    [_poll invalidate];
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationLandscapeRight; }
- (BOOL)prefersStatusBarHidden { return YES; }

@end
