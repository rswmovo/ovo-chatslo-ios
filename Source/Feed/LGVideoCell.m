#import "LGVideoCell.h"

@implementation LGVideoCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) { return nil; }
    self.backgroundColor = [UIColor blackColor];
    self.clipsToBounds = YES;
    self.layer.cornerRadius = 22;
    self.layer.cornerCurve = kCACornerCurveContinuous;

    self.coverView = [[UIImageView alloc] initWithFrame:self.bounds];
    self.coverView.contentMode = UIViewContentModeScaleAspectFill;
    self.coverView.clipsToBounds = YES;
    self.coverView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:self.coverView];

    self.playerLayer = [AVPlayerLayer layer];
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    [self.layer addSublayer:self.playerLayer];

    UIView *shade = [[UIView alloc] initWithFrame:self.bounds];
    shade.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = shade.bounds;
    gradient.colors = @[(id)[UIColor colorWithWhite:0 alpha:0.0].CGColor,
                        (id)[UIColor colorWithWhite:0 alpha:0.60].CGColor];
    gradient.locations = @[@0.5, @1.0];
    [shade.layer addSublayer:gradient];
    shade.userInteractionEnabled = NO;
    [self addSubview:shade];

    self.danmakuView = [[LGDamakuView alloc] initWithFrame:CGRectZero];
    __weak typeof(self) weakDanmaku = self;
    self.danmakuView.timeProvider = ^double {
        LGVideoCell *cell = weakDanmaku;
        if (!cell.player) { return 0; }
        return CMTimeGetSeconds(cell.player.currentTime);
    };
    self.danmakuView.onError = ^(NSString *message) {
        if (message.length) { LGToast(message); }
    };
    [self addSubview:self.danmakuView];

    self.playBadge = [UIButton buttonWithType:UIButtonTypeCustom];
    self.playBadge.frame = CGRectMake(0, 0, 64, 64);
    self.playBadge.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    self.playBadge.layer.cornerRadius = 32;
    [self.playBadge setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
    self.playBadge.tintColor = [UIColor whiteColor];
    self.playBadge.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin
                                    | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [self.playBadge addTarget:self action:@selector(togglePlay) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.playBadge];

    self.loadingBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.loadingBar.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
    self.loadingBar.layer.cornerRadius = 2;
    [self addSubview:self.loadingBar];

    self.loadingLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, [UIColor colorWithWhite:1 alpha:0.85]);
    [self addSubview:self.loadingLabel];

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.avatarView.layer.cornerRadius = 18;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    self.avatarView.backgroundColor = M3High();
    self.avatarView.userInteractionEnabled = YES;
    UITapGestureRecognizer *avatarTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(avatarTapped)];
    [self.avatarView addGestureRecognizer:avatarTap];
    [self addSubview:self.avatarView];

    self.authorLabel = LBL(CGRectZero, @"", 15, UIFontWeightSemibold, [UIColor whiteColor]);
    [self addSubview:self.authorLabel];

    self.captionLabel = LBL(CGRectZero, @"", 13, UIFontWeightRegular, [UIColor colorWithWhite:1 alpha:0.88]);
    self.captionLabel.numberOfLines = 2;
    [self addSubview:self.captionLabel];

    self.tagBar = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.tagBar.showsHorizontalScrollIndicator = NO;
    self.tagBar.alwaysBounceHorizontal = YES;
    [self addSubview:self.tagBar];

    UIButton *comment = [UIButton buttonWithType:UIButtonTypeSystem];
    [comment setImage:[UIImage systemImageNamed:@"bubble.left.fill"] forState:UIControlStateNormal];
    comment.tintColor = [UIColor whiteColor];
    comment.tag = 200;
    [comment addTarget:self action:@selector(commentTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:comment];

    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    [like setImage:[UIImage systemImageNamed:@"heart.fill"] forState:UIControlStateNormal];
    like.tintColor = [UIColor whiteColor];
    like.tag = 201;
    [like addTarget:self action:@selector(likeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:like];
    self.likeButton = like;

    self.countLabel = LBL(CGRectZero, @"", 12, UIFontWeightMedium, [UIColor whiteColor]);
    self.countLabel.textAlignment = NSTextAlignmentRight;
    [self addSubview:self.countLabel];

    self.progressTrack = [[UIView alloc] initWithFrame:CGRectZero];
    self.progressTrack.backgroundColor = [UIColor colorWithWhite:1 alpha:0.25];
    self.progressTrack.layer.cornerRadius = 1.5;
    [self addSubview:self.progressTrack];

    self.progressFill = [[UIView alloc] initWithFrame:CGRectZero];
    self.progressFill.backgroundColor = M3Primary();
    self.progressFill.layer.cornerRadius = 1.5;
    [self.progressTrack addSubview:self.progressFill];

    self.timeLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, [UIColor colorWithWhite:1 alpha:0.75]);
    [self addSubview:self.timeLabel];

    self.fullscreenButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.fullscreenButton.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
    self.fullscreenButton.layer.cornerRadius = 17;
    self.fullscreenButton.layer.cornerCurve = kCACornerCurveContinuous;
    [self.fullscreenButton setTitle:@" 全屏观看" forState:UIControlStateNormal];
    [self.fullscreenButton setImage:[UIImage systemImageNamed:@"arrow.up.left.and.arrow.down.right"] forState:UIControlStateNormal];
    self.fullscreenButton.tintColor = [UIColor whiteColor];
    [self.fullscreenButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.fullscreenButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.fullscreenButton.hidden = YES;
    [self.fullscreenButton addTarget:self action:@selector(fullscreenTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.fullscreenButton];

    self.danmakuButton = [UIButton buttonWithType:UIButtonTypeSystem];
    
    [self.danmakuButton setTitle:nil forState:UIControlStateNormal];
    [self.danmakuButton setImage:[UIImage systemImageNamed:@"text.bubble.fill"] forState:UIControlStateNormal];
    self.danmakuButton.tintColor = [UIColor whiteColor];
    self.danmakuButton.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.42];
    self.danmakuButton.layer.cornerRadius = 19;
    self.danmakuButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.danmakuButton.hidden = YES;
    [self.danmakuButton addTarget:self action:@selector(danmakuTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.danmakuButton];

    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(togglePlay)]];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGFloat aspect = self.videoAspect > 0 ? self.videoAspect : (16.0 / 9.0);
    CGRect videoRect = self.bounds;
    if (self.landscapeVideo) {
        CGFloat vh = w / aspect;
        CGFloat maxH = h - 150;
        if (vh > maxH) { vh = maxH; }
        videoRect = CGRectMake(0, (h - vh) / 2 - 10, w, vh);
    }
    self.playerLayer.frame = videoRect;
    self.coverView.frame = videoRect;
    self.danmakuView.frame = videoRect;
    self.playBadge.center = CGPointMake(w / 2, CGRectGetMidY(videoRect) - 20);
    self.avatarView.frame = CGRectMake(18, h - 158, 36, 36);
    self.authorLabel.frame = CGRectMake(62, h - 156, w - 160, 20);
    self.captionLabel.frame = CGRectMake(62, h - 136, w - 140, 38);
    self.tagBar.frame = CGRectMake(62, h - 94, w - 140, 24);
    UIButton *comment = [self viewWithTag:200];
    comment.frame = CGRectMake(w - 62, h - 150, 40, 40);
    UIButton *like = [self viewWithTag:201];
    like.frame = CGRectMake(w - 62, h - 100, 40, 40);
    self.countLabel.frame = CGRectMake(w - 100, h - 64, 78, 20);
    self.progressTrack.frame = CGRectMake(20, h - 22, w - 120, 3);
    self.progressFill.frame = CGRectMake(0, 0, self.progressTrack.bounds.size.width * 0.0, 3);
    self.timeLabel.frame = CGRectMake(20, h - 42, 90, 16);
    self.loadingBar.frame = CGRectMake(w / 2 - 60, CGRectGetMidY(videoRect) + 42, 120, 3);
    self.loadingLabel.frame = CGRectMake(w / 2 - 70, CGRectGetMidY(videoRect) + 50, 140, 16);
    self.loadingLabel.textAlignment = NSTextAlignmentCenter;
    self.fullscreenButton.frame = CGRectMake(w / 2 - 64, CGRectGetMaxY(videoRect) + 12, 128, 34);
    self.fullscreenButton.hidden = !self.landscapeVideo;
    self.danmakuButton.frame = CGRectMake(w - 54, CGRectGetMinY(videoRect) + 10, 38, 38);
    self.danmakuButton.hidden = !self.videoURL.length;
}

- (void)avatarTapped {
    if (self.onAuthor) { self.onAuthor(self.moment); }
}


- (void)configure:(NSDictionary *)moment {
    self.moment = moment;
    self.ready = NO;
    self.tagLocked = NO;
    self.viewReported = NO;
    self.landscapeVideo = NO;
    self.videoAspect = 0;
    self.fullscreenButton.hidden = YES;
    self.coverView.contentMode = UIViewContentModeScaleAspectFill;
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    [self.player pause];
    self.player = nil;
    self.playerLayer.player = nil;
    self.playBadge.hidden = YES;
    self.loadingBar.hidden = NO;
    self.loadingLabel.hidden = NO;
    self.loadingBar.alpha = 1;

    NSDictionary *video = [moment[@"video"] isKindOfClass:[NSDictionary class]] ? moment[@"video"]
                        : ([moment[@"video"] isKindOfClass:[NSString class]] ? @{@"url": moment[@"video"]} : nil);
    NSString *urlString = AbsoluteURL(video[@"url"]);
    NSString *thumb = AbsoluteURL(video[@"thumb"] ?: moment[@"image"]);

    if (thumb.length) {
        __weak typeof(self) weakSelf = self;
        [LGMedia imageFor:thumb completion:^(UIImage *image) {
            typeof(self) self_ = weakSelf;
            if (self_) { self_.coverView.image = image; }
        }];
    }

    NSDictionary *author = [moment[@"author"] isKindOfClass:[NSDictionary class]] ? moment[@"author"] : nil;
    NSDictionary *vacc = [moment[@"vaccount"] isKindOfClass:[NSDictionary class]] ? moment[@"vaccount"] : nil;
    NSString *name = STR(vacc[@"name"]);
    if (!name.length) { name = STR(author[@"name"]); }
    if (!name.length) { name = STR(moment[@"user_name"]); }
    if (!name.length) { name = @"匿名用户"; }
    self.authorLabel.text = name;
    self.tags = LGTagsFromMoment(moment);
    NSString *caption = LGContentWithoutTags(STR(moment[@"content"]));
    self.captionLabel.text = caption;
    self.captionLabel.hidden = !caption.length;
    [self renderTags];

    NSString *avatar = AbsoluteURL(vacc[@"avatar"] ?: author[@"avatar"]);
    if (avatar.length) {
        __weak typeof(self) weakSelf = self;
        [LGMedia imageFor:avatar completion:^(UIImage *image) {
            typeof(self) self_ = weakSelf;
            if (self_) { self_.avatarView.image = image; }
        }];
    }

    NSInteger comments = [moment[@"comments"] isKindOfClass:[NSArray class]] ? [moment[@"comments"] count] : 0;
    NSInteger likes = [moment[@"likes"] isKindOfClass:[NSArray class]] ? [moment[@"likes"] count] : 0;
    NSString *me = LGMeId();
    BOOL liked = NO;
    for (id who in (NSArray *)(moment[@"likes"] ?: @[])) { if ([STR(who) isEqualToString:me]) { liked = YES; break; } }
    [self applyLiked:liked];
    self.countLabel.text = [NSString stringWithFormat:@"%ld 赞 · %ld 评", (long)likes, (long)comments];

    self.videoURL = urlString;
    self.preloadOnly = NO;
    [self.danmakuView bindMoment:moment];
    [self.danmakuView setRunning:NO];
    self.danmakuButton.hidden = !urlString.length;
    self.ready = NO;
    self.loadingBar.alpha = 0;
    self.loadingLabel.text = urlString.length ? @"点击播放" : @"没有视频地址";
    self.playBadge.hidden = !urlString.length;

    if (!urlString.length) {
        return;
    }
}

- (void)preload {
    if (self.ready || self.loading) { return; }
    self.preloadOnly = YES;
    [self prepare];
}

- (void)prepare {
    if (self.ready || self.loading) { return; }
    NSString *urlString = self.videoURL;
    if (!urlString.length) { return; }
    self.loading = YES;

    __weak typeof(self) weakSelf = self;
    [LGMedia videoFor:urlString progress:^(double value) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        CGFloat width = self_.loadingBar.bounds.size.width;
        self_.loadingBar.alpha = 1;
        UIView *fill = [self_.loadingBar viewWithTag:900];
        if (!fill) {
            fill = [[UIView alloc] initWithFrame:CGRectZero];
            fill.backgroundColor = M3Primary();
            fill.tag = 900;
            [self_.loadingBar addSubview:fill];
        }
        fill.frame = CGRectMake(0, 0, width * value, 3);
        self_.loadingLabel.text = [NSString stringWithFormat:@"正在加载 %.0f%%", value * 100];
    } completion:^(NSString *path, NSString *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!path) {
            self_.loading = NO;
            self_.loadingLabel.text = error.length ? error : @"加载失败，点击重试";
            return;
        }
        self_.loading = NO;
        self_.loadingBar.hidden = YES;
        self_.loadingLabel.hidden = YES;
        BOOL autoPlay = !self_.preloadOnly;
        self_.preloadOnly = NO;
        [self_ startPlayingPath:path autoPlay:autoPlay];
    }];
}

- (void)startPlayingPath:(NSString *)path autoPlay:(BOOL)autoPlay {
    if (self.ready) { return; }
    self.ready = YES;
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL fileURLWithPath:path]];
    AVPlayer *player = [AVPlayer playerWithPlayerItem:item];
    player.muted = NO;
    player.volume = 1.0;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback
                                     withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    self.localPath = path;
    AVAssetTrack *track = [[item.asset tracksWithMediaType:AVMediaTypeVideo] firstObject];
    if (track) {
        CGSize natural = track.naturalSize;
        CGAffineTransform transform = track.preferredTransform;
        CGRect box = CGRectApplyAffineTransform(CGRectMake(0, 0, natural.width, natural.height), transform);
        CGFloat dw = fabs(box.size.width), dh = fabs(box.size.height);
        if (dw > 0 && dh > 0) {
            self.videoAspect = dw / dh;
            self.landscapeVideo = dw > dh;
        }
    }
    self.coverView.contentMode = self.landscapeVideo ? UIViewContentModeScaleAspectFit : UIViewContentModeScaleAspectFill;
    self.playerLayer.videoGravity = self.landscapeVideo ? AVLayerVideoGravityResizeAspect : AVLayerVideoGravityResizeAspectFill;
    [self setNeedsLayout];
    self.player = player;
    self.playerLayer.player = player;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reachedEnd:)
                                                 name:AVPlayerItemDidPlayToEndTimeNotification object:item];
    if (autoPlay) {
        [player play];
        self.playBadge.hidden = YES;
        [self.danmakuView setRunning:YES];
    } else {
        self.playBadge.hidden = YES;
        [self.danmakuView setRunning:NO];
    }
    [self startTicker];
}

- (void)startTicker {
    [self.ticker invalidate];
    __weak typeof(self) weakSelf = self;
    self.ticker = [NSTimer scheduledTimerWithTimeInterval:0.2 repeats:YES block:^(NSTimer *timer) {
        typeof(self) self_ = weakSelf;
        if (!self_ || !self_.player) { return; }
        AVPlayerItem *item = self_.player.currentItem;
        BOOL playing = self_.player.rate > 0 && self_.player.timeControlStatus == AVPlayerTimeControlStatusPlaying;
        if (playing && item.status == AVPlayerItemStatusReadyToPlay && !self_.danmakuView.loaded) {
            [self_.danmakuView loadIfNeeded];
        }
        [self_.danmakuView setRunning:playing];
        double duration = CMTimeGetSeconds(item.duration);
        double current = CMTimeGetSeconds(self_.player.currentTime);
        if (duration > 0 && isfinite(duration)) {
            CGFloat width = self_.progressTrack.bounds.size.width;
            self_.progressFill.frame = CGRectMake(0, 0, width * (current / duration), 3);
            self_.timeLabel.text = [NSString stringWithFormat:@"%d:%02d / %d:%02d",
                                    (int)current / 60, (int)current % 60, (int)duration / 60, (int)duration % 60];
        }
    }];
}

- (void)reachedEnd:(NSNotification *)note {
    [self reportVideoView];
    [self.player seekToTime:kCMTimeZero];
    [self.player play];
}

- (void)reportVideoView {
    if (self.viewReported) { return; }
    self.viewReported = YES;
    NSString *mid = STR(self.moment[@"id"]);
    if (!mid.length) { return; }
    [LGAPI post:@"/video_view" body:@{@"moment_id": mid} completion:^(NSDictionary *json, NSError *error) {
        if (!error && [json[@"view_count"] isKindOfClass:[NSNumber class]]) {
            NSMutableDictionary *m = [self.moment mutableCopy];
            m[@"view_count"] = json[@"view_count"];
            self.moment = m;
        }
    }];
}

- (void)togglePlay {
    if (!self.player) { [self prepare]; return; }
    if (self.player.rate > 0) {
        [self.player pause];
        [self.danmakuView setRunning:NO];
        self.playBadge.hidden = NO;
    } else {
        [self.player play];
        [self.danmakuView setRunning:YES];
        self.playBadge.hidden = YES;
    }
}

- (void)play {
    if (!self.player) {
        self.preloadOnly = NO;
        [self prepare];
        return;
    }
    [self.player play];
    [self.danmakuView setRunning:YES];
    self.playBadge.hidden = YES;
}

- (void)pause {
    [self.player pause];
    [self.danmakuView setRunning:NO];
    if (self.player) { self.playBadge.hidden = NO; }
}

- (UIViewController *)hostViewController {
    UIResponder *responder = self.nextResponder;
    while (responder && ![responder isKindOfClass:[UIViewController class]]) { responder = responder.nextResponder; }
    return (UIViewController *)responder;
}

- (void)fullscreenTapped {
    if (!self.localPath.length) { [self prepare]; return; }
    UIViewController *host = [self hostViewController];
    if (!host) { return; }
    double current = self.player ? CMTimeGetSeconds(self.player.currentTime) : 0;
    if (!isfinite(current) || current < 0) { current = 0; }
    [self pause];
    LGVideoFullscreenViewController *fullscreen = [[LGVideoFullscreenViewController alloc] initWithPath:self.localPath startTime:current moment:self.moment];
    fullscreen.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    fullscreen.onClose = ^(double time) {
        LGVideoCell *cell = weakSelf;
        if (!cell) { return; }
        if (cell.player && time > 0.2) {
            [cell.player seekToTime:CMTimeMakeWithSeconds(time, NSEC_PER_SEC)
                    toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero completionHandler:nil];
        }
        [cell play];
    };
    gForceLandscape = YES;
    [host presentViewController:fullscreen animated:YES completion:nil];
}

- (void)renderTags {
    for (UIView *v in self.tagBar.subviews) { [v removeFromSuperview]; }
    NSArray *tags = self.tags ?: @[];
    self.tagBar.hidden = tags.count == 0;
    CGFloat x = 0;
    for (NSString *tag in tags) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        NSString *title = [NSString stringWithFormat:@"#%@", tag];
        [b setTitle:title forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        b.contentEdgeInsets = UIEdgeInsetsMake(0, 10, 0, 10);
        b.layer.cornerRadius = 11;
        b.layer.cornerCurve = kCACornerCurveContinuous;
        b.backgroundColor = [[UIColor colorWithRed:0.16 green:0.48 blue:0.94 alpha:1] colorWithAlphaComponent:0.16];
        [b setTitleColor:[UIColor colorWithRed:0.32 green:0.66 blue:1 alpha:1] forState:UIControlStateNormal];
        CGSize size = [title sizeWithAttributes:@{NSFontAttributeName: b.titleLabel.font}];
        CGFloat bw = ceil(size.width) + 20;
        b.frame = CGRectMake(x, 1, bw, 22);
        [b addTarget:self action:@selector(tagTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.tagBar addSubview:b];
        x += bw + 8;
    }
    self.tagBar.contentSize = CGSizeMake(x, 24);
}

- (void)applyLiked:(BOOL)liked {
    [self.likeButton setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    self.likeButton.tintColor = liked ? [UIColor colorWithRed:1.0 green:0.16 blue:0.32 alpha:1] : [UIColor whiteColor];
}

- (void)tagTapped:(UIButton *)sender {
    NSString *title = [sender titleForState:UIControlStateNormal];
    title = [title stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([title hasPrefix:@"#"]) { title = [title substringFromIndex:1]; }
    if (!title.length) { return; }
    UIViewController *host = [self hostViewController];
    Class cls = NSClassFromString(@"LGVideoTagViewController");
    if (!host || !cls) { return; }
    UIViewController *page = [[cls alloc] init];
    [page setValue:title forKey:@"tag"];
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [host presentViewController:page animated:YES completion:nil];
}

- (void)danmakuTapped {
    if (!self.danmakuView.mid.length) { LGToast(@"这条视频暂时不能发弹幕"); return; }
    if (!self.player) { LGToast(@"等视频加载好再发弹幕"); return; }
    UIViewController *host = [self hostViewController];
    if (!host) { return; }
    BOOL wasPlaying = self.player.rate > 0;
    [self.player pause];
    [self.danmakuView setRunning:NO];
    self.playBadge.hidden = NO;

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发弹幕"
                                                                 message:@"发送时视频已暂停，发送完成后继续播放"
                                                          preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"说点什么…";
        textField.returnKeyType = UIReturnKeySend;
    }];
    __weak typeof(self) weakSelf = self;
    UIAlertAction *send = [UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        LGVideoCell *cell = weakSelf;
        if (!cell) { return; }
        NSString *text = alert.textFields.firstObject.text;
        [cell.danmakuView sendText:text completion:^(BOOL ok, NSString *error) {
            if (wasPlaying) { [cell play]; }
            if (!ok) { LGToast(error.length ? error : @"弹幕发送失败"); }
        }];
    }];
    UIAlertAction *cancel = [UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        LGVideoCell *cell = weakSelf;
        if (!cell) { return; }
        if (wasPlaying) { [cell play]; }
    }];
    [alert addAction:cancel];
    [alert addAction:send];
    [host presentViewController:alert animated:YES completion:nil];
}

- (void)commentTapped {
    if (self.onComment) { self.onComment(self.moment); }
}

- (void)likeTapped {
    if (self.onLike) { self.onLike(self.moment); }
}

@end
