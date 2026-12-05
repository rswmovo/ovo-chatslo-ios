#import "VaccHomeViewController.h"

@implementation VaccHomeViewController

- (instancetype)initWithUid:(NSInteger)uid {
    self = [super init];
    if (self) { _uid = uid; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    if (self.uid <= 0) { self.uid = [LGMeId() integerValue]; }
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, w, self.view.bounds.size.height)];
    self.scroll.alwaysBounceVertical = YES;
    [self.view addSubview:self.scroll];

    UIButton *back = BTN(CGRectMake(10, 52, 40, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    back.tintColor = [UIColor whiteColor];
    [self.view addSubview:back];

    UIImageView *cover = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, w, 220)];
    cover.backgroundColor = M3Primary();
    cover.contentMode = UIViewContentModeScaleAspectFill;
    cover.clipsToBounds = YES;
    cover.tag = 8001;
    [self.scroll addSubview:cover];

    UIView *scrim = [[UIView alloc] initWithFrame:CGRectMake(0, 96, w, 124)];
    scrim.userInteractionEnabled = NO;
    CAGradientLayer *sg = [CAGradientLayer layer];
    sg.frame = scrim.bounds;
    sg.colors = @[(id)[UIColor colorWithWhite:0 alpha:0].CGColor,
                  (id)[UIColor colorWithWhite:0 alpha:0.58].CGColor];
    sg.locations = @[@0.0, @1.0];
    [scrim.layer addSublayer:sg];
    [self.scroll addSubview:scrim];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(20, 150, 72, 72)];
    avatar.tag = 8002;
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 36;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [self.scroll addSubview:avatar];

    UILabel *name = LBL(CGRectMake(104, 154, w - 124, 26), @"加载中…", 20, UIFontWeightBold, [UIColor whiteColor]);
    name.tag = 8003;
    [self.scroll addSubview:name];
    UILabel *meta = LBL(CGRectMake(104, 182, w - 124, 20), @"", 12, UIFontWeightRegular, [UIColor whiteColor]);
    meta.tag = 8004;
    meta.alpha = 0.9;
    [self.scroll addSubview:meta];
    UILabel *bio = LBL(CGRectMake(20, 236, w - 40, 40), @"", 13, UIFontWeightRegular, M3Variant());
    bio.tag = 8005;
    bio.numberOfLines = 0;
    [self.scroll addSubview:bio];

    self.followButton = FILLED(CGRectMake(16, 292, 110, 40), @"关注", self, @selector(followTapped));
    [self.scroll addSubview:self.followButton];
    if (self.uid == [LGMeId() integerValue]) { self.followButton.hidden = YES; }

    BOOL isMinePage = (self.uid == [LGMeId() integerValue]);
    UIButton *menu = BTN(CGRectMake(w - 56, 46, 40, 38), @"", self, @selector(menuTapped));
    [menu setImage:LGIconImage(@"ellipsis", 20) forState:UIControlStateNormal];
    menu.tintColor = [UIColor whiteColor];
    menu.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.28];
    menu.layer.cornerRadius = 19;
    menu.layer.cornerCurve = kCACornerCurveContinuous;
    menu.hidden = !isMinePage;
    menu.tag = 8100;
    [self.view addSubview:menu];
    [self.view bringSubviewToFront:back];

    self.statusLabel = LBL(CGRectMake(20, 318, w - 40, 20), @"", 12, UIFontWeightRegular, M3Variant());
    self.statusLabel.tag = 8020;
    [self.scroll addSubview:self.statusLabel];

    [self.scroll addSubview:LBL(CGRectMake(20, 350, w - 40, 20), @"发布的视频", 15, UIFontWeightSemibold, M3OnSurface())];
    self.statusLabel.userInteractionEnabled = YES;
    [self.statusLabel addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(reloadTapped)]];
    [self loadProfile];
    [self loadVideos];
}

- (void)reloadTapped {
    self.statusLabel.text = @"正在重新加载…";
    [self loadProfile];
    [self loadVideos];
}

- (void)backTapped {
    UINavigationController *nav = self.navigationController;
    if (nav && nav.viewControllers.count > 1) {
        [nav popViewControllerAnimated:YES];
        return;
    }
    if (nav && nav.presentingViewController) {
        [nav dismissViewControllerAnimated:YES completion:nil];
        return;
    }
    if (self.presentingViewController) {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (void)openFavorites {
    VaccFavViewController *page = [[VaccFavViewController alloc] init];
    page.vaccName = STR(self.account[@"name"]);
    [self.navigationController pushViewController:page animated:YES];
}

- (void)openNotifications {
    VaccNotifViewController *page = [[VaccNotifViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)menuTapped {
    if (self.uid != [LGMeId() integerValue]) { return; }
    NSString *name = STR(self.account[@"name"]);
    if (!name.length) {
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"还没有视频号"
                                                                       message:@"先注册一个视频号名字，之后才能发布视频、换头像和背景。"
                                                                preferredStyle:UIAlertControllerStyleActionSheet];
        [sheet addAction:[UIAlertAction actionWithTitle:@"创建视频号" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self editTapped]; }]];
        [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:sheet animated:YES completion:nil];
        return;
    }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"视频号 · %@", name]
                                                                   message:@"名字注册后不可修改"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"更换背景图" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self pickImageForKind:@"bg"]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"更换头像" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self pickImageForKind:@"avatar"]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"编辑简介" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self editBio]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"删除视频" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) { [self deleteVideoMenu]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"我的收藏" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self openFavorites]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"通知" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self openNotifications]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)pickImageForKind:(NSString *)kind {
    self.pickerKind = kind;
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.image"];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)editBio {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"编辑简介" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"一句话介绍自己";
        field.text = STR(self.account[@"bio"]);
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *bio = alert.textFields.firstObject.text ?: @"";
        [LGAPI post:@"/vacc" body:@{@"bio": bio} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                if (error || [json[@"ok"] isEqual:@NO]) { LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"保存失败")); return; }
                LGToast(@"简介已保存");
                [self_ loadProfile];
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)loadProfile {
    __weak typeof(self) weakSelf = self;
    UILabel *loading = (UILabel *)[self.scroll viewWithTag:8020];
    if (!loading.text.length || [loading.text rangeOfString:@"失败"].location != NSNotFound) {
        loading.text = @"正在加载视频号主页…";
    }
    [LGAPI getRetry:[NSString stringWithFormat:@"/vacc_of?id=%ld", (long)self.uid] tries:2 completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                UILabel *status = (UILabel *)[self_.scroll viewWithTag:8020];
                NSString *reason = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"服务端返回异常");
                status.text = [NSString stringWithFormat:@"视频号资料加载失败：%@（点这里重试）", reason];
                return;
            }
            NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
            self_.account = account ?: @{};
            UILabel *statusChip = (UILabel *)[self_.scroll viewWithTag:8020];
            if (!account) { statusChip.text = @"还没有开通视频号，点右上角三点创建"; } else { statusChip.text = @""; }
            UILabel *name = (UILabel *)[self_.scroll viewWithTag:8003];
            UILabel *meta = (UILabel *)[self_.scroll viewWithTag:8004];
            UILabel *bio = (UILabel *)[self_.scroll viewWithTag:8005];
            UIImageView *avatar = (UIImageView *)[self_.scroll viewWithTag:8002];
            UIImageView *cover = (UIImageView *)[self_.scroll viewWithTag:8001];
            name.text = STR(account[@"name"]).length ? STR(account[@"name"]) : @"未开通视频号";
            bio.text = STR(account[@"bio"]);
            NSString *fans = STR(json[@"followers"]).length ? STR(json[@"followers"]) : @"0";
            NSString *follows = STR(json[@"following"]).length ? STR(json[@"following"]) : @"0";
            meta.text = [NSString stringWithFormat:@"粉丝 %@ · 关注 %@", fans, follows];
            NSString *avatarURL = AbsoluteURL(account[@"avatar"]);
            if (avatarURL.length) { [LGMedia imageFor:avatarURL completion:^(UIImage *img) { if (img) { avatar.image = img; } }]; }
            NSString *bg = AbsoluteURL(account[@"bg"]);
            if (bg.length) { [LGMedia imageFor:bg completion:^(UIImage *img) { if (img) { cover.image = img; } }]; }
            self_.followButton.selected = [json[@"isFollowing"] boolValue];
            [self_.followButton setTitle:[json[@"isFollowing"] boolValue] ? @"已关注" : @"关注" forState:UIControlStateNormal];
            self_.followButton.hidden = (self_.uid == [LGMeId() integerValue]) || !STR(account[@"name"]).length;
        });
    }];
}

- (void)loadVideos {
    __weak typeof(self) weakSelf = self;
    [LGAPI getRetry:[NSString stringWithFormat:@"/videos_of?id=%ld", (long)self.uid] tries:2 completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                UILabel *status = (UILabel *)[self_.scroll viewWithTag:8020];
                NSString *reason = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"服务端返回异常");
                status.text = [NSString stringWithFormat:@"作品加载失败：%@（点这里重试）", reason];
                return;
            }
            self_.videos = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
            if (!self_.videos.count) {
                UILabel *status = (UILabel *)[self_.scroll viewWithTag:8020];
                status.text = @"还没有发布视频";
            }
            [self_ renderVideos];
        });
    }];
}

- (void)renderVideos {
    CGFloat w = self.view.bounds.size.width;
    for (UIView *v in self.scroll.subviews) { if (v.tag == 8010) { [v removeFromSuperview]; } }
    CGFloat size = (w - 48) / 2;
    for (NSUInteger i = 0; i < self.videos.count; i++) {
        NSDictionary *m = self.videos[i];
        UIImageView *thumb = [[UIImageView alloc] initWithFrame:CGRectMake(16 + (i % 2) * (size + 8), 380 + (i / 2) * (size + 8), size, size)];
        thumb.tag = 8010;
        thumb.backgroundColor = M3High();
        thumb.contentMode = UIViewContentModeScaleAspectFill;
        thumb.clipsToBounds = YES;
        thumb.layer.cornerRadius = 14;
        thumb.layer.cornerCurve = kCACornerCurveContinuous;
        [self.scroll addSubview:thumb];
        id video = m[@"video"];
        NSString *videoURL = nil, *thumbURL = nil;
        if ([video isKindOfClass:[NSDictionary class]]) { videoURL = STR(video[@"url"]); thumbURL = STR(video[@"thumb"]); }
        else if ([video isKindOfClass:[NSString class]]) { videoURL = STR(video); }
        thumbURL = thumbURL.length ? thumbURL : STR(m[@"image"]);
        if (thumbURL.length) { [LGMedia imageFor:AbsoluteURL(thumbURL) completion:^(UIImage *img) { if (img) { thumb.image = img; } }]; }
        UILabel *label = LBL(CGRectMake(8, size - 28, size - 16, 20), STR(m[@"content"]).length ? STR(m[@"content"]) : @"视频", 11, UIFontWeightMedium, [UIColor whiteColor]);
        label.tag = 8010;
        [thumb addSubview:label];
        thumb.userInteractionEnabled = YES;
        thumb.tag = 8010;
        UIButton *hit = [UIButton buttonWithType:UIButtonTypeCustom];
        hit.frame = thumb.bounds;
        objc_setAssociatedObject(hit, @selector(momentTapped:), videoURL, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(hit, @selector(configureMoment:), m, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [hit addTarget:self action:@selector(momentTapped:) forControlEvents:UIControlEventTouchUpInside];
        hit.accessibilityIdentifier = @"momentHit";
        [thumb addSubview:hit];
    }
    self.scroll.contentSize = CGSizeMake(w, 380 + ((self.videos.count + 1) / 2) * (size + 8) + 240);
}

- (void)deleteVideoMenu {
    if (!self.videos.count) { LGToast(@"你还没有发布视频"); return; }
    UIAlertController *list = [UIAlertController alertControllerWithTitle:@"选择要删除的视频" message:@"删除后不可恢复" preferredStyle:UIAlertControllerStyleActionSheet];
    NSInteger limit = MIN((NSInteger)self.videos.count, 12);
    for (NSInteger i = 0; i < limit; i++) {
        NSDictionary *m = self.videos[i];
        NSString *title = STR(m[@"content"]);
        if (!title.length) { title = [NSString stringWithFormat:@"视频 #%d", (int)(i + 1)]; }
        [list addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [self confirmDeleteVideo:m];
        }]];
    }
    [list addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:list animated:YES completion:nil];
}

- (void)confirmDeleteVideo:(NSDictionary *)moment {
    NSInteger mid = [moment[@"id"] integerValue];
    if (mid <= 0) { return; }
    UIAlertController *confirm = [UIAlertController alertControllerWithTitle:@"确定删除这条视频？" message:@"删除后评论、点赞都会一起消失，无法恢复。" preferredStyle:UIAlertControllerStyleAlert];
    [confirm addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [confirm addAction:[UIAlertAction actionWithTitle:@"删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        __weak typeof(self) weakSelf = self;
        [LGAPI post:@"/moment_delete" body:@{@"id": @(mid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"删除失败，稍后再试"); return; }
                NSMutableArray *keep = [NSMutableArray array];
                for (NSDictionary *m in self_.videos) { if ([m[@"id"] integerValue] != mid) { [keep addObject:m]; } }
                self_.videos = keep;
                [self_ renderVideos];
                UILabel *status = (UILabel *)[self_.scroll viewWithTag:8020];
                status.text = self_.videos.count ? @"" : @"还没有发布视频";
                LGToast(@"已删除");
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFeedRefresh" object:nil];
            });
        }];
    }]];
    [self presentViewController:confirm animated:YES completion:nil];
}

- (void)momentTapped:(UIButton *)sender {
    NSString *url = objc_getAssociatedObject(sender, @selector(momentTapped:));
    if (!url.length) { LGToast(@"这条动态没有视频"); return; }
    NSDictionary *moment = objc_getAssociatedObject(sender, @selector(configureMoment:));
    MomentPlayerViewController *page = [[MomentPlayerViewController alloc] init];
    page.videoURLString = url;
    page.moment = moment;
    page.vaccName = STR(self.account[@"name"]);
    __weak typeof(self) weakSelf = self;
    page.onChanged = ^{ [weakSelf loadProfile]; [weakSelf loadVideos]; };
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)uploadTapped {
    self.pickerKind = @"video";
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSString *kind = self.pickerKind ?: @"";
    if ([kind isEqualToString:@"avatar"] || [kind isEqualToString:@"bg"]) {
        UIImage *image = info[UIImagePickerControllerOriginalImage];
        if (!image) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
        UILabel *statusChip = (UILabel *)[self.scroll viewWithTag:8020];
        statusChip.text = [kind isEqualToString:@"avatar"] ? @"头像上传中…" : @"背景上传中…";
        self.pickerKind = nil;
        __weak typeof(self) weakSelf = self;
        [picker dismissViewControllerAnimated:YES completion:^{
            LGUploadImageProgress(image, ^(double progress) {
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                UILabel *chip = (UILabel *)[self_.scroll viewWithTag:8020];
                chip.text = [NSString stringWithFormat:@"上传中 %.0f%%", progress * 100];
            }, ^(NSString *url) {
                typeof(self) self_ = weakSelf;
                if (!self_ || !url.length) { LGToast(@"上传失败，请重试"); return; }
                NSDictionary *body = [kind isEqualToString:@"avatar"] ? @{@"avatar": url} : @{@"bg": url};
                [LGAPI post:@"/vacc" body:body completion:^(NSDictionary *json, NSError *error) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        typeof(self) self_2 = weakSelf;
                        if (!self_2) { return; }
                        if (error || [json[@"ok"] isEqual:@NO]) { LGToast(error ? error.localizedDescription : @"保存失败"); return; }
                        UILabel *chip = (UILabel *)[self_2.scroll viewWithTag:8020];
                        chip.text = @"已保存";
                        [self_2 loadProfile];
                    });
                }];
            });
        }];
        return;
    }
    self.pickerKind = nil;
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    if (!videoURL) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
    UILabel *status = (UILabel *)[self.scroll viewWithTag:8020];
    status.text = @"视频上传中…";
    __weak typeof(self) weakSelf = self;
    NSData *data = [NSData dataWithContentsOfURL:videoURL];
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadFile(data, @"video.mp4", @"video/mp4", ^(NSString *url) {
            typeof(self) self_ = weakSelf;
            if (!self_ || !url.length) { status.text = @"视频上传失败，请重试"; return; }
            status.text = @"正在发布…";
            [LGAPI post:@"/moments" body:@{@"content": @"", @"visibility": @"public", @"video": @{@"url": url}}
              completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_2 = weakSelf;
                    if (!self_2) { return; }
                    UILabel *chip = (UILabel *)[self_2.scroll viewWithTag:8020];
                    if (error || [json[@"ok"] isEqual:@NO]) {
                        chip.text = error ? error.localizedDescription : STR(json[@"error"]);
                        return;
                    }
                    chip.text = @"已发布";
                    [self_2 loadVideos];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)followTapped {
    if (!STR(self.account[@"name"]).length) { LGToast(@"对方还没开通视频号"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/vfollow" body:@{@"to": @(self.uid)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            BOOL following = [json[@"following"] boolValue];
            LGSetFollowOverride(self_.uid, following);
            self_.followButton.selected = following;
            [self_.followButton setTitle:following ? @"已关注" : @"关注" forState:UIControlStateNormal];
            [self_ loadProfile];
        });
    }];
}

- (void)editTapped {
    VaccViewController *edit = [[VaccViewController alloc] init];
    edit.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    edit.onDone = ^{ [weakSelf loadProfile]; };
    [self presentViewController:edit animated:YES completion:nil];
}

@end
