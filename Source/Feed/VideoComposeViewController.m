#import "VideoComposeViewController.h"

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
