#import "MomentPlayerViewController.h"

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
