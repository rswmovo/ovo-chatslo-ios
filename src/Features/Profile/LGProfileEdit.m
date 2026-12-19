#import "LGUmbrella.h"

#pragma mark - 我的资料

@implementation ProfileEditViewController

- (UITextField *)plainField:(CGRect)frame placeholder:(NSString *)placeholder {
    UITextField *field = [[UITextField alloc] initWithFrame:frame];
    field.backgroundColor = [UIColor clearColor];
    field.borderStyle = UITextBorderStyleNone;
    field.textColor = M3OnSurface();
    field.font = LGStyledFont([UIFont systemFontOfSize:16]);
    field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholder
                                                                 attributes:@{NSForegroundColorAttributeName: M3Variant()}];
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.clearButtonMode = UITextFieldViewModeWhileEditing;
    return field;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"我的资料");

    CGFloat w = self.view.bounds.size.width;
    CGFloat cardW = w - 32;
    CGFloat top = 90;

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, top, w, self.view.bounds.size.height - top)];
    scroll.alwaysBounceVertical = YES;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scroll];

    /* ── 顶部个人卡 ── */
    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 6, cardW, 250)];
    hero.backgroundColor = M3High();
    hero.layer.cornerRadius = 22;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:hero];

    CGFloat av = 92;
    self.avatarPreview = [[UIImageView alloc] initWithFrame:CGRectMake((cardW - av) / 2.0, 22, av, av)];
    self.avatarPreview.backgroundColor = M3Surface();
    self.avatarPreview.layer.cornerRadius = av / 2.0;
    self.avatarPreview.layer.borderWidth = 3;
    self.avatarPreview.layer.borderColor = [UIColor whiteColor].CGColor;
    self.avatarPreview.clipsToBounds = YES;
    self.avatarPreview.contentMode = UIViewContentModeScaleAspectFill;
    self.avatarPreview.userInteractionEnabled = YES;
    [self.avatarPreview addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(pickAvatar)]];
    [hero addSubview:self.avatarPreview];

    UIView *badge = [[UIView alloc] initWithFrame:CGRectMake(CGRectGetMaxX(self.avatarPreview.frame) - 30,
                                                            CGRectGetMaxY(self.avatarPreview.frame) - 28,
                                                            30, 30)];
    badge.backgroundColor = M3Primary();
    badge.layer.cornerRadius = 15;
    badge.layer.borderWidth = 2;
    badge.layer.borderColor = M3High().CGColor;
    badge.userInteractionEnabled = YES;
    [badge addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(pickAvatar)]];
    UIImageView *cam = [[UIImageView alloc] initWithFrame:CGRectMake(8, 8, 14, 14)];
    cam.image = [LGIconImage(@"camera.fill", 14) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    cam.tintColor = [UIColor whiteColor];
    cam.contentMode = UIViewContentModeScaleAspectFit;
    [badge addSubview:cam];
    [hero addSubview:badge];

    CGFloat y = CGRectGetMaxY(self.avatarPreview.frame) + 14;
    self.heroNameLabel = LBL(CGRectMake(16, y, cardW - 32, 26),
                             @"", 19, UIFontWeightBold, M3OnSurface());
    self.heroNameLabel.textAlignment = NSTextAlignmentCenter;
    [hero addSubview:self.heroNameLabel];

    y += 30;
    self.uidChip = LBL(CGRectMake(0, y, 80, 20), @"", 11, UIFontWeightSemibold, M3Variant());
    self.uidChip.textAlignment = NSTextAlignmentCenter;
    self.uidChip.backgroundColor = M3Surface();
    self.uidChip.layer.cornerRadius = 10;
    self.uidChip.clipsToBounds = YES;
    [hero addSubview:self.uidChip];

    y += 26;
    self.heroSignLabel = LBL(CGRectMake(20, y, cardW - 40, 34),
                             @"", 12, UIFontWeightRegular, M3Variant());
    self.heroSignLabel.textAlignment = NSTextAlignmentCenter;
    self.heroSignLabel.numberOfLines = 2;
    [hero addSubview:self.heroSignLabel];

    self.avatarHintLabel = LBL(CGRectMake(20, y + 38, cardW - 40, 16),
                               @"", 11, UIFontWeightMedium, M3Primary());
    self.avatarHintLabel.textAlignment = NSTextAlignmentCenter;
    [hero addSubview:self.avatarHintLabel];

    /* ── 资料表单 ── */
    CGFloat formY = CGRectGetMaxY(hero.frame) + 12;
    UIView *form = [[UIView alloc] initWithFrame:CGRectMake(16, formY, cardW, 148)];
    form.backgroundColor = M3High();
    form.layer.cornerRadius = 20;
    form.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:form];

    UILabel *nameTitle = LBL(CGRectMake(18, 12, cardW - 36, 15), LGT(@"昵称"), 11, UIFontWeightRegular, M3Variant());
    [form addSubview:nameTitle];
    self.nameField = [self plainField:CGRectMake(18, 29, cardW - 56, 26) placeholder:LGT(@"起个名字")];
    [form addSubview:self.nameField];

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(18, 74, cardW - 36, 1)];
    line.backgroundColor = M3Variant();
    line.alpha = 0.22;
    [form addSubview:line];

    UILabel *signTitle = LBL(CGRectMake(18, 86, cardW - 36, 15), LGT(@"个性签名"), 11, UIFontWeightRegular, M3Variant());
    [form addSubview:signTitle];
    self.signField = [self plainField:CGRectMake(18, 103, cardW - 56, 26) placeholder:LGT(@"一句话介绍自己")];
    [form addSubview:self.signField];

    self.avatarField = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, 1, 1)];
    self.avatarField.hidden = YES;
    [self.view addSubview:self.avatarField];

    /* ── 保存 ── */
    UIButton *save = FILLED(CGRectMake(16, CGRectGetMaxY(form.frame) + 18, cardW, 50), LGT(@"保存修改"), self, @selector(saveTapped));
    save.titleLabel.font = LGStyledFont([UIFont systemFontOfSize:16 weight:UIFontWeightSemibold]);
    [scroll addSubview:save];

    UILabel *tip = LBL(CGRectMake(16, CGRectGetMaxY(save.frame) + 12, cardW, 18),
                       LGT(@"头像、昵称、签名会同步到已登录的设备"), 11, UIFontWeightRegular, M3Variant());
    tip.textAlignment = NSTextAlignmentCenter;
    [scroll addSubview:tip];

    scroll.contentSize = CGSizeMake(w, CGRectGetMaxY(tip.frame) + 30);

    /* ── 先用缓存把名字画出来，再拉网络核对 ── */
    NSDictionary *cached = LGCachedMeProfile();
    if ([cached isKindOfClass:[NSDictionary class]]) {
        [self renderName:STR(cached[@"name"]) sign:STR(cached[@"signature"]) uid:STR(cached[@"id"])];
        self.nameField.text = STR(cached[@"name"]);
        self.signField.text = STR(cached[@"signature"]);
    } else {
        NSDictionary *user = [LGSession user];
        [self renderName:STR(user[@"name"]) sign:STR(user[@"signature"]) uid:STR(user[@"id"])];
    }

    [self.nameField addTarget:self action:@selector(nameEdited) forControlEvents:UIControlEventEditingChanged];
    [self.signField addTarget:self action:@selector(signEdited) forControlEvents:UIControlEventEditingChanged];

    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", LGMeId()] completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (!row) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (!self_.nameField.text.length) { self_.nameField.text = STR(row[@"name"]); }
            self_.signField.text = STR(row[@"signature"]);
            self_.avatarField.text = STR(row[@"avatar"]);
            [self_ renderName:STR(row[@"name"]) sign:STR(row[@"signature"]) uid:STR(row[@"id"])];
            NSString *av = AbsoluteURL(STR(row[@"avatar"]));
            if (av.length) {
                __weak UIImageView *weakPreview = self_.avatarPreview;
                [LGMedia imageFor:av completion:^(UIImage *image) { if (image) { weakPreview.image = image; } }];
            }
        });
    }];
}

#pragma mark - 个人卡刷新

- (void)renderName:(NSString *)name sign:(NSString *)sign uid:(NSString *)uid {
    NSString *n = [(name ?: @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *s = [(sign ?: @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    self.heroNameLabel.text = n.length ? n : LGT(@"未设置昵称");
    self.heroSignLabel.text = s.length ? s : LGT(@"还没有个性签名");
    NSString *uidText = (uid.length ? uid : LGMeId()) ?: @"";
    self.uidChip.text = uidText.length ? [NSString stringWithFormat:@"UID %@", uidText] : @"UID —";
    CGFloat chipW = [self.uidChip sizeThatFits:CGSizeMake(200, 20)].width + 22;
    CGRect cf = self.uidChip.frame;
    cf.size.width = MAX(56, chipW);
    cf.origin.x = (self.view.bounds.size.width - 32 - cf.size.width) / 2.0 + 16;
    self.uidChip.frame = cf;
}

- (void)nameEdited {
    self.heroNameLabel.text = self.nameField.text.length ? self.nameField.text : LGT(@"未设置昵称");
}

- (void)signEdited {
    self.heroSignLabel.text = self.signField.text.length ? self.signField.text : LGT(@"还没有个性签名");
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)pickAvatar {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.avatarPreview.image = image;
        self_.avatarHintLabel.text = @"上传中 0%";
        LGUploadImageProgress(image, ^(double progress) {
            dispatch_async(dispatch_get_main_queue(), ^{ self_.avatarHintLabel.text = [NSString stringWithFormat:@"上传中 %d%%", (int)(progress * 100)]; });
        }, ^(NSString *url) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!url.length) {
                    self_.avatarHintLabel.text = LGT(@"上传失败，点头像重试");
                    LGToast(@"头像上传失败");
                    return;
                }
                self_.avatarField.text = url;
                self_.avatarHintLabel.text = LGT(@"头像已上传，记得保存");
                LGToast(@"头像上传成功，记得点保存");
            });
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = self.nameField.text ?: @"";
    body[@"signature"] = self.signField.text ?: @"";
    if (self.avatarField.text.length) { body[@"avatar"] = self.avatarField.text; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/profile" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            if (user) {
                [LGSession saveToken:[LGSession token] user:user];
                LGCacheMeProfile(user);
                /* 本地也改掉，返回我的页立刻能看到新签名，不用等再拉一次 */
                NSMutableDictionary *me = [[LGChatStore shared].people[STR(LGMeId())] mutableCopy] ?: [NSMutableDictionary dictionary];
                for (NSString *key in @[@"name", @"avatar", @"signature"]) {
                    if (STR(user[key]).length) { me[key] = user[key]; }
                }
                me[@"id"] = LGMeId() ?: @0;
                [LGChatStore shared].people[STR(LGMeId())] = me;
                [[LGChatStore shared] save];
                [[NSNotificationCenter defaultCenter] postNotificationName:LGMeProfileChangedNote object:user];
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
            }
            LGToast(@"已保存");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end
