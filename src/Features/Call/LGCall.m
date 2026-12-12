#import "LGUmbrella.h"

#pragma mark - 语音 / 视频通话

@interface CallViewController () <AVCaptureVideoDataOutputSampleBufferDelegate>
@property (nonatomic, assign) NSInteger peer;
@property (nonatomic, copy) NSString *peerName;
@property (nonatomic, copy) NSString *kind;
@property (nonatomic, copy) NSString *room;
@property (nonatomic, assign) BOOL incoming;
@property (nonatomic, assign) BOOL active;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *timerLabel;
@property (nonatomic, strong) NSMutableArray *actionButtons;
@property (nonatomic, strong) NSTimer *tickTimer;
@property (nonatomic, strong) NSTimer *ringTimer;
@property (nonatomic, assign) NSInteger seconds;
@property (nonatomic, strong) AVCaptureSession *capture;
@property (nonatomic, strong) AVCaptureVideoPreviewLayer *preview;
@end


@implementation CallViewController

+ (CallViewController *)current { return gCurrentCall; }

- (instancetype)initWithPeer:(NSInteger)peer name:(NSString *)name kind:(NSString *)kind
                        room:(NSString *)room incoming:(BOOL)incoming {
    self = [super init];
    if (!self) { return nil; }
    _peer = peer;
    _peerName = [name copy];
    _kind = [kind isEqualToString:@"video"] ? @"video" : @"voice";
    _room = [room copy];
    _incoming = incoming;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    gCurrentCall = self;
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    self.view.backgroundColor = [UIColor colorWithRed:0.06 green:0.05 blue:0.08 alpha:1.0];

    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake(w / 2 - 48, 110, 96, 96)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = 48;
    avatar.clipsToBounds = YES;
    [self.view addSubview:avatar];
    UILabel *initial = LBL(avatar.bounds, self.peerName.length ? [self.peerName substringToIndex:1] : @"?",
                           34, UIFontWeightBold, [UIColor whiteColor]);
    initial.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:initial];

    UILabel *name = LBL(CGRectMake(24, 220, w - 48, 32), self.peerName ?: @"对方", 24, UIFontWeightSemibold, [UIColor whiteColor]);
    name.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:name];

    self.statusLabel = LBL(CGRectMake(24, 258, w - 48, 22), @"", 14, UIFontWeightRegular,
                           [UIColor colorWithWhite:1 alpha:0.7]);
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];

    self.timerLabel = LBL(CGRectMake(24, 282, w - 48, 20), @"", 13, UIFontWeightMedium,
                          [UIColor colorWithWhite:1 alpha:0.55]);
    self.timerLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.timerLabel];

    self.actionButtons = [NSMutableArray array];
    CGFloat baseY = h - 170;
    if (self.incoming) {
        self.statusLabel.text = self.kind.length && [self.kind isEqualToString:@"video"] ? @"邀请你视频通话" : @"邀请你语音通话";
        [self buttonAt:CGPointMake(w / 2 - 110, baseY) color:[UIColor colorWithRed:0.86 green:0.20 blue:0.24 alpha:1]
                  image:@"phone.down.fill" action:@selector(rejectTapped) title:@"拒绝"];
        [self buttonAt:CGPointMake(w / 2 + 110, baseY) color:[UIColor colorWithRed:0.09 green:0.66 blue:0.34 alpha:1]
                  image:@"phone.fill" action:@selector(acceptTapped) title:@"接听"];
        [self startRinging];
    } else {
        self.statusLabel.text = @"正在呼叫…";
        [self buttonAt:CGPointMake(w / 2, baseY) color:[UIColor colorWithRed:0.86 green:0.20 blue:0.24 alpha:1]
                  image:@"phone.down.fill" action:@selector(cancelTapped) title:@"取消"];
        [self placeOutgoingCall];
    }

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(signal:) name:@"LGCallSignal" object:nil];
}

- (void)buttonAt:(CGPoint)center color:(UIColor *)color image:(NSString *)image action:(SEL)action title:(NSString *)title {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = CGRectMake(center.x - 38, center.y - 38, 76, 76);
    button.backgroundColor = color;
    button.layer.cornerRadius = 38;
    [button setImage:[UIImage systemImageNamed:image] forState:UIControlStateNormal];
    button.tintColor = [UIColor whiteColor];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    button.accessibilityLabel = title;
    [self.view addSubview:button];
    [self.actionButtons addObject:button];
    return;

}

- (void)startRinging {
    [UIImpactFeedbackGenerator new];
    self.ringTimer = [NSTimer scheduledTimerWithTimeInterval:1.4 repeats:YES block:^(NSTimer *timer) {
        UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
        [gen impactOccurred];
        [gen prepare];
    }];
}

- (void)stopRinging {
    [self.ringTimer invalidate];
    self.ringTimer = nil;
}

- (void)placeOutgoingCall {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/call" body:@{@"to": @(self.peer), @"kind": self.kind}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.statusLabel.text = error ? @"服务器未连接，暂时无法呼叫" : @"呼叫失败";
            self_.timerLabel.text = @"请检查后端服务";
            [self_ finishAfter:2.2];
            return;
        }
        NSString *room = STR(json[@"room"]);
        if (room.length) { self_.room = room; }
        [self_ startCallTimer:60 countdown:YES];
    }];
}

- (void)startCallTimer:(NSInteger)limit countdown:(BOOL)countdown {
    [self.tickTimer invalidate];
    self.seconds = countdown ? limit : 0;
    __weak typeof(self) weakSelf = self;
    self.tickTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *timer) {
        typeof(self) self_ = weakSelf;
        if (!self_ || self_.finished) { return; }
        if (countdown) {
            self_.seconds -= 1;
            self_.timerLabel.text = [NSString stringWithFormat:@"%ld 秒后自动取消", (long)MAX(0, self_.seconds)];
            if (self_.seconds <= 0) {
                [self_ cancelWithReason:@"no_answer"];
            }
        } else {
            self_.seconds += 1;
            self_.timerLabel.text = [NSString stringWithFormat:@"%02ld:%02ld", (long)(self_.seconds / 60), (long)(self_.seconds % 60)];
        }
    }];
}

- (void)acceptTapped {
    [self stopRinging];
    [LGAPI post:@"/call_reply" body:@{@"to": @(self.peer), @"room": self.room ?: @"",
                                      @"action": @"accept", @"kind": self.kind}
      completion:^(NSDictionary *json, NSError *error) { }];
    [self becomeActive];
}

- (void)rejectTapped {
    [self stopRinging];
    [LGAPI post:@"/call_reply" body:@{@"to": @(self.peer), @"room": self.room ?: @"",
                                      @"action": @"reject", @"kind": self.kind}
      completion:^(NSDictionary *json, NSError *error) { }];
    [self finishAfter:0];
}

- (void)cancelTapped { [self cancelWithReason:nil]; }

- (void)cancelWithReason:(NSString *)reason {
    NSMutableDictionary *body = [@{@"to": @(self.peer), @"room": self.room ?: @""} mutableCopy];
    if (reason.length) { body[@"reason"] = reason; body[@"kind"] = self.kind; }
    [LGAPI post:@"/call_cancel" body:body completion:^(NSDictionary *json, NSError *error) { }];
    [self finishAfter:0];
}

- (void)hangupTapped {
    [LGAPI post:@"/call_end" body:@{@"to": @(self.peer), @"room": self.room ?: @""}
      completion:^(NSDictionary *json, NSError *error) { }];
    [self finishAfter:0];
}

- (void)becomeActive {
    if (self.active) { return; }
    self.active = YES;
    self.statusLabel.text = @"通话中";
    [self.actionButtons makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [self.actionButtons removeAllObjects];
    [self startCallTimer:0 countdown:NO];

    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    CGFloat y = h - 170;
    [self buttonAt:CGPointMake(w / 2 - 110, y) color:[UIColor colorWithWhite:1 alpha:0.16]
              image:@"mic.slash.fill" action:@selector(muteTapped) title:@"静音"];
    [self buttonAt:CGPointMake(w / 2, y) color:[UIColor colorWithRed:0.86 green:0.20 blue:0.24 alpha:1]
              image:@"phone.down.fill" action:@selector(hangupTapped) title:@"挂断"];
    [self buttonAt:CGPointMake(w / 2 + 110, y) color:[UIColor colorWithWhite:1 alpha:0.16]
              image:@"speaker.wave.2.fill" action:@selector(speakerTapped) title:@"扬声器"];

    if ([self.kind isEqualToString:@"video"]) { [self startCameraPreview]; }
}

- (void)muteTapped {
    LGToast(@"已静音（本端）");
}

- (void)speakerTapped {
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayAndRecord mode:AVAudioSessionModeVoiceChat
                options:AVAudioSessionCategoryOptionDefaultToSpeaker error:nil];
    [session setActive:YES error:nil];
    LGToast(@"已切换到扬声器");
}

- (void)startCameraPreview {
    AVCaptureSession *session = [[AVCaptureSession alloc] init];
    session.sessionPreset = AVCaptureSessionPresetMedium;
    AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithDeviceType:AVCaptureDeviceTypeBuiltInWideAngleCamera
                                                                 mediaType:AVMediaTypeVideo position:AVCaptureDevicePositionFront];
    if (!device) { return; }
    AVCaptureDeviceInput *input = [AVCaptureDeviceInput deviceInputWithDevice:device error:nil];
    if (input && [session canAddInput:input]) { [session addInput:input]; }
    self.capture = session;
    self.preview = [AVCaptureVideoPreviewLayer layerWithSession:session];
    self.preview.frame = CGRectMake(16, 320, self.view.bounds.size.width - 32, 260);
    self.preview.videoGravity = AVLayerVideoGravityResizeAspectFill;
    self.preview.cornerRadius = 20;
    self.preview.masksToBounds = YES;
    [self.view.layer insertSublayer:self.preview atIndex:0];
    [session startRunning];
}

- (void)finishAfter:(double)delay {
    if (self.finished) { return; }
    self.finished = YES;
    [self stopRinging];
    [self.tickTimer invalidate];
    [self.capture stopRunning];
    /* 通话结束把音频会话切回媒体播放，否则之后刷视频会没声音 */
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback
                                     withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (gCurrentCall == self) { gCurrentCall = nil; }
        [self dismissViewControllerAnimated:YES completion:^{
            if (self.onFinish) { self.onFinish(); }
        }];
    });
}

- (void)signal:(NSNotification *)note {
    NSDictionary *event = note.object;
    if (![event isKindOfClass:[NSDictionary class]]) { return; }
    NSString *action = STR(event[@"action"]);
    NSString *room = STR(event[@"room"]);
    if (room.length && self.room.length && ![room isEqualToString:self.room]) { return; }
    if ([action isEqualToString:@"accept"]) {
        [self stopRinging];
        [self becomeActive];
    } else if ([action isEqualToString:@"reject"]) {
        self.statusLabel.text = @"对方已拒绝";
        [self finishAfter:1.4];
    } else if ([action isEqualToString:@"busy"]) {
        self.statusLabel.text = @"对方正在通话中";
        [self finishAfter:1.4];
    } else if ([action isEqualToString:@"end"]) {
        self.statusLabel.text = self.active ? @"通话已结束" : @"对方已挂断";
        [self finishAfter:1.2];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopRinging];
    [self.tickTimer invalidate];
    [self.capture stopRunning];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
