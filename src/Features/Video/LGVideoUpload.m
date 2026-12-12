#import "LGUmbrella.h"

#pragma mark - 视频投稿页


@implementation VideoComposeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    UIButton *close = BTN(CGRectMake(10, 52, 44, 36), @"✕", self, @selector(closeTapped));
    close.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightSemibold];
    [close setTitleColor:M3Primary() forState:UIControlStateNormal];
    [self.view addSubview:close];
    [self.view addSubview:LBL(CGRectMake(58, 54, w - 80, 30), @"投稿视频", 18, UIFontWeightBold, M3OnSurface())];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 96, w, h - 96 - 96)];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    [self.view addSubview:scroll];

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 10, w - 32, 94)];
    hero.backgroundColor = M3PrimaryContainer();
    hero.layer.cornerRadius = 24;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:hero];
    [hero addSubview:LBL(CGRectMake(18, 16, w - 70, 26), @"发布一条视频", 20, UIFontWeightBold, M3OnSurface())];
    NSString *name = self.vaccName.length ? self.vaccName : @"我的";
    UILabel *sub = LBL(CGRectMake(18, 46, w - 70, 32), [NSString stringWithFormat:@"投稿到「%@」视频号\n视频会出现在推荐流里", name], 11, UIFontWeightRegular, M3Variant());
    sub.numberOfLines = 2;
    [hero addSubview:sub];

    UIView *videoCard = [[UIView alloc] initWithFrame:CGRectMake(16, 118, w - 32, 220)];
    videoCard.backgroundColor = [UIColor blackColor];
    videoCard.layer.cornerRadius = 24;
    videoCard.layer.cornerCurve = kCACornerCurveContinuous;
    videoCard.clipsToBounds = YES;
    [scroll addSubview:videoCard];
    self.preview = [[UIImageView alloc] initWithFrame:videoCard.bounds];
    self.preview.contentMode = UIViewContentModeScaleAspectFill;
    self.preview.clipsToBounds = YES;
    [videoCard addSubview:self.preview];
    self.playIcon = [[UIImageView alloc] initWithFrame:CGRectMake((w - 64) / 2, 84, 64, 64)];
    self.playIcon.image = [UIImage systemImageNamed:@"play.circle.fill"];
    self.playIcon.tintColor = [UIColor colorWithWhite:1 alpha:0.92];
    [videoCard addSubview:self.playIcon];
    self.previewHint = LBL(CGRectMake(20, 156, w - 72, 22), @"点击选择视频", 14, UIFontWeightSemibold, [UIColor whiteColor]);
    self.previewHint.textAlignment = NSTextAlignmentCenter;
    [videoCard addSubview:self.previewHint];
    [videoCard addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(chooseVideo)]];

    UIView *captionCard = [[UIView alloc] initWithFrame:CGRectMake(16, 352, w - 32, 184)];
    captionCard.backgroundColor = M3Container();
    captionCard.layer.cornerRadius = 24;
    captionCard.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:captionCard];
    [captionCard addSubview:LBL(CGRectMake(18, 16, w - 70, 20), @"视频简介", 15, UIFontWeightSemibold, M3OnSurface())];
    [captionCard addSubview:LBL(CGRectMake(18, 40, w - 70, 18), @"简介里写 #标签，发布后标签会变蓝", 11, UIFontWeightRegular, M3Variant())];
    self.captionView = [[UITextView alloc] initWithFrame:CGRectMake(16, 64, w - 64, 94)];
    self.captionView.backgroundColor = M3High();
    self.captionView.textColor = M3OnSurface();
    self.captionView.font = [UIFont systemFontOfSize:14];
    self.captionView.layer.cornerRadius = 16;
    self.captionView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    self.captionView.delegate = self;
    [captionCard addSubview:self.captionView];
    self.placeholder = LBL(CGRectMake(30, 76, w - 92, 20), @"例如：今天的日落 #旅行 #日常", 13, UIFontWeightRegular, M3Variant());
    [captionCard addSubview:self.placeholder];
    self.countLabel = LBL(CGRectMake(w - 100, 164, 66, 16), @"0 / 200", 10, UIFontWeightMedium, M3Variant());
    self.countLabel.textAlignment = NSTextAlignmentRight;
    [captionCard addSubview:self.countLabel];

    UIView *visCard = [[UIView alloc] initWithFrame:CGRectMake(16, 548, w - 32, 68)];
    visCard.backgroundColor = M3Container();
    visCard.layer.cornerRadius = 24;
    visCard.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:visCard];
    [visCard addSubview:LBL(CGRectMake(18, 12, 100, 40), @"谁可以看", 14, UIFontWeightSemibold, M3OnSurface())];
    self.visibility = [[UISegmentedControl alloc] initWithItems:@[@"公开", @"仅好友"]];
    self.visibility.frame = CGRectMake(120, 14, w - 168, 38);
    self.visibility.selectedSegmentIndex = 0;
    self.visibility.selectedSegmentTintColor = M3Primary();
    [self.visibility setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor whiteColor]} forState:UIControlStateSelected];
    [visCard addSubview:self.visibility];

    self.statusLabel = LBL(CGRectMake(18, 626, w - 36, 20), @"", 12, UIFontWeightRegular, M3Variant());
    [scroll addSubview:self.statusLabel];
    scroll.contentSize = CGSizeMake(w, 664);

    self.publishButton = FILLED(CGRectMake(16, h - 86, w - 32, 52), @"发布视频", self, @selector(publishTapped));
    [self.view addSubview:self.publishButton];

    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.keeper = [LGKeyboardKeeper keep:self.publishButton gap:12];
    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    bar.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
                  [[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(dismissKeyboard)]];
    [bar sizeToFit];
    self.captionView.inputAccessoryView = bar;
}

- (void)dismissKeyboard { [self.view endEditing:YES]; }

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)chooseVideo {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)textViewDidChange:(UITextView *)textView {
    self.placeholder.hidden = textView.text.length > 0;
    NSUInteger count = textView.text.length;
    self.countLabel.text = [NSString stringWithFormat:@"%lu / 200", (unsigned long)count];
    self.countLabel.textColor = count > 200 ? [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1] : M3Variant();
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSURL *url = info[UIImagePickerControllerMediaURL];
    if (!url) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
    NSData *data = [NSData dataWithContentsOfURL:url];
    [picker dismissViewControllerAnimated:YES completion:^{
        self.videoData = data;
        self.previewHint.text = @"已选择视频 · 点击更换";
        self.preview.image = nil;
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
            AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
            gen.appliesPreferredTrackTransform = YES;
            NSError *err = nil;
            CGImageRef cg = [gen copyCGImageAtTime:kCMTimeZero actualTime:nil error:&err];
            UIImage *thumb = cg ? [UIImage imageWithCGImage:cg] : nil;
            if (cg) { CGImageRelease(cg); }
            double duration = CMTimeGetSeconds(asset.duration);
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                self_.preview.image = thumb;
                self_.videoDuration = duration > 0 ? duration : 0;
                self_.previewHint.text = [NSString stringWithFormat:@"已选择视频 · %.0f 秒 · 点击更换", duration > 0 ? duration : 0];
                self_.statusLabel.text = [NSString stringWithFormat:@"视频大小 %.1f MB", data.length / 1048576.0];
            });
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)publishTapped {
    if (!self.videoData.length) { self.statusLabel.text = @"先选择一个视频"; return; }
    NSString *caption = self.captionView.text ?: @"";
    self.publishButton.enabled = NO;
    self.statusLabel.text = @"上传中…";
    LGUploadHUD *hud = [LGUploadHUD showInView:self.view totalBytes:self.videoData.length];
    __weak typeof(self) weakSelf = self;
    LGUploadFileProgress(self.videoData, @"video.mp4", @"video/mp4", ^(double value) {
        [hud updateProgress:value];
    }, ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!url.length) {
            [hud finishSuccess:NO message:@"视频上传失败，请检查网络"];
            self_.publishButton.enabled = YES;
            self_.statusLabel.text = @"视频上传失败";
            return;
        }
        [hud finishSuccess:YES message:@"视频已上传，正在发布"];
        self_.statusLabel.text = @"正在发布…";
        NSDictionary *video = @{@"url": url};
        NSString *vis = self_.visibility.selectedSegmentIndex == 0 ? @"public" : @"friends";
        NSString *clientId = [[NSUUID UUID] UUIDString];
        [LGAPI post:@"/moments" body:@{@"content": caption, @"visibility": vis, @"video": video, @"vdur": @(self_.videoDuration), @"client_id": clientId}
          completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_2 = weakSelf;
                if (!self_2) { return; }
                if (error || [json[@"ok"] isEqual:@NO]) {
                    self_2.publishButton.enabled = YES;
                    self_2.statusLabel.text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发布失败");
                    return;
                }
                self_2.statusLabel.text = @"已发布";
                if (self_2.onPublished) { self_2.onPublished(); }
                [self_2 dismissViewControllerAnimated:YES completion:nil];
            });
        }];
    });
}

@end


/* ===== 投币面板：1~10 枚，硬币来自每日签到 ===== */

@implementation LGCoinSheet

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.tiles = [NSMutableArray array];
    self.picked = 0;

    UIView *dim = [[UIView alloc] initWithFrame:self.view.bounds];
    dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.34];
    dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:dim];
    [dim addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeTapped)]];

    CGFloat w = MIN(self.view.bounds.size.width - 52, 344);
    CGFloat h = 372;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((self.view.bounds.size.width - w) / 2,
                                                          (self.view.bounds.size.height - h) / 2, w, h)];
    card.backgroundColor = M3Surface();
    card.layer.cornerRadius = 26;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];

    [card addSubview:LBL(CGRectMake(20, 18, w - 120, 24), @"投币支持", 17, UIFontWeightBold, M3OnSurface())];
    UILabel *bal = LBL(CGRectMake(w - 132, 20, 112, 20),
                       @"硬币 …", 12, UIFontWeightRegular, M3Variant());
    bal.textAlignment = NSTextAlignmentRight;
    [card addSubview:bal];
    self.balanceLabel = bal;

    /* 舞台：左金币，右箱子 */
    UIView *coinWell = [[UIView alloc] initWithFrame:CGRectMake(26, 74, 92, 92)];
    coinWell.backgroundColor = [UIColor colorWithRed:1.0 green:0.96 blue:0.86 alpha:1.0];
    coinWell.layer.cornerRadius = 46;
    [card addSubview:coinWell];
    self.coinWell = coinWell;

    UILabel *coin = LBL(CGRectMake(0, 0, 92, 92), @"🪙", 44, UIFontWeightRegular, M3OnSurface());
    coin.textAlignment = NSTextAlignmentCenter;
    coin.tag = 7711;
    [coinWell addSubview:coin];
    [coinWell addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dropCoin)]];

    UILabel *box = LBL(CGRectMake(w - 118, 74, 92, 92), @"📦", 52, UIFontWeightRegular, M3OnSurface());
    box.textAlignment = NSTextAlignmentCenter;
    [card addSubview:box];
    self.boxLabel = box;

    self.countLabel = LBL(CGRectMake(20, 176, w - 40, 24), @"已投 0 个硬币", 15, UIFontWeightSemibold, M3OnSurface());
    self.countLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:self.countLabel];

    self.hintLabel = LBL(CGRectMake(20, 202, w - 40, 20), @"点金币，投一枚", 11, UIFontWeightRegular, M3Variant());
    self.hintLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:self.hintLabel];

    CGFloat bY = h - 66;
    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.frame = CGRectMake(20, bY, 88, 44);
    cancel.backgroundColor = M3High();
    cancel.layer.cornerRadius = 22;
    cancel.layer.cornerCurve = kCACornerCurveContinuous;
    cancel.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    [cancel setTitleColor:M3Variant() forState:UIControlStateNormal];
    [cancel addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:cancel];

    self.confirm = [UIButton buttonWithType:UIButtonTypeSystem];
    self.confirm.frame = CGRectMake(118, bY, w - 138, 44);
    self.confirm.backgroundColor = M3Primary();
    self.confirm.layer.cornerRadius = 22;
    self.confirm.layer.cornerCurve = kCACornerCurveContinuous;
    self.confirm.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [self.confirm setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.confirm addTarget:self action:@selector(confirmTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:self.confirm];

    [self refreshTiles];
}

- (void)applyBalanceInfo:(NSArray *)info {
    NSInteger balance = [info.firstObject integerValue];
    BOOL inf = info.count > 1 ? [info[1] boolValue] : NO;
    [self applyBalance:balance infinite:inf];
}

- (void)applyBalance:(NSInteger)balance infinite:(BOOL)infinite {
    self.balance = balance;
    self.infinite = infinite;
    self.balanceLabel.text = infinite ? @"硬币 ∞" : [NSString stringWithFormat:@"硬币 %ld", (long)balance];
    [self refreshTiles];
}

- (NSInteger)limit {
    return self.infinite ? 10 : MAX(0, MIN(10, self.balance));
}

- (void)refreshTiles {
    self.countLabel.text = [NSString stringWithFormat:@"已投 %ld 个硬币", (long)self.picked];
    [self.confirm setTitle:(self.picked > 0 ? [NSString stringWithFormat:@"确认投币 %ld 枚", (long)self.picked] : @"确认投币")
                  forState:UIControlStateNormal];
    self.confirm.alpha = self.picked > 0 ? 1.0 : 0.45;
}

- (void)dropCoin {
    NSInteger limit = [self limit];
    if (limit <= 0) { LGToast(@"还没有硬币，每天签到可以领 1 枚"); return; }
    if (self.picked >= 10) { LGToast(@"一次最多投 10 枚"); return; }
    if (self.picked >= limit) { LGToast(@"硬币不够，明天签到再来"); return; }

    self.picked += 1;
    UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [gen prepare];
    [gen impactOccurred];
    self.hintLabel.text = self.picked >= 10 ? @"已投满 10 枚" : @"再来一枚";
    [self refreshTiles];
    [self flyCoin];
}

- (void)flyCoin {
    UILabel *box = self.boxLabel;
    UIView *well = self.coinWell;
    UILabel *flying = LBL(CGRectMake(0, 0, 30, 30), @"🪙", 22, UIFontWeightRegular, M3OnSurface());
    flying.textAlignment = NSTextAlignmentCenter;
    flying.center = CGPointMake(well.frame.origin.x + well.frame.size.width / 2,
                                well.frame.origin.y + well.frame.size.height / 2);
    [self.confirm.superview addSubview:flying];

    CGPoint target = CGPointMake(box.center.x, box.center.y);
    flying.tag = 7712;
    [UIView animateWithDuration:0.42 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        flying.center = target;
        flying.transform = CGAffineTransformMakeScale(0.45, 0.45);
        flying.alpha = 0.15;
    } completion:^(BOOL finished) {
        [flying removeFromSuperview];
        [UIView animateWithDuration:0.12 animations:^{
            box.transform = CGAffineTransformMakeScale(1.14, 1.14);
        } completion:^(BOOL done) {
            [UIView animateWithDuration:0.2 delay:0 usingSpringWithDamping:0.5 initialSpringVelocity:0.6
                                options:UIViewAnimationOptionCurveEaseOut animations:^{
                box.transform = CGAffineTransformIdentity;
            } completion:nil];
        }];
    }];
}

- (void)confirmTapped {
    if (self.picked <= 0) { LGToast(@"先点金币投一枚"); return; }
    self.confirm.enabled = NO;
    [self.confirm setTitle:@"投币中…" forState:UIControlStateNormal];
    self.hintLabel.text = @"正在提交…";
    self.hintLabel.textColor = M3Variant();

    NSInteger n = self.picked;
    __block BOOL animDone = NO, resultDone = NO, success = NO, settled = NO;
    __block NSInteger totalV = 0, leftV = 0;
    __block NSString *failMessage = nil;

    __weak typeof(self) weakSelf = self;
    void (^finish)(void) = ^{
        typeof(self) self_ = weakSelf;
        if (!self_ || settled) { return; }
        if (!animDone || !resultDone) { return; }
        settled = YES;
        if (success) {
            self_.hintLabel.text = @"投币成功";
            self_.hintLabel.textColor = M3Primary();
            LGToast([NSString stringWithFormat:@"投币成功，已投 %ld 枚", (long)n]);
            if (self_.onDone) { self_.onDone(totalV, leftV); }
        } else {
            LGToast(failMessage.length ? failMessage : @"投币失败，硬币没有扣除");
        }
        [self_ dismissViewControllerAnimated:NO completion:nil];
    };

    self.onAnimationDone = ^{
        animDone = YES;
        dispatch_async(dispatch_get_main_queue(), ^{ finish(); });
    };
    [self playSuccessAnimation];

    // 超时兜底：接口迟迟不回也要给结果
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (resultDone) { return; }
        resultDone = YES;
        failMessage = @"网络慢，投币结果未知，稍后可在视频上再看硬币数";
        finish();
    });

    [LGAPI post:@"/coin_tip" body:@{@"moment_id": self.momentId ?: @"", @"count": @(n)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (resultDone) { return; }
            resultDone = YES;
            if (error || [json[@"ok"] isEqual:@NO]) {
                failMessage = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"投币失败");
            } else {
                success = YES;
                totalV = [json[@"total"] integerValue];
                leftV = [json[@"coins"] integerValue];
            }
            finish();
        });
    }];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}


/* 投币成功：硬币原地淡出、头像淡入，箱子飞进头像，左上角冒 😍，最后整块慢慢消散 */
- (void)playSuccessAnimation {
    UIView *card = self.coinWell.superview;
    if (!card) { return; }
    UIView *well = self.coinWell;
    UIView *box = self.boxLabel;
    UILabel *coin = (UILabel *)[well viewWithTag:7711];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:well.bounds];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = well.bounds.size.width / 2;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.alpha = 0;
    avatar.transform = CGAffineTransformMakeScale(0.85, 0.85);
    [well addSubview:avatar];

    NSString *avatarURL = STR(self.hostAvatarURL);
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            dispatch_async(dispatch_get_main_queue(), ^{ if (image) { avatar.image = image; } });
        }];
    }

    [UIView animateWithDuration:0.22 animations:^{
        coin.alpha = 0;
        coin.transform = CGAffineTransformMakeScale(0.7, 0.7);
    }];
    [UIView animateWithDuration:0.26 delay:0.12 options:UIViewAnimationOptionCurveEaseOut animations:^{
        avatar.alpha = 1;
        avatar.transform = CGAffineTransformIdentity;
    } completion:nil];

    CGPoint boxCenter = [box.superview convertPoint:box.center fromView:box.superview];
    CGPoint wellCenter = [well.superview convertPoint:well.center fromView:well.superview];
    UILabel *pack = LBL(CGRectMake(0, 0, 42, 42), @"📦", 24, UIFontWeightRegular, M3OnSurface());
    pack.textAlignment = NSTextAlignmentCenter;
    pack.center = boxCenter;
    [card addSubview:pack];

    [UIView animateWithDuration:0.46 delay:0.2 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        pack.center = wellCenter;
        pack.transform = CGAffineTransformMakeScale(0.45, 0.45);
        pack.alpha = 0.25;
    } completion:^(BOOL finished) {
        [pack removeFromSuperview];

        UILabel *like = LBL(CGRectMake(well.frame.origin.x - 4, well.frame.origin.y - 10, 26, 26), @"😍", 14, UIFontWeightRegular, M3OnSurface());
        like.textAlignment = NSTextAlignmentCenter;
        like.alpha = 0;
        like.transform = CGAffineTransformMakeScale(0.4, 0.4);
        [card addSubview:like];
        [UIView animateWithDuration:0.24 delay:0 usingSpringWithDamping:0.5 initialSpringVelocity:0.6
                            options:UIViewAnimationOptionCurveEaseOut animations:^{
            like.alpha = 1;
            like.transform = CGAffineTransformIdentity;
        } completion:nil];

        self.hintLabel.text = @"投币成功";
        self.hintLabel.textColor = M3Primary();

        [UIView animateWithDuration:0.55 delay:0.35 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            self.view.alpha = 0.55;
        } completion:^(BOOL done) {
            if (self.onAnimationDone) { self.onAnimationDone(); }
        }];
    }];
}

@end


@implementation MomentPlayerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.player = [AVPlayer playerWithPlayerItem:nil];
    AVPlayerLayer *layer = [AVPlayerLayer playerLayerWithPlayer:self.player];
    layer.frame = self.view.bounds;
    layer.videoGravity = AVLayerVideoGravityResizeAspect;
    [self.view.layer addSublayer:layer];

    UIButton *close = BTN(CGRectMake(14, 50, 48, 34), @"关闭", self, @selector(closeTapped));
    [close setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.view addSubview:close];
    UIButton *save = BTN(CGRectMake(self.view.bounds.size.width - 110, 50, 96, 34), @"保存相册", self, @selector(saveTapped));
    [save setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    save.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:save];

    UIButton *publish = BTN(CGRectMake(self.view.bounds.size.width - 154, 46, 38, 38), @"", self, @selector(publishTapped));
    [publish setImage:LGIconImage(@"plus", 20) forState:UIControlStateNormal];
    publish.tintColor = [UIColor whiteColor];
    publish.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.16];
    publish.layer.cornerRadius = 19;
    publish.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:publish];

    CGFloat ph = self.view.bounds.size.height;
    self.likeButton = BTN(CGRectMake(self.view.bounds.size.width - 62, ph - 118, 44, 44), @"", self, @selector(likeTapped));
    [self.likeButton setImage:[UIImage systemImageNamed:@"heart"] forState:UIControlStateNormal];
    self.likeButton.tintColor = [UIColor whiteColor];
    [self.view addSubview:self.likeButton];
    self.likeCountLabel = LBL(CGRectMake(self.view.bounds.size.width - 100, ph - 72, 78, 20), @"", 12, UIFontWeightMedium, [UIColor whiteColor]);
    self.likeCountLabel.textAlignment = NSTextAlignmentCenter;
    self.likeCountLabel.tag = 9501;
    [self.view addSubview:self.likeCountLabel];
    [self updateLikeUI];

    /* 点赞左边：投币 */
    self.coinButton = BTN(CGRectMake(self.view.bounds.size.width - 114, ph - 118, 44, 44), @"", self, @selector(coinTapped));
    [self.coinButton setImage:[UIImage systemImageNamed:@"bitcoinsign.circle"] forState:UIControlStateNormal];
    self.coinButton.tintColor = [UIColor colorWithRed:0.95 green:0.72 blue:0.29 alpha:1.0];
    [self.view addSubview:self.coinButton];
    self.coinCountLabel = LBL(CGRectMake(self.view.bounds.size.width - 152, ph - 72, 78, 20), @"", 12, UIFontWeightMedium, [UIColor colorWithRed:0.95 green:0.72 blue:0.29 alpha:1.0]);
    self.coinCountLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.coinCountLabel];
    [self updateCoinUI];

    self.status = LBL(CGRectMake(24, self.view.bounds.size.height / 2 - 10, self.view.bounds.size.width - 48, 22),
                      @"正在下载视频…", 14, UIFontWeightRegular, [UIColor whiteColor]);
    self.status.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.status];
    [self download];
}

- (void)download {
    if (!self.videoURLString.length) { self.status.text = @"这条动态没有视频"; return; }
    __weak typeof(self) weakSelf = self;
    [LGMedia videoFor:self.videoURLString progress:^(double value) {
        weakSelf.status.text = [NSString stringWithFormat:@"下载中 %.0f%%", value * 100];
    } completion:^(NSString *path, NSString *errorText) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!path.length) {
            self_.status.text = [NSString stringWithFormat:@"下载失败：%@", errorText.length ? errorText : @"未知错误"];
            return;
        }
        self_.localPath = path;
        self_.status.text = @"";
        AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL fileURLWithPath:path]];
        [self_.player replaceCurrentItemWithPlayerItem:item];
        [self_.player play];
    }];
}

- (void)updateLikeUI {
    NSArray *likes = [self.moment[@"likes"] isKindOfClass:[NSArray class]] ? self.moment[@"likes"] : @[];
    NSInteger count = likes.count;
    NSString *me = LGMeId();
    self.liked = NO;
    for (id who in likes) {
        if ([STR(who) isEqualToString:me]) { self.liked = YES; break; }
    }
    UIImage *icon = [UIImage systemImageNamed:(self.liked ? @"heart.fill" : @"heart")];
    [self.likeButton setImage:icon forState:UIControlStateNormal];
    self.likeButton.tintColor = self.liked ? [UIColor colorWithRed:1.0 green:0.18 blue:0.33 alpha:1.0] : [UIColor whiteColor];
    self.likeCountLabel.text = [NSString stringWithFormat:@"%ld", (long)count];
}

- (void)likeTapped {
    NSDictionary *moment = self.moment;
    NSString *mid = STR(moment[@"id"]);
    if (!mid.length) { LGToast(@"这条视频不能点赞"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/like" body:@{@"moment_id": mid} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(error ? error.localizedDescription : @"点赞失败"); return; }
            BOOL liked = [json[@"liked"] boolValue];
            NSInteger count = [json[@"likes"] integerValue];
            self_.liked = liked;
            [self_.likeButton setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
            self_.likeButton.tintColor = liked ? [UIColor colorWithRed:1.0 green:0.18 blue:0.33 alpha:1.0] : [UIColor whiteColor];
            self_.likeCountLabel.text = [NSString stringWithFormat:@"%ld", (long)count];
            if (self_.onChanged) { self_.onChanged(); }
        });
    }];
}

- (void)updateCoinUI {
    NSInteger total = [self.moment[@"coins"] integerValue];
    self.coinCountLabel.text = total > 0 ? [NSString stringWithFormat:@"%ld", (long)total] : @"投币";
}

- (void)coinTapped {
    NSString *mid = STR(self.moment[@"id"]);
    if (!mid.length) { LGToast(@"这条视频不能投币"); return; }
    __weak typeof(self) weakSelf = self;
    LGCoinSheet *sheet = [[LGCoinSheet alloc] init];
    sheet.momentId = mid;
    sheet.hostAvatarURL = LGHostAvatarURL(self.moment);
    sheet.modalPresentationStyle = UIModalPresentationOverFullScreen;
    sheet.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    sheet.onDone = ^(NSInteger total, NSInteger left) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSMutableDictionary *m = [self_.moment mutableCopy];
        m[@"coins"] = @(total);
        self_.moment = m;
        [self_ updateCoinUI];
        if (left >= 0) { LGCoinsSet(left, LGCoinsInfiniteFlag); }
        if (self_.onChanged) { self_.onChanged(); }
    };
    [self presentViewController:sheet animated:YES completion:nil];
    [LGAPI get:@"/coin_my" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || !json) { return; }
            BOOL inf = [json[@"infinite"] boolValue] || [LGMeId() integerValue] == 1;
            [sheet applyBalance:[json[@"coins"] integerValue] infinite:inf];
        });
    }];
}

- (void)publishTapped {
    VideoComposeViewController *page = [[VideoComposeViewController alloc] init];
    page.vaccName = self.vaccName;
    page.onPublished = self.onChanged;
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    if (!videoURL) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
    NSData *data = [NSData dataWithContentsOfURL:videoURL];
    [picker dismissViewControllerAnimated:YES completion:^{
        self.status.text = @"视频上传中…";
        __weak typeof(self) weakSelf = self;
        LGUploadHUD *hud = [LGUploadHUD showInView:self.view totalBytes:data.length];
        LGUploadFileProgress(data, @"video.mp4", @"video/mp4", ^(double value) {
            [hud updateProgress:value];
        }, ^(NSString *url) {
            typeof(self) self_ = weakSelf;
            if (!self_ || !url.length) {
                [hud finishSuccess:NO message:@"视频上传失败，请检查网络"];
                self_.status.text = @"视频上传失败";
                return;
            }
            [hud finishSuccess:YES message:@"视频已上传，正在发布"];
            self_.status.text = @"正在发布…";
            NSDictionary *video = @{@"url": url};
            NSString *clientId = self.pendingClientId.length ? self.pendingClientId : [[NSUUID UUID] UUIDString];
            self.pendingClientId = clientId;
            [LGAPI post:@"/moments" body:@{@"content": self.pendingCaption ?: @"", @"visibility": @"public", @"video": video, @"vdur": @0, @"client_id": clientId}
              completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_2 = weakSelf;
                    if (!self_2) { return; }
                    if (error || [json[@"ok"] isEqual:@NO]) { self_2.status.text = error ? error.localizedDescription : STR(json[@"error"]); return; }
                    self_2.status.text = @"已发布";
                    if (self_2.onChanged) { self_2.onChanged(); }
                    [self_2 dismissViewControllerAnimated:YES completion:nil];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)closeTapped {
    [self.player pause];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    if (!self.localPath.length) { LGToast(@"视频还没下载完成"); return; }
    UISaveVideoAtPathToSavedPhotosAlbum(self.localPath, self, @selector(videoSaved:error:), nil);
}

- (void)videoSaved:(NSString *)path error:(NSError *)error {
    dispatch_async(dispatch_get_main_queue(), ^{
        LGToast(error ? @"保存失败，请在设置里允许相册权限" : @"已保存到相册");
    });
}

@end

@implementation VaccFavViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"我的收藏");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.table.rowHeight = 92;
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vfav_list" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.list = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.list.count ? self.list.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"fav"];
    if (!self.list.count) {
        cell.textLabel.text = @"还没有收藏的视频";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        return cell;
    }
    NSDictionary *m = self.list[indexPath.row];
    NSString *content = STR(m[@"content"]);
    cell.textLabel.text = content.length ? content : @"收藏的视频";
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSDictionary *author = [m[@"author"] isKindOfClass:[NSDictionary class]] ? m[@"author"] : nil;
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(author[@"name"]).length ? STR(author[@"name"]) : @"视频号", LGTimeText([m[@"ts"] doubleValue])];
    cell.detailTextLabel.textColor = M3Variant();
    cell.backgroundColor = M3Container();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (!self.list.count) { return; }
    NSDictionary *m = self.list[indexPath.row];
    NSDictionary *video = [m[@"video"] isKindOfClass:[NSDictionary class]] ? m[@"video"] : ([m[@"video"] isKindOfClass:[NSString class]] ? @{@"url": m[@"video"]} : nil);
    if (!STR(video[@"url"]).length) { LGToast(@"这条收藏没有视频地址"); return; }
    MomentPlayerViewController *page = [[MomentPlayerViewController alloc] init];
    page.videoURLString = AbsoluteURL(video[@"url"]);
    page.moment = m;
    page.vaccName = self.vaccName;
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

@end

@implementation VaccNotifViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"视频号通知");
    CGFloat w = self.view.bounds.size.width;
    UIButton *all = BTN(CGRectMake(w - 104, 54, 92, 32), @"全部已读", self, @selector(readAll));
    all.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:all];
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 100));
    self.table.rowHeight = 76;
    self.emptyLabel = LBL(CGRectMake(20, 200, w - 40, 30), @"", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vnotif" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.list = [json[@"notifs"] isKindOfClass:[NSArray class]] ? json[@"notifs"] : @[];
            self_.emptyLabel.text = self_.list.count ? @"" : @"暂时没有通知";
            [self_.table reloadData];
        });
    }];
}

- (void)readAll {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/vnotif" body:@{@"all": @YES} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            [self_ load];
            LGToast(@"已全部标为已读");
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.list.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"notif"];
    NSDictionary *n = self.list[indexPath.row];
    NSString *text = STR(n[@"text"]);
    NSString *fromName = STR(n[@"from_name"]);
    cell.textLabel.text = fromName.length ? [NSString stringWithFormat:@"%@ %@", fromName, text] : text;
    cell.textLabel.font = [UIFont systemFontOfSize:14 weight:([n[@"read"] boolValue] ? UIFontWeightRegular : UIFontWeightSemibold)];
    cell.detailTextLabel.text = LGTimeText([n[@"ts"] doubleValue]);
    cell.detailTextLabel.textColor = M3Variant();
    cell.backgroundColor = M3Container();
    cell.accessoryView = [n[@"read"] boolValue] ? nil : [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 8)];
    if (![n[@"read"] boolValue]) {
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 8)];
        dot.backgroundColor = [UIColor colorWithRed:1 green:0.18 blue:0.33 alpha:1];
        dot.layer.cornerRadius = 4;
        cell.accessoryView = dot;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *n = self.list[indexPath.row];
    NSString *nid = STR(n[@"id"]);
    if (nid.length) {
        [LGAPI post:@"/vnotif" body:@{@"id": nid} completion:^(NSDictionary *json, NSError *error) { }];
    }
    [self load];
}

@end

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

/* 登录 / 注册 / 找回密码：跟随系统深浅色 */
UIColor *LGAuthBG(void) {
    return LGAdaptive([UIColor colorWithRed:0xFB/255.0 green:0xF8/255.0 blue:0xFF/255.0 alpha:1],
                      [UIColor colorWithRed:0.055 green:0.055 blue:0.067 alpha:1]);
}
UIColor *LGAuthCard(void) {
    return LGAdaptive([UIColor whiteColor],
                      [UIColor colorWithRed:0.09 green:0.09 blue:0.106 alpha:1]);
}
UIColor *LGAuthField(void) {
    return LGAdaptive([UIColor colorWithRed:0xF2/255.0 green:0xEF/255.0 blue:0xF8/255.0 alpha:1],
                      [UIColor colorWithRed:0.137 green:0.137 blue:0.16 alpha:1]);
}
UIColor *LGAuthSub(void) {
    return LGAdaptive([UIColor colorWithRed:0.42 green:0.40 blue:0.48 alpha:1],
                      [UIColor colorWithWhite:0.62 alpha:1]);
}
UIColor *LGAuthBlue(void) {
    return LGAdaptive([UIColor colorWithRed:0.14 green:0.36 blue:0.95 alpha:1],
                      [UIColor colorWithRed:0.184 green:0.42 blue:1 alpha:1]);
}
UIColor *LGAuthInk(void) {
    return LGAdaptive([UIColor colorWithRed:0.09 green:0.08 blue:0.12 alpha:1],
                      [UIColor whiteColor]);
}
UIStatusBarStyle LGAuthStatusBar(UIViewController *vc) {
    if (@available(iOS 13.0, *)) {
        return vc.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark
            ? UIStatusBarStyleLightContent : UIStatusBarStyleDarkContent;
    }
    return UIStatusBarStyleDefault;
}

@implementation AccountViewController

- (UIStatusBarStyle)preferredStatusBarStyle { return LGAuthStatusBar(self); }

- (void)viewDidLoad {
    [super viewDidLoad];
    NSInteger lgTheme = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.theme"];
    self.overrideUserInterfaceStyle = (lgTheme == 2) ? UIUserInterfaceStyleDark
                                    : (lgTheme == 1 ? UIUserInterfaceStyleLight : UIUserInterfaceStyleUnspecified);
    self.view.backgroundColor = LGAuthBG();

    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.alwaysBounceVertical = YES;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    if (LGKawaiiOn()) { [self lgAddKawaiiWelcome:w height:h]; }

    CGFloat y = 62;

    /* 应用图标：圆角方块 + 底部名字条 */
    UIView *logoBox = [[UIView alloc] initWithFrame:CGRectMake((w - 104) / 2, y, 104, 104)];
    logoBox.backgroundColor = [UIColor colorWithRed:0.62 green:0.76 blue:0.87 alpha:1];
    logoBox.layer.cornerRadius = 30;
    logoBox.layer.cornerCurve = kCACornerCurveContinuous;
    logoBox.clipsToBounds = YES;
    [scroll addSubview:logoBox];

    UIImage *appIcon = [UIImage imageNamed:@"Icon-60@3x.png"];
    if (!appIcon) { appIcon = [UIImage imageNamed:@"Icon-60@2x.png"]; }
    if (appIcon) {
        UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, 104, 104)];
        icon.image = appIcon;
        icon.contentMode = UIViewContentModeScaleAspectFill;
        [logoBox addSubview:icon];
    } else {
        UILabel *glyph = LBL(CGRectMake(0, 8, 104, 66), @"◉", 40, UIFontWeightBold, [UIColor whiteColor]);
        glyph.textAlignment = NSTextAlignmentCenter;
        [logoBox addSubview:glyph];
    }

    y = CGRectGetMaxY(logoBox.frame) + 20;
    UILabel *title = LBL(CGRectMake(0, y, w, 40), @"ovo-chatslo", 31, UIFontWeightBold, LGAuthInk());
    title.textAlignment = NSTextAlignmentCenter;
    [scroll addSubview:title];

    y = CGRectGetMaxY(title.frame) + 6;
    UILabel *sub = LBL(CGRectMake(0, y, w, 22), @"原生客户端 · 端到端加密", 14, UIFontWeightRegular,
                       LGAuthSub());
    sub.textAlignment = NSTextAlignmentCenter;
    [scroll addSubview:sub];

    /* 表单卡片 */
    y = CGRectGetMaxY(sub.frame) + 22;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(22, y, w - 44, 226)];
    card.backgroundColor = LGAuthCard();
    card.layer.shadowColor = [UIColor blackColor].CGColor;
    card.layer.shadowOpacity = 0.06;
    card.layer.shadowRadius = 18;
    card.layer.shadowOffset = CGSizeMake(0, 8);
    card.layer.cornerRadius = 28;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:card];

    [card addSubview:LBL(CGRectMake(16, 14, 160, 18), @"账号", 13.5, UIFontWeightRegular, LGAuthInk())];
    self.nameField = [self darkField:@"账号 ID 或邮箱" frame:CGRectMake(16, 38, w - 76, 56) secure:NO atIcon:YES];
    [card addSubview:self.nameField];

    [card addSubview:LBL(CGRectMake(16, 108, 120, 18), @"密码", 13.5, UIFontWeightRegular, LGAuthInk())];
    self.passwordField = [self darkField:@"密码" frame:CGRectMake(16, 132, w - 76, 56) secure:YES atIcon:NO];
    [card addSubview:self.passwordField];

    /* 协议 */
    y = CGRectGetMaxY(card.frame) + 16;
    self.legalCheck = [UIButton buttonWithType:UIButtonTypeCustom];
    self.legalCheck.frame = CGRectMake(22, y, 22, 22);
    self.legalCheck.backgroundColor = LGAuthField();
    self.legalCheck.layer.cornerRadius = 6;
    self.legalCheck.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    [self.legalCheck addTarget:self action:@selector(legalToggle) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:self.legalCheck];

    UIButton *legalText = [UIButton buttonWithType:UIButtonTypeCustom];
    legalText.frame = CGRectMake(50, y - 3, w - 118, 28);
    [legalText setTitle:@"我已阅读并同意《用户守则》和《隐私政策》" forState:UIControlStateNormal];
    legalText.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    legalText.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    [legalText setTitleColor:LGAuthSub() forState:UIControlStateNormal];
    [legalText addTarget:self action:@selector(legalToggle) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:legalText];

    UIButton *look = [UIButton buttonWithType:UIButtonTypeCustom];
    look.frame = CGRectMake(w - 66, y - 3, 46, 28);
    [look setTitle:@"查看" forState:UIControlStateNormal];
    look.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    [look setTitleColor:LGAuthBlue() forState:UIControlStateNormal];
    [look addTarget:self action:@selector(legalOpen) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:look];
    [self refreshLegalCheck];

    /* 主按钮 */
    y = CGRectGetMaxY(self.legalCheck.frame) + 20;
    self.primary = [UIButton buttonWithType:UIButtonTypeCustom];
    self.primary.frame = CGRectMake(22, y, w - 44, 60);
    self.primary.backgroundColor = LGAuthBlue();
    self.primary.layer.cornerRadius = 30;
    self.primary.layer.cornerCurve = kCACornerCurveContinuous;
    [self.primary setTitle:@"→  登录" forState:UIControlStateNormal];
    [self.primary setTitleColor:[UIColor colorWithWhite:0.045 alpha:1] forState:UIControlStateNormal];
    self.primary.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    [self.primary addTarget:self action:@selector(primaryTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:self.primary];

    y = CGRectGetMaxY(self.primary.frame) + 6;
    UIButton *regLink = [UIButton buttonWithType:UIButtonTypeCustom];
    regLink.frame = CGRectMake(22, y, (w - 44) / 2, 38);
    [regLink setTitle:@"注册新账号" forState:UIControlStateNormal];
    regLink.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [regLink setTitleColor:LGAuthBlue() forState:UIControlStateNormal];
    [regLink addTarget:self action:@selector(registerTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:regLink];

    UIButton *lostLink = [UIButton buttonWithType:UIButtonTypeCustom];
    lostLink.frame = CGRectMake(22 + (w - 44) / 2, y, (w - 44) / 2, 38);
    [lostLink setTitle:@"账号丢失？重置密码" forState:UIControlStateNormal];
    lostLink.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    [lostLink setTitleColor:LGAuthSub() forState:UIControlStateNormal];
    [lostLink addTarget:self action:@selector(forgotTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:lostLink];

    y = CGRectGetMaxY(regLink.frame) + 4;
    self.status = LBL(CGRectMake(22, y, w - 44, 44), @"", 12, UIFontWeightRegular, LGAuthSub());
    self.status.textAlignment = NSTextAlignmentCenter;
    self.status.numberOfLines = 0;
    [scroll addSubview:self.status];
    scroll.contentSize = CGSizeMake(w, CGRectGetMaxY(self.status.frame) + 40);

    /* 游客模式：放到底部，手够得着 */
    UIButton *guest = [UIButton buttonWithType:UIButtonTypeCustom];
    guest.frame = CGRectMake(22, CGRectGetMaxY(self.status.frame) + 8, w - 44, 42);
    [guest setTitle:@"游客模式" forState:UIControlStateNormal];
    guest.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [guest setTitleColor:LGAuthSub() forState:UIControlStateNormal];
    guest.backgroundColor = LGAuthField();
    guest.layer.cornerRadius = 17;
    guest.layer.cornerCurve = kCACornerCurveContinuous;
    [guest addTarget:self action:@selector(guestTapped) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:guest];
    scroll.contentSize = CGSizeMake(w, CGRectGetMaxY(guest.frame) + 40);
    LGAttachKeyboardScroll(scroll, self);

    if ([LGSession token].length) {
        self.status.text = @"检测到已登录，正在进入…";
        [self continueAfterAuth];
    }
}

- (void)lgEndEditing { [self.view endEditing:YES]; }

- (UITextField *)darkField:(NSString *)hint frame:(CGRect)frame secure:(BOOL)secure atIcon:(BOOL)atIcon {
    UITextField *field = [[UITextField alloc] initWithFrame:frame];
    field.backgroundColor = LGAuthField();
    field.layer.cornerRadius = 20;
    field.layer.cornerCurve = kCACornerCurveContinuous;
    field.textColor = LGAuthInk();
    field.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    field.secureTextEntry = secure;
    field.delegate = self;
    field.returnKeyType = secure ? UIReturnKeyGo : UIReturnKeyNext;
    field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:hint attributes:@{
        NSForegroundColorAttributeName: LGAuthSub(),
        NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]
    }];
    LGLineBadgeView *iconView = [[LGLineBadgeView alloc] initWithFrame:CGRectMake(0, 0, 44, 56) atIcon:atIcon];
    field.leftView = iconView;
    field.leftViewMode = UITextFieldViewModeAlways;
    UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 56)];
    field.rightView = pad;
    field.rightViewMode = UITextFieldViewModeAlways;
    return field;
}

- (void)registerTapped {
    LGRegisterViewController *page = [[LGRegisterViewController alloc] init];
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)forgotTapped {
    LGForgotViewController *page = [[LGForgotViewController alloc] init];
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)segLoginTapped { [self setRegisterMode:NO]; }

- (void)segRegisterTapped { [self setRegisterMode:YES]; }

- (void)setRegisterMode:(BOOL)registerMode {
    if (self.busy) { return; }
    self.registerMode = registerMode;
    CGFloat w = self.view.bounds.size.width;
    CGFloat half = (w - 44) / 2;
    @try {
    [UIView animateWithDuration:0.22 animations:^{
        CGRect frame = self.segIndicator.frame;
        frame.origin.x = registerMode ? half : 4;
        self.segIndicator.frame = frame;
        self.segIndicator.backgroundColor = [UIColor colorWithRed:0.204 green:0.204 blue:0.30 alpha:1];
    }];
    [self.segLogin setTitleColor:(registerMode ? [UIColor colorWithWhite:0.62 alpha:1] : [UIColor whiteColor])
                        forState:UIControlStateNormal];
    [self.segRegister setTitleColor:(registerMode ? [UIColor whiteColor] : [UIColor colorWithWhite:0.62 alpha:1])
                           forState:UIControlStateNormal];
    if (self.primary) {
        [self.primary setTitle:(registerMode ? @"→  注册" : @"→  登录") forState:UIControlStateNormal];
    }
    if (self.switchMode) {
        [self.switchMode setTitle:(registerMode ? @"已有账号？去登录" : @"还没有账号？去注册")
                         forState:UIControlStateNormal];
    }
    if (self.status) { self.status.text = @""; }
    } @catch (NSException *e) { }
}

- (void)legalToggle {
    self.legalChecked = !self.legalChecked;
    [self refreshLegalCheck];
}

- (void)refreshLegalCheck {
    [self.legalCheck setTitle:(self.legalChecked ? @"✓" : @"") forState:UIControlStateNormal];
    [self.legalCheck setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.legalCheck.backgroundColor = self.legalChecked
        ? [UIColor colorWithRed:0.184 green:0.42 blue:1 alpha:1]
        : [UIColor colorWithRed:0.137 green:0.137 blue:0.16 alpha:1];
    self.legalCheck.layer.borderWidth = 0;
}

- (void)legalOpen {
    [LGLegalTextPresenter presentFrom:self];
}

- (void)legalToggleForHint {
    self.legalChecked = !self.legalChecked;
    [self refreshLegalCheck];
    CABasicAnimation *shake = [CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    shake.duration = 0.07;
    shake.repeatCount = 3;
    shake.autoreverses = YES;
    shake.fromValue = @(-6);
    shake.toValue = @(6);
    [self.legalCheck.layer addAnimation:shake forKey:@"shake"];
}

- (void)guestTapped {
    if (!self.legalChecked) {
        self.status.text = @"请先勾选并同意《用户守则》和《隐私政策》";
        [self legalToggleForHint];
        return;
    }
    gGuestMode = YES;
    LGSeedPreviewData();
    UIWindow *window = self.view.window;
    window.rootViewController = [[MainTabController alloc] init];
    [UIView transitionWithView:window duration:0.3 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [window makeKeyAndVisible]; } completion:nil];
}

- (void)toggleMode {
    [self setRegisterMode:!self.registerMode];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.nameField) { [self.passwordField becomeFirstResponder]; }
    else { [self primaryTapped]; }
    return YES;
}

- (void)primaryTapped {
    @try { [self primaryTappedInner]; }
    @catch (NSException *e) { self.busy = NO; self.status.text = @"出错了，请重试"; }
}

- (void)primaryTappedInner {
    if (self.busy) { return; }
    if (!self.legalChecked) {
        self.status.text = @"请先勾选并同意《用户守则》和《隐私政策》";
        [self legalToggleForHint];
        return;
    }
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *password = self.passwordField.text ?: @"";
    if (name.length < 2) { self.status.text = @"账号至少 2 个字"; return; }
    if (password.length < 3) { self.status.text = @"密码至少 3 位"; return; }
    [self.view endEditing:YES];
    self.busy = YES;
    self.status.text = @"正在登录…";

    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/login" body:@{@"account": name, @"password": password}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.busy = NO;
        if (error) { self_.status.text = [NSString stringWithFormat:@"网络错误：%@", error.localizedDescription]; return; }
        if ([json[@"ok"] isEqual:@NO]) {
            NSString *message = STR(json[@"error"]);
            self_.status.text = message.length ? message : @"登录失败";
            return;
        }
        NSString *token = STR(json[@"token"]);
        if (!token.length) { self_.status.text = @"登录响应缺少 token"; return; }
        NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        NSString *oldUid = STR([LGSession user][@"id"]);
        BOOL serverTold = json[@"is_new"] != nil;
        BOOL isNew = serverTold ? [json[@"is_new"] boolValue]
                                : (self_.registerMode && oldUid.length == 0);
        /* 注册完成直接进主界面，避免引导页老代码崩 */
        if (isNew) { [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"lg.pendingOnboarding"]; }
        if (user) { [LGSession saveToken:token user:user]; }
        else { [LGSession saveToken:token user:@{@"name": name}]; }
        [LGAccountStore rememberCurrent];

        self_.status.text = isNew ? @"正在准备你的个人主页…" : @"登录成功，正在检查视频号…";
        [self_ continueAfterAuth];
    }];
}

- (void)continueAfterAuth {
    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"lg.pendingOnboarding"];
    [self enterMain];
}

- (void)showOnboarding {
    OnboardingViewController *onboarding = [[OnboardingViewController alloc] initWithUser:[LGSession user]];
    __weak typeof(self) weakSelf = self;
    onboarding.onFinished = ^(BOOL completed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf dismissViewControllerAnimated:NO completion:^{ [weakSelf enterMain]; }];
        });
    };
    onboarding.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:onboarding animated:YES completion:nil];
}

- (void)enterMain {
    UIWindow *window = self.view.window;
    MainTabController *main = [[MainTabController alloc] init];
    id delegate = UIApplication.sharedApplication.delegate;
    if ([delegate respondsToSelector:@selector(showAnnouncementIfNeeded)]) {
        [delegate performSelector:@selector(showAnnouncementIfNeeded) withObject:nil afterDelay:1.0];
    }
    window.rootViewController = main;
    [UIView transitionWithView:window duration:0.35 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [window makeKeyAndVisible]; } completion:nil];
}


- (void)lgAddKawaiiWelcome:(CGFloat)w height:(CGFloat)h {
    NSArray *names = @[@"kw_act_chii.png", @"kw_act_usagi.png", @"kw_act_hachi.png"];
    NSArray *sizes = @[@58, @52, @46];
    NSArray *points = @[[NSValue valueWithCGPoint:CGPointMake(14, 86)],
                        [NSValue valueWithCGPoint:CGPointMake(w - 74, 96)],
                        [NSValue valueWithCGPoint:CGPointMake(w - 62, h - 132)]];
    for (NSInteger i = 0; i < names.count; i++) {
        UIImage *image = LGKawaiiImage(names[i]);
        if (!image) { continue; }
        CGFloat side = [sizes[i] doubleValue];
        CGPoint origin = [points[i] CGPointValue];
        UIImageView *view = [[UIImageView alloc] initWithImage:image];
        view.frame = CGRectMake(origin.x, origin.y, side, side);
        view.contentMode = UIViewContentModeScaleAspectFit;
        view.userInteractionEnabled = NO;
        view.alpha = 0.95;
        [self.view addSubview:view];

        CABasicAnimation *bob = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
        bob.fromValue = @(0);
        bob.toValue = @(i % 2 ? 6 : -6);
        bob.duration = 1.5 + 0.3 * i;
        bob.autoreverses = YES;
        bob.repeatCount = HUGE_VALF;
        bob.beginTime = CACurrentMediaTime() + 0.2 * i;
        bob.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [view.layer addAnimation:bob forKey:@"kawaiiWelcome"];
    }
}

@end
