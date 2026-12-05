#import "ForumDetailViewController.h"

@implementation ForumDetailViewController

- (instancetype)initWithPost:(NSDictionary *)post {
    self = [super init];
    if (self) {
        _post = post;
        _replies = [NSMutableArray array];
        NSArray *cached = LGForumReplyCache()[[NSString stringWithFormat:@"%ld", (long)[post[@"id"] integerValue]]];
        if ([cached isKindOfClass:[NSArray class]]) { [_replies addObjectsFromArray:cached]; }
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    UIButton *back = BTN(CGRectMake(16, 52, 44, 34), @"返回", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:back];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.table];

    UIView *inputBar = [[UIView alloc] initWithFrame:CGRectMake(0, h - 64, w, 64)];
    inputBar.backgroundColor = M3Container();
    inputBar.tag = 7100;
    [self.view addSubview:inputBar];
    self.inputField = FIELD(CGRectMake(12, 12, w - 92, 40), @"写评论…", NO);
    self.inputField.delegate = self;
    self.inputField.returnKeyType = UIReturnKeySend;
    [inputBar addSubview:self.inputField];
    self.replyTargetLabel = LBL(CGRectMake(16, 0, w - 100, 14), @"", 10, UIFontWeightMedium, M3Primary());
    [inputBar addSubview:self.replyTargetLabel];
    self.sendButton = FILLED(CGRectMake(w - 72, 12, 60, 40), @"发送", self, @selector(sendTapped));
    [inputBar addSubview:self.sendButton];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];

    if (self.replies.count) {
        [self rebuildRows];
        [self.table reloadData];
        [self updateEmptyState];
    }
    [self loadDetail];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat bottom = (self.keyboardTop > 0 && self.keyboardTop < h) ? self.keyboardTop : h;
    UIView *bar = [self.view viewWithTag:7100];
    if (bar) { bar.frame = CGRectMake(0, bottom - 64, w, 64); }
    self.table.frame = CGRectMake(0, 92, w, MAX(120, bottom - 64 - 92));
}

- (void)backTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)loadDetail {
    NSInteger pid = [self.post[@"id"] integerValue];
    __weak typeof(self) weakSelf = self;
    [self loadReplies:pid];
    [LGAPI get:[NSString stringWithFormat:@"/forum_post?id=%ld", (long)pid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        BOOL failed = (error || [json[@"ok"] isEqual:@NO] || ![json isKindOfClass:[NSDictionary class]]);
        if (failed) {
            
            self_.detailTries += 1;
            if (self_.detailTries <= 2) {
                [self_ performSelector:@selector(loadDetail) withObject:nil afterDelay:1.0];
            } else {
                LGToast(@"评论加载失败，下拉再试");
            }
            return;
        }
        self_.detailTries = 0;
        NSDictionary *post = [json[@"post"] isKindOfClass:[NSDictionary class]] ? json[@"post"] : nil;
        if (post) { self_.post = post; }
        NSArray *list = [json[@"replies"] isKindOfClass:[NSArray class]] ? json[@"replies"] : @[];
        [self_.replies removeAllObjects];
        [self_.replies addObjectsFromArray:list];
        [self_ rebuildRows];
        [self_.table reloadData];
        [self_ updateEmptyState];
    }];
}

- (NSString *)displayTextForReply:(NSDictionary *)reply {
    NSString *text = STR(reply[@"text"]);
    NSString *toName = STR(reply[@"toName"]);
    if (toName.length) { text = [NSString stringWithFormat:@"回复 @%@：%@", toName, text]; }
    return text;
}

- (void)rebuildRows {
    if (!self.rows) { self.rows = [NSMutableArray array]; }
    if (!self.expanded) { self.expanded = [NSMutableSet set]; }
    NSMutableDictionary *byId = [NSMutableDictionary dictionary];
    for (NSDictionary *r in self.replies) { byId[[NSString stringWithFormat:@"%ld", (long)[r[@"id"] integerValue]]] = r; }
    NSMutableDictionary *children = [NSMutableDictionary dictionary];
    NSMutableArray *roots = [NSMutableArray array];
    for (NSDictionary *r in self.replies) {
        NSInteger parent = [r[@"parent"] integerValue];
        
        NSString *key = [NSString stringWithFormat:@"%ld", (long)parent];
        if (parent > 0 && byId[key]) {
            NSInteger rootId = parent;
            NSDictionary *up = byId[key];
            if ([up[@"parent"] integerValue] > 0) { rootId = [up[@"parent"] integerValue]; }
            NSString *rk = [NSString stringWithFormat:@"%ld", (long)rootId];
            NSMutableArray *arr = children[rk];
            if (!arr) { arr = [NSMutableArray array]; children[rk] = arr; }
            [arr addObject:r];
        } else {
            [roots addObject:r];
        }
    }
    [roots sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        BOOL pa = [a[@"pinned"] boolValue], pb = [b[@"pinned"] boolValue];
        if (pa != pb) { return pa ? NSOrderedAscending : NSOrderedDescending; }
        return [a[@"ts"] integerValue] < [b[@"ts"] integerValue] ? NSOrderedAscending : NSOrderedDescending;
    }];
    [self.rows removeAllObjects];
    for (NSDictionary *root in roots) {
        NSInteger rid = [root[@"id"] integerValue];
        NSString *rk = [NSString stringWithFormat:@"%ld", (long)rid];
        NSArray *kids = children[rk] ?: @[];
        [self.rows addObject:@{@"reply": root, @"isReply": @NO, @"count": @(kids.count)}];
        if ([self.expanded containsObject:@(rid)]) {
            for (NSDictionary *kid in kids) {
                [self.rows addObject:@{@"reply": kid, @"isReply": @YES, @"count": @0}];
            }
        }
    }
}

- (void)toggleThreadTapped:(UIButton *)sender {
    NSNumber *key = @(sender.tag);
    if ([self.expanded containsObject:key]) { [self.expanded removeObject:key]; }
    else { [self.expanded addObject:key]; }
    [self rebuildRows];
    [self.table reloadData];
}

- (void)pinReplyTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    if (rid <= 0) { return; }
    NSInteger pid = [self.post[@"id"] integerValue];
    BOOL pinned = NO;
    for (NSDictionary *r in self.replies) { if ([r[@"id"] integerValue] == rid) { pinned = [r[@"pinned"] boolValue]; break; } }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_pin_reply" body:@{@"pid": @(pid), @"rid": (pinned ? @0 : @(rid))} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"置顶失败，稍后再试"); return; }
            NSMutableArray *next = [NSMutableArray array];
            for (NSDictionary *r in self_.replies) {
                NSMutableDictionary *copy = [r mutableCopy];
                copy[@"pinned"] = @([r[@"id"] integerValue] == rid ? !pinned : NO);
                [next addObject:copy];
            }
            self_.replies = next;
            [self_ rebuildRows];
            [self_.table reloadData];
            LGToast(pinned ? @"已取消置顶" : @"已置顶");
        });
    }];
}

- (void)loadReplies:(NSInteger)pid {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/forum_replies?id=%ld&page=1&size=50", (long)pid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { return; }
            NSArray *list = [json[@"replies"] isKindOfClass:[NSArray class]] ? json[@"replies"] : nil;
            if (!list) { return; }
            if (list.count >= self_.replies.count) {
                [self_.replies removeAllObjects];
                [self_.replies addObjectsFromArray:list];
                [self_ rebuildRows];
                [self_.table reloadData];
                [self_ updateEmptyState];
            }
        });
    }];
}

- (BOOL)isMyPost {
    if ([self.post[@"is_mine"] boolValue]) { return YES; }
    return [self.post[@"uid"] integerValue] > 0 && [self.post[@"uid"] integerValue] == [LGMeId() integerValue];
}

- (void)updateEmptyState {
    UILabel *lab = [self.view viewWithTag:7400];
    if (self.replies.count == 0) {
        if (!lab) {
            lab = LBL(CGRectMake(0, 180, self.view.bounds.size.width, 20), @"还没有评论，来发第一条", 13, UIFontWeightRegular, M3Variant());
            lab.tag = 7400;
            lab.textAlignment = NSTextAlignmentCenter;
            [self.view addSubview:lab];
        }
        lab.hidden = NO;
    } else if (lab) {
        lab.hidden = YES;
    }
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : self.rows.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = tableView.bounds.size.width;
    if (indexPath.section == 0) {
        return [self postHeightForWidth:w] + 12;
    }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *reply = row[@"reply"];
    BOOL nested = [row[@"isReply"] boolValue];
    CGFloat indent = nested ? 64 : 92;
    CGFloat textH = LGForumTextH([self displayTextForReply:reply], w - indent, [UIFont systemFontOfSize:13], 0);
    CGFloat extra = ([row[@"count"] integerValue] > 0) ? 26 : 0;
    return 66 + textH + extra;
}

- (CGFloat)postHeightForWidth:(CGFloat)w {
    CGFloat inner = w - 32 - 28;
    CGFloat bodyH = LGForumTextH(STR(self.post[@"text"]), inner, [UIFont systemFontOfSize:15], 0);
    CGFloat y = 58 + bodyH;
    if (LGForumTagsText(self.post).length) { y += 26; }
    NSArray *images = [self.post[@"images"] isKindOfClass:[NSArray class]] ? self.post[@"images"] : @[];
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        y += ih + 8;
    }
    return y + 46;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"fpost"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"fpost"];
            cell.backgroundColor = [UIColor clearColor];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
        }
        for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
        [self buildPostCell:cell width:tableView.bounds.size.width];
        return cell;
    }
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"freply"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"freply"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *reply = row[@"reply"];
    BOOL nested = [row[@"isReply"] boolValue];
    NSInteger kids = [row[@"count"] integerValue];
    CGFloat w = tableView.bounds.size.width;
    CGFloat x = nested ? 60 : 16;

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(x, 8, nested ? 26 : 32, nested ? 26 : 32)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = (nested ? 13 : 16);
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    NSString *name = STR(reply[@"name"]);
    UILabel *letter = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?", 13, UIFontWeightSemibold, M3Primary());
    letter.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:letter];
    NSString *avatarURL = AbsoluteURL(reply[@"avatar"]);
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) { if (img) { avatar.image = img; } }];
    }

    CGFloat textX = x + (nested ? 34 : 42);
    CGFloat textW = w - textX - 34;
    NSString *showName = name.length ? name : @"用户";
    if ([reply[@"pinned"] boolValue] && !nested) { showName = [@"置顶  " stringByAppendingString:showName]; }
    NSMutableAttributedString *nameAttr = [[NSMutableAttributedString alloc] initWithString:showName attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: M3Primary()
    }];
    NSInteger postUid = [self.post[@"uid"] integerValue];
    if (postUid > 0 && [reply[@"uid"] integerValue] == postUid) {
        NSAttributedString *up = [[NSAttributedString alloc] initWithString:@" UP " attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:9 weight:UIFontWeightHeavy],
            NSForegroundColorAttributeName: [UIColor whiteColor],
            NSBackgroundColorAttributeName: [UIColor colorWithRed:0.94 green:0.19 blue:0.24 alpha:1.0]
        }];
        [nameAttr appendAttributedString:up];
    }
    UILabel *nameLab = LBL(CGRectMake(textX, 8, textW - 90, 16), @"", 12, UIFontWeightSemibold, M3Primary());
    nameLab.attributedText = nameAttr;
    [cell.contentView addSubview:nameLab];
    [cell.contentView addSubview:LBL(CGRectMake(textX, 25, textW - 90, 14), LGForumTimeText(reply[@"ts"]), 10, UIFontWeightRegular, M3Variant())];

    
    if ([self isMyPost] && !nested) {
        BOOL pinned = [reply[@"pinned"] boolValue];
        UIButton *pin = [UIButton buttonWithType:UIButtonTypeSystem];
        pin.frame = CGRectMake(w - 74, 6, 58, 22);
        pin.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        [pin setTitle:(pinned ? @"取消置顶" : @"置顶") forState:UIControlStateNormal];
        [pin setTitleColor:M3Primary() forState:UIControlStateNormal];
        pin.tag = [reply[@"id"] integerValue];
        [pin addTarget:self action:@selector(pinReplyTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:pin];
    }

    NSString *text = [self displayTextForReply:reply];
    CGFloat textH = LGForumTextH(text, textW, [UIFont systemFontOfSize:13], 0);
    UILabel *body = LBL(CGRectMake(textX, 42, textW, textH), text, 13, UIFontWeightRegular, M3OnSurface());
    body.numberOfLines = 0;
    [cell.contentView addSubview:body];

    BOOL liked = [reply[@"liked"] boolValue];
    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    like.frame = CGRectMake(textX - 6, 42 + textH + 2, 70, 24);
    like.tag = [reply[@"id"] integerValue];
    like.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [like setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    [like setTitle:[NSString stringWithFormat:@" %@", STR(reply[@"likeCount"])] forState:UIControlStateNormal];
    like.tintColor = liked ? M3Primary() : M3Variant();
    [like setTitleColor:(liked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    [like addTarget:self action:@selector(replyLikeTapped:) forControlEvents:UIControlEventTouchUpInside];
    [cell.contentView addSubview:like];

    UIButton *replyBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    replyBtn.frame = CGRectMake(textX + 64, 42 + textH + 2, 60, 24);
    replyBtn.tag = [reply[@"id"] integerValue];
    replyBtn.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [replyBtn setTitle:@"回复" forState:UIControlStateNormal];
    [replyBtn setTitleColor:M3Variant() forState:UIControlStateNormal];
    [replyBtn addTarget:self action:@selector(replyToTapped:) forControlEvents:UIControlEventTouchUpInside];
    [cell.contentView addSubview:replyBtn];

    if (kids > 0 && !nested) {
        NSInteger pid = [reply[@"id"] integerValue];
        BOOL open = [self.expanded containsObject:@(pid)];
        UIButton *toggle = [UIButton buttonWithType:UIButtonTypeSystem];
        toggle.frame = CGRectMake(textX - 6, 42 + textH + 26, 160, 22);
        toggle.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        NSString *title = open ? @"收起回复  ⌃" : [NSString stringWithFormat:@"共 %ld 条回复  ⌄", (long)kids];
        [toggle setTitle:title forState:UIControlStateNormal];
        [toggle setTitleColor:M3Primary() forState:UIControlStateNormal];
        toggle.tag = pid;
        [toggle addTarget:self action:@selector(toggleThreadTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:toggle];
    }

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(textX, 60 + textH + 24, w - textX - 16, 0.5)];
    line.backgroundColor = [M3Variant() colorWithAlphaComponent:0.18];
    [cell.contentView addSubview:line];
    return cell;
}

- (void)buildPostCell:(UITableViewCell *)cell width:(CGFloat)w {
    CGFloat inner = w - 32 - 28;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 6, w - 32, [self postHeightForWidth:w])];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(14, 14, 40, 40)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = 20;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [card addSubview:avatar];
    NSString *name = STR(self.post[@"name"]);
    UILabel *letter = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?", 16, UIFontWeightSemibold, M3Primary());
    letter.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:letter];
    NSString *avatarURL = AbsoluteURL(self.post[@"avatar"]);
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) { if (img) { avatar.image = img; } }];
    }
    [card addSubview:LBL(CGRectMake(62, 16, inner - 48, 20), name.length ? name : @"用户", 15, UIFontWeightSemibold, M3OnSurface())];
    [card addSubview:LBL(CGRectMake(62, 37, inner - 48, 14), LGForumTimeText(self.post[@"ts"]), 11, UIFontWeightRegular, M3Variant())];

    CGFloat bodyH = LGForumTextH(STR(self.post[@"text"]), inner, [UIFont systemFontOfSize:15], 0);
    UILabel *body = LBL(CGRectMake(14, 58, inner, bodyH), STR(self.post[@"text"]), 15, UIFontWeightRegular, M3OnSurface());
    body.numberOfLines = 0;
    [card addSubview:body];
    CGFloat y = 58 + bodyH;

    NSString *tags = LGForumTagsText(self.post);
    if (tags.length) {
        [card addSubview:LBL(CGRectMake(14, y + 6, inner, 18), tags, 12, UIFontWeightMedium, M3Primary())];
        y += 26;
    }

    NSArray *images = [self.post[@"images"] isKindOfClass:[NSArray class]] ? self.post[@"images"] : @[];
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        NSInteger i = 0;
        for (id raw in images) {
            if (i > 1) { break; }
            UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(14 + i * (iw + 8), y + 6, iw, ih)];
            iv.backgroundColor = M3High();
            iv.contentMode = UIViewContentModeScaleAspectFill;
            iv.clipsToBounds = YES;
            iv.layer.cornerRadius = 12;
            iv.layer.cornerCurve = kCACornerCurveContinuous;
            [card addSubview:iv];
            NSString *url = AbsoluteURL(raw);
            if (url.length) { [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { iv.image = img; } }]; }
            i++;
        }
        y += ih + 8;
    }

    BOOL liked = [self.post[@"liked"] boolValue];
    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    like.frame = CGRectMake(8, y + 4, 96, 32);
    like.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [like setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    [like setTitle:[NSString stringWithFormat:@" %@", STR(self.post[@"likeCount"])] forState:UIControlStateNormal];
    [like setTitleColor:(liked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    like.tintColor = liked ? M3Primary() : M3Variant();
    [like addTarget:self action:@selector(postLikeTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:like];
    UIButton *replyCount = [UIButton buttonWithType:UIButtonTypeSystem];
    replyCount.frame = CGRectMake(104, y + 4, 110, 32);
    replyCount.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [replyCount setImage:[UIImage systemImageNamed:@"bubble.left"] forState:UIControlStateNormal];
    [replyCount setTitle:[NSString stringWithFormat:@" %@", STR(self.post[@"replyCount"])] forState:UIControlStateNormal];
    [replyCount setTitleColor:M3Variant() forState:UIControlStateNormal];
    replyCount.tintColor = M3Variant();
    [card addSubview:replyCount];
}

- (void)replyLikeTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    for (NSInteger i = 0; i < (NSInteger)self.replies.count; i++) {
        if ([self.replies[i][@"id"] integerValue] == rid) {
            NSMutableDictionary *reply = [self.replies[i] mutableCopy];
            BOOL liked = ![reply[@"liked"] boolValue];
            reply[@"liked"] = @(liked);
            reply[@"likeCount"] = @([reply[@"likeCount"] integerValue] + (liked ? 1 : -1));
            self.replies[i] = reply;
            [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:i inSection:1]]
                              withRowAnimation:UITableViewRowAnimationNone];
            [LGAPI post:@"/forum_like" body:@{@"pid": self.post[@"id"], @"rid": @(rid)} completion:^(NSDictionary *json, NSError *error) { }];
            return;
        }
    }
}

- (void)postLikeTapped {
    NSMutableDictionary *post = [self.post mutableCopy];
    BOOL liked = ![post[@"liked"] boolValue];
    post[@"liked"] = @(liked);
    post[@"likeCount"] = @([post[@"likeCount"] integerValue] + (liked ? 1 : -1));
    self.post = post;
    [self.table reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];
    [LGAPI post:@"/forum_like" body:@{@"pid": self.post[@"id"]} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)replyToTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    for (NSDictionary *reply in self.replies) {
        if ([reply[@"id"] integerValue] == rid) {
            self.replyParent = rid;
            self.replyToName = STR(reply[@"name"]);
            self.inputField.placeholder = [NSString stringWithFormat:@"回复 @%@", self.replyToName];
            self.replyTargetLabel.text = [NSString stringWithFormat:@"回复 @%@ · 点空白处取消", self.replyToName];
            [self.inputField becomeFirstResponder];
            return;
        }
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.replyParent = 0;
    self.replyToName = @"";
    self.replyTargetLabel.text = @"";
    self.inputField.placeholder = @"写评论…";
    [self.inputField resignFirstResponder];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    return YES;
}

- (void)sendTapped {
    NSString *text = [self.inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { LGToast(@"说点什么吧"); return; }
    NSMutableDictionary *body = [@{@"pid": self.post[@"id"] ?: @0, @"text": text} mutableCopy];
    if (self.replyParent > 0) { body[@"parent"] = @(self.replyParent); }
    self.sendButton.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_reply" body:body completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.sendButton.enabled = YES;
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *msg = error.localizedDescription ?: STR(json[@"error"]);
            LGToast(msg.length ? msg : @"回复失败");
            return;
        }
        self_.inputField.text = @"";
        self_.replyParent = 0;
        self_.replyToName = @"";
        self_.replyTargetLabel.text = @"";
        self_.inputField.placeholder = @"写评论…";
        [self_.replyTargetLabel setText:@""];
        [self_.inputField resignFirstResponder];
        NSDictionary *fresh = [json[@"reply"] isKindOfClass:[NSDictionary class]] ? json[@"reply"] : nil;
        if (fresh) {
            [self_.replies addObject:fresh];
            NSInteger parentId = [fresh[@"parent"] integerValue];
            if (parentId > 0) { [self_.expanded addObject:@(parentId)]; }
            [self_ rebuildRows];
            [self_.table reloadData];
            [self_ updateEmptyState];
            NSInteger idx = (NSInteger)self_.rows.count - 1;
            if (idx >= 0) {
                [self_.table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:idx inSection:1]
                                   atScrollPosition:UITableViewScrollPositionBottom animated:YES];
            }
        } else {
            [self_ loadDetail];
        }
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)keyboardWillChange:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect inView = [self.view convertRect:frame fromView:nil];
    self.keyboardTop = MIN(inView.origin.y, self.view.bounds.size.height);
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

- (void)keyboardWillHide:(NSNotification *)note {
    self.keyboardTop = 0;
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

@end
