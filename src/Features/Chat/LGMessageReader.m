#import "LGUmbrella.h"

#pragma mark - 单条消息全屏阅读


@implementation NotifReaderController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    UIButton *close = BTN(CGRectMake(16, 56, 44, 34), @"关闭", self, @selector(closeTapped));
    close.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:close];

    UILabel *title = LBL(CGRectMake(68, 58, w - 220, 30), @"系统消息", 20, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];

    self.counter = LBL(CGRectMake(w - 132, 64, 116, 20), @"", 12, UIFontWeightMedium, M3Variant());
    self.counter.textAlignment = NSTextAlignmentRight;
    [self.view addSubview:self.counter];

    UITextView *tv = [[UITextView alloc] initWithFrame:CGRectMake(20, 104, w - 40, h - 104 - 96)];
    tv.backgroundColor = M3High();
    tv.layer.cornerRadius = 20;
    tv.layer.cornerCurve = kCACornerCurveContinuous;
    tv.textContainerInset = UIEdgeInsetsMake(18, 16, 18, 16);
    tv.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
    tv.textColor = M3OnSurface();
    tv.editable = NO;
    tv.selectable = YES;
    tv.alwaysBounceVertical = YES;
    tv.showsVerticalScrollIndicator = YES;
    [self.view addSubview:tv];
    self.textView = tv;

    self.prevButton = BTN(CGRectMake(20, h - 78, 96, 44), @"上一条", self, @selector(prevTapped));
    self.prevButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:self.prevButton];

    UIButton *copy = BTN(CGRectMake((w - 96) / 2, h - 78, 96, 44), @"复制", self, @selector(copyTapped));
    copy.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:copy];

    self.nextButton = BTN(CGRectMake(w - 116, h - 78, 96, 44), @"下一条", self, @selector(nextTapped));
    self.nextButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:self.nextButton];

    UISwipeGestureRecognizer *left = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(swipedLeft)];
    left.direction = UISwipeGestureRecognizerDirectionLeft;
    [self.view addGestureRecognizer:left];
    UISwipeGestureRecognizer *right = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(swipedRight)];
    right.direction = UISwipeGestureRecognizerDirectionRight;
    [self.view addGestureRecognizer:right];

    [self render];
}

- (void)render {
    NSInteger total = (NSInteger)self.items.count;
    if (total <= 0) { [self closeTapped]; return; }
    if (self.index < 0) { self.index = 0; }
    if (self.index >= total) { self.index = total - 1; }
    NSDictionary *item = self.items[self.index];
    self.textView.text = LGNotifBody(item);
    [self.textView setContentOffset:CGPointZero animated:NO];
    NSString *when = LGNotifTime(item);
    self.counter.text = total > 1 ? [NSString stringWithFormat:@"%ld / %ld%@", (long)(self.index + 1), (long)total, when.length ? [@" · " stringByAppendingString:when] : @""]
                                  : when;
    self.prevButton.enabled = self.index > 0;
    self.nextButton.enabled = self.index < total - 1;
    self.prevButton.alpha = self.prevButton.enabled ? 1 : 0.35;
    self.nextButton.alpha = self.nextButton.enabled ? 1 : 0.35;
}

- (void)prevTapped { if (self.index > 0) { self.index--; [self render]; } }
- (void)nextTapped { if (self.index < (NSInteger)self.items.count - 1) { self.index++; [self render]; } }
- (void)swipedLeft { [self nextTapped]; }
- (void)swipedRight { [self prevTapped]; }

- (void)copyTapped {
    NSString *text = self.textView.text ?: @"";
    if (!text.length) { return; }
    [UIPasteboard generalPasteboard].string = text;
    LGToast(@"已复制");
}

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleDefault; }
@end


@implementation NotifViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    /* 现在从搜索页左上角进入，需要自己的返回按钮 */
    UIButton *back = BTN(CGRectMake(16, 60, 44, 34), @"返回", self, @selector(notifBackTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:back];
    [self.view addSubview:LBL(CGRectMake(68, 62, 200, 30), @"消息", 24, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:LBL(CGRectMake(68, 92, 260, 18), @"系统通知，点开看全文", 11, UIFontWeightRegular, M3Variant())];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 84;
    [self.view addSubview:self.table];

    self.emptyLabel = LBL(CGRectZero, @"暂时没有新消息", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];

    self.items = @[];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.table.frame = CGRectMake(0, 116, self.view.bounds.size.width, self.view.bounds.size.height - 116);
    self.emptyLabel.frame = CGRectMake(20, 200, self.view.bounds.size.width - 40, 30);
}

- (void)notifBackTapped {
    if (self.navigationController) { [self.navigationController popViewControllerAnimated:YES]; }
}

- (void)loadNotifs {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vnotif" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.emptyLabel.text = error ? @"网络错误" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"加载失败");
            self_.emptyLabel.hidden = NO;
            return;
        }
        NSArray *list = nil;
        for (NSString *key in @[@"notifs", @"notices", @"list", @"items", @"data"]) {
            if ([json[key] isKindOfClass:[NSArray class]]) { list = json[key]; break; }
        }
        self_.items = list ?: @[];
        self_.emptyLabel.hidden = self_.items.count > 0;
        [self_.table reloadData];
        NSInteger unread = 0;
        for (NSDictionary *item in self_.items) {
            if ([item isKindOfClass:[NSDictionary class]] && [item[@"read"] boolValue] == NO) { unread++; }
        }
        if (self_.onLoaded) { self_.onLoaded(unread); }
        if (self_.items.count) {
            [LGAPI post:@"/vnotif" body:@{@"all": @YES} completion:^(NSDictionary *json, NSError *error) { }];
        }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

/* 预览字体与内边距 */
- (UIFont *)bodyFont { return [UIFont systemFontOfSize:13 weight:UIFontWeightRegular]; }
- (CGFloat)textWidth {
    return self.view.bounds.size.width - 32 - 28 - 22;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *body = LGNotifBody(self.items[indexPath.row]);
    CGFloat h = [body boundingRectWithSize:CGSizeMake([self textWidth], 1000)
                                   options:NSStringDrawingUsesLineFragmentOrigin
                                attributes:@{ NSFontAttributeName: [self bodyFont] }
                                   context:nil].size.height;
    CGFloat cap = ceil([self bodyFont].lineHeight * 3);
    if (h > cap) { h = cap; }
    if (h <= 0) { h = [self bodyFont].lineHeight; }
    return h + 34 + 16;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"notif"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"notif"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }
    NSDictionary *item = self.items[indexPath.row];
    NSString *body = LGNotifBody(item);
    NSString *when = LGNotifTime(item);
    BOOL unread = [item isKindOfClass:[NSDictionary class]] && [item[@"read"] boolValue] == NO;
    CGFloat rowH = [self tableView:tableView heightForRowAtIndexPath:indexPath];

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 5, self.view.bounds.size.width - 32, rowH - 10)];
    card.backgroundColor = M3High();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    CGFloat textW = [self textWidth];
    CGFloat textH = rowH - 10 - 34;
    UILabel *bodyLabel = LBL(CGRectMake(14, 12, textW, textH), body, 13, unread ? UIFontWeightMedium : UIFontWeightRegular, M3OnSurface());
    bodyLabel.numberOfLines = 3;
    bodyLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [card addSubview:bodyLabel];

    if (when.length) {
        [card addSubview:LBL(CGRectMake(14, rowH - 10 - 20, textW, 14), when, 10.5, UIFontWeightRegular, M3Variant())];
    }

    UIImageView *chevron = [[UIImageView alloc] initWithFrame:CGRectMake(textW + 18, (rowH - 10) / 2 - 8, 16, 16)];
    chevron.image = [UIImage systemImageNamed:@"chevron.right"];
    chevron.tintColor = [M3Variant() colorWithAlphaComponent:0.6];
    chevron.contentMode = UIViewContentModeScaleAspectFit;
    [card addSubview:chevron];

    if (unread) {
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(14 - 6, 14, 6, 6)];
        dot.backgroundColor = M3Primary();
        dot.layer.cornerRadius = 3;
        [card addSubview:dot];
        bodyLabel.frame = CGRectMake(20, 12, textW - 6, textH);
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (!self.items.count) { return; }
    NotifReaderController *reader = [[NotifReaderController alloc] init];
    reader.items = self.items;
    reader.index = indexPath.row;
    reader.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:reader animated:YES completion:nil];
}

@end





NSArray *APICatalog(void) {
    return @[
        @{@"path": @"/ack", @"group": @"消息", @"get": @NO, @"fields": @[@"ids"]},
        @{@"path": @"/history", @"group": @"消息", @"get": @NO, @"fields": @[]},
        @{@"path": @"/read", @"group": @"消息", @"get": @NO, @"fields": @[]},
        @{@"path": @"/recall", @"group": @"消息", @"get": @NO, @"fields": @[@"id"]},
        @{@"path": @"/send", @"group": @"消息", @"get": @NO, @"fields": @[@"audio", @"content", @"gid", @"image", @"mentions", @"quote", @"share", @"sid", @"sticker_sid", @"sticker_type", @"sticker_url", @"to", @"type", @"url", @"video"]},
        @{@"path": @"/block", @"group": @"好友", @"get": @NO, @"fields": @[@"uid"]},
        @{@"path": @"/blocks", @"group": @"好友", @"get": @NO, @"fields": @[]},
        @{@"path": @"/friend_accept", @"group": @"好友", @"get": @NO, @"fields": @[@"from"]},
        @{@"path": @"/friend_delete", @"group": @"好友", @"get": @NO, @"fields": @[@"uid"]},
        @{@"path": @"/friend_reject", @"group": @"好友", @"get": @NO, @"fields": @[@"from"]},
        @{@"path": @"/friend_req", @"group": @"好友", @"get": @NO, @"fields": @[@"msg", @"to"]},
        @{@"path": @"/friend_reqs", @"group": @"好友", @"get": @NO, @"fields": @[]},
        @{@"path": @"/friends", @"group": @"好友", @"get": @NO, @"fields": @[]},
        @{@"path": @"/unblock", @"group": @"好友", @"get": @NO, @"fields": @[@"uid"]},
        @{@"path": @"/group_add", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid", @"uid"]},
        @{@"path": @"/group_avatar", @"group": @"群聊", @"get": @NO, @"fields": @[@"avatar", @"gid"]},
        @{@"path": @"/group_create", @"group": @"群聊", @"get": @NO, @"fields": @[@"avatar", @"members", @"name"]},
        @{@"path": @"/group_delete", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid"]},
        @{@"path": @"/group_info", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid"]},
        @{@"path": @"/group_invites", @"group": @"群聊", @"get": @NO, @"fields": @[]},
        @{@"path": @"/group_list", @"group": @"群聊", @"get": @NO, @"fields": @[]},
        @{@"path": @"/group_notice", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid", @"notice"]},
        @{@"path": @"/group_notice_ack", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid"]},
        @{@"path": @"/group_quit", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid"]},
        @{@"path": @"/group_remove", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid", @"uid"]},
        @{@"path": @"/group_transfer", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid", @"uid"]},
        @{@"path": @"/comment_like", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"comment_id", @"moment_id"]},
        @{@"path": @"/danmaku_list", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"mid"]},
        @{@"path": @"/danmaku_send", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"at", @"cid", @"color", @"mid", @"text"]},
        @{@"path": @"/like", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"comment_id", @"content", @"moment_id", @"reply_to", @"sid", @"sticker_sid", @"sticker_url", @"url"]},
        @{@"path": @"/moment_delete", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"id"]},
        @{@"path": @"/moments", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"content", @"image", @"sticker_sid", @"sticker_url", @"vdur", @"video", @"visibility"]},
        @{@"path": @"/vacc", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"avatar", @"bg", @"bio", @"name"]},
        @{@"path": @"/vacc_check", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"except", @"name"]},
        @{@"path": @"/vacc_of", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"id"]},
        @{@"path": @"/vfav", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"mid"]},
        @{@"path": @"/vfav_list", @"group": @"视频与动态", @"get": @NO, @"fields": @[]},
        @{@"path": @"/vfeed", @"group": @"视频与动态", @"get": @NO, @"fields": @[]},
        @{@"path": @"/vfollow", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"to"]},
        @{@"path": @"/videos_of", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"id"]},
        @{@"path": @"/vnotif", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"all", @"id"]},
        @{@"path": @"/sticker_delete", @"group": @"表情", @"get": @NO, @"fields": @[@"id", @"packId", @"sid"]},
        @{@"path": @"/sticker_detail", @"group": @"表情", @"get": @NO, @"fields": @[@"id", @"packId", @"sid"]},
        @{@"path": @"/sticker_download", @"group": @"表情", @"get": @NO, @"fields": @[@"id", @"packId", @"sid"]},
        @{@"path": @"/sticker_list", @"group": @"表情", @"get": @NO, @"fields": @[]},
        @{@"path": @"/sticker_mine", @"group": @"表情", @"get": @NO, @"fields": @[]},
        @{@"path": @"/sticker_pack_list", @"group": @"表情", @"get": @NO, @"fields": @[]},
        @{@"path": @"/sticker_pack_upload", @"group": @"表情", @"get": @NO, @"fields": @[@"desc", @"name", @"stickers", @"urls"]},
        @{@"path": @"/sticker_pending", @"group": @"表情", @"get": @NO, @"fields": @[]},
        @{@"path": @"/sticker_review", @"group": @"表情", @"get": @NO, @"fields": @[@"id", @"msg", @"ok", @"packId", @"sid"]},
        @{@"path": @"/sticker_upload", @"group": @"表情", @"get": @NO, @"fields": @[@"name", @"type", @"url"]},
        @{@"path": @"/backup", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/bin", @"group": @"账号与系统", @"get": @YES, @"fields": @[@"url"]},
        @{@"path": @"/call", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"kind", @"room", @"to"]},
        @{@"path": @"/call_cancel", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"kind", @"reason", @"room", @"to"]},
        @{@"path": @"/call_end", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"room", @"to"]},
        @{@"path": @"/call_pending", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/call_reply", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"action", @"kind", @"room", @"to"]},
        @{@"path": @"/change_password", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"new_password", @"old_password"]},
        @{@"path": @"/health", @"group": @"账号与系统", @"get": @YES, @"fields": @[]},
        @{@"path": @"/login", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"name", @"password"]},
        @{@"path": @"/logout", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/my_ban_status", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/profile", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"avatar", @"id", @"name", @"signature"]},
        @{@"path": @"/qr_new", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/qr_poll", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/register", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"name", @"password"]},
        @{@"path": @"/restore_legacy", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/settings", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"mute", @"pinned"]},
        @{@"path": @"/stream", @"group": @"账号与系统", @"get": @YES, @"fields": @[]},
        @{@"path": @"/unread", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/upload", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/users", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/plugin_delete", @"group": @"插件", @"get": @NO, @"fields": @[@"id", @"pid"]},
        @{@"path": @"/plugin_download", @"group": @"插件", @"get": @NO, @"fields": @[@"pid"]},
        @{@"path": @"/plugin_feedback", @"group": @"插件", @"get": @NO, @"fields": @[@"content", @"pid"]},
        @{@"path": @"/plugin_list", @"group": @"插件", @"get": @NO, @"fields": @[]},
        @{@"path": @"/plugin_mine", @"group": @"插件", @"get": @NO, @"fields": @[]},
        @{@"path": @"/plugin_pending", @"group": @"插件", @"get": @NO, @"fields": @[]},
        @{@"path": @"/plugin_review", @"group": @"插件", @"get": @NO, @"fields": @[@"msg", @"ok", @"pid"]},
        @{@"path": @"/plugin_update", @"group": @"插件", @"get": @NO, @"fields": @[@"code", @"desc", @"entry", @"icon", @"id", @"lang", @"name", @"permissions", @"pid", @"settings", @"version"]},
        @{@"path": @"/plugin_upload", @"group": @"插件", @"get": @NO, @"fields": @[@"author", @"code", @"desc", @"entry", @"icon", @"id", @"lang", @"name", @"permissions", @"settings", @"version"]},
        @{@"path": @"/admin_ban", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"on", @"uid"]},
        @{@"path": @"/admin_banned", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/admin_friend_add", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"to"]},
        @{@"path": @"/admin_list", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/admin_takedown", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"id", @"kind", @"reason"]},
        @{@"path": @"/announcement", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/announcement_set", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"force", @"text"]},
        @{@"path": @"/buddy_delete", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/buddy_list", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/buddy_mine", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/buddy_upload", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"tagline", @"tags"]},
        @{@"path": @"/checkin", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/checkin_my", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/checkin_rank", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/contributor_add", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"avatar", @"bio", @"name", @"tag", @"uid"]},
        @{@"path": @"/contributor_delete", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"cid"]},
        @{@"path": @"/contributor_update", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"avatar", @"bio", @"cid", @"name", @"tag", @"uid"]},
        @{@"path": @"/contributors", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/font_delete", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"fid"]},
        @{@"path": @"/font_download", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"fid"]},
        @{@"path": @"/font_list", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/font_mine", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/font_pending", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/font_review", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"fid", @"msg", @"ok"]},
        @{@"path": @"/font_upload", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"ext", @"family", @"name", @"size", @"url"]},
    ];
}
