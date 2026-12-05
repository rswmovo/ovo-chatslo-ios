#import "CommentViewController.h"

@implementation CommentViewController

- (void)inputChanged:(UITextField *)field {
    BOOL on = field.text.length > 0;
    self.sendButton.enabled = on;
    self.sendButton.alpha = on ? 1.0 : 0.45;
}

- (instancetype)initWithMoment:(NSDictionary *)moment {
    self = [super init];
    if (self) {
        _moment = moment;
        _comments = [NSMutableArray arrayWithArray:[self normalizedComments:[moment[@"comments"] isKindOfClass:[NSArray class]] ? moment[@"comments"] : @[]]];
        _expandedCIDs = [NSMutableSet set];
        _likingCIDs = [NSMutableSet set];
    }
    return self;
}

- (NSMutableArray *)normalizedComments:(NSArray *)list {
    NSMutableArray *out = [NSMutableArray array];
    for (id raw in list) {
        if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
        NSMutableDictionary *comment = [raw mutableCopy];
        if ([comment[@"likes"] isKindOfClass:[NSArray class]]) {
            comment[@"likes"] = [comment[@"likes"] mutableCopy];
        }
        [out addObject:comment];
    }
    return out;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    self.dimView = [[UIView alloc] initWithFrame:self.view.bounds];
    self.dimView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.34];
    self.dimView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.dimView];
    [self.dimView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeTapped)]];

    self.sheetView = [[UIView alloc] initWithFrame:CGRectZero];
    self.sheetView.backgroundColor = M3Surface();
    self.sheetView.layer.cornerRadius = 24;
    self.sheetView.layer.cornerCurve = kCACornerCurveContinuous;
    self.sheetView.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    self.sheetView.clipsToBounds = YES;
    [self.view addSubview:self.sheetView];

    UIView *grabber = [[UIView alloc] initWithFrame:CGRectMake(0, 7, 38, 4)];
    grabber.tag = 7001;
    grabber.backgroundColor = [M3Variant() colorWithAlphaComponent:0.30];
    grabber.layer.cornerRadius = 2;
    [self.sheetView addSubview:grabber];

    self.titleLabel = LBL(CGRectMake(20, 18, 240, 26), @"评论", 20, UIFontWeightBold, M3OnSurface());
    [self.sheetView addSubview:self.titleLabel];

    UIButton *close = BTN(CGRectMake(self.view.bounds.size.width - 78, 16, 60, 30), @"关闭", self, @selector(closeTapped));
    close.tag = 7100;
    close.backgroundColor = M3High();
    close.layer.cornerRadius = 15;
    close.layer.cornerCurve = kCACornerCurveContinuous;
    close.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [close setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [self.sheetView addSubview:close];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.estimatedRowHeight = 86;
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.table.contentInset = UIEdgeInsetsMake(4, 0, 8, 0);
    [self.sheetView addSubview:self.table];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(pullRefresh) forControlEvents:UIControlEventValueChanged];
    self.table.refreshControl = refresh;

    self.emptyLabel = LBL(CGRectZero, @"还没有评论，来抢沙发", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.hidden = YES;
    [self.sheetView addSubview:self.emptyLabel];

    self.emojiButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.emojiButton.backgroundColor = M3High();
    self.emojiButton.layer.cornerRadius = 22;
    self.emojiButton.layer.cornerCurve = kCACornerCurveContinuous;
    [self.emojiButton setImage:LGIconImage(@"face.smiling.fill", 20) forState:UIControlStateNormal];
    self.emojiButton.tintColor = M3Primary();
    [self.emojiButton addTarget:self action:@selector(toggleEmoji) forControlEvents:UIControlEventTouchUpInside];
    [self.sheetView addSubview:self.emojiButton];

    self.input = FIELD(CGRectZero, @"说点什么…", NO);
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeySend;
    self.input.backgroundColor = M3High();
    self.input.layer.cornerRadius = 22;
    self.input.layer.cornerCurve = kCACornerCurveContinuous;
    self.input.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 1)];
    self.input.leftViewMode = UITextFieldViewModeAlways;
    [self.sheetView addSubview:self.input];

    self.sendButton = FILLED(CGRectZero, @"发送", self, @selector(sendTapped));
    [self.sheetView addSubview:self.sendButton];
    [self.input addTarget:self action:@selector(inputChanged:) forControlEvents:UIControlEventEditingChanged];
    self.sendButton.enabled = NO;
    self.sendButton.alpha = 0.45;

    self.hintLabel = LBL(CGRectZero, @"", 11, UIFontWeightRegular, M3Variant());
    [self.sheetView addSubview:self.hintLabel];

    [self buildEmojiPanel];
    [self rebuildRows];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardChanged:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardChanged:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat overlap = MIN(self.keyboardOverlap, MAX(0, h - 140));
    CGFloat base = MAX(340, h * 0.58);
    CGFloat sheetH = MIN(base, MAX(280, h - overlap - 34));
    CGFloat y = h - sheetH - overlap;
    self.sheetView.frame = CGRectMake(0, y, w, sheetH);
    self.emojiPanel.frame = CGRectMake(0, h - 240, w, 240);
    self.emojiPanel.hidden = !self.emojiOpen;

    UIView *grabber = [self.sheetView viewWithTag:7001];
    grabber.center = CGPointMake(w / 2, 9);
    UIButton *close = [self.sheetView viewWithTag:7100];
    close.frame = CGRectMake(w - 78, 16, 60, 30);
    self.titleLabel.frame = CGRectMake(20, 18, w - 110, 26);

    CGFloat bottomPad = overlap > 0 ? 8 : MAX(10, self.view.safeAreaInsets.bottom);
    CGFloat inputY = sheetH - 52 - bottomPad;
    self.input.frame = CGRectMake(68, inputY, w - 68 - 16 - 78, 44);
    self.emojiButton.frame = CGRectMake(16, inputY, 44, 44);
    self.sendButton.frame = CGRectMake(w - 86, inputY, 70, 44);
    self.sendButton.layer.cornerRadius = 22;
    self.sendButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.sendButton.clipsToBounds = YES;
    self.hintLabel.frame = CGRectMake(20, inputY - 17, w - 40, 15);
    self.table.frame = CGRectMake(0, 54, w, MAX(0, inputY - 54 - 18));
    self.emptyLabel.frame = CGRectMake(24, CGRectGetMidY(self.table.frame) - 10, w - 48, 24);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.didAnimate) { return; }
    self.didAnimate = YES;
    CGFloat h = self.view.bounds.size.height;
    self.sheetView.transform = CGAffineTransformMakeTranslation(0, h);
    self.dimView.alpha = 0;
    [UIView animateWithDuration:0.30 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.sheetView.transform = CGAffineTransformIdentity;
        self.dimView.alpha = 1;
    } completion:nil];
}

- (void)keyboardChanged:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect converted = [self.view convertRect:frame fromView:nil];
    BOOL hiding = [note.name isEqualToString:UIKeyboardWillHideNotification];
    CGFloat overlap = hiding ? (self.emojiOpen ? 240 : 0)
                             : MAX(0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(converted));
    if (!hiding && overlap > 0) {
        self.emojiOpen = NO;
        self.emojiPanel.hidden = YES;
    }
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    self.keyboardOverlap = overlap;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25)
                          delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        [self.view layoutIfNeeded];
    } completion:nil];
}

- (void)rebuildRows {
    NSMutableArray *roots = [NSMutableArray array];
    NSMutableDictionary *byID = [NSMutableDictionary dictionary];
    NSMutableDictionary *children = [NSMutableDictionary dictionary];
    for (NSDictionary *comment in self.comments) {
        NSString *cid = LGCommentCID(comment);
        if (cid.length) { byID[cid] = comment; }
    }
    for (NSDictionary *comment in self.comments) {
        NSString *cid = LGCommentCID(comment);
        NSString *parent = LGCommentParentCID(comment);
        if (parent.length && byID[parent] && ![parent isEqualToString:cid]) {
            NSMutableArray *list = children[parent];
            if (!list) { list = [NSMutableArray array]; children[parent] = list; }
            [list addObject:comment];
        } else {
            [roots addObject:comment];
        }
    }
    [roots sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        BOOL pa = [a[@"pinned"] boolValue], pb = [b[@"pinned"] boolValue];
        if (pa != pb) { return pa ? NSOrderedAscending : NSOrderedDescending; }
        return NSOrderedSame;
    }];
    self.rows = [NSMutableArray array];
    for (NSDictionary *root in roots) {
        NSString *cid = LGCommentCID(root);
        NSMutableArray *kids = cid.length ? children[cid] : nil;
        NSInteger declared = [root[@"replies"] isKindOfClass:[NSArray class]] ? [(NSArray *)root[@"replies"] count] : 0;
        NSInteger count = MAX((NSInteger)(kids ? kids.count : 0), declared);
        BOOL expanded = cid.length && [self.expandedCIDs containsObject:cid];
        [self.rows addObject:@{@"comment": root, @"reply": @NO, @"count": @(count), @"expanded": @(expanded)}];
        if (expanded && kids.count) {
            for (NSDictionary *kid in kids) {
                [self.rows addObject:@{@"comment": kid, @"reply": @YES, @"count": @0, @"expanded": @NO}];
            }
        }
    }
    self.titleLabel.text = self.comments.count ? [NSString stringWithFormat:@"评论 · %lu", (unsigned long)self.comments.count] : @"评论";
    self.emptyLabel.hidden = self.rows.count > 0;
}

- (NSDictionary *)commentForCID:(NSString *)cid {
    if (!cid.length) { return nil; }
    for (NSDictionary *comment in self.comments) {
        if ([LGCommentCID(comment) isEqualToString:cid]) { return comment; }
    }
    return nil;
}

- (NSInteger)numberOfRows {
    return self.rows.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.rows.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *comment = row[@"comment"];
    return [LGCommentCell heightForComment:comment reply:[row[@"reply"] boolValue]
                                replyCount:[row[@"count"] integerValue] width:tableView.bounds.size.width];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    LGCommentCell *cell = [tableView dequeueReusableCellWithIdentifier:@"comment-v2"];
    if (!cell) { cell = [[LGCommentCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"comment-v2"]; }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *comment = row[@"comment"];
    NSString *cid = LGCommentCID(comment);
    [cell configureWithComment:comment reply:[row[@"reply"] boolValue]
                       expanded:[row[@"expanded"] boolValue] replyCount:[row[@"count"] integerValue]
                          width:tableView.bounds.size.width];
    __weak typeof(self) weakSelf = self;
    cell.onLike = ^{ [weakSelf toggleLikeForCID:cid]; };
    cell.onReply = ^{ [weakSelf beginReplyForCID:cid]; };
    cell.onToggleReplies = ^{ [weakSelf toggleRepliesForCID:cid]; };
    cell.isOwner = [self isMyMoment];
    NSInteger authorId = [self.moment[@"user_id"] integerValue];
    cell.showUpBadge = authorId > 0 && [comment[@"user_id"] integerValue] == authorId;
    cell.pinButton.hidden = ![self isMyMoment];
    cell.onPin = ^{ [weakSelf togglePinForCID:cid pinned:[comment[@"pinned"] boolValue]]; };
    return cell;
}

- (BOOL)isMyMoment {
    if ([self.moment[@"is_mine"] boolValue]) { return YES; }
    NSInteger uid = [self.moment[@"user_id"] integerValue];
    return uid > 0 && uid == [LGMeId() integerValue];
}

- (void)togglePinForCID:(NSString *)cid pinned:(BOOL)pinned {
    if (!cid.length) { return; }
    NSString *momentId = STR(self.moment[@"id"]);
    if (!momentId.length) { momentId = STR(self.moment[@"_id"]); }
    if (!momentId.length) { LGToast(@"这条视频信息缺失，刷新再试"); return; }
    
    for (NSUInteger i = 0; i < self.comments.count; i++) {
        NSDictionary *raw = self.comments[i];
        if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
        NSMutableDictionary *c = [raw mutableCopy];
        BOOL isTarget = [LGCommentCID(c) isEqualToString:cid];
        c[@"pinned"] = @(isTarget ? !pinned : NO);
        self.comments[i] = c;
    }
    [self rebuildRows];
    [self.table reloadData];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/comment_pin" body:@{@"moment_id": momentId, @"cid": (pinned ? @"" : cid)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"置顶失败，稍后再试"); }
            else { LGToast(pinned ? @"已取消置顶" : @"已置顶"); }
            if (self_.onChanged) { self_.onChanged(); }
        });
    }];
}

- (void)commentLongPressed:(UILongPressGestureRecognizer *)sender {
    if (sender.state != UIGestureRecognizerStateBegan) { return; }
    UITableViewCell *cell = (UITableViewCell *)sender.view;
    NSIndexPath *indexPath = [self.table indexPathForCell:cell];
    if (!indexPath || indexPath.row >= (NSInteger)self.rows.count) { return; }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *comment = row[@"comment"];
    NSString *cid = LGCommentCID(comment);
    if (!cid.length) { return; }
    BOOL pinned = [comment[@"pinned"] boolValue];
    NSString *momentId = STR(self.moment[@"id"]);
    if (!momentId.length) { momentId = STR(self.moment[@"_id"]); }

    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:(pinned ? @"取消置顶" : @"置顶这条评论") style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        for (NSMutableDictionary *item in self.rows) {
            NSMutableDictionary *c = [item[@"comment"] mutableCopy];
            BOOL isTarget = [LGCommentCID(c) isEqualToString:cid];
            c[@"pinned"] = @(isTarget ? !pinned : NO);
            item[@"comment"] = c;
        }
        [self.table reloadData];
        [LGAPI post:@"/comment_pin" body:@{@"moment_id": momentId, @"id": momentId, @"cid": (pinned ? @"" : cid)} completion:^(NSDictionary *json, NSError *error) {
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"置顶失败，稍后再试"); }
            if (self.onChanged) { self.onChanged(); }
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = cell;
    sheet.popoverPresentationController.sourceRect = cell.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *row = self.rows[indexPath.row];
    [self beginReplyForCID:LGCommentCID(row[@"comment"])];
}

- (void)beginReplyForCID:(NSString *)cid {
    NSDictionary *comment = [self commentForCID:cid];
    if (!comment) { return; }
    self.replyTo = cid;
    NSString *name = STR(comment[@"user_name"]);
    if (!name.length) { name = @"这条评论"; }
    self.replyName = name;
    self.input.placeholder = [NSString stringWithFormat:@"回复 %@…", name];
    if (self.emojiOpen) {
        self.emojiOpen = NO; self.emojiPanel.hidden = YES; self.keyboardOverlap = 0;
        [self.view setNeedsLayout]; [self.view layoutIfNeeded];
    }
    [self.input becomeFirstResponder];
}

- (void)toggleRepliesForCID:(NSString *)cid {
    if (!cid.length) { return; }
    if ([self.expandedCIDs containsObject:cid]) { [self.expandedCIDs removeObject:cid]; }
    else { [self.expandedCIDs addObject:cid]; }
    [self rebuildRows];
    [UIView transitionWithView:self.table duration:0.22 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [self.table reloadData]; } completion:nil];
}

- (void)toggleLikeForCID:(NSString *)cid {
    if (!cid.length || [self.likingCIDs containsObject:cid]) { return; }
    NSDictionary *found = [self commentForCID:cid];
    if (!found) { return; }
    NSMutableDictionary *comment = (NSMutableDictionary *)found;
    NSMutableArray *oldLikes = [comment[@"likes"] isKindOfClass:[NSArray class]] ? [comment[@"likes"] mutableCopy] : [NSMutableArray array];
    NSInteger oldCount = comment[@"like_count"] ? [comment[@"like_count"] integerValue] : (NSInteger)oldLikes.count;
    NSString *me = LGMeId();
    NSMutableArray *likes = [oldLikes mutableCopy];
    BOOL nowLiked = YES;
    NSInteger pos = NSNotFound;
    for (NSUInteger i = 0; i < likes.count; i++) {
        if ([STR(likes[i]) isEqualToString:me]) { pos = i; break; }
    }
    if (pos != NSNotFound) { [likes removeObjectAtIndex:pos]; nowLiked = NO; }
    else if (me.length) { [likes addObject:me]; }
    comment[@"likes"] = likes;
    comment[@"like_count"] = @(MAX(0, oldCount + (nowLiked ? 1 : -1)));
    [self.likingCIDs addObject:cid];
    [self.table reloadData];

    __weak typeof(self) weakSelf = self;
    [LGAPI postRetry:@"/comment_like" body:@{@"moment_id": STR(self.moment[@"id"]), @"comment_id": cid} tries:1
           completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_.likingCIDs removeObject:cid];
        NSMutableDictionary *target = (NSMutableDictionary *)[self_ commentForCID:cid];
        if (!target) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            target[@"likes"] = oldLikes;
            target[@"like_count"] = @(oldCount);
            [self_.table reloadData];
            LGToast(error.localizedDescription.length ? error.localizedDescription : @"点赞失败，请重试");
            return;
        }
        BOOL liked = [json[@"liked"] boolValue];
        NSMutableArray *serverLikes = [target[@"likes"] isKindOfClass:[NSArray class]] ? [target[@"likes"] mutableCopy] : [NSMutableArray array];
        BOOL hasMe = NO;
        for (id who in serverLikes) { if ([STR(who) isEqualToString:me]) { hasMe = YES; break; } }
        if (liked && !hasMe && me.length) { [serverLikes addObject:me]; }
        if (!liked && hasMe) {
            NSMutableArray *clean = [NSMutableArray array];
            for (id who in serverLikes) { if (![STR(who) isEqualToString:me]) { [clean addObject:who]; } }
            serverLikes = clean;
        }
        target[@"likes"] = serverLikes;
        if (json[@"likes"]) { target[@"like_count"] = @([json[@"likes"] integerValue]); }
        [self_.table reloadData];
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)pullRefresh {
    [self reloadComments];
}

- (void)reloadComments {
    __weak typeof(self) weakSelf = self;
    NSString *mid = STR(self.moment[@"id"]);
    [LGAPI getRetry:@"/vfeed" tries:1 completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_.table.refreshControl endRefreshing];
        if (error || [json[@"ok"] isEqual:@NO]) { return; }
        NSArray *feed = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        for (NSDictionary *moment in feed) {
            if (![moment isKindOfClass:[NSDictionary class]]) { continue; }
            if (![STR(moment[@"id"]) isEqualToString:mid]) { continue; }
            self_.moment = moment;
            NSMutableArray *server = [self_ normalizedComments:[moment[@"comments"] isKindOfClass:[NSArray class]] ? moment[@"comments"] : @[]];
            NSMutableSet *serverIDs = [NSMutableSet set];
            for (NSDictionary *c in server) { NSString *cidd = LGCommentCID(c); if (cidd.length) { [serverIDs addObject:cidd]; } }
            for (NSDictionary *local in self_.comments) {
                if (![local[@"local_only"] boolValue]) { continue; }
                NSString *localID = LGCommentCID(local);
                if (localID.length && ![serverIDs containsObject:localID]) { [server addObject:local]; }
            }
            self_.comments = server;
            break;
        }
        [self_ rebuildRows];
        [self_.table reloadData];
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)buildEmojiPanel {
    CGFloat w = self.view.bounds.size.width;
    self.emojiPanel = [[UIView alloc] initWithFrame:CGRectMake(0, self.view.bounds.size.height - 240, w, 240)];
    self.emojiPanel.backgroundColor = M3Container();
    self.emojiPanel.hidden = YES;
    self.emojiPanel.clipsToBounds = YES;

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, w, 204)];
    scroll.showsVerticalScrollIndicator = NO;
    NSArray *emojis = LGPresetEmojis();
    CGFloat bw = floor((w - 16) / 8.0);
    CGFloat bh = 40;
    for (NSUInteger i = 0; i < emojis.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        NSUInteger col = i % 8, row = i / 8;
        b.frame = CGRectMake(8 + col * bw, 6 + row * bh, bw, bh);
        [b setTitle:emojis[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:24];
        [b addTarget:self action:@selector(emojiPicked:) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:b];
    }
    scroll.contentSize = CGSizeMake(w, 12 + ceil(emojis.count / 8.0) * bh);
    [self.emojiPanel addSubview:scroll];

    UIButton *del = [UIButton buttonWithType:UIButtonTypeSystem];
    del.frame = CGRectMake(w - 62, 206, 54, 30);
    [del setTitle:@"⌫" forState:UIControlStateNormal];
    del.titleLabel.font = [UIFont systemFontOfSize:20];
    del.tintColor = M3OnSurface();
    [del addTarget:self action:@selector(emojiDelete) forControlEvents:UIControlEventTouchUpInside];
    [self.emojiPanel addSubview:del];
    [self.view addSubview:self.emojiPanel];
}

- (void)emojiPicked:(UIButton *)sender {
    NSString *emoji = [sender titleForState:UIControlStateNormal];
    if (!emoji.length) { return; }
    [self.input insertText:emoji];
}

- (void)emojiDelete {
    [self.input deleteBackward];
}

- (void)toggleEmoji {
    if (self.emojiOpen) {
        self.emojiOpen = NO;
        self.emojiPanel.hidden = YES;
        self.keyboardOverlap = 0;
        [self.view setNeedsLayout];
        [UIView animateWithDuration:0.22 animations:^{ [self.view layoutIfNeeded]; }];
        [self.input becomeFirstResponder];
        return;
    }
    self.emojiOpen = YES;
    [self.input resignFirstResponder];
    self.emojiPanel.hidden = NO;
    self.keyboardOverlap = 240;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.22 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)openStickers { [self toggleEmoji]; }

- (BOOL)textFieldShouldBeginEditing:(UITextField *)textField {
    if (self.emojiOpen) {
        self.emojiOpen = NO;
        self.emojiPanel.hidden = YES;
        self.keyboardOverlap = 0;
        [self.view setNeedsLayout];
        [self.view layoutIfNeeded];
    }
    return YES;
}

- (void)sendTapped {
    NSString *text = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { self.hintLabel.text = @"说点什么再发送"; return; }
    self.hintLabel.text = @"";
    [self postContent:text stickerSid:@"" stickerURL:@""];
}

- (void)postContent:(NSString *)content stickerSid:(NSString *)sid stickerURL:(NSString *)url {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"moment_id"] = STR(self.moment[@"id"]);
    if (content.length) { body[@"content"] = content; }
    if (sid.length) { body[@"sticker_sid"] = sid; }
    if (url.length) { body[@"sticker_url"] = url; }
    NSString *replyTo = self.replyTo;
    NSString *replyName = self.replyName;
    if (replyTo.length) { body[@"comment_id"] = replyTo; }

    self.sendButton.enabled = NO;
    self.hintLabel.text = @"发送中…";
    __weak typeof(self) weakSelf = self;
    NSString *path = replyTo.length ? @"/comment_reply" : @"/comment";
    [LGAPI postRetry:path body:body tries:1 completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.sendButton.enabled = YES;
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *message = STR(json[@"error"]);
            if (!message.length) { message = error.localizedDescription ?: @"发送失败"; }
            if ([message rangeOfString:@"注册 LU 视频账号"].location != NSNotFound ||
                [message rangeOfString:@"注册视频号"].location != NSNotFound) {
                message = @"评论视频需要先创建视频号：去「我的 → 视频号」创建后再发";
            } else if ([error.domain isEqualToString:NSURLErrorDomain] &&
                       (error.code == NSURLErrorTimedOut || [message rangeOfString:@"超时"].location != NSNotFound)) {
                message = @"评论发送超时，内容已保留，检查网络后点发送重试";
            }
            self_.hintLabel.text = message;
            return;
        }

        NSDictionary *returned = [json[@"comment"] isKindOfClass:[NSDictionary class]] ? json[@"comment"] : nil;
        NSMutableDictionary *created = returned ? [returned mutableCopy] : [NSMutableDictionary dictionary];
        if (!LGCommentCID(created).length) {
            NSString *cid = [NSString stringWithFormat:@"local-%@", [[NSUUID UUID] UUIDString]];
            created[@"id"] = cid; created[@"cid"] = cid;
        }
        if (!STR(created[@"content"]).length) { created[@"content"] = content ?: @""; }
        if (!STR(created[@"user_name"]).length) { created[@"user_name"] = STR([LGSession user][@"name"]) ?: @"我"; }
        if (!created[@"ts"]) { created[@"ts"] = @([[NSDate date] timeIntervalSince1970]); }
        if (!STR(created[@"user_id"]).length) { created[@"user_id"] = STR(LGMeId()); }
        if (!created[@"likes"]) { created[@"likes"] = [NSMutableArray array]; }
        if (replyTo.length) {
            created[@"reply_to"] = replyTo;
            created[@"reply_name"] = replyName ?: @"";
        }
        created[@"local_only"] = @YES;
        [self_.comments addObject:created];
        if (replyTo.length) { [self_.expandedCIDs addObject:replyTo]; }
        [self_ rebuildRows];
        [self_.table reloadData];
        [self_ scrollToLastComment];

        self_.input.text = @"";
        self_.input.placeholder = @"说点什么…";
        self_.replyTo = nil;
        self_.replyName = nil;
        self_.hintLabel.text = @"已发送";
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if ([self_.hintLabel.text isEqualToString:@"已发送"]) { self_.hintLabel.text = @""; }
        });
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)scrollToLastComment {
    if (!self.rows.count) { return; }
    NSIndexPath *last = [NSIndexPath indexPathForRow:self.rows.count - 1 inSection:0];
    [self.table scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:YES];
}

- (void)closeTapped {
    self.emojiOpen = NO;
    self.emojiPanel.hidden = YES;
    [self.view endEditing:YES];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
