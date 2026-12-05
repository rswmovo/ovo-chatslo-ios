#import "ChatViewController.h"

@implementation ChatViewController

- (instancetype)initWithKey:(NSString *)key {
    self = [super init];
    if (self) { _convKey = [key copy]; }
    return self;
}

- (NSMutableDictionary *)conv {
    return [[LGChatStore shared] convForKey:self.convKey create:YES];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 100)];
    [self.view addSubview:header];

    self.noticeBanner = [[UIView alloc] initWithFrame:CGRectZero];
    self.noticeBanner.backgroundColor = [UIColor colorWithRed:0.95 green:0.93 blue:0.82 alpha:1.0];
    self.noticeBanner.layer.cornerRadius = 10;
    self.noticeBanner.hidden = YES;
    [self.view addSubview:self.noticeBanner];
    [self.noticeBanner addSubview:LBL(CGRectMake(10, 5, 20, 20), @"📌", 12, UIFontWeightRegular, M3OnSurface())];
    self.noticeBannerLabel = LBL(CGRectMake(32, 5, w - 52, 20), @"", 11, UIFontWeightMedium, M3OnSurface());
    self.noticeBannerLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.noticeBanner addSubview:self.noticeBannerLabel];

    UIButton *back = BTN(CGRectMake(10, 52, 40, 40), @"", self, @selector(backTapped));
    [back setImage:LGIconImage(@"chevron.left", 22) forState:UIControlStateNormal];
    back.tintColor = M3Primary();
    [header addSubview:back];

    NSDictionary *conv = [self conv];
    NSString *title = [[LGChatStore shared] nameForConv:conv];
    UILabel *nameLabel = LBL(CGRectMake(54, 54, w - 130, 24), title, 17, UIFontWeightSemibold, M3OnSurface());
    [header addSubview:nameLabel];
    NSString *subtitle = @"";
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) {
        NSDictionary *group = [LGChatStore shared].groups[STR(conv[@"gid"])];
        subtitle = [NSString stringWithFormat:@"%@ 人群聊", STR(group[@"member_count"] ?: group[@"members"])];
    }
    self.title = title;
    self.peerUid = [conv[@"peer"] integerValue];
    self.peerStatus = LBL(CGRectMake(54, 78, w - 200, 18), subtitle, 11, UIFontWeightRegular, M3Variant());
    [header addSubview:self.peerStatus];

    BOOL isDirect = [STR(conv[@"type"]) isEqualToString:@"u"] && self.peerUid > 0;
    CGFloat moreX = isDirect ? (w - 142) : (w - 54);
    UIButton *more = BTN(CGRectMake(moreX, 52, 42, 40), @"", self, @selector(moreTapped));
    [more setImage:LGIconImage(@"ellipsis", 20) forState:UIControlStateNormal];
    more.tintColor = M3Primary();
    [header addSubview:more];

    if (isDirect) {
        UIButton *video = BTN(CGRectMake(w - 100, 52, 42, 40), @"", self, @selector(videoCallTapped));
        [video setImage:LGIconImage(@"video.fill", 20) forState:UIControlStateNormal];
        video.tintColor = M3Primary();
        [header addSubview:video];

        UIButton *phone = BTN(CGRectMake(w - 58, 52, 42, 40), @"", self, @selector(callTapped));
        [phone setImage:[UIImage systemImageNamed:@"phone.fill"] forState:UIControlStateNormal];
        phone.tintColor = M3Primary();
        [header addSubview:phone];

        [self refreshPeerStatus];
    }

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.table];

    UIView *composer = [[UIView alloc] initWithFrame:CGRectZero];
    composer.tag = 900;
    composer.backgroundColor = M3Container();
    composer.layer.cornerRadius = 24;
    composer.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:composer];

    self.quoteBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.quoteBar.backgroundColor = M3High();
    self.quoteBar.layer.cornerRadius = 12;
    self.quoteBar.hidden = YES;
    [self.view addSubview:self.quoteBar];
    UIView *qAccent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 3, 26)];
    qAccent.backgroundColor = M3Primary();
    qAccent.tag = 8900;
    [self.quoteBar addSubview:qAccent];
    self.quoteBarLabel = LBL(CGRectMake(9, 2, 0, 22), @"", 11, UIFontWeightRegular, M3Variant());
    self.quoteBarLabel.tag = 8901;
    [self.quoteBar addSubview:self.quoteBarLabel];
    UIButton *quoteClose = BTN(CGRectMake(0, 0, 28, 28), @"✕", self, @selector(clearQuoteTapped));
    quoteClose.tag = 8902;
    quoteClose.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [quoteClose setTitleColor:M3Variant() forState:UIControlStateNormal];
    [self.quoteBar addSubview:quoteClose];

    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { [self checkGroupNotice]; }
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { LGGroupPrefetch([conv[@"gid"] integerValue]); }

    self.stickerTray = [[StickerTray alloc] initWithFrame:CGRectZero];
    self.stickerTray.hidden = YES;
    __weak typeof(self) weakSelf = self;
    self.stickerTray.onDice = ^{
        typeof(self) self_ = weakSelf;
        if (self_) { [self_ diceTapped]; }
    };
    self.stickerTray.onPick = ^(NSDictionary *sticker) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSString *emoji = STR(sticker[@"emoji"]);
        if (emoji.length) {
            NSString *current = self_.input.text ?: @"";
            self_.input.text = [current stringByAppendingString:emoji];
            [self_.input becomeFirstResponder];
            return;
        }
        NSString *sid = STR(sticker[@"sid"]);
        if (!sid.length) { sid = STR(sticker[@"id"]); }
        NSMutableDictionary *extra = [NSMutableDictionary dictionary];
        if (sid.length) { extra[@"sticker_sid"] = sid; }
        if (AbsoluteURL(sticker[@"url"]).length) { extra[@"sticker_url"] = AbsoluteURL(sticker[@"url"]); }
        [self_ sendContent:@"" type:@"sticker" extra:extra];
    };
    [self.view addSubview:self.stickerTray];

    self.stickerButton = BTN(CGRectMake(6, 6, 36, 36), @"", self, @selector(stickerTapped));
    [self.stickerButton setImage:LGIconImage(@"face.smiling.fill", 20) forState:UIControlStateNormal];
    self.stickerButton.tintColor = M3Primary();
    [composer addSubview:self.stickerButton];

    self.imageButton = BTN(CGRectMake(46, 6, 36, 36), @"", self, @selector(imageTapped));
    [self.imageButton setImage:LGIconImage(@"photo.fill", 20) forState:UIControlStateNormal];
    self.imageButton.tintColor = M3Primary();
    [composer addSubview:self.imageButton];

    self.voiceToggleButton = BTN(CGRectMake(86, 6, 36, 36), @"", self, @selector(voiceModeTapped));
    [self.voiceToggleButton setImage:LGIconImage(@"mic.fill", 20) forState:UIControlStateNormal];
    self.voiceToggleButton.tintColor = M3Primary();
    [composer addSubview:self.voiceToggleButton];

    self.input = FIELD(CGRectMake(126, 6, w - 126 - 76, 36), @"发消息…", NO);
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeySend;
    self.input.backgroundColor = [UIColor clearColor];
    [self.input addTarget:self action:@selector(inputChanged:) forControlEvents:UIControlEventEditingChanged];
    NSString *draft = STR(conv[@"draft"]);
    if (draft.length) { self.input.text = draft; }
    [composer addSubview:self.input];

    self.sendButton = FILLED(CGRectMake(w - 72, 6, 60, 36), @"发送", self, @selector(sendTapped));
    self.sendButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [composer addSubview:self.sendButton];

    CGFloat cw = w - 24;
    UIView *voiceBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cw, 48)];
    voiceBar.tag = 901;
    voiceBar.hidden = YES;
    [composer addSubview:voiceBar];
    self.voiceBar = voiceBar;

    self.voiceHoldButton = BTN(CGRectMake(6, 6, cw - 54, 36), @"按住 说话 · 上滑取消", self, nil);
    self.voiceHoldButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.voiceHoldButton.backgroundColor = M3High();
    self.voiceHoldButton.layer.cornerRadius = 18;
    self.voiceHoldButton.layer.cornerCurve = kCACornerCurveContinuous;
    [self.voiceHoldButton setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(voiceHold:)];
    hold.minimumPressDuration = 0.08;
    [self.voiceHoldButton addGestureRecognizer:hold];
    [voiceBar addSubview:self.voiceHoldButton];

    self.voiceCloseButton = BTN(CGRectMake(cw - 42, 6, 36, 36), @"", self, @selector(voiceCloseTapped));
    [self.voiceCloseButton setImage:LGIconImage(@"xmark", 18) forState:UIControlStateNormal];
    self.voiceCloseButton.tintColor = M3Variant();
    [voiceBar addSubview:self.voiceCloseButton];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tableTapped:)];
    [self.table addGestureRecognizer:tap];
    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(messageLongPress:)];
    longPress.minimumPressDuration = 0.45;
    [self.table addGestureRecognizer:longPress];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(storeChanged)
                                                 name:@"LGChatDidChange" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(typingEvent:)
                                                 name:@"LGChatTyping" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(mentionEvent:)
                                                 name:@"LGChatMention" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(patEvent:)
                                                 name:@"LGChatPat" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
    [self reloadMessages];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (![[NSUserDefaults standardUserDefaults] boolForKey:@"lg.voiceTutorial"]) {
        [self showVoiceTutorial];
    }
}

- (void)showVoiceTutorial {
    UIView *mask = [[UIView alloc] initWithFrame:self.view.bounds];
    mask.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.45];
    mask.tag = 9300;
    CGFloat w = self.view.bounds.size.width;
    CGFloat cardW = MIN(320, w - 48);
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((w - cardW) / 2, self.view.bounds.size.height / 2 - 140, cardW, 250)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [mask addSubview:card];

    [card addSubview:LBL(CGRectMake(22, 20, cardW - 44, 26), @"语音消息可以这样发", 17, UIFontWeightBold, M3OnSurface())];
    NSArray *steps = @[@"① 点输入栏右侧的麦克风图标，整条输入栏会切换成语音模式。",
                       @"② 按住中间的「按住说话」按钮开始录音，上方会显示计时。",
                       @"③ 松手自动发送；想取消就手指向上滑，看到红色「松开取消」再松手；右侧叉号退出语音模式。"];
    CGFloat y = 56;
    for (NSString *step in steps) {
        UILabel *label = LBL(CGRectMake(22, y, cardW - 44, 46), step, 13, UIFontWeightRegular, M3Variant());
        label.numberOfLines = 0;
        [card addSubview:label];
        y += 52;
    }
    UIButton *ok = FILLED(CGRectMake(22, 206, cardW - 44, 36), @"知道了", self, @selector(dismissVoiceTutorial));
    [card addSubview:ok];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissVoiceTutorial)];
    [mask addGestureRecognizer:tap];
    [self.view addSubview:mask];
}

- (void)dismissVoiceTutorial {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"lg.voiceTutorial"];
    UIView *mask = [self.view viewWithTag:9300];
    [UIView animateWithDuration:0.2 animations:^{ mask.alpha = 0; } completion:^(BOOL finished) { [mask removeFromSuperview]; }];
}

- (void)startPeerTimer {
    [self.peerTimer invalidate];
    if (self.peerUid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    self.peerTimer = [NSTimer scheduledTimerWithTimeInterval:15.0 repeats:YES block:^(NSTimer *timer) {
        [weakSelf refreshPeerStatus];
    }];
}

- (void)stopPeerTimer {
    [self.peerTimer invalidate];
    self.peerTimer = nil;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self startPeerTimer];
    [LGChatStore shared].activeKey = self.convKey;
    [[LGChatStore shared] markRead:self.convKey];
    [self reportReadReceipts];
    [self reloadMessages];
    [self scrollToBottomAnimated:NO];
    [self scrollToHighlightIfNeeded];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopPeerTimer];
    if (self.input.text.length && ![self.convKey isEqualToString:kLGPreviewKey]) {
        NSMutableDictionary *conv0 = [self conv];
        conv0[@"draft"] = self.input.text;
        [[LGChatStore shared] save];
    } else if (!self.input.text.length) {
        NSMutableDictionary *conv0 = [self conv];
        [conv0 removeObjectForKey:@"draft"];
        [[LGChatStore shared] save];
    }

    if ([[LGChatStore shared].activeKey isEqualToString:self.convKey]) {
        [LGChatStore shared].activeKey = nil;
    }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutChrome];
}

- (void)layoutChrome {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat bottom = self.view.safeAreaInsets.bottom;
    CGFloat overlap = MAX(0, self.keyboardOverlap);
    UIView *composer = [self.view viewWithTag:900];
    CGFloat trayH = self.trayOpen ? 208 : 0;
    CGFloat trayGap = self.trayOpen ? 8 : 0;
    composer.frame = CGRectMake(12, h - 60 - bottom - overlap - trayH - trayGap, w - 24, 48);
    self.stickerTray.frame = CGRectMake(8, CGRectGetMaxY(composer.frame) + 8, w - 16,
                                        trayH + MAX(0, bottom - 8));
    self.stickerButton.frame = CGRectMake(6, 6, 36, 36);
    self.imageButton.frame = CGRectMake(46, 6, 36, 36);
    self.voiceToggleButton.frame = CGRectMake(86, 6, 36, 36);
    self.input.frame = CGRectMake(126, 6, w - 24 - 126 - 72, 36);
    self.sendButton.frame = CGRectMake(w - 24 - 66, 6, 60, 36);
    CGFloat cw = w - 24;
    self.voiceBar.frame = CGRectMake(0, 0, cw, 48);
    self.voiceHoldButton.frame = CGRectMake(6, 6, cw - 54, 36);
    self.voiceCloseButton.frame = CGRectMake(cw - 42, 6, 36, 36);
    CGFloat composerTop = composer.frame.origin.y;
    if (self.quoteMessage) {
        self.quoteBar.hidden = NO;
        self.quoteBar.frame = CGRectMake(12, composerTop - 36, w - 24, 30);
        UIView *qAccent = [self.quoteBar viewWithTag:8900];
        qAccent.frame = CGRectMake(0, 0, 3, 26);
        UIButton *qClose = [self.quoteBar viewWithTag:8902];
        qClose.frame = CGRectMake(w - 24 - 32, 1, 28, 28);
        self.quoteBarLabel.frame = CGRectMake(9, 3, w - 24 - 44, 24);
        composerTop = self.quoteBar.frame.origin.y;
    } else {
        self.quoteBar.hidden = YES;
    }
    CGFloat tableTop = self.noticeBanner.hidden ? 100 : 136;
    self.noticeBanner.frame = CGRectMake(12, 100, w - 24, 30);
    self.noticeBannerLabel.frame = CGRectMake(32, 5, w - 56, 20);
    self.table.frame = CGRectMake(0, tableTop, w, MAX(60, composerTop - tableTop - 8));
}

- (void)keyboardWillChange:(NSNotification *)note {
    if (self.trayOpen) {
        self.trayOpen = NO;
        self.stickerTray.hidden = YES;
    }
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat overlap = MAX(0, self.view.bounds.size.height - CGRectGetMinY(frame));
    self.keyboardOverlap = MAX(0, overlap - self.view.safeAreaInsets.bottom);
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{ [weakSelf layoutChrome]; }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf scrollToBottomAnimated:YES];
    });
}

- (void)keyboardWillHide:(NSNotification *)note {
    self.keyboardOverlap = 0;
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{ [weakSelf layoutChrome]; }];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)jumpToMessageId:(NSString *)mid {
    if (!mid.length) { return; }
    NSInteger row = NSNotFound;
    for (NSUInteger i = 0; i < self.messages.count; i++) {
        if ([STR(self.messages[i][@"id"]) isEqualToString:mid]) { row = i; break; }
    }
    if (row == NSNotFound) { LGToast(@"引用内容已不存在"); return; }
    NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:0];
    [self.table scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UITableViewCell *cell = [self.table cellForRowAtIndexPath:path];
        cell.contentView.backgroundColor = M3PrimaryContainer();
        [UIView animateWithDuration:1.2 animations:^{ cell.contentView.backgroundColor = [UIColor clearColor]; }];
    });
}

- (void)scrollToHighlightIfNeeded {
    if (!self.highlightMessageId.length) { return; }
    NSString *mid = self.highlightMessageId;
    self.highlightMessageId = nil;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self jumpToMessageId:mid];
    });
}

- (void)reloadMessages {
    NSMutableDictionary *conv = [self conv];
    self.messages = conv[@"messages"] ?: @[];
    [self.table reloadData];
}

- (void)tableTapped:(UITapGestureRecognizer *)gesture {
    CGPoint point = [gesture locationInView:self.table];
    NSIndexPath *path = [self.table indexPathForRowAtPoint:point];
    if (!path || path.row >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[path.row];
    NSString *type = STR(message[@"type"]);
    if ([type isEqualToString:@"video"]) {
        NSString *url = AbsoluteURL(LGMediaURLField(message[@"video"]));
        NSString *localMedia = STR(message[@"local_media_path"]);
        UIViewController *player = [[NSClassFromString(@"MomentPlayerViewController") alloc] init];
        player.modalPresentationStyle = UIModalPresentationFullScreen;
        if (localMedia.length && [[NSFileManager defaultManager] fileExistsAtPath:localMedia]) {
            [player setValue:localMedia forKey:@"localPath"];
        } else if (url.length) {
            [player setValue:url forKey:@"videoURLString"];
        } else { return; }
        [self presentViewController:player animated:YES completion:nil];
        return;
    }
    if ([type isEqualToString:@"image"] || [type isEqualToString:@"sticker"]) {
        LGPhotoBrowser *browser = [[LGPhotoBrowser alloc] init];
        browser.modalPresentationStyle = UIModalPresentationFullScreen;
        NSString *local = STR(message[@"upload_path"]);
        if (local.length && [[NSFileManager defaultManager] fileExistsAtPath:local]) {
            browser.localPath = local;
        } else {
            browser.url = AbsoluteURL(STR(message[@"image"]) ?: STR(message[@"sticker_url"]));
        }
        NSString *url = AbsoluteURL(STR(message[@"image"]) ?: STR(message[@"sticker_url"]));
        if (!browser.localPath.length && !url.length) { return; }
        [self presentViewController:browser animated:YES completion:nil];
        return;
    }
    if (![type isEqualToString:@"audio"]) { return; }
    NSDictionary *audio = [message[@"audio"] isKindOfClass:[NSDictionary class]] ? message[@"audio"] : nil;
    NSString *localPath = STR(audio[@"local_path"] ?: message[@"local_path"]);
    if (localPath.length && [[NSFileManager defaultManager] fileExistsAtPath:localPath]) {
        [[LGPlayer shared] playFile:localPath];
        return;
    }
    NSString *url = AbsoluteURL(audio[@"url"] ?: message[@"url"]);
    if (!url.length) { return; }
    [[LGPlayer shared] playURL:url];
}

- (void)storeChanged {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self reloadMessages];
        if ([LGChatStore shared].activeKey.length) { [[LGChatStore shared] markRead:self.convKey]; [self reportReadReceipts]; }
        [self scrollToBottomAnimated:YES];
    });
}

- (void)scrollToBottomAnimated:(BOOL)animated {
    if (!self.messages.count) { return; }
    NSIndexPath *last = [NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0];
    [self.table scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:animated];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    return YES;
}

- (void)inputChanged:(UITextField *)field {
    NSString *text = field.text ?: @"";
    if (!text.length) { return; }
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (now - self.lastTypingSent < 2.0) { return; }
    self.lastTypingSent = now;
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    [LGAPI post:@"/typing" body:body completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)typingEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    if (![event isKindOfClass:[NSDictionary class]]) { return; }
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) {
        if ([event[@"gid"] integerValue] != [conv[@"gid"] integerValue]) { return; }
    } else {
        if ([event[@"from"] integerValue] != self.peerUid) { return; }
    }
    NSString *name = STR(event[@"name"]);
    self.peerStatus.text = [NSString stringWithFormat:@"%@ 正在输入…", name.length ? name : @"对方"];
    self.peerStatus.textColor = M3Primary();
    [self.typingResetTimer invalidate];
    __weak typeof(self) weakSelf = self;
    self.typingResetTimer = [NSTimer scheduledTimerWithTimeInterval:3.0 repeats:NO block:^(NSTimer *timer) {
        [weakSelf refreshPeerStatus];
    }];
}

- (void)mentionEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    NSDictionary *conv = [self conv];
    if ([event[@"gid"] integerValue] != [conv[@"gid"] integerValue]) { return; }
    if ([event[@"from"] integerValue] == [LGMeId() integerValue]) { return; }
    NSString *name = STR(event[@"name"]);
    LGToast([NSString stringWithFormat:@"%@ 在群里提到了你", name.length ? name : @"有人"]);
}

- (void)patAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSInteger from = [message[@"from"] integerValue];
    if (from == [LGMeId() integerValue]) { return; }
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = @(from); }
    [LGAPI post:@"/pat" body:body completion:^(NSDictionary *json, NSError *error) { }];
    UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
    LGToast(@"拍了拍");
}

- (void)patEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    NSString *name = STR(event[@"name"]);
    LGToast([NSString stringWithFormat:@"%@ 拍了拍你", name.length ? name : @"有人"]);
}

- (void)reportReadReceipts {
    NSMutableArray *ids = [NSMutableArray array];
    for (NSDictionary *m in [self.messages reverseObjectEnumerator]) {
        if (ids.count >= 80) { break; }
        if ([m[@"from"] integerValue] == [LGMeId() integerValue]) { continue; }
        if ([m[@"recalled"] boolValue]) { continue; }
        NSString *mid = STR(m[@"id"]);
        if (mid.length && ![mid hasPrefix:@"local-"]) { [ids addObject:mid]; }
    }
    if (!ids.count) { return; }
    [LGAPI post:@"/read" body:@{@"ids": ids} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)diceTapped {
    NSInteger value = arc4random_uniform(6) + 1;
    [self sendContent:@"🎲" type:@"dice" extra:@{@"dice": @(value)}];
}

- (void)messageLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) { return; }
    CGPoint point = [gesture locationInView:self.table];
    NSIndexPath *ip = [self.table indexPathForRowAtPoint:point];
    if (!ip) { return; }
    NSDictionary *message = self.messages[ip.row];
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    NSString *type = STR(message[@"type"]);
    NSMutableArray *actions = [NSMutableArray array];
    double age = [[NSDate date] timeIntervalSince1970] - [message[@"ts"] doubleValue];
    if (![message[@"recalled"] boolValue]) {
        [actions addObject:@"引用"];
        [actions addObject:@"回复表情"];
        if ([type isEqualToString:@"text"] || [type isEqualToString:@"chain"]) { [actions addObject:@"复制"]; }
        if ([type isEqualToString:@"audio"]) { [actions addObject:@"转文字"]; }
        if (mine && [type isEqualToString:@"text"] && !STR(message[@"pending"]).length) {
            if (age <= 86400) { [actions addObject:@"修改"]; }
            if (age <= 120) { [actions addObject:@"撤回"]; }
        } else if (mine && age <= 120) { [actions addObject:@"撤回"]; }
    }
    if (!actions.count) { return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (NSString *title in actions) {
        UIAlertActionStyle style = [title isEqualToString:@"撤回"] ? UIAlertActionStyleDestructive : UIAlertActionStyleDefault;
        [sheet addAction:[UIAlertAction actionWithTitle:title style:style handler:^(UIAlertAction *a) {
            if ([title isEqualToString:@"引用"]) { [weakSelf quoteMessage:message]; }
            else if ([title isEqualToString:@"复制"]) { [UIPasteboard generalPasteboard].string = STR(message[@"content"]); LGToast(@"已复制"); }
            else if ([title isEqualToString:@"修改"]) { [weakSelf editMessage:message]; }
            else if ([title isEqualToString:@"撤回"]) { [weakSelf recallMessage:message]; }
            else if ([title isEqualToString:@"回复表情"]) { [weakSelf reactToMessageAtIndex:ip.row]; }
            else if ([title isEqualToString:@"转文字"]) { [weakSelf transcribeAudioMessage:message]; }
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.table;
    sheet.popoverPresentationController.sourceRect = CGRectMake(point.x, point.y, 1, 1);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)transcribeAudioMessage:(NSDictionary *)message {
    NSString *local = STR(message[@"upload_path"]);
    NSString *remote = AbsoluteURL(STR(message[@"audio"]));
    if (!local.length && !remote.length) { LGToast(@"没有可识别的语音"); return; }
    [SFSpeechRecognizer requestAuthorization:^(SFSpeechRecognizerAuthorizationStatus status) {
        if (status != SFSpeechRecognizerAuthorizationStatusAuthorized) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"请在设置中允许语音识别"); });
            return;
        }
        NSURL *url = local.length ? [NSURL fileURLWithPath:local] : nil;
        void (^run)(NSURL *) = ^(NSURL *fileURL) {
            if (!fileURL) { return; }
            SFSpeechRecognizer *recognizer = [[SFSpeechRecognizer alloc] initWithLocale:[NSLocale localeWithLocaleIdentifier:@"zh-CN"]];
            SFSpeechURLRecognitionRequest *request = [[SFSpeechURLRecognitionRequest alloc] initWithURL:fileURL];
            request.shouldReportPartialResults = NO;
            [recognizer recognitionTaskWithRequest:request resultHandler:^(SFSpeechRecognitionResult *result, NSError *error) {
                NSString *text = result.bestTranscription.formattedString;
                if (!text.length) { return; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"语音转文字" message:text preferredStyle:UIAlertControllerStyleAlert];
                    [alert addAction:[UIAlertAction actionWithTitle:@"复制" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [UIPasteboard generalPasteboard].string = text; }]];
                    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
                    [self presentViewController:alert animated:YES completion:nil];
                });
            }];
        };
        if (url) { run(url); return; }
        NSURLSessionDownloadTask *task = [[NSURLSession sharedSession] downloadTaskWithURL:[NSURL URLWithString:remote] completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
            if (!location) { return; }
            NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:@"lg-asr.m4a"];
            [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
            [[NSFileManager defaultManager] copyItemAtURL:location toURL:[NSURL fileURLWithPath:tmp] error:nil];
            run([NSURL fileURLWithPath:tmp]);
        }];
        [task resume];
    }];
}

- (void)quoteMessage:(NSDictionary *)message {
    NSString *name = STR(message[@"from_name"]);
    if (!name.length) {
        BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
        name = mine ? @"我" : ([[LGChatStore shared] nameForConv:[self conv]] ?: @"对方");
    }
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }
    self.quoteMessage = @{@"id": STR(message[@"id"]), @"name": name, @"text": text};
    self.input.placeholder = [NSString stringWithFormat:@"回复 %@…", name];
    self.quoteBarLabel.text = [NSString stringWithFormat:@"引用 %@：%@", name, text];
    self.quoteBar.hidden = NO;
    [self layoutChrome];
    [self.input becomeFirstResponder];
}

- (void)editMessage:(NSDictionary *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"修改消息" message:@"修改后对方会看到「已修改」标记" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.text = STR(message[@"content"]); }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *content = alert.textFields.firstObject.text ?: @"";
        if (!content.length) { return; }
        NSMutableDictionary *conv = [weakSelf conv];
        NSMutableArray *list = conv[@"messages"];
        NSString *mid = STR(message[@"id"]);
        for (NSUInteger i = 0; i < list.count; i++) {
            if ([STR(list[i][@"id"]) isEqualToString:mid]) {
                list[i][@"content"] = content; list[i][@"edited"] = @YES; break;
            }
        }
        [[LGChatStore shared] save];
        [weakSelf reloadMessages];
        [LGAPI post:@"/msg_edit" body:@{@"id": mid, @"content": content} completion:^(NSDictionary *json, NSError *error) {
            if (error || [json[@"ok"] isEqual:@NO]) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"修改失败，可能已超过可修改时间"); }); }
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)recallMessage:(NSDictionary *)message {
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *list = conv[@"messages"];
    for (NSUInteger i = 0; i < list.count; i++) {
        if ([STR(list[i][@"id"]) isEqualToString:mid]) { list[i][@"recalled"] = @YES; break; }
    }
    [[LGChatStore shared] save];
    [self reloadMessages];
    [LGAPI post:@"/recall" body:@{@"id": mid} completion:^(NSDictionary *json, NSError *error) {
        if (error || [json[@"ok"] isEqual:@NO]) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"撤回失败，可能超过 2 分钟"); }); }
    }];
}

- (void)reactToMessageAtIndex:(NSInteger)index emoji:(NSString *)emoji {
    if (index < 0 || index >= (NSInteger)self.messages.count || !emoji.length) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *list = conv[@"messages"];
    for (NSUInteger i = 0; i < list.count; i++) {
        if (![STR(list[i][@"id"]) isEqualToString:mid]) { continue; }
        NSMutableArray *rs = [list[i][@"reactions"] isKindOfClass:[NSArray class]] ? [list[i][@"reactions"] mutableCopy] : [NSMutableArray array];
        [rs addObject:@{@"from": LGMeId(), @"emoji": emoji}];
        list[i][@"reactions"] = rs;
        break;
    }
    [[LGChatStore shared] save];
    [self reloadMessages];
    [LGAPI post:@"/react" body:@{@"id": mid, @"emoji": emoji} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)replyToImageAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"回复图片" message:@"回复会带上这张图片的引用" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"说点什么…"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *text = alert.textFields.firstObject.text ?: @"";
        text = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!text.length) { return; }
        NSString *name = STR(message[@"from_name"]);
        if (!name.length) { name = [[LGChatStore shared] nameForConv:[weakSelf conv]] ?: @"对方"; }
        [weakSelf sendContent:text type:@"text" extra:@{@"quote": @{@"id": mid, @"name": name, @"text": @"[图片]"}}];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)reactToMessageAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"选择一个表情回应" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray *emojis = @[@"❤️", @"😂", @"👍", @"😮", @"😢", @"🔥"];
    __weak typeof(self) weakSelf = self;
    for (NSString *emoji in emojis) {
        [sheet addAction:[UIAlertAction actionWithTitle:emoji style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            NSMutableDictionary *conv = [weakSelf conv];
            NSMutableArray *list = conv[@"messages"];
            for (NSUInteger i = 0; i < list.count; i++) {
                if (![STR(list[i][@"id"]) isEqualToString:mid]) { continue; }
                NSMutableArray *rs = [list[i][@"reactions"] isKindOfClass:[NSArray class]] ? [list[i][@"reactions"] mutableCopy] : [NSMutableArray array];
                [rs addObject:@{@"from": LGMeId(), @"emoji": emoji}];
                list[i][@"reactions"] = rs; break;
            }
            [[LGChatStore shared] save];
            [weakSelf reloadMessages];
            [LGAPI post:@"/react" body:@{@"id": mid, @"emoji": emoji} completion:^(NSDictionary *json, NSError *error) { }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)sendTapped {
    NSString *text = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { return; }
    self.input.text = @"";
    self.input.placeholder = @"发消息…";
    NSMutableDictionary *extra = [NSMutableDictionary dictionary];
    if (self.quoteMessage) { extra[@"quote"] = self.quoteMessage; }
    self.quoteMessage = nil;
    self.quoteBar.hidden = YES;
    [self sendContent:text type:@"text" extra:extra];
    [self layoutChrome];
}

- (void)clearQuoteTapped {
    self.quoteMessage = nil;
    self.quoteBar.hidden = YES;
    self.input.placeholder = @"发消息…";
    [self layoutChrome];
}

- (void)moreTapped {
    ChatSettingsViewController *page = [[ChatSettingsViewController alloc] initWithKey:self.convKey];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)checkGroupNotice {
    NSInteger gid = [[self conv][@"gid"] integerValue];
    if (gid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)gid]
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
        if (!group) { return; }
        NSString *notice = STR(group[@"notice"]);
        self_.noticeBanner.hidden = !notice.length;
        self_.noticeBannerLabel.text = notice;
        [self_ layoutChrome];
        if (notice.length) {
            NSInteger ver = [group[@"notice_ver"] integerValue];
            NSDictionary *acks = [group[@"notice_acks"] isKindOfClass:[NSDictionary class]] ? group[@"notice_acks"] : @{};
            if ([acks[LGMeId()] integerValue] < ver) { [self_ ackGroupNotice:gid]; }
        }
    }];
}

- (void)ackGroupNotice:(NSInteger)gid {
    [LGAPI post:@"/group_notice_ack" body:@{@"gid": @(gid)} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)refreshPeerStatus {
    if (self.peerUid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%ld", (long)self.peerUid]
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (!user) { return; }
        BOOL online = [user[@"online"] boolValue];
        self_.peerStatus.text = online ? @"● 在线" : @"○ 离线";
        self_.peerStatus.textColor = online ? [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0] : M3Variant();
    }];
}

- (void)callTapped { [self startCall:@"voice"]; }
- (void)videoCallTapped { [self startCall:@"video"]; }

- (void)startCall:(NSString *)kind {
    if (self.peerUid <= 0) { return; }
    NSString *name = [[LGChatStore shared] nameForConv:[self conv]];
    __weak typeof(self) weakSelf = self;
    void (^open)(void) = ^{
        CallViewController *call = [[CallViewController alloc] initWithPeer:weakSelf.peerUid name:name kind:kind room:@"" incoming:NO];
        call.modalPresentationStyle = UIModalPresentationFullScreen;
        [weakSelf presentViewController:call animated:YES completion:nil];
    };
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL grantedAudio) {
        if (!grantedAudio) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"没有麦克风权限，请到设置里允许"); });
            return;
        }
        if ([kind isEqualToString:@"video"]) {
            [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL grantedVideo) {
                if (!grantedVideo) {
                    dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"没有摄像头权限，请到设置里允许"); });
                    return;
                }
                dispatch_async(dispatch_get_main_queue(), open);
            }];
            return;
        }
        dispatch_async(dispatch_get_main_queue(), open);
    }];
}

- (void)imageTapped {
    if (@available(iOS 14.0, *)) {
        PHPickerConfiguration *config = [[PHPickerConfiguration alloc] init];
        config.selectionLimit = 9;
        if (@available(iOS 14.0, *)) {
            config.filter = [PHPickerFilter anyFilterMatchingSubfilters:@[[PHPickerFilter imagesFilter], [PHPickerFilter videosFilter]]];
        } else {
            config.filter = [PHPickerFilter imagesFilter];
        }
        PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
        return;
    }
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[LGPhotoPicker alloc] init]];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    LGPhotoPicker *picker = (LGPhotoPicker *)nav.topViewController;
    __weak typeof(self) weakSelf = self;
    picker.onPickMedia = ^(NSDictionary *media) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_ sendPickedMedia:media];
    };
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!results.count) { return; }
    __weak typeof(self) weakSelf = self;
    for (PHPickerResult *result in results) {
        NSItemProvider *provider = result.itemProvider;
        if ([provider hasItemConformingToTypeIdentifier:@"public.image"]) {
            [provider loadObjectOfClass:[UIImage class] completionHandler:^(id<NSItemProviderReading> object, NSError *error) {
                if (![object isKindOfClass:[UIImage class]]) { return; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (self_) { [self_ sendPickedMedia:@{@"kind": @"image", @"image": object}]; }
                });
            }];
            continue;
        }
        if ([provider hasItemConformingToTypeIdentifier:@"public.movie"]) {
            [provider loadFileRepresentationForTypeIdentifier:@"public.movie" completionHandler:^(NSURL *url, NSError *error) {
                if (!url || error) { return; }
                NSString *ext = url.pathExtension.lowercaseString;
                if (!ext.length) { ext = @"mp4"; }
                NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:
                                 [NSString stringWithFormat:@"lg-video-%@.%@", [[NSUUID UUID] UUIDString], ext]];
                [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
                if (![[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:tmp] error:nil]) { return; }
                NSData *data = [NSData dataWithContentsOfFile:tmp];
                if (!data.length) { return; }
                AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:tmp] options:nil];
                double duration = CMTimeGetSeconds(asset.duration);
                if (isnan(duration) || duration < 0) { duration = 0; }
                AVAssetImageGenerator *generator = [[AVAssetImageGenerator alloc] initWithAsset:asset];
                generator.appliesPreferredTrackTransform = YES;
                generator.maximumSize = CGSizeMake(720, 720);
                CGImageRef cg = [generator copyCGImageAtTime:CMTimeMakeWithSeconds(0.2, 600) actualTime:NULL error:nil];
                UIImage *poster = cg ? [UIImage imageWithCGImage:cg] : nil;
                if (cg) { CGImageRelease(cg); }
                NSString *mime = [ext isEqualToString:@"mov"] ? @"video/quicktime" : @"video/mp4";
                NSDictionary *media = @{@"kind": @"video", @"data": data, @"ext": ext,
                                        @"mime": mime, @"duration": @(duration)};
                if (poster) { media = [media mutableCopy]; ((NSMutableDictionary *)media)[@"poster"] = poster; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (self_) { [self_ sendPickedMedia:media]; }
                });
            }];
            continue;
        }
    }
}

- (void)sendPickedMedia:(NSDictionary *)media {
    NSString *kind = STR(media[@"kind"]);
    UIImage *signPoster = [media[@"poster"] isKindOfClass:[UIImage class]] ? media[@"poster"]
                        : ([media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil);
    NSString *signature = [NSString stringWithFormat:@"%@-%.0f-%.0f-%@", kind, signPoster.size.width,
                           signPoster.size.height, [[NSUUID UUID] UUIDString]];
    if (self.lastMediaSignature.length && [self.lastMediaSignature isEqualToString:signature]) { return; }
    self.lastMediaSignature = signature;
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *local = [NSMutableDictionary dictionary];
    NSString *uuid = [[NSUUID UUID] UUIDString];
    local[@"id"] = [NSString stringWithFormat:@"local-%@", uuid];
    local[@"type"] = [kind isEqualToString:@"video"] ? @"video" : @"image";
    local[@"content"] = @"";
    local[@"from"] = @([LGMeId() integerValue]);
    local[@"to"] = conv[@"peer"] ?: @0;
    local[@"gid"] = conv[@"gid"] ?: @0;
    local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
    local[@"pending"] = @YES;
    local[@"uploading"] = @YES;
    local[@"upload_progress"] = @0;

    UIImage *poster = [media[@"poster"] isKindOfClass:[UIImage class]] ? media[@"poster"] : nil;
    if ([kind isEqualToString:@"video"]) {
        if (!poster) { poster = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil; }
        local[@"vdur"] = media[@"duration"] ?: @0;
        local[@"lastTextHint"] = @YES;
    } else {
        poster = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil;
    }
    NSString *posterPath = nil;
    if (poster) {
        posterPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
                      [NSString stringWithFormat:@"lg-upload-%@.jpg", uuid]];
        [UIImageJPEGRepresentation(poster, 0.85) writeToFile:posterPath atomically:YES];
        if (posterPath.length) { local[@"upload_path"] = posterPath; }
    }
    [(NSMutableArray *)conv[@"messages"] addObject:local];
    conv[@"lastTs"] = local[@"ts"];
    conv[@"lastText"] = [kind isEqualToString:@"video"] ? @"[视频]" : @"[图片]";
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];

    if (LGIsGuest()) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            local[@"uploading"] = @NO;
            local[@"pending"] = @NO;
            local[@"upload_progress"] = @1;
            if (posterPath.length) { local[@"local_media_path"] = posterPath; }
            [[LGChatStore shared] save];
            [self reloadMessages];
        });
        return;
    }

    __weak typeof(self) weakSelf = self;
    if ([kind isEqualToString:@"video"]) {
        NSData *data = [media[@"data"] isKindOfClass:[NSData class]] ? media[@"data"] : nil;
        if (!data.length) {
            local[@"uploading"] = @NO;
            local[@"pending"] = @NO;
            local[@"failed"] = @YES;
            local[@"metatext"] = @"视频读取失败";
            [self reloadMessages];
            return;
        }
        LGUploadHUD *hud = [LGUploadHUD showInView:self.view totalBytes:data.length];
        LGUploadFileProgress(data, [NSString stringWithFormat:@"video.%@", STR(media[@"ext"])],
                             STR(media[@"mime"]) ?: @"video/mp4", ^(double value) {
            local[@"upload_progress"] = @(value);
            [hud updateProgress:value];
            [weakSelf reloadMessages];
        }, ^(NSString *url) {
            local[@"uploading"] = @NO;
            [hud finishSuccess:url.length > 0 message:(url.length ? @"视频已上传，正在发送" : @"视频上传失败，请检查网络")];
            if (!url.length) {
                local[@"pending"] = @NO;
                local[@"failed"] = @YES;
                local[@"metatext"] = @"视频上传失败";
                [[LGChatStore shared] save];
                [weakSelf reloadMessages];
                return;
            }
            local[@"video"] = url;
            local[@"vdur"] = media[@"duration"] ?: @0;
            [weakSelf dispatchLocal:local];
        });
        return;
    }
    UIImage *image = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil;
    if (!image) { return; }
    LGUploadImageProgress(image, ^(double progress) {
        local[@"upload_progress"] = @(progress);
        [weakSelf reloadMessages];
    }, ^(NSString *url) {
        local[@"uploading"] = @NO;
        if (!url.length) {
            local[@"pending"] = @NO;
            local[@"failed"] = @YES;
            local[@"metatext"] = @"图片上传失败";
            [[LGChatStore shared] save];
            [weakSelf reloadMessages];
            return;
        }
        local[@"image"] = url;
        [weakSelf dispatchLocal:local];
    });
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (videoURL) {
            NSData *data = [NSData dataWithContentsOfURL:videoURL];
            LGToast(@"视频上传中…");
            LGUploadFile(data, @"video.mp4", @"video/mp4", ^(NSString *url) {
                [self_ sendContent:@"" type:@"video" extra:@{@"video": url}];
            });
            return;
        }
        if (!image) { return; }
        NSMutableDictionary *conv = [self_ conv];
        NSMutableDictionary *local = [NSMutableDictionary dictionary];
        NSString *uuid = [[NSUUID UUID] UUIDString];
        local[@"id"] = [NSString stringWithFormat:@"local-%@", uuid];
        local[@"type"] = @"image";
        local[@"content"] = @"";
        local[@"from"] = @([LGMeId() integerValue]);
        local[@"to"] = conv[@"peer"] ?: @0;
        local[@"gid"] = conv[@"gid"] ?: @0;
        local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
        local[@"pending"] = @YES;
        local[@"uploading"] = @YES;
        local[@"upload_progress"] = @0;
        NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
                          [NSString stringWithFormat:@"lg-upload-%@.jpg", uuid]];
        [UIImageJPEGRepresentation(image, 0.85) writeToFile:path atomically:YES];
        local[@"upload_path"] = path;
        [(NSMutableArray *)conv[@"messages"] addObject:local];
        conv[@"lastTs"] = local[@"ts"];
        conv[@"lastText"] = @"[图片]";
        [[LGChatStore shared] save];
        [self_ reloadMessages];
        [self_ scrollToBottomAnimated:YES];

        LGUploadImageProgress(image, ^(double progress) {
            local[@"upload_progress"] = @(progress);
            [self_ reloadMessages];
        }, ^(NSString *url) {
            local[@"uploading"] = @NO;
            if (!url.length) {
                local[@"pending"] = @NO;
                local[@"failed"] = @YES;
                local[@"metatext"] = @"图片上传失败";
                [[LGChatStore shared] save];
                [self_ reloadMessages];
                return;
            }
            local[@"image"] = url;
            [self_ dispatchLocal:local];
        });
    }];
}

- (void)dispatchLocal:(NSMutableDictionary *)local {
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = STR(local[@"type"]);
    body[@"content"] = STR(local[@"content"]);
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    for (NSString *key in @[@"image", @"video", @"audio", @"sid", @"sticker_sid", @"sticker_type", @"sticker_url"]) {
        if (local[key]) { body[key] = local[key]; }
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            local[@"pending"] = @NO;
            if (error || [json[@"ok"] isEqual:@NO]) {
                local[@"failed"] = @YES;
                local[@"metatext"] = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发送失败");
            } else {
                NSString *sid = STR(json[@"id"]);
                if (sid.length) { local[@"id"] = sid; }
            }
            [[LGChatStore shared] save];
            if (self_) { [self_ reloadMessages]; [self_ scrollToBottomAnimated:YES]; }
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)videoTapped {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)voiceModeTapped {
    self.voiceMode = !self.voiceMode;
    [self.view endEditing:YES];
    if (self.voiceMode) {
        self.trayOpen = NO;
        self.stickerTray.hidden = YES;
    }
    [self applyVoiceModeUI];
    UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
}

- (void)applyVoiceModeUI {
    BOOL v = self.voiceMode;
    self.stickerButton.hidden = v;
    self.imageButton.hidden = v;
    self.input.hidden = v;
    self.sendButton.hidden = v;
    self.voiceToggleButton.hidden = v;
    self.voiceBar.hidden = !v;
    self.voiceToggleButton.backgroundColor = v ? M3PrimaryContainer() : [UIColor clearColor];
    self.voiceToggleButton.tintColor = M3Primary();
    [UIView animateWithDuration:0.2 animations:^{ [self layoutChrome]; }];
}

- (void)voiceCloseTapped {
    if (self.recordTimer) {
        [self.recordTimer invalidate];
        self.recordTimer = nil;
    }
    if (self.recordHUD.hidden == NO) {
        [[LGRecorder shared] cancel];
        self.recordHUD.hidden = YES;
    }
    self.voiceCancelPending = NO;
    self.voiceMode = NO;
    [self applyVoiceModeUI];
}

- (void)showRecordHUD {
    if (!self.recordHUD) {
        CGFloat w = self.view.bounds.size.width;
        UIView *hud = [[UIView alloc] initWithFrame:CGRectMake((w - 190) / 2, self.view.bounds.size.height * 0.28, 190, 96)];
        hud.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.72];
        hud.layer.cornerRadius = 18;
        hud.layer.cornerCurve = kCACornerCurveContinuous;
        UIImageView *mic = [[UIImageView alloc] initWithFrame:CGRectMake(85, 12, 20, 20)];
        mic.image = LGIconImage(@"mic.fill", 18);
        mic.tintColor = [UIColor whiteColor];
        [hud addSubview:mic];
        UILabel *time = LBL(CGRectMake(0, 34, 190, 24), @"0.0″", 17, UIFontWeightSemibold, [UIColor whiteColor]);
        time.textAlignment = NSTextAlignmentCenter;
        time.tag = 9201;
        [hud addSubview:time];
        UILabel *tip = LBL(CGRectMake(0, 62, 190, 20), @"松手发送 · 上滑取消", 11, UIFontWeightRegular,
                           [[UIColor whiteColor] colorWithAlphaComponent:0.72]);
        tip.textAlignment = NSTextAlignmentCenter;
        tip.tag = 9202;
        [hud addSubview:tip];
        self.recordHUD = hud;
        self.recordLabel = time;
        [self.view addSubview:hud];
    }
    self.recordHUD.hidden = NO;
    self.recordLabel.text = @"0.0″";
    [(UILabel *)[self.recordHUD viewWithTag:9202] setText:@"松手发送 · 上滑取消"];
}

- (void)voiceHold:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        self.voiceCancelPending = NO;
        if (![[LGRecorder shared] start]) { return; }
        [self showRecordHUD];
        self.recordTimer = [NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
            [self.recordLabel setText:[NSString stringWithFormat:@"%.1f″", [[LGRecorder shared] currentSeconds]]];
        }];
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        CGPoint point = [gesture locationInView:(gesture.view ?: self.voiceHoldButton)];
        BOOL cancelling = point.y < -40;
        if (cancelling != self.voiceCancelPending) {
            self.voiceCancelPending = cancelling;
            [(UILabel *)[self.recordHUD viewWithTag:9202] setText:cancelling ? @"松开取消" : @"松手发送 · 上滑取消"];
            self.recordHUD.backgroundColor = cancelling
                ? [[UIColor colorWithRed:0.72 green:0.16 blue:0.20 alpha:1.0] colorWithAlphaComponent:0.85]
                : [[UIColor blackColor] colorWithAlphaComponent:0.72];
        }
    } else if (gesture.state == UIGestureRecognizerStateEnded ||
               gesture.state == UIGestureRecognizerStateCancelled ||
               gesture.state == UIGestureRecognizerStateFailed) {
        [self.recordTimer invalidate];
        self.recordTimer = nil;
        self.recordHUD.hidden = YES;
        if (self.voiceCancelPending || gesture.state == UIGestureRecognizerStateCancelled) {
            [[LGRecorder shared] cancel];
            self.voiceCancelPending = NO;
            return;
        }
        double duration = 0;
        NSData *data = [[LGRecorder shared] stopWithDuration:&duration];
        if (duration < 1.0) {
            LGToast(@"说话时间太短");
            return;
        }
        if (!data.length) { LGToast(@"录音为空"); return; }
        if (LGIsGuest()) {
            NSString *dir = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
            NSString *name = [NSString stringWithFormat:@"/lg_voice_%@.m4a", [[NSUUID UUID] UUIDString]];
            NSString *path = [dir stringByAppendingString:name];
            [data writeToFile:path atomically:YES];
            NSDictionary *audio = @{@"duration": @(round(duration)), @"local_path": path, @"preview": @YES};
            [self sendContent:@"" type:@"audio" extra:@{@"audio": audio}];
            return;
        }
        __weak typeof(self) weakSelf = self;
        LGToast(@"语音上传中…");
        LGUploadFile(data, @"voice.m4a", @"audio/m4a", ^(NSString *url) {
            typeof(self) self_ = weakSelf;
            if (!self_ || !url.length) { LGToast(@"语音上传失败"); return; }
            NSDictionary *audio = @{@"url": url, @"size": @(data.length), @"duration": @(round(duration)), @"mime": @"audio/m4a"};
            [self_ sendContent:@"" type:@"audio" extra:@{@"audio": audio}];
        });
    }
}

- (void)stickerTapped {
    self.trayOpen = !self.trayOpen;
    self.stickerTray.hidden = !self.trayOpen;
    if (self.trayOpen) {
        [self.view endEditing:YES];
        self.stickerButton.tintColor = M3Primary();
        [self.stickerTray reload];
    }
    [UIView animateWithDuration:0.24 animations:^{ [self layoutChrome]; }];
}

- (void)appendPreviewMessageWithContent:(NSString *)content type:(NSString *)type extra:(NSDictionary *)extra {
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *messages = conv[@"messages"];
    if (![messages isKindOfClass:[NSMutableArray class]]) {
        messages = [NSMutableArray array];
        conv[@"messages"] = messages;
    }
    NSString *text = content.length ? content : (STR(extra[@"sticker_emoji"]).length ? STR(extra[@"sticker_emoji"]) : @"");
    if ([type isEqualToString:@"audio"]) { text = @""; }
    NSString *localType = ([type isEqualToString:@"sticker"] && !STR(extra[@"sticker_url"]).length) ? @"text" : (type.length ? type : @"text");
    NSMutableDictionary *previewMessage = [@{
        @"id": [NSString stringWithFormat:@"preview-%lu", (unsigned long)(messages.count + 100)],
        @"type": localType,
        @"content": text,
        @"ts": @([[NSDate date] timeIntervalSince1970]),
        @"mine": @YES,
        @"from": @"me",
        @"preview": @YES
    } mutableCopy];
    if ([extra isKindOfClass:[NSDictionary class]]) {
        for (NSString *key in extra) {
            if ([key isEqualToString:@"audio"] || [key isEqualToString:@"sticker_url"] || [key isEqualToString:@"sticker_sid"]) {
                previewMessage[key] = extra[key];
            }
        }
    }
    [messages addObject:previewMessage];
    conv[@"lastText"] = LGPreviewText(previewMessage);
    conv[@"lastTs"] = @([[NSDate date] timeIntervalSince1970]);
    conv[@"preview"] = @YES;
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];
}

- (void)sendContent:(NSString *)content type:(NSString *)type extra:(NSDictionary *)extra {
    if (LGIsGuest()) {
        if (![self.convKey isEqualToString:kLGPreviewKey]) {
            LGToast(@"游客模式：登录账号后才能发送消息");
            return;
        }
        [self appendPreviewMessageWithContent:content type:type extra:extra];
        return;
    }
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = type;
    body[@"content"] = content ?: @"";
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    [body addEntriesFromDictionary:extra];

    NSMutableDictionary *local = [body mutableCopy];
    local[@"id"] = [NSString stringWithFormat:@"local-%@", [[NSUUID UUID] UUIDString]];
    local[@"from"] = @([LGMeId() integerValue]);
    local[@"to"] = conv[@"peer"] ?: @0;
    local[@"gid"] = conv[@"gid"] ?: @0;
    local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
    local[@"pending"] = @YES;
    [(NSMutableArray *)conv[@"messages"] addObject:local];
    conv[@"lastTs"] = local[@"ts"];
    conv[@"lastText"] = LGPreviewText(local);
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];

    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSMutableDictionary *conv2 = [self_ conv];
            NSString *localId = local[@"id"];
            for (NSMutableDictionary *message in conv2[@"messages"]) {
                if (![STR(message[@"id"]) isEqualToString:localId]) { continue; }
                if (error || [json[@"ok"] isEqual:@NO]) {
                    message[@"pending"] = @NO;
                    message[@"failed"] = @YES;
                    NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                    BOOL timeout = [reason rangeOfString:@"超时"].location != NSNotFound;
                    message[@"metatext"] = timeout ? @"发送超时，点一下重发" : (reason.length ? reason : @"发送失败，点一下重发");
                } else {
                    message[@"pending"] = @NO;
                    NSString *sid = STR(json[@"id"]);
                    if (sid.length) { message[@"id"] = sid; }
                }
                break;
            }
            [[LGChatStore shared] save];
            [self_ reloadMessages];
            [self_ scrollToBottomAnimated:YES];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.messages.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *message = self.messages[indexPath.row];
    return [ChatViewController heightForMessage:message width:tableView.bounds.size.width group:[self isGroup]];
}

+ (CGFloat)heightForMessage:(NSDictionary *)message width:(CGFloat)width group:(BOOL)group {
    NSString *type = STR(message[@"type"]);
    CGFloat top = group ? 30 : 22;
    if ([message[@"recalled"] boolValue]) { return 34; }
    NSArray *reactions = [message[@"reactions"] isKindOfClass:[NSArray class]] ? message[@"reactions"] : @[];
    CGFloat extra = reactions.count ? 22 : 0;
    id quoteValue = message[@"quote"];
    CGFloat quoteH = [quoteValue isKindOfClass:[NSDictionary class]] ? 34 : 0;
    if ([type isEqualToString:@"dice"]) { return 118 + extra + quoteH; }
    if ([type isEqualToString:@"sticker"]) { return 118 + extra + quoteH; }
    if ([type isEqualToString:@"image"] || [type isEqualToString:@"video"]) { return 168 + extra + quoteH + ([type isEqualToString:@"image"] ? 38 : 0); }
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }
    CGFloat maxWidth = width * 0.68;
    CGRect rect = [text boundingRectWithSize:CGSizeMake(maxWidth - 26, CGFLOAT_MAX)
                                     options:NSStringDrawingUsesLineFragmentOrigin
                                  attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]}
                                     context:nil];
    return MAX(46, top + ceil(rect.size.height) + 20 + 14);
}

- (BOOL)isGroup {
    return [STR([self conv][@"type"]) isEqualToString:@"g"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    ChatCell *cell = [tableView dequeueReusableCellWithIdentifier:@"msg"];
    if (!cell) { cell = [[ChatCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"msg"]; }
    NSDictionary *message = self.messages[indexPath.row];
    NSString *type = STR(message[@"type"]);
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    BOOL grouped = [self isGroup];
    CGFloat width = tableView.bounds.size.width;
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }
    cell.bubble.hidden = NO;
    cell.textLabel2.hidden = NO;
    cell.textLabel2.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    cell.textLabel2.textAlignment = NSTextAlignmentLeft;
    cell.reactionLabel.hidden = YES;
    cell.quoteView.hidden = YES;
    cell.replyBar.hidden = YES;
    cell.mediaView.hidden = YES;
    cell.mediaView.image = nil;
    cell.avatarView.hidden = mine;
    cell.nameLabel.hidden = !(grouped && !mine);
    cell.metaLabel.text = LGTimeText([message[@"ts"] doubleValue]);

    cell.recallLabel.hidden = YES;
    if ([message[@"recalled"] boolValue]) {
        cell.bubble.hidden = YES;
        cell.textLabel2.hidden = YES;
        cell.mediaView.hidden = YES;
        cell.nameLabel.hidden = YES;
        cell.avatarView.hidden = YES;
        cell.metaLabel.text = @"";
        cell.recallLabel.hidden = NO;
        cell.recallLabel.text = mine ? @"你撤回了一条消息" : @"对方撤回了一条消息";
        cell.recallLabel.frame = CGRectMake(0, 8, width, 20);
        return cell;
    }

    CGFloat quoteX = grouped && !mine ? 56 : 16;
    if (!mine) {
        cell.avatarView.frame = CGRectMake(16, 24, 32, 32);
        cell.avatarView.hidden = NO;
        NSDictionary *peer = [LGChatStore shared].people[STR(message[@"from"])];
        NSString *peerName = STR(peer[@"name"]);
        cell.avatarInitial.text = peerName.length ? [peerName substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(peer[@"avatar"]);
        cell.avatarView.image = nil;
        if (avatarURL.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { weakCell.avatarView.image = image; weakCell.avatarInitial.text = @""; }
            }];
        }
        cell.nameLabel.frame = CGRectMake(quoteX, 8, width - 80, 16);
        cell.nameLabel.text = peerName.length ? peerName : @"";
    }

    CGFloat bubbleWidth = 0, bubbleHeight = 0;
    BOOL audioBubble = [type isEqualToString:@"audio"];
    if (audioBubble) {
        bubbleWidth = 118; bubbleHeight = 42;
    } else if ([type isEqualToString:@"dice"]) {
        bubbleWidth = 90; bubbleHeight = 90;
    } else if ([type isEqualToString:@"sticker"]) {
        bubbleWidth = 96; bubbleHeight = 96;
    } else if ([type isEqualToString:@"image"] || [type isEqualToString:@"video"]) {
        bubbleWidth = 150; bubbleHeight = 128;
    } else {
        CGFloat maxWidth = width * 0.68;
        CGRect rect = [text boundingRectWithSize:CGSizeMake(maxWidth - 26, CGFLOAT_MAX)
                                         options:NSStringDrawingUsesLineFragmentOrigin
                                      attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]}
                                         context:nil];
        bubbleWidth = MIN(maxWidth, MAX(44, ceil(rect.size.width) + 26));
        bubbleHeight = ceil(rect.size.height) + 20;
    }

    CGFloat top = cell.nameLabel.hidden ? 22 : 26;
    CGFloat x = mine ? (width - 16 - bubbleWidth) : (grouped ? 56 : 56);
    id quoteValue = message[@"quote"];
    NSDictionary *quote = [quoteValue isKindOfClass:[NSDictionary class]] ? quoteValue : nil;
    CGFloat quoteH = quote ? 34 : 0;
    CGFloat bubbleY = top + quoteH;
    cell.bubble.frame = CGRectMake(x, bubbleY, bubbleWidth, bubbleHeight);
    if (quote) {
        CGFloat qw = MIN(width - x - 16, MAX(150, bubbleWidth + 40));
        cell.quoteView.hidden = NO;
        cell.quoteView.frame = CGRectMake(x, top, qw, 28);
        UIView *accent = [cell.quoteView viewWithTag:8800];
        accent.frame = CGRectMake(0, 0, 3, 28);
        UILabel *ql = [cell.quoteView viewWithTag:8801];
        NSString *qname = STR(quote[@"name"]);
        NSString *qtext = STR(quote[@"text"]);
        if (!qtext.length) { qtext = @"[消息]"; }
        ql.text = qname.length ? [NSString stringWithFormat:@"%@：%@", qname, qtext] : qtext;
        ql.frame = CGRectMake(10, 2, qw - 16, 24);
        cell.quoteMessageId = STR(quote[@"id"]);
        __weak typeof(self) weakSelfQ = self;
        cell.onQuoteTap = ^(NSString *qid) { [weakSelfQ jumpToMessageId:qid]; };
    } else {
        cell.onQuoteTap = nil;
        cell.quoteMessageId = nil;
    }
    cell.bubble.backgroundColor = mine ? M3PrimaryContainer() : M3High();
    [cell configureAudio:audioBubble message:message mine:mine];

    if ([type isEqualToString:@"dice"]) {
        cell.textLabel2.hidden = NO;
        cell.textLabel2.text = [NSString stringWithFormat:@"%@", @[@"⚀", @"⚁", @"⚂", @"⚃", @"⚄", @"⚅"][MAX(0, MIN(5, [message[@"dice"] integerValue] - 1))]];
        cell.textLabel2.font = [UIFont systemFontOfSize:54 weight:UIFontWeightRegular];
        cell.textLabel2.textAlignment = NSTextAlignmentCenter;
        cell.textLabel2.frame = CGRectMake(0, 4, bubbleWidth, bubbleHeight - 8);
    } else if ([type isEqualToString:@"sticker"] || [type isEqualToString:@"image"] || [type isEqualToString:@"video"]) {
        cell.textLabel2.hidden = YES;
        cell.mediaView.hidden = NO;
        cell.mediaView.frame = CGRectMake(2, 2, bubbleWidth - 4, bubbleHeight - 4);
        UILabel *play = [cell.contentView viewWithTag:7600];
        if ([type isEqualToString:@"video"]) {
            if (!play) {
                play = LBL(CGRectMake(0, 0, 34, 34), @"▶", 15, UIFontWeightSemibold, [UIColor whiteColor]);
                play.tag = 7600;
                play.textAlignment = NSTextAlignmentCenter;
                play.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.55];
                play.layer.cornerRadius = 17;
                play.clipsToBounds = YES;
            }
            [cell.contentView addSubview:play];
            play.frame = CGRectMake(CGRectGetMidX(cell.bubble.frame) - 17, CGRectGetMidY(cell.bubble.frame) - 17, 34, 34);
            play.hidden = NO;
            [cell.contentView bringSubviewToFront:play];
        } else if (play) {
            play.hidden = YES;
        }
        NSString *raw = [type isEqualToString:@"sticker"] ? STR(message[@"sticker_url"]) : STR(message[@"image"]);
        if ([type isEqualToString:@"video"]) {
            id videoValue = message[@"video"];
            NSString *poster = LGMediaURLField(message[@"poster"]);
            if (!poster.length && [videoValue isKindOfClass:[NSDictionary class]]) {
                poster = LGMediaURLField(videoValue[@"thumb"] ?: videoValue[@"poster"] ?: videoValue[@"cover"]);
            }
            raw = poster;
        }
        if (!raw.length && [type isEqualToString:@"sticker"]) {
            raw = LGStickerURLForSid(STR(message[@"sticker_sid"] ?: message[@"sid"]));
        }
        [cell hideUploadRing];
        NSString *localPath = STR(message[@"upload_path"]);
        if (localPath.length) {
            UIImage *local = [UIImage imageWithContentsOfFile:localPath];
            if (local) { cell.mediaView.image = local; }
        }
        NSString *url = AbsoluteURL(raw);
        if (url.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:url completion:^(UIImage *image) {
                if (image) { weakCell.mediaView.image = image; }
            }];
        }
        if ([message[@"uploading"] boolValue]) {
            [cell showUploadRing:[message[@"upload_progress"] doubleValue]];
        }
    } else {
        [cell hideUploadRing];
        cell.textLabel2.hidden = NO;
        cell.textLabel2.text = text;
        cell.textLabel2.frame = CGRectMake(13, 10, bubbleWidth - 26, bubbleHeight - 20);
    }

    NSString *meta = LGTimeText([message[@"ts"] doubleValue]);
    if ([STR(message[@"pinned_local"]) isEqualToString:@"1"]) { meta = @"刚刚"; }
    if ([message[@"pending"] boolValue]) {
        double age = [[NSDate date] timeIntervalSince1970] - [message[@"ts"] doubleValue];
        meta = age > 8 ? @"已发送 · 等待服务器确认" : @"发送中…";
    }
    if ([message[@"failed"] boolValue]) { meta = STR(message[@"metatext"]).length ? STR(message[@"metatext"]) : @"发送失败"; }
    if ([message[@"edited"] boolValue]) { meta = [meta stringByAppendingString:@" · 已修改"]; }
    if (mine) {
        if ([message[@"read"] boolValue]) { meta = [meta stringByAppendingString:@" · 已读"]; }
        else if ([message[@"read_count"] integerValue] > 0) {
            meta = [meta stringByAppendingString:[NSString stringWithFormat:@" · %ld人已读", (long)[message[@"read_count"] integerValue]]];
        }
    }
    CGFloat metaWidth = 190;
    cell.metaLabel.text = meta;
    cell.metaLabel.textAlignment = mine ? NSTextAlignmentRight : NSTextAlignmentLeft;
    cell.metaLabel.frame = CGRectMake(mine ? (width - 16 - metaWidth) : x, bubbleY + bubbleHeight + 3, metaWidth, 12);
    __weak typeof(self) weakSelfPat = self;
    cell.onPat = ^{ [weakSelfPat patAtIndex:indexPath.row]; };
    BOOL imageMsg = [type isEqualToString:@"image"];
    if (imageMsg) {
        cell.replyBar.hidden = NO;
        cell.replyBar.frame = CGRectMake(x, bubbleY + bubbleHeight + 17, MIN(260, width - x - 16), 32);
        __weak typeof(self) weakSelf = self;
        cell.onImageEmoji = ^(NSString *emoji) { [weakSelf reactToMessageAtIndex:indexPath.row emoji:emoji]; };
        cell.onImageReply = ^{ [weakSelf replyToImageAtIndex:indexPath.row]; };
    } else {
        cell.onImageEmoji = nil;
        cell.onImageReply = nil;
    }
    NSArray *reactions = [message[@"reactions"] isKindOfClass:[NSArray class]] ? message[@"reactions"] : @[];
    cell.reactionLabel.hidden = (!reactions.count || imageMsg);
    if (reactions.count) {
        NSMutableDictionary *counts = [NSMutableDictionary dictionary];
        for (NSDictionary *r in reactions) { NSString *e = STR(r[@"emoji"]); if (e.length) { counts[e] = @([counts[e] integerValue] + 1); } }
        NSMutableArray *parts = [NSMutableArray array];
        for (NSString *e in counts) { [parts addObject:[NSString stringWithFormat:@"%@ %@", e, counts[e]]]; }
        cell.reactionLabel.text = [parts componentsJoinedByString:@"  "];
        cell.reactionLabel.frame = CGRectMake(mine ? (width - 16 - 160) : x, bubbleY + bubbleHeight + 17, 160, 16);
        cell.reactionLabel.textAlignment = mine ? NSTextAlignmentRight : NSTextAlignmentLeft;
        cell.reactionLabel.tag = indexPath.row;
        __weak typeof(self) weakSelf = self;
        cell.onReact = ^{ [weakSelf reactToMessageAtIndex:indexPath.row]; };
    } else {
        cell.onReact = nil;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *message = self.messages[indexPath.row];
    if ([message[@"failed"] boolValue]) { [self resendMessage:message]; return; }
    if ([STR(message[@"type"]) isEqualToString:@"image"] || [STR(message[@"type"]) isEqualToString:@"sticker"]) {
        NSString *url = AbsoluteURL([STR(message[@"type"]) isEqualToString:@"image"] ? STR(message[@"image"]) : STR(message[@"sticker_url"]));
        if (!url.length) { return; }
        UIViewController *viewer = [[UIViewController alloc] init];
        viewer.view.backgroundColor = [UIColor blackColor];
        UIImageView *image = [[UIImageView alloc] initWithFrame:viewer.view.bounds];
        image.contentMode = UIViewContentModeScaleAspectFit;
        image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [viewer.view addSubview:image];
        [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissViewer)];
        [viewer.view addGestureRecognizer:tap];
        viewer.modalPresentationStyle = UIModalPresentationFullScreen;
        [self presentViewController:viewer animated:YES completion:nil];
    }
}

- (void)resendMessage:(NSDictionary *)rawMessage {
    NSMutableDictionary *message = [rawMessage mutableCopy];
    message[@"failed"] = @NO;
    message[@"pending"] = @YES;
    message[@"metatext"] = @"发送中…";
    NSMutableDictionary *conv0 = [self conv];
    NSMutableArray *list0 = conv0[@"messages"];
    for (NSUInteger i = 0; i < list0.count; i++) {
        if ([STR(list0[i][@"id"]) isEqualToString:STR(message[@"id"])]) { list0[i] = message; break; }
    }
    [self reloadMessages];
    NSDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = STR(message[@"type"]);
    body[@"content"] = STR(message[@"content"]);
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    for (NSString *key in @[@"image", @"video", @"audio", @"sid", @"sticker_sid", @"sticker_type", @"sticker_url"]) {
        if (message[key]) { body[key] = message[key]; }
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            message[@"pending"] = @NO;
            if (error || [json[@"ok"] isEqual:@NO]) {
                message[@"failed"] = @YES;
                NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                message[@"metatext"] = [reason rangeOfString:@"超时"].location != NSNotFound ? @"发送超时，点一下重发" : @"发送失败，点一下重发";
            } else {
                NSString *sid = STR(json[@"id"]);
                if (sid.length) { message[@"id"] = sid; }
                message[@"metatext"] = LGTimeText([message[@"ts"] doubleValue]);
            }
            [[LGChatStore shared] save];
            [self_ reloadMessages];
            [self_ scrollToBottomAnimated:YES];
        });
    }];
}

- (void)dismissViewer {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
