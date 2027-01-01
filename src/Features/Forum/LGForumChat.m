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

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

#pragma mark - 数据

- (void)loadHistory {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/history?to=%@", _uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(@"聊天记录加载失败"); return; }
        NSArray *list = nil;
        id raw = json[@"messages"] ?: json[@"list"] ?: json[@"history"];
        if ([raw isKindOfClass:[NSArray class]]) { list = raw; }
        else if ([json[@"data"] isKindOfClass:[NSArray class]]) { list = json[@"data"]; }
        [self_->_messages removeAllObjects];
        if ([list isKindOfClass:[NSArray class]]) { [self_->_messages addObjectsFromArray:list]; }
        [self_->_table reloadData];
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
    return MAX(48, tw + 26);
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
    return cell;
}

@end

#pragma mark - 入口：互相关注才让进

void LGOpenForumChat(UIViewController *from, NSString *uid, NSString *name, NSString *avatar) {
    if (!from) { return; }
    NSString *mine = STR([LGSession user][@"id"]);
    if (!uid.length) { return; }
    if (mine.length && [uid isEqualToString:mine]) { LGToast(@"不能和自己私聊"); return; }
    [LGAPI get:[NSString stringWithFormat:@"/facc_of?id=%@&sharecode=2AADU6GCOD", uid] completion:^(NSDictionary *json, NSError *error) {
        if (error) { LGToast(@"加载失败，请检查网络"); return; }
        NSDictionary *acc = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : json;
        BOOL following = [acc[@"isFollowing"] boolValue];
        BOOL back = [acc[@"isFollowingMe"] boolValue] || [acc[@"isMutual"] boolValue]
                 || [acc[@"mutual"] boolValue] || [acc[@"followsMe"] boolValue]
                 || [acc[@"isFollower"] boolValue];
        if (!following || !back) {
            LGToast(@"互相关注才能私聊");
            return;
        }
        LGForumChatVC *page = [[LGForumChatVC alloc] initWithUid:uid
                                                            name:name.length ? name : STR(acc[@"name"])
                                                          avatar:avatar];
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
        nav.navigationBarHidden = YES;
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        [from presentViewController:nav animated:YES completion:nil];
    }];
}
