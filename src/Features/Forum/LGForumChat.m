#import "LGUmbrella.h"

/* 帖子私聊：只有互相关注才进得来。气泡是方方正正的，时间写在文字前面 */

static NSString *LGDMTime(id raw) {
    double ts = 0;
    if ([raw isKindOfClass:[NSNumber class]]) { ts = [raw doubleValue]; }
    else if ([raw isKindOfClass:[NSString class]]) { ts = [(NSString *)raw doubleValue]; }
    if (ts > 100000000000.0) { ts /= 1000.0; }
    if (ts <= 0) { return @""; }
    NSDateFormatter *f = [[NSDateFormatter alloc] init];
    f.dateFormat = @"HH:mm";
    return [f stringFromDate:[NSDate dateWithTimeIntervalSince1970:ts]];
}

static NSString *const kLGDMThreadsKey = @"lg_forum_dm_threads";

/* 帖子私聊自己的会话表：只记帖子账户之间的对话，不碰主界面会话 */
NSArray *LGForumDMThreads(void) {
    NSArray *arr = [[NSUserDefaults standardUserDefaults] arrayForKey:kLGDMThreadsKey];
    return [arr isKindOfClass:[NSArray class]] ? arr : @[];
}

void LGForumDMTouch(NSString *uid, NSString *name, NSString *avatar, NSString *last, double ts) {
    if (!uid.length) { return; }
    NSMutableArray *out = [NSMutableArray array];
    NSMutableDictionary *hit = nil;
    for (NSDictionary *t in LGForumDMThreads()) {
        if ([[t[@"uid"] description] isEqualToString:uid]) { hit = [t mutableCopy]; }
        else { [out addObject:t]; }
    }
    if (!hit) { hit = [@{@"uid": uid} mutableCopy]; }
    if (name.length) { hit[@"name"] = name; }
    if (avatar.length) { hit[@"avatar"] = avatar; }
    if (last.length) { hit[@"last"] = last; }
    hit[@"ts"] = @(ts > 0 ? ts : [[NSDate date] timeIntervalSince1970]);
    [out insertObject:hit atIndex:0];
    [[NSUserDefaults standardUserDefaults] setObject:out forKey:kLGDMThreadsKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

/* 私信回执：矢量对号。没读画一勾，读过在同一位置叠成双勾（不是两个字符） */
static UIView *LGDMCheckView(BOOL read) {
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 15, 12)];
    v.backgroundColor = [UIColor clearColor];
    UIColor *col = read ? M3Primary() : M3Variant();
    void (^add)(CGFloat) = ^(CGFloat dx) {
        UIBezierPath *path = [UIBezierPath bezierPath];
        [path moveToPoint:CGPointMake(dx + 0.6f, 6.6f)];
        [path addLineToPoint:CGPointMake(dx + 3.4f, 9.8f)];
        [path addLineToPoint:CGPointMake(dx + 9.6f, 2.0f)];
        CAShapeLayer *l = [CAShapeLayer layer];
        l.path = path.CGPath;
        l.fillColor = nil;
        l.strokeColor = col.CGColor;
        l.lineWidth = 1.5f;
        l.lineCap = kCALineCapRound;
        l.lineJoin = kCALineJoinRound;
        [v.layer addSublayer:l];
    };
    if (read) { add(3.4f); }
    add(0.0f);
    return v;
}

static NSString *LGDMStr(NSDictionary *d, NSArray *keys) {
    for (NSString *k in keys) {
        id v = d[k];
        if ([v isKindOfClass:[NSString class]] && [(NSString *)v length]) { return v; }
        if ([v isKindOfClass:[NSNumber class]]) { return [v stringValue]; }
    }
    return @"";
}

@implementation LGForumChatVC {
    NSString *_uid;
    NSString *_name;
    NSMutableArray *_messages;
    UITableView *_table;
    UITextField *_field;
    UIView *_inputBar;
    CGFloat _keyboardTop;
    NSString *_avatar;
    NSTimer *_poll;
    BOOL _loading;
}

- (instancetype)initWithUid:(NSString *)uid name:(NSString *)name avatar:(NSString *)avatar {
    self = [super init];
    if (self) {
        _uid = [uid copy];
        _name = [name copy];
        _avatar = [avatar copy];
        _messages = [NSMutableArray array];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    _table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, h - 68) style:UITableViewStylePlain];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.dataSource = self;
    _table.delegate = self;
    _table.rowHeight = UITableViewAutomaticDimension;
    _table.estimatedRowHeight = 60;
    _table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:_table];

    /* 返回箭头浮在内容上，不单独占一栏 */
    UIButton *back = BTN(CGRectMake(12, 48, 38, 38), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightMedium];
    [back setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    back.backgroundColor = [M3Container() colorWithAlphaComponent:0.94];
    back.layer.cornerRadius = 19;
    back.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:back];

    UILabel *who = LBL(CGRectMake(60, 52, w - 90, 28), _name.length ? _name : @"私聊", 16, UIFontWeightSemibold, M3OnSurface());
    [self.view addSubview:who];
    UILabel *tip = LBL(CGRectMake(60, 78, w - 90, 14), @"互相关注可见 · 帖子私聊", 10, UIFontWeightRegular, M3Variant());
    [self.view addSubview:tip];

    _inputBar = [[UIView alloc] initWithFrame:CGRectMake(0, h - 68, w, 68)];
    _inputBar.backgroundColor = M3Container();
    _inputBar.tag = 7300;
    [self.view addSubview:_inputBar];

    UIButton *pic = BTN(CGRectMake(12, 14, 40, 40), @"", self, @selector(pickImage));
    [pic setImage:[UIImage systemImageNamed:@"photo"] forState:UIControlStateNormal];
    pic.tintColor = M3Primary();
    [_inputBar addSubview:pic];

    _field = FIELD(CGRectMake(58, 14, w - 148, 40), @"发消息…", NO);
    _field.backgroundColor = M3High();
    _field.layer.cornerRadius = 8;
    _field.borderStyle = UITextBorderStyleNone;
    _field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 40)];
    _field.leftViewMode = UITextFieldViewModeAlways;
    [_inputBar addSubview:_field];

    UIButton *send = BTN(CGRectMake(w - 82, 16, 70, 36), @"发送", self, @selector(sendText));
    send.backgroundColor = M3Primary();
    [send setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    send.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    send.layer.cornerRadius = 8;
    [_inputBar addSubview:send];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(kbChange:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [self loadHistory];
    if (!_name.length || !_avatar.length) {
        __weak typeof(self) weakSelf = self;
        [LGAPI get:[NSString stringWithFormat:@"/facc_of?id=%@&sharecode=2AADU6GCOD", _uid] completion:^(NSDictionary *json, NSError *error) {
            typeof(self) self_ = weakSelf;
            if (!self_ || error || json == nil) { return; }
            NSDictionary *acc = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : json;
            NSString *nm = STR(acc[@"name"]);
            if (!self_->_name.length && nm.length) {
                self_->_name = [nm copy];
                who.text = nm;
            }
            NSString *av = STR(acc[@"avatar"]);
            if (!self_->_avatar.length && av.length) { self_->_avatar = [av copy]; }
        }];
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [_poll invalidate];
    _poll = [NSTimer scheduledTimerWithTimeInterval:3.0 target:self selector:@selector(pollOnce) userInfo:nil repeats:YES];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [_poll invalidate];
    _poll = nil;
}

- (void)pollOnce {
    if (_loading) { return; }
    [self loadHistory];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat bottom = (_keyboardTop > 0 && _keyboardTop < h) ? _keyboardTop : h;
    _inputBar.frame = CGRectMake(0, bottom - 68, w, 68);
    _table.frame = CGRectMake(0, 0, w, MAX(120, bottom - 68));
}

- (void)kbChange:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    _keyboardTop = frame.origin.y;
    [self.view setNeedsLayout];
}

- (void)backTapped {
    UINavigationController *nav = self.navigationController;
    if (nav && nav.viewControllers.count > 1) { [nav popViewControllerAnimated:YES]; return; }
    if (nav.presentingViewController) { [nav dismissViewControllerAnimated:YES completion:nil]; return; }
    if (self.presentingViewController) { [self dismissViewControllerAnimated:YES completion:nil]; return; }
}

#pragma mark - 数据

- (void)loadHistory {
    _loading = YES;
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/history?to=%@", _uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_->_loading = NO;
        if (error) { LGToast(@"聊天记录加载失败"); return; }
        if (json[@"ok"] && ![json[@"ok"] boolValue]) {
            NSString *why = STR(json[@"error"] ?: json[@"msg"]);
            if ([why containsString:@"关注"] || [why containsString:@"互"] || [why containsString:@"好友"]) {
                LGToast(why.length ? why : @"互相关注才能私聊");
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    if (self_.navigationController) { [self_.navigationController popViewControllerAnimated:YES]; }
                    else { [self_ dismissViewControllerAnimated:YES completion:nil]; }
                });
                return;
            }
        }
        NSArray *list = nil;
        id raw = json[@"messages"] ?: json[@"list"] ?: json[@"history"];
        if ([raw isKindOfClass:[NSArray class]]) { list = raw; }
        else if ([json[@"data"] isKindOfClass:[NSArray class]]) { list = json[@"data"]; }
        [self_->_messages removeAllObjects];
        if ([list isKindOfClass:[NSArray class]]) { [self_->_messages addObjectsFromArray:list]; }
        [self_->_table reloadData];
        if (self_->_messages.count) {
            NSDictionary *lastMsg = self_->_messages.lastObject;
            NSString *txt = LGDMStr(lastMsg, @[@"text", @"content", @"msg"]);
            if (!txt.length && LGDMStr(lastMsg, @[@"image", @"img", @"url"]).length) { txt = @"[图片]"; }
            double ts = 0;
            id rawTs = lastMsg[@"ts"] ?: lastMsg[@"time"] ?: lastMsg[@"createdAt"];
            if ([rawTs respondsToSelector:@selector(doubleValue)]) { ts = [rawTs doubleValue]; }
            if (ts > 100000000000.0) { ts /= 1000.0; }
            LGForumDMTouch(self_->_uid, self_->_name, self_->_avatar, txt, ts);
        }
        if (self_->_messages.count) {
            [self_->_table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)self_->_messages.count - 1 inSection:0]
                                 atScrollPosition:UITableViewScrollPositionBottom animated:NO];
        }
    }];
}

- (BOOL)messageIsMine:(NSDictionary *)m {
    NSString *from = LGDMStr(m, @[@"from", @"fromUid", @"uid", @"sender", @"senderId"]);
    NSString *mine = STR([LGSession user][@"id"]);
    if (mine.length && from.length) { return [from isEqualToString:mine]; }
    return [m[@"mine"] boolValue];
}

/* 这条自己发的消息对方看没看：服务端给了已读字段就用；没给就看后面有没有对方的回话 */
- (BOOL)messageRead:(NSDictionary *)m atIndex:(NSInteger)idx {
    if ([m[@"read"] boolValue]) { return YES; }
    id readers = m[@"readers"];
    if ([readers isKindOfClass:[NSArray class]] && [(NSArray *)readers count] > 0) { return YES; }
    id by = m[@"read_by"];
    if ([by isKindOfClass:[NSArray class]] && [(NSArray *)by count] > 0) { return YES; }
    if ([by isKindOfClass:[NSDictionary class]] && [(NSDictionary *)by count] > 0) { return YES; }
    if ([m[@"read_count"] integerValue] > 0) { return YES; }
    for (NSInteger j = idx + 1; j < (NSInteger)_messages.count; j++) {
        if (![self messageIsMine:_messages[j]]) { return YES; }
    }
    return NO;
}

- (void)appendAndReload:(NSDictionary *)msg {
    [_messages addObject:msg];
    [_table reloadData];
    if (_messages.count) {
        [_table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)_messages.count - 1 inSection:0]
                      atScrollPosition:UITableViewScrollPositionBottom animated:YES];
    }
}

#pragma mark - 发送

- (void)sendText {
    NSString *text = [_field.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { return; }
    _field.text = @"";
    NSMutableDictionary *local = [@{@"text": text, @"type": @"text", @"ts": @([[NSDate date] timeIntervalSince1970]), @"mine": @YES} mutableCopy];
    [self appendAndReload:local];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:@{@"to": _uid, @"type": @"text", @"content": text} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) {
            LGToast([@"发送失败：" stringByAppendingString:error.localizedDescription ?: @"网络问题"]);
            return;
        }
        LGForumDMTouch(self_->_uid, self_->_name, self_->_avatar, text, [[NSDate date] timeIntervalSince1970]);
        [self_ loadHistory];
    }];
}

- (void)pickImage {
    if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary]) { return; }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<NSString *,id> *)info {
    [picker dismissViewControllerAnimated:YES completion:nil];
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    if (!image) { return; }
    NSData *data = UIImageJPEGRepresentation(image, 0.86);
    if (!data) { return; }
    LGToast(@"图片上传中…");
    __weak typeof(self) weakSelf = self;
    LGUploadFile(data, @"forum.jpg", @"image/jpeg", ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!url.length) { LGToast(@"图片上传失败"); return; }
        NSMutableDictionary *local = [@{@"image": url, @"type": @"image", @"ts": @([[NSDate date] timeIntervalSince1970]), @"mine": @YES} mutableCopy];
        [self_ appendAndReload:local];
        [LGAPI post:@"/send" body:@{@"to": self_->_uid, @"type": @"image", @"image": url} completion:^(NSDictionary *json, NSError *error) {
            if (error) { LGToast(@"图片发送失败"); return; }
            LGForumDMTouch(self_->_uid, self_->_name, self_->_avatar, @"[图片]", [[NSDate date] timeIntervalSince1970]);
            [self_ loadHistory];
        }];
    });
}

#pragma mark - 列表

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return MAX(1, (NSInteger)_messages.count);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!_messages.count) { return 120; }
    NSDictionary *m = _messages[indexPath.row];
    CGFloat w = tableView.bounds.size.width;
    NSString *image = LGDMStr(m, @[@"image", @"img", @"url"]);
    if (image.length && [LGDMStr(m, @[@"type"]) isEqualToString:@"image"]) { return 190; }
    NSString *text = LGDMStr(m, @[@"text", @"content", @"msg"]);
    CGFloat tw = LGForumTextH(text, w * 0.62 - 20, [UIFont systemFontOfSize:14], 0);
    return MAX(56, tw + 40);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    CGFloat w = tableView.bounds.size.width;
    if (!_messages.count) {
        UILabel *empty = LBL(CGRectMake(24, 60, w - 48, 24), @"还没有消息，打个招呼吧", 13, UIFontWeightRegular, M3Variant());
        empty.textAlignment = NSTextAlignmentCenter;
        [cell.contentView addSubview:empty];
        return cell;
    }

    NSDictionary *m = _messages[indexPath.row];
    BOOL mine = [self messageIsMine:m];
    NSString *text = LGDMStr(m, @[@"text", @"content", @"msg"]);
    NSString *image = LGDMStr(m, @[@"image", @"img"]);
    BOOL isImage = ([LGDMStr(m, @[@"type"]) isEqualToString:@"image"] && image.length > 0);
    if (!isImage && image.length && !text.length) { isImage = YES; }
    NSString *stamp = LGDMTime(m[@"ts"] ?: m[@"time"] ?: m[@"createdAt"]);

    CGFloat maxW = w * 0.62;
    if (isImage) {
        UIView *bubble = [[UIView alloc] initWithFrame:CGRectMake(mine ? w - 132 : 12, 6, 120, 150)];
        bubble.backgroundColor = mine ? M3PrimaryContainer() : M3Container();
        bubble.layer.cornerRadius = 4;
        [cell.contentView addSubview:bubble];
        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(4, 22, 112, 120)];
        iv.contentMode = UIViewContentModeScaleAspectFill;
        iv.clipsToBounds = YES;
        iv.backgroundColor = M3High();
        [bubble addSubview:iv];
        if (image.length) {
            NSString *full = AbsoluteURL(image);
            [LGMedia imageFor:full completion:^(UIImage *img) { if (img) { iv.image = img; } }];
        }
        UILabel *tl = LBL(CGRectMake(4, 3, 112, 16), stamp.length ? stamp : @"现在", 9.5, UIFontWeightRegular, M3Variant());
        [bubble addSubview:tl];
        if (mine) {
            UIView *tick = LGDMCheckView([self messageRead:m atIndex:indexPath.row]);
            tick.frame = CGRectMake(w - 12 - 15, 6 + 150 + 3, 15, 12);
            [cell.contentView addSubview:tick];
        }
        return cell;
    }

    NSString *shown = stamp.length ? [NSString stringWithFormat:@"%@  %@", stamp, text] : text;
    UIFont *f = [UIFont systemFontOfSize:14];
    CGSize sz = [shown boundingRectWithSize:CGSizeMake(maxW - 20, CGFLOAT_MAX)
                                    options:NSStringDrawingUsesLineFragmentOrigin
                                 attributes:@{NSFontAttributeName: f}
                                    context:nil].size;
    CGFloat bh = MAX(34, ceil(sz.height) + 16);
    CGFloat bw = MIN(maxW, ceil(sz.width) + 22);
    if (bw < 66) { bw = 66; }

    UIView *bubble = [[UIView alloc] initWithFrame:CGRectMake(mine ? w - 12 - bw : 12, 6, bw, bh)];
    bubble.backgroundColor = mine ? M3PrimaryContainer() : M3Container();
    bubble.layer.cornerRadius = 4;
    [cell.contentView addSubview:bubble];

    UILabel *label = LBL(CGRectMake(10, 8, bw - 20, bh - 16), shown, 14, UIFontWeightRegular, M3OnSurface());
    label.numberOfLines = 0;
    [bubble addSubview:label];
    if (mine) {
        UIView *tick = LGDMCheckView([self messageRead:m atIndex:indexPath.row]);
        tick.frame = CGRectMake(w - 12 - 15, 6 + bh + 3, 15, 12);
        [cell.contentView addSubview:tick];
    }
    return cell;
}

@end

#pragma mark - 入口：互相关注才让进

void LGOpenForumChat(UIViewController *from, NSString *uid, NSString *name, NSString *avatar) {
    if (!from) { return; }
    NSString *mine = STR([LGSession user][@"id"]);
    if (!uid.length) { return; }
    if (mine.length && [uid isEqualToString:mine]) { LGToast(@"不能和自己私聊"); return; }
    /* 不再在本地判互关：服务端认不认由它回话，本地判只会把互关的人挡在门外 */
    LGForumChatVC *page = [[LGForumChatVC alloc] initWithUid:uid name:name avatar:avatar];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [from presentViewController:nav animated:YES completion:nil];
}


#pragma mark - 私聊会话列表

@interface LGForumChatListVC ()
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) UILabel *emptyLabel;
@end

@implementation LGForumChatListVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.rows = [NSMutableArray array];
    CGFloat w = self.view.bounds.size.width;
    CGFloat top = 8;
    if (!self.embedded) {
        top = 100;
        UIButton *back = BTN(CGRectMake(10, 52, 40, 34), @"‹", self, @selector(backTapped));
        back.titleLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightMedium];
        [self.view addSubview:back];
        [self.view addSubview:LBL(CGRectMake(56, 56, w - 76, 30), @"私聊", 20, UIFontWeightBold, M3OnSurface())];
    }
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, top, w, self.view.bounds.size.height - top)
                                             style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 78;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
    self.emptyLabel = LBL(CGRectMake(0, 60, w, 24), @"还没有私聊", 13, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refresh];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)refresh {
    [self reloadRows];
    [self pullThreadsFromServer];
}

/* 本地先出列表，再逐个向服务端要最新一条，免得列表只是「打开过谁」的痕迹 */
- (void)pullThreadsFromServer {
    NSArray *snap = [self.rows copy];
    NSInteger cap = MIN((NSInteger)snap.count, 8);
    __weak typeof(self) weakSelf = self;
    for (NSInteger i = 0; i < cap; i++) {
        NSDictionary *t = snap[i];
        NSString *uid = LGDMStr(t, @[@"uid"]);
        if (!uid.length) { continue; }
        NSString *name = LGDMStr(t, @[@"name"]);
        [LGAPI get:[NSString stringWithFormat:@"/history?to=%@", uid] completion:^(NSDictionary *json, NSError *error) {
            typeof(self) self_ = weakSelf;
            if (!self_ || error || json == nil) { return; }
            NSArray *list = nil;
            id raw = json[@"messages"] ?: json[@"list"] ?: json[@"history"];
            if ([raw isKindOfClass:[NSArray class]]) { list = raw; }
            else if ([json[@"data"] isKindOfClass:[NSArray class]]) { list = json[@"data"]; }
            if (![list isKindOfClass:[NSArray class]] || !list.count) { return; }
            NSDictionary *lastMsg = list.lastObject;
            NSString *txt = LGDMStr(lastMsg, @[@"text", @"content", @"msg"]);
            if (!txt.length && LGDMStr(lastMsg, @[@"image", @"img", @"url"]).length) { txt = @"[图片]"; }
            if (!txt.length) { return; }
            double ts = 0;
            id rawTs = lastMsg[@"ts"] ?: lastMsg[@"time"] ?: lastMsg[@"createdAt"];
            if ([rawTs respondsToSelector:@selector(doubleValue)]) { ts = [rawTs doubleValue]; }
            if (ts > 100000000000.0) { ts /= 1000.0; }
            LGForumDMTouch(uid, name, @"", txt, ts);
            dispatch_async(dispatch_get_main_queue(), ^{ [self_ reloadRows]; });
        }];
    }
}

- (void)reloadRows {
    /* 只列帖子私聊的会话，主界面聊天和好友一个都不混进来 */
    [self.rows removeAllObjects];
    NSArray *all = [LGForumDMThreads() sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        double x = [a[@"ts"] doubleValue], y = [b[@"ts"] doubleValue];
        if (x == y) { return NSOrderedSame; }
        return x > y ? NSOrderedAscending : NSOrderedDescending;
    }];
    [self.rows addObjectsFromArray:all];
    self.emptyLabel.text = @"还没有帖子私聊，去帖子里点头像旁边的私聊";
    self.emptyLabel.hidden = self.rows.count > 0;
    [self.table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.rows.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    CGFloat w = tableView.bounds.size.width;
    NSDictionary *c = self.rows[indexPath.row];
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(14, 4, w - 28, 70)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    NSString *name = LGDMStr(c, @[ @"name", @"nickname", @"username", @"toName" ]);
    NSString *uid = LGDMStr(c, @[ @"to", @"uid", @"id", @"toUid" ]);
    NSString *avatar = LGDMStr(c, @[ @"avatar", @"toAvatar", @"face" ]);
    NSString *last = LGDMStr(c, @[ @"last", @"content", @"text", @"msg", @"lastMsg" ]);
    NSString *when = LGDMTime(c[@"ts"] ?: c[@"time"] ?: c[@"lastTime"] ?: c[@"updatedAt"]);

    UIView *av = [[UIView alloc] initWithFrame:CGRectMake(12, 11, 48, 48)];
    av.backgroundColor = M3PrimaryContainer();
    av.layer.cornerRadius = 24;
    av.clipsToBounds = YES;
    [card addSubview:av];
    UILabel *letter = LBL(av.bounds, name.length ? [name substringToIndex:1] : @"?", 18, UIFontWeightSemibold, M3Primary());
    letter.textAlignment = NSTextAlignmentCenter;
    [av addSubview:letter];
    NSString *abs = AbsoluteURL(avatar);
    if (abs.length) {
        [LGMedia imageFor:abs completion:^(UIImage *img) {
            if (!img) { return; }
            UIImageView *iv = [[UIImageView alloc] initWithFrame:av.bounds];
            iv.image = img;
            iv.contentMode = UIViewContentModeScaleAspectFill;
            iv.clipsToBounds = YES;
            [av addSubview:iv];
            letter.hidden = YES;
        }];
    }
    [card addSubview:LBL(CGRectMake(72, 12, w - 180, 20), name.length ? name : @"用户", 14, UIFontWeightSemibold, M3OnSurface())];
    UILabel *preview = LBL(CGRectMake(72, 34, w - 150, 20), last.length ? last : @"还没有消息", 12.5, UIFontWeightRegular, M3Variant());
    preview.lineBreakMode = NSLineBreakByTruncatingTail;
    [card addSubview:preview];
    if (when.length) {
        UILabel *t = LBL(CGRectMake(w - 100, 14, 76, 16), when, 11, UIFontWeightRegular, M3Variant());
        t.textAlignment = NSTextAlignmentRight;
        [card addSubview:t];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row >= (NSInteger)self.rows.count) { return; }
    NSDictionary *c = self.rows[indexPath.row];
    NSString *uid = LGDMStr(c, @[ @"to", @"uid", @"id", @"toUid" ]);
    NSString *name = LGDMStr(c, @[ @"name", @"nickname", @"username", @"toName" ]);
    NSString *avatar = LGDMStr(c, @[ @"avatar", @"toAvatar", @"face" ]);
    if (!uid.length) { return; }
    LGOpenForumChat(self, uid, name, avatar);
}

@end
