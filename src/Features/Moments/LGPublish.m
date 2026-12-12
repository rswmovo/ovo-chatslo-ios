#import "LGUmbrella.h"

#pragma mark - 发布动态/视频

@implementation PublishViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    LGAddHeader(self, self, @"投稿视频");

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 96, w, h - 96 - 96)];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    [self.view addSubview:scroll];

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 10, w - 32, 72)];
    hero.backgroundColor = M3PrimaryContainer();
    hero.layer.cornerRadius = 20;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:hero];
    [hero addSubview:LBL(CGRectMake(18, 12, w - 70, 24), @"发布视频", 18, UIFontWeightBold, M3OnSurface())];
    [hero addSubview:LBL(CGRectMake(18, 38, w - 70, 18), @"先选视频，再写简介和 #标签", 11, UIFontWeightRegular, M3Variant())];

    UIView *videoCard = [[UIView alloc] initWithFrame:CGRectMake(16, 94, w - 32, 200)];
    videoCard.backgroundColor = [UIColor blackColor];
    videoCard.layer.cornerRadius = 24;
    videoCard.layer.cornerCurve = kCACornerCurveContinuous;
    videoCard.clipsToBounds = YES;
    [scroll addSubview:videoCard];
    self.videoPreview = [[UIImageView alloc] initWithFrame:videoCard.bounds];
    self.videoPreview.contentMode = UIViewContentModeScaleAspectFill;
    self.videoPreview.clipsToBounds = YES;
    [videoCard addSubview:self.videoPreview];
    self.videoPlayIcon = [[UIImageView alloc] initWithFrame:CGRectMake((w - 32 - 60) / 2, 64, 60, 60)];
    self.videoPlayIcon.image = [UIImage systemImageNamed:@"play.circle.fill"];
    self.videoPlayIcon.tintColor = [UIColor colorWithWhite:1 alpha:0.92];
    [videoCard addSubview:self.videoPlayIcon];
    self.videoHint = LBL(CGRectMake(16, 142, w - 64, 22), @"点击选择视频", 14, UIFontWeightSemibold, [UIColor whiteColor]);
    self.videoHint.textAlignment = NSTextAlignmentCenter;
    [videoCard addSubview:self.videoHint];
    [videoCard addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(videoCardTapped)]];

    self.videoMeta = LBL(CGRectMake(18, 302, w - 36, 18), @"未选择视频", 11, UIFontWeightRegular, M3Variant());
    [scroll addSubview:self.videoMeta];

    self.uploadTrack = [[UIView alloc] initWithFrame:CGRectMake(18, 328, w - 36, 6)];
    self.uploadTrack.backgroundColor = M3High();
    self.uploadTrack.layer.cornerRadius = 3;
    self.uploadTrack.clipsToBounds = YES;
    self.uploadTrack.hidden = YES;
    [scroll addSubview:self.uploadTrack];
    self.uploadFill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, 6)];
    self.uploadFill.backgroundColor = M3Primary();
    [self.uploadTrack addSubview:self.uploadFill];
    self.uploadLabel = LBL(CGRectMake(18, 338, w - 36, 18), @"", 11, UIFontWeightMedium, M3Variant());
    [scroll addSubview:self.uploadLabel];

    UIView *captionCard = [[UIView alloc] initWithFrame:CGRectMake(16, 366, w - 32, 172)];
    captionCard.backgroundColor = M3Container();
    captionCard.layer.cornerRadius = 24;
    captionCard.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:captionCard];
    [captionCard addSubview:LBL(CGRectMake(18, 14, w - 70, 20), @"视频简介", 15, UIFontWeightSemibold, M3OnSurface())];
    self.contentView = [[UITextView alloc] initWithFrame:CGRectMake(16, 40, w - 64, 100)];
    self.contentView.backgroundColor = M3High();
    self.contentView.textColor = M3OnSurface();
    self.contentView.font = [UIFont systemFontOfSize:14];
    self.contentView.layer.cornerRadius = 16;
    self.contentView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    self.contentView.delegate = self;
    [captionCard addSubview:self.contentView];
    self.captionPlaceholder = LBL(CGRectMake(30, 52, w - 92, 20), @"写简介，带 #标签…", 13, UIFontWeightRegular, M3Variant());
    [captionCard addSubview:self.captionPlaceholder];
    self.captionCount = LBL(CGRectMake(w - 100, 146, 66, 16), @"0 / 200", 10, UIFontWeightMedium, M3Variant());
    self.captionCount.textAlignment = NSTextAlignmentRight;
    [captionCard addSubview:self.captionCount];

    UIView *visCard = [[UIView alloc] initWithFrame:CGRectMake(16, 550, w - 32, 68)];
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

    self.imageField = FIELD(CGRectZero, @"", NO);
    self.imageField.hidden = YES;
    [self.view addSubview:self.imageField];
    self.videoField = FIELD(CGRectZero, @"", NO);
    self.videoField.hidden = YES;
    [self.view addSubview:self.videoField];
    UIButton *pickImage = BTN(CGRectMake(16, 630, 92, 30), @"加一张配图", self, @selector(pickImage));
    pickImage.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    [pickImage setTitleColor:M3Primary() forState:UIControlStateNormal];
    [scroll addSubview:pickImage];
    scroll.contentSize = CGSizeMake(w, 672);

    self.publishButton = FILLED(CGRectMake(16, h - 86, w - 32, 52), @"发布视频", self, @selector(publishTapped));
    [self.view addSubview:self.publishButton];
    self.scroll = scroll;

    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    bar.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
                  [[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(dismissKeyboard)]];
    [bar sizeToFit];
    self.contentView.inputAccessoryView = bar;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)dismissKeyboard { [self.view endEditing:YES]; }

- (void)keyboardWillChange:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat top = MIN([self.view convertRect:frame fromView:nil].origin.y, h);
    self.publishButton.frame = CGRectMake(16, top - 12 - 52, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 96, w, MAX(140, CGRectGetMinY(self.publishButton.frame) - 10 - 96));
    if (top < 560) { [self.scroll setContentOffset:CGPointMake(0, 250) animated:YES]; }
}

- (void)keyboardWillHide:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.publishButton.frame = CGRectMake(16, h - 86, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 96, w, h - 96 - 96);
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)textViewDidChange:(UITextView *)textView {
    if (textView == self.contentView) {
        NSRange keep = textView.selectedRange;
        textView.attributedText = LGAttributedTags(textView.text, [UIFont systemFontOfSize:14], M3OnSurface());
        textView.selectedRange = keep;
    }
    self.captionPlaceholder.hidden = textView.text.length > 0;
    NSUInteger count = textView.text.length;
    self.captionCount.text = [NSString stringWithFormat:@"%lu / 200", (unsigned long)count];
    self.captionCount.textColor = count > 200 ? [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1] : M3Variant();
}

- (void)videoCardTapped {
    if (self.selectedVideoData.length && !self.videoField.text.length && !self.uploadingVideo) {
        [self uploadSelectedVideo];
        return;
    }
    [self pickVideo];
}

- (void)uploadSelectedVideo {
    if (!self.selectedVideoData.length || self.uploadingVideo) { return; }
    self.uploadingVideo = YES;
    self.uploadTrack.hidden = NO;
    self.uploadFill.frame = CGRectMake(0, 0, 0, 6);
    self.uploadLabel.text = @"上传中 0%";
    __weak typeof(self) weakSelf = self;
    CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
    LGUploadFileProgress(self.selectedVideoData, @"video.mp4", @"video/mp4", ^(double value) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        CGFloat width = self_.uploadTrack.bounds.size.width;
        self_.uploadFill.frame = CGRectMake(0, 0, width * value, 6);
        double elapsed = CFAbsoluteTimeGetCurrent() - start;
        double speed = elapsed > 0.3 ? (self_.selectedVideoData.length * value / elapsed) : 0;
        double remain = speed > 1 ? (self_.selectedVideoData.length * (1 - value) / speed) : 0;
        if (value >= 0.99) {
            self_.uploadLabel.text = @"已上传，等待服务器处理…";
            return;
        }
        NSString *eta = @"";
        if (remain > 0 && remain < 60) { eta = [NSString stringWithFormat:@" · 剩余 %.0f 秒", remain]; }
        else if (remain >= 60) { eta = [NSString stringWithFormat:@" · 剩余 %.0f 分", remain / 60]; }
        self_.uploadLabel.text = [NSString stringWithFormat:@"上传中 %.0f%%%@", value * 100, eta];
    }, ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.uploadingVideo = NO;
        if (!url.length) {
            NSString *reason = LGUploadLastError();
            self_.uploadLabel.text = reason.length ? reason : @"上传失败，点视频重新上传";
            self_.videoField.text = @"";
            return;
        }
        self_.videoField.text = url;
        self_.uploadFill.frame = CGRectMake(0, 0, self_.uploadTrack.bounds.size.width, 6);
        self_.uploadLabel.text = @"视频已上传到服务器";
    });
}
- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)pickImage {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)pickVideo {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        if (videoURL) {
            typeof(self) self_ = weakSelf;
            self_.videoField.text = @"";
            self_.videoPreview.image = nil;
            self_.videoHint.text = @"已选择视频 · 点击更换";
            self_.videoMeta.text = @"正在读取视频…";
            self_.uploadTrack.hidden = YES;
            self_.uploadLabel.text = @"";
            LGNormalizeVideoForUpload(videoURL, ^(NSData *data, NSString *error) {
                typeof(self) self2 = weakSelf;
                if (!self2) { return; }
                if (!data.length) {
                    self2.videoMeta.text = error.length ? error : @"视频读取失败";
                    self2.uploadLabel.text = self2.videoMeta.text;
                    return;
                }
                self2.selectedVideoData = data;
                self2.videoMeta.text = [NSString stringWithFormat:@"视频 %.1f MB · 正在读取封面", data.length / 1048576.0];
                dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:videoURL options:nil];
                    AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
                    gen.appliesPreferredTrackTransform = YES;
                    NSError *err = nil;
                    CGImageRef cg = [gen copyCGImageAtTime:kCMTimeZero actualTime:nil error:&err];
                    UIImage *thumb = cg ? [UIImage imageWithCGImage:cg] : nil;
                    if (cg) { CGImageRelease(cg); }
                    double duration = CMTimeGetSeconds(asset.duration);
                    dispatch_async(dispatch_get_main_queue(), ^{
                        typeof(self) self3 = weakSelf;
                        if (!self3) { return; }
                        self3.videoPreview.image = thumb;
                        self3.selectedDuration = duration > 0 ? duration : 0;
                        self3.videoMeta.text = [NSString stringWithFormat:@"视频 %.1f MB · %.0f 秒", data.length / 1048576.0, duration > 0 ? duration : 0];
                        [self3 uploadSelectedVideo];
                    });
                });
            });
            return;
        }
        if (image) {
            LGUploadImage(image, ^(NSString *url) {
                weakSelf.imageField.text = url;
                LGToast(@"配图已上传");
            });
        }
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)publishTapped {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"content"] = self.contentView.text ?: @"";
    body[@"visibility"] = self.visibility.selectedSegmentIndex == 0 ? @"public" : @"friends";
    NSString *image = [self.imageField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *video = [self.videoField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (self.uploadingVideo) { LGToast(@"视频还在上传，等进度条走完再发布"); return; }
    if (self.selectedVideoData.length && !video.length) { LGToast(@"视频还没上传成功，点视频区域重试"); return; }
    if (image.length) { body[@"image"] = image; }
    if (video.length) { body[@"video"] = @{@"url": video}; body[@"vdur"] = @(self.selectedDuration); }
    if (!image.length && !video.length && ![(NSString *)body[@"content"] length]) { LGToast(@"至少写点内容"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/moments" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(error ? error.localizedDescription : STR(json[@"error"]));
                return;
            }
            LGToast(@"已发布");
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFeedLoaded" object:nil];
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end
