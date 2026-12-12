#import "LGUmbrella.h"

#pragma mark - 简易全屏播放器（论坛视频）

@implementation LGSimpleVideoViewController {
    AVPlayer *_player;
    AVPlayerLayer *_layer;
    UILabel *_status;
    BOOL _ready;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];

    _status = LBL(CGRectMake(30, 0, self.view.bounds.size.width - 60, 24), @"视频下载中…", 14, UIFontWeightRegular,
                  [[UIColor whiteColor] colorWithAlphaComponent:0.75]);
    _status.textAlignment = NSTextAlignmentCenter;
    _status.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
    _status.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [self.view addSubview:_status];

    _player = [AVPlayer playerWithPlayerItem:nil];
    _layer = [AVPlayerLayer playerLayerWithPlayer:_player];
    _layer.frame = self.view.bounds;
    _layer.videoGravity = AVLayerVideoGravityResizeAspect;
    [self.view.layer addSublayer:_layer];

    UIButton *close = BTN(CGRectMake(16, 48, 40, 40), @"", self, @selector(closeSelf));
    [close setImage:LGIconImage(@"xmark", 18) forState:UIControlStateNormal];
    close.tintColor = [UIColor whiteColor];
    close.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.15];
    close.layer.cornerRadius = 20;
    [self.view addSubview:close];

    [self download];
}

- (void)download {
    NSString *url = self.videoURL.absoluteString;
    if (!url.length) { _status.text = @"这条帖子没有视频地址"; return; }
    __weak typeof(self) weakSelf = self;
    [LGMedia videoFor:url progress:^(double value) {
        typeof(self) self_ = weakSelf;
        if (self_) { self_->_status.text = [NSString stringWithFormat:@"视频下载中 %.0f%%", value * 100]; }
    } completion:^(NSString *path, NSString *errorText) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!path.length) {
            self_->_status.text = [NSString stringWithFormat:@"视频下载失败：%@", errorText.length ? errorText : @"未知错误"];
            return;
        }
        self_->_status.hidden = YES;
        AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL fileURLWithPath:path]];
        [self_->_player replaceCurrentItemWithPlayerItem:item];
        [self_->_player play];
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    _layer.frame = self.view.bounds;
}

- (void)closeSelf {
    [_player pause];
    [self dismissViewControllerAnimated:YES completion:nil];
}


@end
