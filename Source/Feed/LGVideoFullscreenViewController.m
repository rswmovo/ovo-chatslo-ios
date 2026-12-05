#import "LGVideoFullscreenViewController.h"

@implementation LGVideoFullscreenViewController

- (instancetype)initWithPath:(NSString *)path startTime:(double)startTime moment:(NSDictionary *)moment {
    self = [super init];
    if (self) { _path = [path copy]; _startTime = startTime; _moment = moment; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.player = [AVPlayer playerWithURL:[NSURL fileURLWithPath:self.path]];
    self.playerLayer = [AVPlayerLayer playerLayerWithPlayer:self.player];
    self.playerLayer.frame = self.view.bounds;
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
    [self.view.layer addSublayer:self.playerLayer];

    self.danmakuView = [[LGDamakuView alloc] initWithFrame:self.view.bounds];
    __weak typeof(self) weakSelf = self;
    self.danmakuView.timeProvider = ^double {
        LGVideoFullscreenViewController *page = weakSelf;
        return page.player ? CMTimeGetSeconds(page.player.currentTime) : 0;
    };
    [self.danmakuView bindMoment:self.moment];
    [self.view addSubview:self.danmakuView];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(20, 18, 52, 36);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    [close setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    self.playButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.playButton.frame = CGRectMake(0, 0, 62, 62);
    self.playButton.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
    self.playButton.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    self.playButton.layer.cornerRadius = 31;
    [self.playButton setImage:[UIImage systemImageNamed:@"pause.fill"] forState:UIControlStateNormal];
    self.playButton.tintColor = [UIColor whiteColor];
    self.playButton.hidden = YES;
    [self.playButton addTarget:self action:@selector(togglePlay) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.playButton];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(togglePlay)];
    [self.view addGestureRecognizer:tap];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reachedEnd:)
                                                 name:AVPlayerItemDidPlayToEndTimeNotification object:self.player.currentItem];
    if (self.startTime > 0.2) {
        __weak typeof(self) weakSelf = self;
        [self.player seekToTime:CMTimeMakeWithSeconds(self.startTime, NSEC_PER_SEC)
              toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero
              completionHandler:^(BOOL finished) { [weakSelf.player play]; }];
    } else {
        [self.player play];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.playerLayer.frame = self.view.bounds;
    self.danmakuView.frame = self.view.bounds;
    self.playButton.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    gForceLandscape = YES;
    LGSetDeviceOrientation(UIInterfaceOrientationLandscapeRight);
    __weak typeof(self) weakSelf = self;
    [self.danmakuTimer invalidate];
    self.danmakuTimer = [NSTimer scheduledTimerWithTimeInterval:0.2 repeats:YES block:^(NSTimer *timer) {
        LGVideoFullscreenViewController *page = weakSelf;
        if (!page) { return; }
        AVPlayerItem *item = page.player.currentItem;
        BOOL playing = page.player.rate > 0 && page.player.timeControlStatus == AVPlayerTimeControlStatusPlaying;
        if (playing && item.status == AVPlayerItemStatusReadyToPlay && !page.danmakuView.loaded) {
            [page.danmakuView loadIfNeeded];
        }
        [page.danmakuView setRunning:playing];
    }];
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationLandscapeRight; }
- (BOOL)prefersStatusBarHidden { return YES; }

- (void)togglePlay {
    if (self.player.rate > 0) {
        [self.player pause];
        [self.danmakuView setRunning:NO];
        self.playButton.hidden = NO;
        [self.playButton setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
    } else {
        [self.player play];
        [self.danmakuView setRunning:YES];
        self.playButton.hidden = YES;
    }
}

- (void)reachedEnd:(NSNotification *)note {
    [self.player seekToTime:kCMTimeZero];
    [self.player play];
}

- (void)closeTapped {
    double current = self.player ? CMTimeGetSeconds(self.player.currentTime) : self.startTime;
    [self.danmakuTimer invalidate];
    self.danmakuTimer = nil;
    [self.danmakuView setRunning:NO];
    [self.player pause];
    [self dismissViewControllerAnimated:YES completion:^{
        gForceLandscape = NO;
        LGSetDeviceOrientation(UIInterfaceOrientationPortrait);
        if (self.onClose) { self.onClose(current); }
    }];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self.danmakuTimer invalidate];
    [self.danmakuView setRunning:NO];
    [self.player pause];
}

@end
