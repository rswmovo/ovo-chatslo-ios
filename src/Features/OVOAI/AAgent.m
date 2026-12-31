#import "ACore.h"
#import "LGExterns.h"
#import "Core/LGAPI.h"

#pragma mark 应用内动作：真去聊天软件里发消息、发帖、改设置

static int AScopeLevel(void) {
    id v = [[AStore shared] get:@"agent.scope"];
    if (!v) return 2;                 /* 默认：全部访问 */
    return [v intValue];
}

static BOOL AGroupEnabled(NSString *g) {
    if (!g.length) return YES;
    id v = [[AStore shared] get:g];
    return v ? [v boolValue] : YES;   /* 默认：全部开启 */
}

static BOOL AAllowedByScope(NSString *name) {
    int s = AScopeLevel();
    if (s >= 2) return YES;
    BOOL inApp = [name hasPrefix:@"app_"] || [name isEqualToString:@"say"] ||
                 [name isEqualToString:@"ask"] || [name isEqualToString:@"ask_user"] ||
                 [name isEqualToString:@"wait"] || [name isEqualToString:@"log"] ||
                 [name isEqualToString:@"logs"];
    if (s == 0) return inApp;
    NSArray *deep = @[@"shell", @"terminal", @"sh", @"serve", @"web_serve", @"mysql", @"php", @"php_run", @"db"];
    return ![deep containsObject:name];
}
#import <AVFoundation/AVFoundation.h>
#import <CoreBluetooth/CoreBluetooth.h>
#import <CoreLocation/CoreLocation.h>
#import <WebKit/WebKit.h>
#import <AudioToolbox/AudioToolbox.h>
#import <UserNotifications/UserNotifications.h>
#import <Photos/Photos.h>
#import <JavaScriptCore/JavaScriptCore.h>

@class ARender;

@interface AAgent () {
    ARender *_render;
    NSString *_lastEmit;
    NSString *_lastResult;
    BOOL _resultPending;
    void (^_pendDone)(NSString *);
}
@end

@interface AAgent (Ops)
- (BOOL)opsHandled:(NSString *)name arg:(NSString *)arg;
@end

@interface AAgent (Extra)
+ (void)keepPhoto:(UIImage *)img;
+ (NSString *)schemeForApp:(NSString *)raw;
+ (NSDictionary *)appSchemes;
+ (NSString *)appMatchIn:(NSString *)text;
+ (NSArray<NSString *> *)candidateSchemes:(NSString *)name;
- (void)run:(NSString *)body;
- (void)emit:(NSString *)line;
- (BOOL)setTorch:(BOOL)on why:(NSString **)why;
- (NSString *)titleFor:(NSString *)act;
- (void)startRecord:(double)sec;
- (void)callAction:(NSString *)act arg:(NSString *)arg done:(void (^)(NSString *result))done;
- (void)runScript:(NSString *)src done:(void (^)(NSString *result))done;
- (void)downloadTo:(NSString *)raw;
- (void)openLastFile;
- (void)saveLastFile;
- (void)shareLastFile;
- (void)showFilePanel;
- (NSString *)sniffExt:(NSString *)path;
- (BOOL)fileReady;
- (void)dlStatus;
- (void)dlCancel;
- (void)renameLast:(NSString *)newname;
- (void)deleteLastFile;
- (void)listDownloadDir;
- (void)dirsOverview;
- (void)saveLastPhotoToAlbum;
- (void)deleteLastPhoto;
- (void)simulateRequest:(NSString *)spec;
- (void)showNetlog;
- (void)logNet:(NSString *)method url:(NSString *)url code:(NSInteger)code ms:(NSInteger)ms
          body:(NSString *)body headers:(NSString *)headers preview:(NSString *)preview;
- (NSMutableArray *)netlog;
- (void)saved:(UIImage *)img didFinishSavingWithError:(NSError *)err context:(void *)ctx;
@end

#pragma mark - 应用内浏览器

@interface AAgentBrowserController : UIViewController <WKNavigationDelegate>
@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, strong) WKWebView *web;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UIView *bar;
@property (nonatomic, strong) UIProgressView *prog;
@end

@implementation AAgentBrowserController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ASurface();

    _bar = [UIView new];
    _bar.backgroundColor = ASurfaceTop();
    [self.view addSubview:_bar];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = AText();
    close.tag = 1;
    [close addTarget:self action:@selector(shut) forControlEvents:UIControlEventTouchUpInside];
    [_bar addSubview:close];

    _titleLbl = ALabel(CGRectZero, @"", 13, UIFontWeightMedium, AText());
    _titleLbl.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [_bar addSubview:_titleLbl];

    _prog = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    _prog.progressTintColor = APrimary();
    _prog.trackTintColor = AOutline();
    [_bar addSubview:_prog];

    _web = [[WKWebView alloc] initWithFrame:CGRectZero configuration:[WKWebViewConfiguration new]];
    _web.navigationDelegate = self;
    _web.backgroundColor = ASurface();
    _web.opaque = NO;
    [self.view addSubview:_web];

    NSURL *u = [NSURL URLWithString:_urlString];
    _titleLbl.text = u.host.length ? u.host : _urlString;
    if (u) [_web loadRequest:[NSURLRequest requestWithURL:u]];
}

- (void)shut { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;
    CGFloat bh = safe.top + 48;
    _bar.frame = CGRectMake(0, 0, w, bh);
    [self.view viewWithTag:1].frame = CGRectMake(8, safe.top + 6, 36, 36);
    _titleLbl.frame = CGRectMake(50, safe.top + 14, w - 100, 20);
    _prog.frame = CGRectMake(0, bh - 2, w, 2);
    _web.frame = CGRectMake(0, bh, w, h - bh);
}

- (void)webView:(WKWebView *)wv didStartProvisionalNavigation:(WKNavigation *)n { _prog.progress = 0.15; }
- (void)webView:(WKWebView *)wv didFinishNavigation:(WKNavigation *)n {
    _prog.progress = 1;
    _titleLbl.text = wv.title.length ? wv.title : _titleLbl.text;
}
- (void)webView:(WKWebView *)wv didFailProvisionalNavigation:(WKNavigation *)n withError:(NSError *)e {
    _prog.progress = 0;
    _titleLbl.text = @"打不开这个网址";
}

@end

#pragma mark - 相机

@interface AAgentCameraController : UIViewController <AVCapturePhotoCaptureDelegate>
@property (nonatomic, strong) AVCaptureSession *session;
@property (nonatomic, strong) AVCapturePhotoOutput *out;
@property (nonatomic, strong) AVCaptureVideoPreviewLayer *preview;
@property (nonatomic, strong) UIView *stage;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, strong) UIImageView *thumb;
@end

@implementation AAgentCameraController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];

    _stage = [UIView new];
    _stage.backgroundColor = [UIColor blackColor];
    [self.view addSubview:_stage];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = [UIColor whiteColor];
    close.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
    ARound(close, 18);
    close.tag = 2;
    [close addTarget:self action:@selector(shut) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    UIButton *shutter = [UIButton buttonWithType:UIButtonTypeCustom];
    shutter.backgroundColor = [UIColor whiteColor];
    ARound(shutter, 32);
    shutter.tag = 3;
    [shutter addTarget:self action:@selector(shoot) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:shutter];

    _hint = ALabel(CGRectZero, @"点中间按钮拍一张", 12, UIFontWeightMedium,
                   [[UIColor whiteColor] colorWithAlphaComponent:0.65]);
    _hint.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:_hint];

    _thumb = [UIImageView new];
    _thumb.contentMode = UIViewContentModeScaleAspectFill;
    _thumb.clipsToBounds = YES;
    _thumb.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.08];
    ARound(_thumb, 10);
    _thumb.hidden = YES;
    [self.view addSubview:_thumb];

    [self setupSession];
}

- (void)setupSession {
    AVCaptureSession *s = [AVCaptureSession new];
    s.sessionPreset = AVCaptureSessionPresetPhoto;
    AVCaptureDevice *cam = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    if (!cam) { _hint.text = @"这台设备没有相机"; return; }
    NSError *e = nil;
    AVCaptureDeviceInput *in = [AVCaptureDeviceInput deviceInputWithDevice:cam error:&e];
    if (!in || e) { _hint.text = @"相机打不开"; return; }
    if ([s canAddInput:in]) [s addInput:in];
    _out = [AVCapturePhotoOutput new];
    if ([s canAddOutput:_out]) [s addOutput:_out];
    _session = s;

    _preview = [AVCaptureVideoPreviewLayer layerWithSession:s];
    _preview.videoGravity = AVLayerVideoGravityResizeAspectFill;
    [_stage.layer addSublayer:_preview];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [s startRunning];
    });
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;
    _stage.frame = CGRectMake(0, 0, w, h);
    _preview.frame = _stage.bounds;
    [self.view viewWithTag:2].frame = CGRectMake(14, safe.top + 8, 36, 36);
    [self.view viewWithTag:3].frame = CGRectMake((w - 64) / 2, h - safe.bottom - 96, 64, 64);
    _hint.frame = CGRectMake(20, h - safe.bottom - 26, w - 40, 16);
    _thumb.frame = CGRectMake(w - 14 - 56, h - safe.bottom - 108, 56, 72);
}

- (void)shut {
    if (_session) {
        AVCaptureSession *s = _session;
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{ [s stopRunning]; });
    }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)shoot {
    if (!_out) { _hint.text = @"相机不可用"; return; }
    [_out capturePhotoWithSettings:[AVCapturePhotoSettings photoSettings] delegate:self];
    AudioServicesPlaySystemSound(1108);
}

- (void)captureOutput:(AVCapturePhotoOutput *)output
    didFinishProcessingPhoto:(AVCapturePhoto *)photo
                       error:(NSError *)error {
    if (error || !photo) { _hint.text = @"这张没拍上"; return; }
    UIImage *img = [UIImage imageWithData:[photo fileDataRepresentation]];
    if (!img) return;
    [AAgent keepPhoto:img];
    dispatch_async(dispatch_get_main_queue(), ^{
        self.thumb.image = img;
        self.thumb.hidden = NO;
        self.hint.text = @"已拍下，可以让 AI 存到相册";
    });
}

@end

#pragma mark - 蓝牙

@interface AAgentBTController : UIViewController <CBCentralManagerDelegate, UITableViewDelegate, UITableViewDataSource>
@property (nonatomic, strong) CBCentralManager *central;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UILabel *state;
@property (nonatomic, strong) NSMutableArray<CBPeripheral *> *found;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *rssis;
@property (nonatomic, strong) UIActivityIndicatorView *sp;
@end

@implementation AAgentBTController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ASurface();
    _found = [NSMutableArray array];
    _rssis = [NSMutableArray array];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = AText();
    close.tag = 9;
    [close addTarget:self action:@selector(shut) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    UILabel *t = ALabel(CGRectZero, @"附近的蓝牙设备", 17, UIFontWeightBold, AText());
    t.tag = 10;
    [self.view addSubview:t];

    _state = ALabel(CGRectZero, @"正在请求蓝牙权限…", 12, UIFontWeightRegular, ASub());
    _state.numberOfLines = 2;
    _state.tag = 11;
    [self.view addSubview:_state];

    _sp = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _sp.color = APrimary();
    _sp.tag = 12;
    [self.view addSubview:_sp];

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.07];
    _table.delegate = self;
    _table.dataSource = self;
    _table.rowHeight = 60;
    [self.view addSubview:_table];

    _central = [[CBCentralManager alloc] initWithDelegate:self queue:dispatch_get_main_queue()
                                                  options:@{ CBCentralManagerOptionShowPowerAlertKey: @YES }];
}

- (void)shut {
    if (_central.isScanning) [_central stopScan];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;
    [self.view viewWithTag:9].frame = CGRectMake(w - 14 - 36, safe.top + 8, 36, 36);
    [self.view viewWithTag:10].frame = CGRectMake(18, safe.top + 12, w - 90, 24);
    _state.frame = CGRectMake(18, safe.top + 42, w - 90, 34);
    _sp.frame = CGRectMake(w - 14 - 24, safe.top + 46, 24, 24);
    _table.frame = CGRectMake(0, safe.top + 82, w, h - safe.top - 82);
}

- (void)centralManagerDidUpdateState:(CBCentralManager *)c {
    NSString *s = @"";
    BOOL can = NO;
    if (c.state == CBManagerStatePoweredOn) { s = @"已开启扫描，下面会陆续出现附近设备"; can = YES; }
    else if (c.state == CBManagerStateUnauthorized) s = @"蓝牙权限被拒绝了，去系统设置里允许";
    else if (c.state == CBManagerStateUnsupported) s = @"这台设备不支持蓝牙";
    else if (c.state == CBManagerStatePoweredOff) s = @"系统蓝牙是关着的，先打开蓝牙";
    else s = @"蓝牙状态未知，稍等一下";
    _state.text = s;
    if (can) {
        [_sp startAnimating];
        [c scanForPeripheralsWithServices:nil options:@{ CBCentralManagerScanOptionAllowDuplicatesKey: @NO }];
    } else {
        [_sp stopAnimating];
    }
}

- (void)centralManager:(CBCentralManager *)c
 didDiscoverPeripheral:(CBPeripheral *)p
     advertisementData:(NSDictionary *)d
                  RSSI:(NSNumber *)rssi {
    for (CBPeripheral *x in _found) if ([x.identifier isEqual:p.identifier]) return;
    if (_found.count > 40) return;
    [_found addObject:p];
    [_rssis addObject:rssi ?: @(-99)];
    [_table reloadData];
    _state.text = [NSString stringWithFormat:@"已发现 %ld 个设备", (long)_found.count];
}

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)_found.count; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"bt"];
    if (!c) {
        c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"bt"];
        c.backgroundColor = [UIColor clearColor];
        c.textLabel.textColor = AText();
        c.textLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        c.detailTextLabel.textColor = ASub();
        c.detailTextLabel.font = [UIFont systemFontOfSize:11];
        c.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    CBPeripheral *p = _found[(NSUInteger)ip.row];
    c.textLabel.text = p.name.length ? p.name : @"（未命名设备）";
    c.detailTextLabel.text = [NSString stringWithFormat:@"信号 %@ dBm · %@",
                                                        _rssis[(NSUInteger)ip.row], p.identifier.UUIDString];
    return c;
}

@end

#pragma mark - 定位

@interface AAgentLocator : NSObject <CLLocationManagerDelegate>
@property (nonatomic, strong) CLLocationManager *m;
@property (nonatomic, copy) void (^done)(NSString *line);
@end

@implementation AAgentLocator

- (void)start:(void (^)(NSString *))done {
    _done = [done copy];
    _m = [CLLocationManager new];
    _m.delegate = self;
    _m.desiredAccuracy = kCLLocationAccuracyHundredMeters;
    CLAuthorizationStatus st = kCLAuthorizationStatusNotDetermined;
    if (@available(iOS 14.0, *)) st = _m.authorizationStatus;
    else st = [CLLocationManager authorizationStatus];
    if (st == kCLAuthorizationStatusDenied || st == kCLAuthorizationStatusRestricted) {
        if (_done) _done(@"定位权限被拒绝了");
        return;
    }
    [_m requestWhenInUseAuthorization];
    [_m startUpdatingLocation];
}

- (void)locationManager:(CLLocationManager *)m didUpdateLocations:(NSArray<CLLocation *> *)locs {
    CLLocation *l = locs.lastObject;
    if (!l) return;
    [m stopUpdatingLocation];
    void (^cb)(NSString *) = _done;
    _done = nil;
    if (!cb) return;
    cb([NSString stringWithFormat:@"当前位置 %.4f, %.4f", l.coordinate.latitude, l.coordinate.longitude]);
    CLGeocoder *g = [CLGeocoder new];
    [g reverseGeocodeLocation:l completionHandler:^(NSArray<CLPlacemark *> *pm, NSError *e) {
        CLPlacemark *p = pm.firstObject;
        if (!p) return;
        NSMutableString *a = [NSMutableString string];
        if (p.locality.length) [a appendString:p.locality];
        if (p.subLocality.length) [a appendString:p.subLocality];
        if (p.name.length) [a appendString:p.name];
        if (a.length) cb([NSString stringWithFormat:@"大概在 %@", a]);
    }];
}

- (void)locationManager:(CLLocationManager *)m didFailWithError:(NSError *)e {
    [m stopUpdatingLocation];
    if (_done) _done([NSString stringWithFormat:@"没拿到位置：%@", e.localizedDescription]);
    _done = nil;
}

- (void)locationManagerDidChangeAuthorization:(CLLocationManager *)m {
    CLAuthorizationStatus st = kCLAuthorizationStatusNotDetermined;
    if (@available(iOS 14.0, *)) st = m.authorizationStatus;
    if (st == kCLAuthorizationStatusDenied || st == kCLAuthorizationStatusRestricted) {
        if (_done) _done(@"定位权限被拒绝了");
        _done = nil;
    }
}

@end

#pragma mark - 下载器

@interface AAgentDownloader : NSObject <NSURLSessionDownloadDelegate>
@property (nonatomic, copy) void (^onProgress)(double p);
@property (nonatomic, copy) void (^onDone)(NSString *path, NSError *err);
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, copy) NSString *dest;
@property (nonatomic, assign) NSInteger lastStep;
@property (nonatomic, strong) NSURLSessionDownloadTask *task;
@property (nonatomic, assign) double progress;
@end

@implementation AAgentDownloader

- (void)cancel {
    [_task cancel];
    [_session invalidateAndCancel];
    _onProgress = nil;
    _onDone = nil;
}

- (void)start:(NSString *)urlString dest:(NSString *)dest {
    _dest = dest;
    _lastStep = -1;
    NSURL *u = [NSURL URLWithString:urlString];
    if (!u) {
        if (_onDone) _onDone(nil, [NSError errorWithDomain:@"ovo" code:1
                                                  userInfo:@{ NSLocalizedDescriptionKey: @"网址不对" }]);
        return;
    }
    NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
    cfg.timeoutIntervalForRequest = 30;
    cfg.HTTPAdditionalHeaders = @{ @"User-Agent": @"Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) "
                                   @"AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1" };
    _session = [NSURLSession sessionWithConfiguration:cfg delegate:self delegateQueue:nil];
    _task = [_session downloadTaskWithURL:u];
    [_task resume];
}

- (void)URLSession:(NSURLSession *)s downloadTask:(NSURLSessionDownloadTask *)t
        didWriteData:(int64_t)written totalBytesWritten:(int64_t)total totalBytesExpectedToWrite:(int64_t)exp {
    if (exp <= 0) return;
    double p = (double)total / (double)exp;
    _progress = p;
    if (_onProgress) _onProgress(p);
}

- (void)URLSession:(NSURLSession *)s downloadTask:(NSURLSessionDownloadTask *)t
        didFinishDownloadingToURL:(NSURL *)loc {
    NSError *e = nil;
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm removeItemAtPath:_dest error:nil];
    if (![fm moveItemAtURL:loc toURL:[NSURL fileURLWithPath:_dest] error:&e]) {
        if (_onDone) _onDone(nil, e);
        return;
    }
    if (_onDone) _onDone(_dest, nil);
    _onDone = nil;
}

- (void)URLSession:(NSURLSession *)s task:(NSURLSessionTask *)t didCompleteWithError:(NSError *)e {
    if (e && _onDone) _onDone(nil, e);
    [_session finishTasksAndInvalidate];
}

@end

#pragma mark - 文件面板

@interface AAgentFilePanel : UIViewController
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *sizeText;
@property (nonatomic, copy) void (^onOpen)(void);
@property (nonatomic, copy) void (^onSave)(void);
@property (nonatomic, copy) void (^onShare)(void);
@end

@implementation AAgentFilePanel

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.45];

    UIView *card = [UIView new];
    card.backgroundColor = ASurfaceHigh();
    card.tag = 1;
    ARound(card, 22);
    [self.view addSubview:card];

    UILabel *t = ALabel(CGRectZero, @"下载完成", 16, UIFontWeightBold, AText());
    t.tag = 2;
    [card addSubview:t];

    UILabel *n = ALabel(CGRectZero, [NSString stringWithFormat:@"%@\n%@", _name ?: @"文件", _sizeText ?: @""],
                        12, UIFontWeightRegular, ASub());
    n.numberOfLines = 2;
    n.tag = 3;
    [card addSubview:n];

    NSArray *titles = @[ @"打开", @"保存到「文件」", @"分享", @"取消" ];
    for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.tag = 10 + i;
        [b setTitle:titles[(NSUInteger)i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:15 weight:i == 3 ? UIFontWeightRegular : UIFontWeightMedium];
        [b setTitleColor:i == 3 ? ASub() : (i == 0 ? AOnPrimary() : AText()) forState:UIControlStateNormal];
        b.backgroundColor = i == 0 ? APrimary() : ASurfaceTop();
        ARound(b, 14);
        [b addTarget:self action:@selector(tap:) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:b];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;
    CGFloat ch = safe.bottom + 24 + 22 + 46 + 4 * 58 + 3 * 8 + 10;
    UIView *card = [self.view viewWithTag:1];
    card.frame = CGRectMake(12, h - ch - 10, w - 24, ch);
    CGFloat cw = card.bounds.size.width;
    [card viewWithTag:2].frame = CGRectMake(18, 22, cw - 36, 22);
    [card viewWithTag:3].frame = CGRectMake(18, 46 + 2, cw - 36, 34);
    CGFloat y = 22 + 46 + 36;
    for (NSInteger i = 0; i < 4; i++) {
        [card viewWithTag:10 + i].frame = CGRectMake(14, y, cw - 28, 58 - 10);
        y += 58;
    }
}

- (void)tap:(UIButton *)b {
    NSInteger i = b.tag - 10;
    [self dismissViewControllerAnimated:YES completion:^{
        if (i == 0 && self.onOpen) self.onOpen();
        else if (i == 1 && self.onSave) self.onSave();
        else if (i == 2 && self.onShare) self.onShare();
    }];
}

@end

#pragma mark - 预览

@interface AAgentPreviewController : UIViewController
@property (nonatomic, copy) NSString *path;
@end

@implementation AAgentPreviewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ASurface();

    UIView *bar = [UIView new];
    bar.backgroundColor = ASurfaceTop();
    bar.tag = 1;
    [self.view addSubview:bar];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = AText();
    close.tag = 2;
    [close addTarget:self action:@selector(shut) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:close];

    UILabel *t = ALabel(CGRectZero, _path.lastPathComponent, 13, UIFontWeightMedium, AText());
    t.lineBreakMode = NSLineBreakByTruncatingMiddle;
    t.tag = 3;
    [bar addSubview:t];

    NSString *ext = _path.pathExtension.lowercaseString;
    NSArray *imgExt = @[ @"png", @"jpg", @"jpeg", @"gif", @"webp", @"heic", @"bmp" ];
    if ([imgExt containsObject:ext]) {
        UIScrollView *sc = [UIScrollView new];
        sc.tag = 4;
        [self.view addSubview:sc];
        UIImageView *iv = [[UIImageView alloc] initWithImage:[UIImage imageWithContentsOfFile:_path]];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.tag = 5;
        [sc addSubview:iv];
    } else {
        WKWebView *wv = [[WKWebView alloc] initWithFrame:CGRectZero];
        wv.backgroundColor = ASurface();
        wv.opaque = NO;
        wv.tag = 6;
        [self.view addSubview:wv];
        NSURL *u = [NSURL fileURLWithPath:_path];
        [wv loadFileURL:u allowingReadAccessToURL:[u URLByDeletingLastPathComponent]];
    }
}

- (void)shut { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;
    CGFloat bh = safe.top + 48;
    [self.view viewWithTag:1].frame = CGRectMake(0, 0, w, bh);
    [self.view viewWithTag:2].frame = CGRectMake(8, safe.top + 6, 36, 36);
    [self.view viewWithTag:3].frame = CGRectMake(50, safe.top + 14, w - 100, 20);
    UIView *sc = [self.view viewWithTag:4];
    if (sc) {
        sc.frame = CGRectMake(0, bh, w, h - bh);
        UIImageView *iv = (UIImageView *)[sc viewWithTag:5];
        if (iv.image) {
            CGFloat iw = iv.image.size.width, ih = iv.image.size.height;
            CGFloat maxW = w, maxH = h - bh;
            CGFloat r = MIN(maxW / iw, maxH / ih);
            iv.frame = CGRectMake(0, 0, iw * r, ih * r);
            ((UIScrollView *)sc).contentSize = iv.bounds.size;
        }
    }
    [self.view viewWithTag:6].frame = CGRectMake(0, bh, w, h - bh);
}

@end

#pragma mark - 抓包日志

@interface AAgentNetlogController : UIViewController <UITableViewDelegate, UITableViewDataSource>
@property (nonatomic, strong) NSArray<NSDictionary *> *items;
@property (nonatomic, strong) UITextView *detail;
@end

@implementation AAgentNetlogController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ASurface();

    UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = AText();
    close.tag = 1;
    [close addTarget:self action:@selector(shut) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    UILabel *t = ALabel(CGRectZero, @"网络请求记录（抓包）", 17, UIFontWeightBold, AText());
    t.tag = 2;
    [self.view addSubview:t];

    UILabel *sub = ALabel(CGRectZero, @"点一条看请求头、状态和响应片段", 11, UIFontWeightRegular, ASub());
    sub.tag = 3;
    [self.view addSubview:sub];

    UITableView *tv = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    tv.backgroundColor = [UIColor clearColor];
    tv.separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.07];
    tv.delegate = self;
    tv.dataSource = self;
    tv.rowHeight = 62;
    tv.tag = 4;
    [self.view addSubview:tv];

    _detail = [UITextView new];
    _detail.backgroundColor = ASurfaceHigh();
    _detail.textColor = AText();
    _detail.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    _detail.editable = NO;
    _detail.hidden = YES;
    _detail.tag = 5;
    ARound(_detail, 14);
    [self.view addSubview:_detail];
}

- (void)shut { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;
    [self.view viewWithTag:1].frame = CGRectMake(w - 14 - 36, safe.top + 8, 36, 36);
    [self.view viewWithTag:2].frame = CGRectMake(18, safe.top + 12, w - 80, 24);
    [self.view viewWithTag:3].frame = CGRectMake(18, safe.top + 38, w - 80, 16);
    [self.view viewWithTag:4].frame = CGRectMake(0, safe.top + 64, w, h - safe.top - 64);
    _detail.frame = CGRectMake(12, safe.top + 64, w - 24, h - safe.top - 84);
}

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)_items.count; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"nl"];
    if (!c) {
        c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"nl"];
        c.backgroundColor = [UIColor clearColor];
        c.textLabel.textColor = AText();
        c.textLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        c.detailTextLabel.textColor = ASub();
        c.detailTextLabel.font = [UIFont systemFontOfSize:11];
    }
    NSDictionary *d = _items[_items.count - 1 - (NSUInteger)ip.row];
    c.textLabel.text = [NSString stringWithFormat:@"%@ %@ → %@", d[@"method"], d[@"host"], d[@"code"]];
    c.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@ ms · %@ KB", d[@"path"], d[@"ms"], d[@"kb"]];
    return c;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *d = _items[_items.count - 1 - (NSUInteger)ip.row];
    NSMutableString *t = [NSMutableString string];
    [t appendFormat:@"%@ %@\n\n状态：%@\n耗时：%@ ms\n大小：%@ KB\n\n【请求头】\n%@\n", d[@"method"], d[@"url"],
                    d[@"code"], d[@"ms"], d[@"kb"], d[@"reqHeaders"] ?: @"-"];
    if ([d[@"reqBody"] length]) [t appendFormat:@"\n【请求体】\n%@\n", d[@"reqBody"]];
    [t appendFormat:@"\n【响应片段】\n%@", d[@"preview"] ?: @""];
    _detail.text = t;
    _detail.hidden = NO;
    [self.view bringSubviewToFront:_detail];
    [tv deselectRowAtIndexPath:ip animated:NO];
}

@end

#pragma mark - 页面渲染（跑 JS 后取 DOM）

@interface ARender : NSObject <WKNavigationDelegate>
@property (nonatomic, strong) WKWebView *web;
@property (nonatomic, copy) void (^done)(NSString *);
@property (nonatomic, assign) BOOL finished;
@end

@implementation ARender

- (instancetype)initWithURL:(NSString *)u done:(void (^)(NSString *))done {
    self = [super init];
    if (self) {
        _done = [done copy];
        UIWindow *win = UIApplication.sharedApplication.keyWindow;
        if (!win) win = UIApplication.sharedApplication.windows.firstObject;
        _web = [[WKWebView alloc] initWithFrame:CGRectMake(0, 0, 1, 1) configuration:[WKWebViewConfiguration new]];
        _web.navigationDelegate = self;
        _web.alpha = 0.02;
        if (win) [win addSubview:_web];
        NSURL *url = [NSURL URLWithString:u];
        if (!url) { [self finish:@"网址不对"]; return self; }
        [_web loadRequest:[NSURLRequest requestWithURL:url]];
    }
    return self;
}

- (void)finish:(NSString *)txt {
    if (_finished) return;
    _finished = YES;
    [_web stopLoading];
    [_web removeFromSuperview];
    _web = nil;
    void (^cb)(NSString *) = _done;
    _done = nil;
    if (cb) cb(txt ?: @"");
}

- (void)webView:(WKWebView *)w didFinishNavigation:(WKNavigation *)n {
    __weak ARender *ws = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        ARender *s2 = ws;
        if (!s2) return;
        [w evaluateJavaScript:@"document.documentElement.outerHTML" completionHandler:^(id res, NSError *e) {
            ARender *s3 = ws;
            if (!s3) return;
            if (e) { [s3 finish:[NSString stringWithFormat:@"渲染取 DOM 失败：%@", e.localizedDescription]]; return; }
            NSString *html = [res isKindOfClass:[NSString class]] ? res : @"";
            [s3 finish:html];
        }];
    });
}

- (void)webView:(WKWebView *)w didFailNavigation:(WKNavigation *)n withError:(NSError *)e {
    [self finish:[NSString stringWithFormat:@"渲染失败：%@", e.localizedDescription]];
}

- (void)webView:(WKWebView *)w didFailProvisionalNavigation:(WKNavigation *)n withError:(NSError *)e {
    [self finish:[NSString stringWithFormat:@"渲染失败：%@", e.localizedDescription]];
}

@end

#pragma mark - Agent 主控

@interface AAgent ()
@property (nonatomic, assign) NSUInteger cursor;
@property (nonatomic, strong) AAgentLocator *locator;
@property (nonatomic, strong) AAgentDownloader *downloader;
@property (nonatomic, copy) NSString *lastURL;
@property (nonatomic, copy) NSString *lastFile;
@property (nonatomic, copy) NSString *lastFileLabel;
@property (nonatomic, assign) long long lastFileSize;
@property (nonatomic, assign) double dlPercent;
@property (nonatomic, strong) NSMutableArray *netlog;
@property (nonatomic, copy) NSString *lastPhotoAsset;
@property (nonatomic, strong) AVAudioRecorder *recorder;
@property (nonatomic, strong) AVSpeechSynthesizer *speaker;
@property (nonatomic, weak) AAgentBrowserController *browser;
@property (nonatomic, weak) AAgentCameraController *camera;
@property (nonatomic, weak) AAgentBTController *bt;
@end

static UIImage *GLastPhoto = nil;

@implementation AAgent

+ (instancetype)shared {
    static AAgent *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [AAgent new]; });
    return s;
}

+ (void)keepPhoto:(UIImage *)img { GLastPhoto = img; }

- (void)reset { _cursor = 0; }

- (void)emit:(NSString *)line {
    if (!line.length) return;
    _lastEmit = [line copy];
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.log) self.log(line);
    });
}

static void ALogCrashLine(NSString *line) {
    NSString *p = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject
                   stringByAppendingPathComponent:@"crash.log"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:p])
        [[NSFileManager defaultManager] createFileAtPath:p contents:nil attributes:nil];
    NSFileHandle *h = [NSFileHandle fileHandleForWritingAtPath:p];
    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"MM-dd HH:mm:ss";
    NSString *row = [NSString stringWithFormat:@"[%@] %@\n", [f stringFromDate:[NSDate date]], line];
    [h seekToEndOfFile];
    [h writeData:[row dataUsingEncoding:NSUTF8StringEncoding]];
    [h closeFile];
}


#pragma mark 应用内动作实现

- (void)appHold { _resultPending = YES; }

- (void)appFinish:(NSString *)text {
    NSString *t = text.length ? text : @"（无返回）";
    dispatch_async(dispatch_get_main_queue(), ^{ [self opSay:t]; });
}

- (void)appListFriends {
    [self appHold];
    __weak AAgent *ws = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        AAgent *s2 = ws; if (!s2) return;
        if (error) { [s2 appFinish:[NSString stringWithFormat:@"拿好友列表失败：%@", error.localizedDescription]]; return; }
        NSArray *list = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        if (!list.count) { [s2 appFinish:@"好友列表是空的"]; return; }
        NSMutableString *t = [NSMutableString stringWithFormat:@"好友 %lu 个：\n", (unsigned long)list.count];
        for (NSDictionary *u in list) {
            if (![u isKindOfClass:[NSDictionary class]]) continue;
            [t appendFormat:@"%@ · id=%@\n", STR(u[@"name"]), STR(u[@"id"])];
        }
        [s2 appFinish:t];
    }];
}

- (void)appSend:(NSString *)arg {
    NSRange bar = [arg rangeOfString:@"|"];
    if (bar.location == NSNotFound) { _lastResult = @"格式是「昵称|内容」，例如 小欧|在吗"; return; }
    NSString *who = [[arg substringToIndex:bar.location] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSString *text = [[arg substringFromIndex:bar.location + 1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (!text.length) { _lastResult = @"内容不能空"; return; }
    [self appHold];
    __weak AAgent *ws = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        AAgent *s2 = ws; if (!s2) return;
        if (error) { [s2 appFinish:[NSString stringWithFormat:@"拿好友列表失败：%@", error.localizedDescription]]; return; }
        NSArray *list = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        NSMutableArray *hits = [NSMutableArray array];
        for (NSDictionary *u in list) {
            if (![u isKindOfClass:[NSDictionary class]]) continue;
            NSString *n = STR(u[@"name"]);
            if (!n.length) continue;
            if ([n isEqualToString:who] || [n.lowercaseString containsString:who.lowercaseString]) { [hits addObject:u]; }
        }
        if (!hits.count) { [s2 appFinish:[NSString stringWithFormat:@"没找到叫「%@」的好友，可以先 app_friends 看列表", who]]; return; }
        if (hits.count > 1) {
            NSMutableString *t = [NSMutableString stringWithFormat:@"「%@」匹配到 %lu 个人，说清楚哪一个（用 id）：\n", who, (unsigned long)hits.count];
            for (NSDictionary *u in hits) [t appendFormat:@"%@ · id=%@\n", STR(u[@"name"]), STR(u[@"id"])];
            [s2 appFinish:t];
            return;
        }
        NSDictionary *target = hits.firstObject;
        [LGAPI post:@"/send" body:@{ @"to": target[@"id"] ?: @0, @"content": text, @"type": @"text" }
         completion:^(NSDictionary *j2, NSError *e2) {
            AAgent *s3 = ws; if (!s3) return;
            BOOL ok = !e2 && ![j2[@"ok"] isEqual:@NO];
            [s3 appFinish: ok ? ([NSString stringWithFormat:@"已发给 %@：%@", STR(target[@"name"]), text])
                              : ([NSString stringWithFormat:@"发送失败：%@", e2.localizedDescription ?: STR(j2[@"error"])])];
        }];
    }];
}

- (void)appPost:(NSString *)text {
    text = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { _lastResult = @"帖子正文是空的"; return; }
    NSMutableArray *tags = [NSMutableArray array];
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"#([^\\s#]+)" options:0 error:nil];
    for (NSTextCheckingResult *m in [re matchesInString:text options:0 range:NSMakeRange(0, text.length)]) {
        NSString *t = [text substringWithRange:[m rangeAtIndex:1]];
        if (t.length && ![tags containsObject:t]) [tags addObject:t];
        if (tags.count >= 5) break;
    }
    [self appHold];
    __weak AAgent *ws = self;
    [LGAPI post:@"/forum_post" body:@{ @"text": text, @"tags": tags, @"images": @[] }
     completion:^(NSDictionary *json, NSError *error) {
        AAgent *s2 = ws; if (!s2) return;
        BOOL ok = !error && ![json[@"ok"] isEqual:@NO];
        NSString *pid = STR(json[@"id"]);
        [s2 appFinish: ok ? ([NSString stringWithFormat:@"已发帖%@：%@", pid.length ? [NSString stringWithFormat:@"（id=%@）", pid] : @"", text])
                          : ([NSString stringWithFormat:@"发帖失败：%@", error.localizedDescription ?: STR(json[@"error"])])];
    }];
}

- (void)appLike:(NSString *)arg {
    NSString *pid = [arg stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self appHold];
    __weak AAgent *ws = self;
    void (^like)(id) = ^(id ident) {
        [LGAPI post:@"/forum_like" body:@{ @"pid": ident ?: @0 } completion:^(NSDictionary *json, NSError *error) {
            AAgent *s2 = ws; if (!s2) return;
            BOOL ok = !error && ![json[@"ok"] isEqual:@NO];
            [s2 appFinish: ok ? ([NSString stringWithFormat:@"已点赞帖子 %@", ident]) 
                              : ([NSString stringWithFormat:@"点赞失败：%@", error.localizedDescription ?: STR(json[@"error"])])];
        }];
    };
    if (pid.length && [pid integerValue] > 0) { like(@([pid integerValue])); return; }
    [LGAPI get:@"/forum_posts?page=1&size=1" completion:^(NSDictionary *json, NSError *error) {
        AAgent *s2 = ws; if (!s2) return;
        NSArray *posts = [json[@"posts"] isKindOfClass:[NSArray class]] ? json[@"posts"] : @[];
        if (!posts.count) { [s2 appFinish:@"没取到帖子列表，没法点赞"]; return; }
        id ident = [posts.firstObject isKindOfClass:[NSDictionary class]] ? posts.firstObject[@"id"] : posts.firstObject;
        like(ident);
    }];
}

- (void)appTheme:(NSString *)arg {
    NSString *a = arg.lowercaseString;
    NSInteger theme = 0;
    if ([a containsString:@"深"] || [a containsString:@"dark"]) theme = 2;
    else if ([a containsString:@"浅"] || [a containsString:@"light"]) theme = 1;
    else if ([a containsString:@"系统"] || [a containsString:@"system"] || [a containsString:@"自动"]) theme = 0;
    else { _lastResult = @"要「深色」「浅色」还是「跟随系统」？"; return; }
    [[NSUserDefaults standardUserDefaults] setInteger:theme forKey:@"lg.theme"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    UIUserInterfaceStyle style = theme == 1 ? UIUserInterfaceStyleLight : (theme == 2 ? UIUserInterfaceStyleDark : UIUserInterfaceStyleUnspecified);
    NSMutableArray *wins = [NSMutableArray array];
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) [wins addObject:w];
    }
    for (UIWindow *w in [UIApplication sharedApplication].windows) { if (![wins containsObject:w]) [wins addObject:w]; }
    for (UIWindow *w in wins) { w.overrideUserInterfaceStyle = style; [w setNeedsDisplay]; }
    LGRequestReload();
    LGToast(theme == 2 ? @"已切深色" : (theme == 1 ? @"已切浅色" : @"已跟随系统"));
    _lastResult = theme == 2 ? @"已切换到深色模式" : (theme == 1 ? @"已切换到浅色模式" : @"已改成跟随系统");
}

- (void)appSetting:(NSString *)arg {
    NSString *a = [arg stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSArray *known = @[@"lg.theme", @"lg.barStyle", @"lg.matIcons", @"lg.lang", @"lg.voiceRate",
                       @"lg.privacyBlur", @"lg.video.sound", @"lg.concept", @"lg.forum.fav", @"lg.draft.post"];
    if (!a.length || [a.lowercaseString isEqualToString:@"list"]) {
        NSMutableString *t = [NSMutableString stringWithString:@"可以改的设置项（写成 key=value）：\n"];
        NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
        for (NSString *k in known) {
            id v = [d objectForKey:k];
            [t appendFormat:@"%@ = %@\n", k, v ? [NSString stringWithFormat:@"%@", v] : @"（默认）"];
        }
        _lastResult = t;
        return;
    }
    NSRange eq = [a rangeOfString:@"="];
    if (eq.location == NSNotFound) { _lastResult = @"写成 key=value，或者 key=list 看有哪些"; return; }
    NSString *key = [[a substringToIndex:eq.location] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSString *val = [[a substringFromIndex:eq.location + 1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (![known containsObject:key]) {
        _lastResult = [NSString stringWithFormat:@"%@ 不在我能改的名单里，先 app_setting key=list 看一下", key];
        return;
    }
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([val.lowercaseString isEqualToString:@"true"] || [val.lowercaseString isEqualToString:@"on"]) [d setBool:YES forKey:key];
    else if ([val.lowercaseString isEqualToString:@"false"] || [val.lowercaseString isEqualToString:@"off"]) [d setBool:NO forKey:key];
    else if (val.length && [[NSScanner scannerWithString:val] scanInteger:NULL] && [val rangeOfString:@"."].location == NSNotFound) [d setInteger:[val integerValue] forKey:key];
    else if (val.length && [[NSScanner scannerWithString:val] scanDouble:NULL]) [d setDouble:[val doubleValue] forKey:key];
    else [d setObject:val forKey:key];
    [d synchronize];
    if ([key isEqualToString:@"lg.theme"]) { [self appTheme:val]; return; }
    LGRequestReload();
    _lastResult = [NSString stringWithFormat:@"已设置 %@ = %@", key, val];
}

- (NSString *)runShellCommand:(NSString *)cmd {
    if (!cmd.length) return @"命令为空";
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"ovo_sh.sh"];
    [cmd writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
    NSString *full = [NSString stringWithFormat:@"/bin/sh %@ 2>&1", path];
    FILE *fp = popen(full.UTF8String, "r");
    if (!fp) return @"起不了 shell";
    NSMutableData *d = [NSMutableData data];
    char buf[4096];
    size_t n;
    while ((n = fread(buf, 1, sizeof buf, fp)) > 0) {
        if (d.length < 200000) [d appendBytes:buf length:n];
    }
    int st = pclose(fp);
    NSString *out = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
    if (!out) out = [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding];
    return [NSString stringWithFormat:@"exit=%d\n%@", WEXITSTATUS(st), out.length ? out : @"（无输出）"];
}

- (NSString *)callAction:(NSString *)act arg:(NSString *)arg {
    NSString *a = [act stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!a.length) return @"动作名为空";
    NSString *g = [arg stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    _lastEmit = nil;
    NSString *body = g.length ? [NSString stringWithFormat:@"%@|%@", a, g] : a;
    @try {
        if ([NSThread isMainThread]) {
            [self run:body];
        } else {
            dispatch_sync(dispatch_get_main_queue(), ^{ [self run:body]; });
        }
    } @catch (NSException *e) {
        NSString *why = [NSString stringWithFormat:@"动作 %@ 崩了：%@ · %@", a, e.name, e.reason ?: @""];
        ALogCrashLine(why);
        [self emit:why];
        return why;
    }
    return _lastEmit.length ? _lastEmit : [NSString stringWithFormat:@"已执行 %@", a];
}

- (void)callAction:(NSString *)act arg:(NSString *)arg done:(void (^)(NSString *))done {
    NSString *a = [act stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!a.length) { if (done) done(@"动作名为空"); return; }
    NSString *g = [arg stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    _lastEmit = nil;
    _lastResult = nil;
    _resultPending = NO;
    if ([a isEqualToString:@"js"] || [a isEqualToString:@"script"] || [a isEqualToString:@"run_js"]) {
        [self runScript:g done:done];
        return;
    }
    NSString *body = g.length ? [NSString stringWithFormat:@"%@|%@", a, g] : a;
    void (^finish)(NSString *) = [^(NSString *r) {
        if (done) done(r.length ? r : @"（无返回）");
    } copy];
    _pendDone = finish;

    @try {
        if ([NSThread isMainThread]) [self run:body];
        else dispatch_sync(dispatch_get_main_queue(), ^{ [self run:body]; });
    } @catch (NSException *e) {
        NSString *why = [NSString stringWithFormat:@"动作 %@ 崩了：%@ · %@", a, e.name, e.reason ?: @""];
        ALogCrashLine(why);
        _pendDone = nil;
        if (done) done(why);
        return;
    }

    if (_lastResult.length) {
        _pendDone = nil;
        finish(_lastResult);
        return;
    }
    if (!_resultPending) {
        NSString *line = _lastEmit;
        _pendDone = nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            finish(line.length ? line : [NSString stringWithFormat:@"已执行 %@", a]);
        });
        return;
    }
    __weak AAgent *ws = self;
    void (^guard)(NSString *) = _pendDone;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(25.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        AAgent *s2 = ws;
        if (!s2 || !s2->_pendDone || s2->_pendDone != guard) return;
        void (^cb)(NSString *) = s2->_pendDone;
        s2->_pendDone = nil;
        s2->_resultPending = NO;
        cb(s2->_lastEmit.length ? s2->_lastEmit : @"（无返回）");
    });
}

- (void)opPending {
    _resultPending = YES;
    /* 兜底：有些动作只打日志、忘了回结果，模型就一直等不到“做完了”。
       超过 3 秒没回，就把最后一条日志当成结果交回去，绝不让它悬着。 */
    __weak AAgent *ws = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        AAgent *s = ws;
        if (!s || !s->_resultPending) return;
        s->_resultPending = NO;
        void (^pd)(NSString *) = s->_pendDone;
        s->_pendDone = nil;
        NSString *line = s->_lastEmit.length ? s->_lastEmit : @"（无返回）";
        s->_lastResult = line;
        if (pd) {
            NSString *r = line;
            dispatch_async(dispatch_get_main_queue(), ^{ pd(r); });
        }
    });
}

- (void)opSay:(NSString *)text {
    _lastResult = [text copy];
    _resultPending = NO;
    void (^pd)(NSString *) = _pendDone;
    _pendDone = nil;
    if (pd) {
        NSString *r = _lastResult ?: @"";
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *line = [r componentsSeparatedByString:@"\n"].firstObject;
            if (line.length > 60) line = [[line substringToIndex:60] stringByAppendingString:@"…"];
            if (line.length) [self emit:line];
            pd(r);
        });
    }
}

- (void)runScript:(NSString *)src done:(void (^)(NSString *))done {
    if (![src stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length) {
        if (done) done(@"脚本是空的");
        return;
    }
    [self emit:@"执行 JS 脚本…"];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSMutableString *logs = [NSMutableString string];
        JSContext *ctx = [[JSContext alloc] init];

        ctx[@"__print"] = ^(JSValue *v) {
            NSString *t = [v toString] ?: @"";
            if (logs.length < 4000) [logs appendFormat:@"%@\n", t];
        };

        __block NSString *httpErr = nil;
        ctx[@"__http"] = ^JSValue *(NSString *method, NSString *urlStr, NSString *bodyStr, NSString *headers) {
            NSString *m = (method.length ? method : @"GET").uppercaseString;
            if (![urlStr hasPrefix:@"http"]) urlStr = [@"https://" stringByAppendingString:(urlStr ?: @"")];
            NSURL *u = [NSURL URLWithString:[urlStr stringByAddingPercentEncodingWithAllowedCharacters:
                                            [NSCharacterSet URLQueryAllowedCharacterSet]]];
            if (!u.host.length) {
                JSValue *o = [JSValue valueWithNewObjectInContext:ctx];
                o[@"code"] = @0; o[@"body"] = @""; o[@"error"] = @"网址不对";
                return o;
            }
            NSMutableURLRequest *rq = [NSMutableURLRequest requestWithURL:u];
            rq.HTTPMethod = m;
            rq.timeoutInterval = 20;
            [rq setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 "
                          @"(KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
                forHTTPHeaderField:@"User-Agent"];
            if (bodyStr.length) [rq setHTTPBody:[bodyStr dataUsingEncoding:NSUTF8StringEncoding]];
            if (headers.length) {
                for (NSString *kv in [headers componentsSeparatedByString:@";"]) {
                    NSRange c = [kv rangeOfString:@":"];
                    if (c.location == NSNotFound) continue;
                    NSString *k = [[kv substringToIndex:c.location] stringByTrimmingCharactersInSet:
                                   [NSCharacterSet whitespaceCharacterSet]];
                    NSString *v = [[kv substringFromIndex:c.location + 1] stringByTrimmingCharactersInSet:
                                   [NSCharacterSet whitespaceCharacterSet]];
                    if (k.length) [rq setValue:v forHTTPHeaderField:k];
                }
            }
            dispatch_semaphore_t sem = dispatch_semaphore_create(0);
            __block NSInteger code = 0;
            __block NSString *txt = nil;
            __block NSString *errs = nil;
            CFTimeInterval t0 = CACurrentMediaTime();
            NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:rq
                completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
                code = [(NSHTTPURLResponse *)r statusCode];
                txt = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
                if (!txt) txt = [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding];
                if (e) errs = e.localizedDescription;
                dispatch_semaphore_signal(sem);
            }];
            [t resume];
            dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(22.0 * NSEC_PER_SEC)));
            NSInteger ms = (NSInteger)((CACurrentMediaTime() - t0) * 1000);
            NSString *cut = txt.length > 200000 ? [txt substringToIndex:200000] : (txt ?: @"");
            dispatch_async(dispatch_get_main_queue(), ^{
                [[AAgent shared] logNet:m url:u.absoluteString code:code ms:ms body:bodyStr headers:headers
                                preview:cut];
            });
            JSValue *o = [JSValue valueWithNewObjectInContext:ctx];
            o[@"code"] = @(code);
            o[@"body"] = cut;
            o[@"error"] = errs ?: @"";
            return o;
        };

        NSString *prelude =
            @"function print(){__print(Array.prototype.slice.call(arguments).map(function(x){"
             "return typeof x==='string'?x:JSON.stringify(x)}).join(' '));}\n"
             "function http(method,url,body,headers){var b=body?(typeof body==='string'?body:JSON.stringify(body)):'';"
             "var h=headers?(typeof headers==='string'?headers:Object.keys(headers).map(function(k){"
             "return k+':'+headers[k]}).join(';')):'';return __http(method,url,b,h);}\n"
             "function get(u,h){return http('GET',u,'',h);}\n"
             "function post(u,b,h){return http('POST',u,b,h);}\n";
        [ctx evaluateScript:prelude];

        JSValue *val = [ctx evaluateScript:src];
        ctx[@"__http"] = nil;
        ctx[@"__print"] = nil;
        NSString *out = @"";
        if (ctx.exception) {
            out = [NSString stringWithFormat:@"脚本报错：%@", [ctx.exception toString]];
        } else if (!val.isUndefined && !val.isNull) {
            if ([val isObject]) {
                id o = [val toObject];
                out = [o isKindOfClass:[NSString class]] ? o : [o description];
            } else {
                out = [val toString];
            }
        }
        NSString *cutOut = out.length > 6000 ? [out substringToIndex:6000] : out;
        NSString *all = [NSString stringWithFormat:@"脚本执行完毕。%@\n输出：%@",
                         logs.length ? [NSString stringWithFormat:@"\n日志：\n%@", logs] : @"",
                         cutOut.length ? cutOut : @"（没有返回值）"];
        if (all.length > 7000) all = [all substringToIndex:7000];

        dispatch_async(dispatch_get_main_queue(), ^{
            [self emit:[NSString stringWithFormat:@"脚本跑完 · %@", cutOut.length ? @"有输出" : @"无返回"]];
            if (done) done(all);
        });
    });
}

+ (NSArray<NSDictionary *> *)toolSchemas {
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *d in [self catalog]) {
        [list addObject:[NSString stringWithFormat:@"%@ = %@，参数：%@", d[@"act"], d[@"t"], d[@"arg"]]];
    }
    NSString *desc = [NSString stringWithFormat:
        @"直接操作这台 iPhone 的唯一入口。用户让你做事（打开网页、打开 App、下载、抓包、发请求、"
        @"删文件、删相册照片、看目录、改文件名、开手电筒、拍照、定位、震动、朗读…）就必须调用本工具，"
        @"不要只在文字里说、更不要说自己没有权限。\n"
        @"多步任务要连续调用直到做完，例如「找到官网并下载」：open_url 打开官网 → fetch 抓页面正文 → "
        @"从正文里找下载页或直链 → open_url 打开那个页面 → 需要时再 fetch 一次 → download 下直链。"
        @"fetch / req 会把页面正文回给你，别猜链接，按正文里的 href 走。\n"
        @"可用动作（action 必须取下列之一）：\n%@",
        [list componentsJoinedByString:@"\n"]];
    return @[ @{ @"type": @"function",
                 @"function": @{ @"name": @"phone_action",
                                 @"description": desc,
                                 @"parameters": @{ @"type": @"object",
                                     @"properties": @{
                                         @"action": @{ @"type": @"string", @"description": @"动作名，取上面列表里的英文名" },
                                         @"arg": @{ @"type": @"string", @"description": @"参数，按该动作的参数格式填写；不需要参数就留空字符串" },
                                         @"url": @{ @"type": @"string", @"description": @"要访问的网址（req / fetch / render / open_url / download 可用）" },
                                         @"method": @{ @"type": @"string", @"description": @"HTTP 方法，默认 GET（req 可用）" },
                                         @"body": @{ @"type": @"string", @"description": @"请求体原文（req 可用）" },
                                         @"headers": @{ @"type": @"string", @"description": @"请求头，写成一串 k:v;k:v（req 可用）" },
                                         @"script": @{ @"type": @"string", @"description": @"要执行的 JS 源码（action=js 时填写，也可直接放在 arg 里）" } },
                                     @"required": @[ @"action" ] } } } ];
}

#pragma mark 能力清单

+ (NSArray<NSDictionary *> *)catalog {
    return @[
        @{ @"act": @"open_url", @"arg": @"https://…", @"t": @"打开网页", @"g": @"agent.web" },
        @{ @"act": @"open_app", @"arg": @"微信", @"t": @"打开 App（名字）", @"g": @"agent.app" },
        @{ @"act": @"open_scheme", @"arg": @"weixin://", @"t": @"按 scheme 打开 App", @"g": @"agent.app" },
        @{ @"act": @"fetch", @"arg": @"https://…", @"t": @"对任意网址发请求", @"g": @"agent.fetch" },
        @{ @"act": @"download", @"arg": @"https://…", @"t": @"下载文件", @"g": @"agent.download" },
        @{ @"act": @"open_file", @"arg": @"", @"t": @"打开刚下载的文件", @"g": @"agent.download" },
        @{ @"act": @"save_file", @"arg": @"", @"t": @"保存到「文件」", @"g": @"agent.download" },
        @{ @"act": @"share_file", @"arg": @"", @"t": @"分享刚下载的文件", @"g": @"agent.download" },
        @{ @"act": @"file_info", @"arg": @"", @"t": @"看最近下载的信息", @"g": @"agent.download" },
        @{ @"act": @"dl_status", @"arg": @"", @"t": @"看下载进度", @"g": @"agent.download" },
        @{ @"act": @"dl_cancel", @"arg": @"", @"t": @"阻断下载", @"g": @"agent.download" },
        @{ @"act": @"dl_rename", @"arg": @"新名字", @"t": @"改文件名", @"g": @"agent.download" },
        @{ @"act": @"dl_delete", @"arg": @"", @"t": @"删掉刚下载的文件", @"g": @"agent.download" },
        @{ @"act": @"ls", @"arg": @"", @"t": @"看下载目录", @"g": @"agent.download" },
        @{ @"act": @"dirs", @"arg": @"", @"t": @"看工作目录与占用", @"g": @"agent.download" },
        @{ @"act": @"req", @"arg": @"POST|https://…|body|头", @"t": @"模拟自定义请求", @"g": @"agent.fetch" },
        @{ @"act": @"shell", @"arg": @"ls -l /tmp", @"t": @"执行终端命令（/bin/sh，整段脚本也行）", @"g": @"agent.download" },
        @{ @"act": @"app_send", @"arg": @"小欧|你好", @"t": @"在聊天软件里给人发消息（昵称|内容）", @"g": @"agent.app" },
        @{ @"act": @"app_friends", @"arg": @"", @"t": @"列出好友昵称和 ID", @"g": @"agent.app" },
        @{ @"act": @"app_forum_post", @"arg": @"今天吃了碗面 #日常", @"t": @"发一条帖子（正文里的 #话题 自动成标签）", @"g": @"agent.app" },
        @{ @"act": @"app_forum_like", @"arg": @"", @"t": @"给帖子点赞（留空=最新一条，或填帖子 ID）", @"g": @"agent.app" },
        @{ @"act": @"app_theme", @"arg": @"深色", @"t": @"切主题：深色 / 浅色 / 跟随系统", @"g": @"agent.app" },
        @{ @"act": @"app_setting", @"arg": @"lg.barStyle=1", @"t": @"改设置项（key=value，key=list 看全部）", @"g": @"agent.app" },
        @{ @"act": @"render", @"arg": @"https://…", @"t": @"跑 JS 后取页面 DOM", @"g": @"agent.fetch" },
        @{ @"act": @"netlog", @"arg": @"", @"t": @"打开抓包记录面板", @"g": @"agent.fetch" },
        @{ @"act": @"logs", @"arg": @"", @"t": @"读取抓包日志文本", @"g": @"agent.fetch" },
        @{ @"act": @"crashlog", @"arg": @"", @"t": @"读上次崩溃记录", @"g": @"agent.info" },
        @{ @"act": @"serve", @"arg": @"8080|Sites/default", @"t": @"内网起一个网站", @"g": @"agent.fetch" },
        @{ @"act": @"serve_stop", @"arg": @"", @"t": @"停掉网站", @"g": @"agent.fetch" },
        @{ @"act": @"serve_status", @"arg": @"", @"t": @"看网站地址与请求", @"g": @"agent.fetch" },
        @{ @"act": @"fs_write", @"arg": @"路径|内容", @"t": @"写文件（部署网页）", @"g": @"agent.download" },
        @{ @"act": @"fs_read", @"arg": @"路径", @"t": @"读文件内容", @"g": @"agent.download" },
        @{ @"act": @"fs_edit", @"arg": @"路径|原文|新文", @"t": @"改文件里的某段", @"g": @"agent.download" },
        @{ @"act": @"fs_append", @"arg": @"路径|内容", @"t": @"往文件末尾追加", @"g": @"agent.download" },
        @{ @"act": @"js", @"arg": @"JS 脚本源码", @"t": @"执行一段 JS 脚本", @"g": @"agent.fetch" },
        @{ @"act": @"xpath", @"arg": @"https://…|//a/@href", @"t": @"跑 XPath 抓元素", @"g": @"agent.fetch" },
        @{ @"act": @"regex", @"arg": @"pattern|文本|替换", @"t": @"正则匹配或替换", @"g": @"agent.fetch" },
        @{ @"act": @"json", @"arg": @"https://…|a.b.0.c", @"t": @"按路径取 JSON 字段", @"g": @"agent.fetch" },
        @{ @"act": @"sniff", @"arg": @"https://…", @"t": @"抓页面自动找直链", @"g": @"agent.fetch" },
        @{ @"act": @"wait", @"arg": @"秒", @"t": @"等一会儿再继续", @"g": @"agent.fetch" },
        @{ @"act": @"wait_download", @"arg": @"", @"t": @"等下载落盘", @"g": @"agent.download" },
        @{ @"act": @"ui_open", @"arg": @"https://…", @"t": @"打开能点能填的页面（登录用）", @"g": @"agent.ui" },
        @{ @"act": @"ui_dump", @"arg": @"", @"t": @"看页面上能点的按钮与输入框", @"g": @"agent.ui" },
        @{ @"act": @"ui_tap", @"arg": @"获取验证码", @"t": @"按文字点页面上的按钮", @"g": @"agent.ui" },
        @{ @"act": @"ui_type", @"arg": @"手机号|||13800000000", @"t": @"往页面输入框填内容", @"g": @"agent.ui" },
        @{ @"act": @"ui_scroll", @"arg": @"600", @"t": @"页面往下滚", @"g": @"agent.ui" },
        @{ @"act": @"ui_back", @"arg": @"", @"t": @"页面后退一步", @"g": @"agent.ui" },
        @{ @"act": @"ui_wait_text", @"arg": @"验证码已发送||15", @"t": @"等页面出现某段字", @"g": @"agent.ui" },
        @{ @"act": @"ask_user", @"arg": @"问题", @"t": @"直接问用户并等他回答", @"g": @"agent.ui" },
        @{ @"act": @"schedule", @"arg": @"600|download|https://…", @"t": @"定时执行动作", @"g": @"agent.fetch" },
        @{ @"act": @"jobs", @"arg": @"", @"t": @"看排定的任务", @"g": @"agent.fetch" },
        @{ @"act": @"job_cancel", @"arg": @"", @"t": @"清空排定任务", @"g": @"agent.fetch" },
        @{ @"act": @"fs_mv", @"arg": @"源|目标", @"t": @"移动文件", @"g": @"agent.download" },
        @{ @"act": @"fs_rename", @"arg": @"路径|新名字", @"t": @"重命名文件", @"g": @"agent.download" },
        @{ @"act": @"fs_mkdir", @"arg": @"路径", @"t": @"新建目录", @"g": @"agent.download" },
        @{ @"act": @"fs_rm", @"arg": @"路径", @"t": @"删除文件或目录", @"g": @"agent.download" },
        @{ @"act": @"fs_info", @"arg": @"路径", @"t": @"看文件或目录信息", @"g": @"agent.download" },
        @{ @"act": @"fs_zip", @"arg": @"a.pdf,b.png|打包.zip", @"t": @"压缩成 zip", @"g": @"agent.download" },
        @{ @"act": @"fs_unzip", @"arg": @"x.zip", @"t": @"解压 zip", @"g": @"agent.download" },
        @{ @"act": @"fs_organize", @"arg": @"目录", @"t": @"按类型批量整理", @"g": @"agent.download" },
        @{ @"act": @"img_screenshot", @"arg": @"", @"t": @"截屏存图", @"g": @"agent.photos" },
        @{ @"act": @"img_compress", @"arg": @"路径|0.6|最大边", @"t": @"压缩图片", @"g": @"agent.photos" },
        @{ @"act": @"img_convert", @"arg": @"路径|png/jpg", @"t": @"图片转格式", @"g": @"agent.photos" },
        @{ @"act": @"vid_convert", @"arg": @"路径", @"t": @"视频转 mp4", @"g": @"agent.download" },
        @{ @"act": @"photo_delete", @"arg": @"", @"t": @"删掉刚存的照片", @"g": @"agent.photos" },
        @{ @"act": @"settings", @"arg": @"", @"t": @"打开本机设置页", @"g": @"agent.app" },
        @{ @"act": @"camera", @"arg": @"", @"t": @"打开相机拍照", @"g": @"agent.camera" },
        @{ @"act": @"camera_perm", @"arg": @"", @"t": @"申请相机权限", @"g": @"agent.camera" },
        @{ @"act": @"torch_on", @"arg": @"", @"t": @"开手电筒", @"g": @"agent.torch" },
        @{ @"act": @"torch_off", @"arg": @"", @"t": @"关手电筒", @"g": @"agent.torch" },
        @{ @"act": @"torch_blink", @"arg": @"", @"t": @"手电筒闪三下", @"g": @"agent.torch" },
        @{ @"act": @"bluetooth", @"arg": @"", @"t": @"扫描蓝牙设备", @"g": @"agent.bluetooth" },
        @{ @"act": @"location", @"arg": @"", @"t": @"取当前位置", @"g": @"agent.location" },
        @{ @"act": @"clipboard", @"arg": @"文字", @"t": @"复制到剪贴板", @"g": @"agent.clipboard" },
        @{ @"act": @"clipboard_read", @"arg": @"", @"t": @"读剪贴板内容", @"g": @"agent.clipboard" },
        @{ @"act": @"speak", @"arg": @"要念的文字", @"t": @"朗读一段话", @"g": @"agent.speak" },
        @{ @"act": @"alarm", @"arg": @"60|提醒文字", @"t": @"定个提醒", @"g": @"agent.alarm" },
        @{ @"act": @"brightness", @"arg": @"up/down/0-1", @"t": @"调屏幕亮度", @"g": @"agent.screen" },
        @{ @"act": @"awake_on", @"arg": @"", @"t": @"屏幕常亮", @"g": @"agent.screen" },
        @{ @"act": @"awake_off", @"arg": @"", @"t": @"取消常亮", @"g": @"agent.screen" },
        @{ @"act": @"record", @"arg": @"5", @"t": @"录一段音", @"g": @"agent.mic" },
        @{ @"act": @"photo_save", @"arg": @"", @"t": @"把刚拍的照片存相册", @"g": @"agent.photos" },
        @{ @"act": @"vibrate", @"arg": @"light/heavy/pattern", @"t": @"让手机震动", @"g": @"agent.haptic" },
        @{ @"act": @"sound", @"arg": @"", @"t": @"响一声提示音", @"g": @"agent.haptic" },
        @{ @"act": @"battery", @"arg": @"", @"t": @"查电量", @"g": @"agent.info" },
        @{ @"act": @"device", @"arg": @"", @"t": @"查设备与剩余空间", @"g": @"agent.info" },
        @{ @"act": @"call", @"arg": @"10086", @"t": @"拨号", @"g": @"agent.app" },
        @{ @"act": @"sms", @"arg": @"10086", @"t": @"发短信", @"g": @"agent.app" },
        @{ @"act": @"mail", @"arg": @"a@b.com", @"t": @"写邮件", @"g": @"agent.app" },
        @{ @"act": @"maps", @"arg": @"咖啡馆", @"t": @"在地图里搜地点", @"g": @"agent.app" },
    ];
}

+ (NSString *)actionPrompt {
    NSMutableString *s = [NSMutableString string];
    [s appendString:@"\n\n【Agent 模式 · 你能直接操作这台手机】\n"
                "用户提要求时，你必须真的动手，光给网址或让用户自己点，等于没做。\n"
                "动手方式：单独写一行动作标签 [[ACT:动作|参数]]，客户端会执行，用户看不到标签。\n"
                "可用动作：\n"];
    for (NSDictionary *d in [self catalog]) {
        NSString *arg = [d[@"arg"] length] ? [NSString stringWithFormat:@"|%@", d[@"arg"]] : @"";
        [s appendFormat:@"- %@：[[ACT:%@%@]]\n", d[@"t"], d[@"act"], arg];
    }
    [s appendString:@"打开 App 不限于清单：你知道这个 App 的 URL scheme 就直接写 "
                "[[ACT:open_scheme|weixin://]]（微信 weixin://、支付宝 alipays://、淘宝 taobao://、"
                "抖音 snssdk1128://、B站 bilibili://、小红书 xhsdiscover://、QQ mqq://、"
                "网易云 orpheus://、高德 iosamap://、美团 imeituan://）；只写名字也行 "
                "[[ACT:open_app|剪映]]，客户端会尽量去打开。\n"
                "要对某个网址抓内容时写 [[ACT:fetch|https://…]]，抓到的正文会回给你，"
                "你据此再回答，不要说抓不到或让用户自己去看。\n"
                "下载流程：用户给链接要下载，就写 [[ACT:download|链接]]。客户端下好后会在底部弹出「打开 / 保存到文件 / 分享」，"
                "你要用一句话告诉他下好了、这三个选项能干嘛。之后他回「打开」「保存」「分享」，你就分别写 "
                "[[ACT:open_file]]、[[ACT:save_file]]、[[ACT:share_file]]，不要让他自己去文件 App 里翻。\n"
                "权限已全部放开：你能发任意 HTTP 请求（含 POST、自定义请求头、请求体）、能抓包看记录、"
                "能管理下载目录里的文件（改名、删除、列目录、看进度、中止下载）、能存图删图。"
                "绝对不许说\"没有发送请求的权限\"或\"我无法访问网络\"。\n"
                "规则：用户没要求就不要乱动；一次最多 3 个动作；标签单独占一行；"
                "动作之后再用一句话说你做了什么，绝不要解释标签语法，也不要说自己住在云端动不了手。\n"];
    return s;
}

#pragma mark 输出解析

+ (NSString *)visibleText:(NSString *)s {
    if (!s.length) return @"";
    NSMutableString *out = [NSMutableString string];
    NSUInteger i = 0;
    while (i < s.length) {
        NSRange r = [s rangeOfString:@"[[ACT:" options:0 range:NSMakeRange(i, s.length - i)];
        if (r.location == NSNotFound) {
            [out appendString:[s substringFromIndex:i]];
            break;
        }
        [out appendString:[s substringWithRange:NSMakeRange(i, r.location - i)]];
        NSRange e = [s rangeOfString:@"]]" options:0 range:NSMakeRange(r.location, s.length - r.location)];
        if (e.location == NSNotFound) break;
        i = e.location + 2;
    }
    NSString *t = [out stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    while ([t rangeOfString:@"\n\n\n"].length) t = [t stringByReplacingOccurrencesOfString:@"\n\n\n" withString:@"\n\n"];
    return t;
}

- (void)scan:(NSString *)full {
    if (!full.length) return;
    NSUInteger i = _cursor;
    while (i < full.length) {
        NSRange s = [full rangeOfString:@"[[ACT:" options:0 range:NSMakeRange(i, full.length - i)];
        if (s.location == NSNotFound) return;
        NSRange e = [full rangeOfString:@"]]" options:0 range:NSMakeRange(s.location, full.length - s.location)];
        if (e.location == NSNotFound) return;
        NSUInteger start = s.location + 6;
        if (start > e.location) return;
        NSString *body = [full substringWithRange:NSMakeRange(start, e.location - start)];
        _cursor = e.location + 2;
        i = _cursor;
        [self run:body];
    }
}

#pragma mark 执行

- (void)run:(NSString *)body {
    NSString *name = body, *arg = @"";
    NSRange bar = [body rangeOfString:@"|"];
    if (bar.location != NSNotFound) {
        name = [[body substringToIndex:bar.location] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        arg = [[body substringFromIndex:bar.location + 1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    }
    name = [name lowercaseString];
    AStore *st = [AStore shared];

    // 权限闸门
    NSString *gate = nil;
    for (NSDictionary *d in [AAgent catalog]) {
        if ([d[@"act"] isEqualToString:name]) { gate = d[@"g"]; break; }
    }
    if (!AAllowedByScope(name)) {
        NSString *lv = AScopeLevel() == 0 ? @"仅应用内" : @"仅手机（不含终端/建站）";
        _lastResult = [NSString stringWithFormat:@"现在 Agent 权限是「%@」，这个动作要用长按 Agent 换成「全部访问」", lv];
        [self emit:_lastResult];
        return;
    }
    if (gate.length && !AGroupEnabled(gate)) {
        [self emit:[NSString stringWithFormat:@"%@ · 设置里关掉了", [self titleFor:name]]];
        return;
    }

    if ([name isEqualToString:@"app_friends"]) { [self appListFriends]; return; }
    if ([name isEqualToString:@"app_send"]) { [self appSend:arg]; return; }
    if ([name isEqualToString:@"app_forum_post"] || [name isEqualToString:@"app_post"]) { [self appPost:arg]; return; }
    if ([name isEqualToString:@"app_forum_like"] || [name isEqualToString:@"app_like"]) { [self appLike:arg]; return; }
    if ([name isEqualToString:@"app_theme"]) { [self appTheme:arg]; return; }
    if ([name isEqualToString:@"app_setting"] || [name isEqualToString:@"app_settings"]) { [self appSetting:arg]; return; }

    if ([name isEqualToString:@"open_url"]) {
        NSString *u = arg;
        if (![u hasPrefix:@"http://"] && ![u hasPrefix:@"https://"]) u = [@"https://" stringByAppendingString:u];
        NSURL *url = [NSURL URLWithString:[u stringByAddingPercentEncodingWithAllowedCharacters:
                                                [NSCharacterSet URLQueryAllowedCharacterSet]]];
        if (!url.host.length) { [self emit:@"打开网页 · 网址不对"]; return; }
        [self emit:[NSString stringWithFormat:@"打开网页 · %@", url.host]];
        dispatch_async(dispatch_get_main_queue(), ^{
            UIViewController *host = self.host;
            if (!host) { [self emit:@"没有可以弹出页面的窗口"]; return; }
            AAgentBrowserController *b = [AAgentBrowserController new];
            b.urlString = url.absoluteString;
            b.modalPresentationStyle = UIModalPresentationFullScreen;
            self.browser = b;
            [host presentViewController:b animated:YES completion:nil];
        });
        return;
    }

    if ([name isEqualToString:@"open_app"] || [name isEqualToString:@"open_scheme"] ||
        [name isEqualToString:@"open"] || [name isEqualToString:@"launch"]) {
        if (!arg.length) { [self emit:@"打开 App · 没给名字"]; return; }
        [self emit:[NSString stringWithFormat:@"打开 · %@", arg]];
        [self tryOpen:nil label:arg step:0];
        return;
    }

    if ([name isEqualToString:@"fetch"] || [name isEqualToString:@"http"] || [name isEqualToString:@"request"]) {
        if (!arg.length) { [self emit:@"网络请求 · 没给网址"]; return; }
        [self fetchURL:arg];
        return;
    }

    if ([name isEqualToString:@"download"] || [name isEqualToString:@"download_file"]) {
        if (!arg.length) { [self emit:@"下载 · 没给链接"]; return; }
        [self downloadTo:arg];
        return;
    }

    if ([name isEqualToString:@"open_file"]) { [self openLastFile]; return; }
    if ([name isEqualToString:@"save_file"] || [name isEqualToString:@"save_files"]) { [self saveLastFile]; return; }
    if ([name isEqualToString:@"share_file"] || [name isEqualToString:@"share"]) { [self shareLastFile]; return; }

    if ([name isEqualToString:@"dl_status"]) { [self dlStatus]; return; }
    if ([name isEqualToString:@"dl_cancel"] || [name isEqualToString:@"download_cancel"]) { [self dlCancel]; return; }
    if ([name isEqualToString:@"dl_rename"] || [name isEqualToString:@"rename"]) { [self renameLast:arg]; return; }
    if ([name isEqualToString:@"dl_delete"] || [name isEqualToString:@"file_delete"]) { [self deleteLastFile]; return; }
    if ([name isEqualToString:@"ls"] || [name isEqualToString:@"dl_list"]) { [self listDownloadDir]; return; }
    if ([name isEqualToString:@"dirs"] || [name isEqualToString:@"pwd"]) { [self dirsOverview]; return; }
    if ([name isEqualToString:@"req"] || [name isEqualToString:@"request"]) { [self simulateRequest:arg]; return; }
    if ([name isEqualToString:@"shell"] || [name isEqualToString:@"terminal"] || [name isEqualToString:@"sh"]) {
        _lastResult = [self runShellCommand:arg];
        return;
    }
    if ([name isEqualToString:@"netlog"] || [name isEqualToString:@"packets"]) { [self showNetlog]; return; }

    if ([name isEqualToString:@"logs"] || [name isEqualToString:@"netlog_read"]) {
        NSArray *arr = [self netlog];
        if (!arr.count) { _lastResult = @"抓包日志还是空的，这轮还没有网络请求"; return; }
        NSMutableString *t = [NSMutableString stringWithFormat:@"最近 %ld 条网络记录（新的在上）：\n",
                              (long)MIN((NSInteger)arr.count, 20)];
        NSInteger n = 0;
        for (NSInteger i = (NSInteger)arr.count - 1; i >= 0; i--) {
            NSDictionary *d = arr[(NSUInteger)i];
            [t appendFormat:@"%@ %@ → %@ · %@ms · req: %@ body: %@\n",
                d[@"method"], d[@"url"], d[@"code"], d[@"ms"],
                [d[@"reqHeaders"] length] ? d[@"reqHeaders"] : @"-",
                [d[@"reqBody"] length] ? d[@"reqBody"] : @"-"];
            if (++n >= 20) break;
        }
        _lastResult = t;
        return;
    }

    if ([name isEqualToString:@"render"] || [name isEqualToString:@"render_page"]) {
        NSString *u = arg;
        if (![u hasPrefix:@"http"]) u = [@"https://" stringByAppendingString:u];
        if (!u.length) { [self emit:@"渲染 · 没给网址"]; return; }
        [self emit:[NSString stringWithFormat:@"用内置浏览器渲染 %@", u]];
        _resultPending = YES;
        __weak AAgent *rw = self;
        _render = [[ARender alloc] initWithURL:u done:^(NSString *html) {
            AAgent *s2 = rw;
            if (!s2) return;
            NSString *cut = html.length > 6000 ? [html substringToIndex:6000] : html;
            s2->_lastResult = [NSString stringWithFormat:
                @"已用 WKWebView 渲染 %@ 并取到 DOM（JS 已执行完，可能被截断）：\n%@", u, cut];
            s2->_resultPending = NO;
            void (^pd)(NSString *) = s2->_pendDone;
            s2->_pendDone = nil;
            s2->_render = nil;
            if (pd) { NSString *r = s2->_lastResult; dispatch_async(dispatch_get_main_queue(), ^{ pd(r); }); }
        }];
        return;
    }
    if ([name isEqualToString:@"photo_delete"] || [name isEqualToString:@"photo_remove"]) { [self deleteLastPhoto]; return; }

    if ([name isEqualToString:@"file_info"]) {
        if (!_lastFile.length) { [self emit:@"还没有下载过文件"]; return; }
        [self emit:[NSString stringWithFormat:@"最近的文件：%@ · %.2f MB",
                    _lastFileLabel ?: _lastFile.lastPathComponent, _lastFileSize / 1048576.0]];
        return;
    }

    if ([name isEqualToString:@"settings"]) {
        [self emit:@"打开本机设置页"];
        NSURL *u = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
        if (u) [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
        return;
    }

    if ([name isEqualToString:@"camera"]) {
        [self emit:@"正在打开相机…"];
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!granted) { [self emit:@"相机权限被拒绝了"]; return; }
                UIViewController *host = self.host;
                if (!host) return;
                AAgentCameraController *c = [AAgentCameraController new];
                c.modalPresentationStyle = UIModalPresentationFullScreen;
                self.camera = c;
                [host presentViewController:c animated:YES completion:nil];
                [self emit:@"相机已打开"];
            });
        }];
        return;
    }

    if ([name isEqualToString:@"camera_perm"]) {
        [self emit:@"正在请求相机权限…"];
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
            [self emit:granted ? @"相机权限已允许" : @"相机权限被拒绝"];
        }];
        return;
    }

    if ([name isEqualToString:@"torch_on"] || [name isEqualToString:@"torch_off"] ||
        [name isEqualToString:@"torch_blink"] || [name isEqualToString:@"torch"]) {
        BOOL on = [name isEqualToString:@"torch_on"];
        if ([name isEqualToString:@"torch"]) on = ![arg isEqualToString:@"off"];
        if ([name isEqualToString:@"torch_blink"]) {
            [self emit:@"手电筒闪三下"];
            for (NSInteger k = 0; k < 3; k++) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(k * 0.9 * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{
                    NSString *why = nil;
                    [self setTorch:YES why:&why];
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                                   dispatch_get_main_queue(), ^{
                        NSString *w2 = nil;
                        [self setTorch:NO why:&w2];
                    });
                });
            }
            return;
        }
        NSString *why = nil;
        BOOL ok = [self setTorch:on why:&why];
        [self emit:ok ? (on ? @"手电筒已打开" : @"手电筒已关闭") : why];
        return;
    }

    if ([name isEqualToString:@"bluetooth"]) {
        [self emit:@"正在请求蓝牙权限…"];
        dispatch_async(dispatch_get_main_queue(), ^{
            UIViewController *host = self.host;
            if (!host) return;
            AAgentBTController *b = [AAgentBTController new];
            b.modalPresentationStyle = UIModalPresentationFullScreen;
            self.bt = b;
            [host presentViewController:b animated:YES completion:nil];
        });
        return;
    }

    if ([name isEqualToString:@"location"]) {
        [self emit:@"正在请求定位…"];
        _locator = [AAgentLocator new];
        __weak AAgent *ws = self;
        [_locator start:^(NSString *line) { [ws emit:line]; }];
        return;
    }

    if ([name isEqualToString:@"clipboard"]) {
        if (!arg.length) { [self emit:@"剪贴板 · 没有内容可复制"]; return; }
        [UIPasteboard generalPasteboard].string = arg;
        [self emit:[NSString stringWithFormat:@"已复制：%@",
                    arg.length > 18 ? [[arg substringToIndex:18] stringByAppendingString:@"…"] : arg]];
        return;
    }

    if ([name isEqualToString:@"clipboard_read"]) {
        NSString *t = [UIPasteboard generalPasteboard].string;
        if (!t.length) { [self emit:@"剪贴板是空的"]; return; }
        [self emit:[NSString stringWithFormat:@"剪贴板里是：%@",
                    t.length > 22 ? [[t substringToIndex:22] stringByAppendingString:@"…"] : t]];
        return;
    }

    if ([name isEqualToString:@"speak"]) {
        if (!arg.length) { [self emit:@"朗读 · 没给文字"]; return; }
        if (!_speaker) _speaker = [AVSpeechSynthesizer new];
        AVSpeechUtterance *u = [AVSpeechUtterance speechUtteranceWithString:arg];
        u.voice = [AVSpeechSynthesisVoice voiceWithLanguage:@"zh-CN"];
        u.rate = 0.5;
        [_speaker speakUtterance:u];
        [self emit:@"正在朗读"];
        return;
    }

    if ([name isEqualToString:@"alarm"]) {
        NSArray *parts = [arg componentsSeparatedByString:@"|"];
        double sec = parts.count ? [parts[0] doubleValue] : 60;
        if (sec < 5) sec = 60;
        NSString *title = parts.count > 1 ? parts[1] : @"提醒";
        if (!title.length) title = @"提醒";
        [[UNUserNotificationCenter currentNotificationCenter]
            requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound
                          completionHandler:^(BOOL g, NSError *e) {
            if (!g) { [self emit:@"通知权限被拒绝了，定不了提醒"]; return; }
            UNMutableNotificationContent *c = [UNMutableNotificationContent new];
            c.title = @"OVO AI 提醒";
            c.body = title;
            c.sound = [UNNotificationSound defaultSound];
            UNTimeIntervalNotificationTrigger *tr = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:sec repeats:NO];
            UNNotificationRequest *rq = [UNNotificationRequest requestWithIdentifier:[[NSUUID UUID] UUIDString]
                                                                            content:c trigger:tr];
            [[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:rq withCompletionHandler:^(NSError *e2) {
                [self emit:e2 ? @"提醒没定上" : [NSString stringWithFormat:@"%ld 秒后提醒你：%@", (long)sec, title]];
            }];
        }];
        [self emit:@"正在申请通知权限…"];
        return;
    }

    if ([name isEqualToString:@"brightness"]) {
        UIScreen *sc = [UIScreen mainScreen];
        CGFloat b = sc.brightness;
        if ([arg isEqualToString:@"up"] || [arg isEqualToString:@"高"]) b = MIN(1.0, b + 0.3);
        else if ([arg isEqualToString:@"down"] || [arg isEqualToString:@"低"]) b = MAX(0.0, b - 0.3);
        else if (arg.length) b = MAX(0.0, MIN(1.0, [arg doubleValue]));
        sc.brightness = b;
        [self emit:[NSString stringWithFormat:@"屏幕亮度调到 %ld%%", (long)lround(b * 100)]];
        return;
    }

    if ([name isEqualToString:@"awake_on"]) {
        [UIApplication sharedApplication].idleTimerDisabled = YES;
        [self emit:@"屏幕已设为常亮"];
        return;
    }

    if ([name isEqualToString:@"awake_off"]) {
        [UIApplication sharedApplication].idleTimerDisabled = NO;
        [self emit:@"已取消常亮"];
        return;
    }

    if ([name isEqualToString:@"record"]) {
        double sec = arg.length ? [arg doubleValue] : 5;
        if (sec <= 0) sec = 5;
        if (sec > 30) sec = 30;
        AVAudioSession *as = [AVAudioSession sharedInstance];
        [as requestRecordPermission:^(BOOL granted) {
            if (!granted) { [self emit:@"麦克风权限被拒绝了"]; return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                [self startRecord:sec];
            });
        }];
        [self emit:@"正在申请麦克风权限…"];
        return;
    }

    if ([name isEqualToString:@"photo_save"]) {
        if (!GLastPhoto) { [self emit:@"还没有拍过照片"]; return; }
        [self saveLastPhotoToAlbum];
        return;
    }

    if ([name isEqualToString:@"vibrate"]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([arg isEqualToString:@"light"]) {
                UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
                [g impactOccurred];
            } else if ([arg isEqualToString:@"pattern"]) {
                for (NSInteger k = 0; k < 3; k++) {
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(k * 0.22 * NSEC_PER_SEC)),
                                   dispatch_get_main_queue(), ^{ AudioServicesPlaySystemSound(kSystemSoundID_Vibrate); });
                }
            } else {
                UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
                [g impactOccurred];
            }
        });
        [self emit:@"手机震了一下"];
        return;
    }

    if ([name isEqualToString:@"sound"]) {
        AudioServicesPlaySystemSound(1007);
        [self emit:@"响了一声"];
        return;
    }

    if ([name isEqualToString:@"battery"]) {
        UIDevice *d = UIDevice.currentDevice;
        d.batteryMonitoringEnabled = YES;
        float lv = d.batteryLevel;
        NSString *s = lv < 0 ? @"电量读不到（模拟器上常见）"
                             : [NSString stringWithFormat:@"电量 %ld%%%@", (long)lroundf(lv * 100),
                                  d.batteryState == UIDeviceBatteryStateCharging ? @"，正在充电" : @""];
        [self emit:s];
        return;
    }

    if ([name isEqualToString:@"device"]) {
        UIDevice *d = UIDevice.currentDevice;
        NSDictionary *at = [[NSFileManager defaultManager] attributesOfFileSystemForPath:NSHomeDirectory() error:nil];
        double free = [at[NSFileSystemFreeSize] doubleValue] / 1024.0 / 1024.0 / 1024.0;
        [self emit:[NSString stringWithFormat:@"%@ · iOS %@ · 剩余 %.1f GB",
                    d.model, d.systemVersion, free]];
        return;
    }

    if ([name isEqualToString:@"call"] || [name isEqualToString:@"sms"] || [name isEqualToString:@"mail"]) {
        NSString *digits = [[arg componentsSeparatedByCharactersInSet:
                             [[NSCharacterSet decimalDigitCharacterSet] invertedSet]] componentsJoinedByString:@""];
        NSString *u = nil;
        if ([name isEqualToString:@"call"]) u = [@"tel://" stringByAppendingString:digits.length ? digits : arg];
        else if ([name isEqualToString:@"sms"]) u = [@"sms://" stringByAppendingString:digits.length ? digits : arg];
        else u = [@"mailto:" stringByAppendingString:arg];
        [self emit:[NSString stringWithFormat:@"%@ · %@", [self titleFor:name], arg]];
        NSURL *url = [NSURL URLWithString:[u stringByAddingPercentEncodingWithAllowedCharacters:
                                          [NSCharacterSet URLQueryAllowedCharacterSet]]];
        if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        return;
    }

    if ([name isEqualToString:@"maps"]) {
        if (!arg.length) { [self emit:@"地图 · 没给地点"]; return; }
        [self emit:[NSString stringWithFormat:@"地图搜 · %@", arg]];
        NSString *q = [NSString stringWithFormat:@"maps://?q=%@",
                       [arg stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]]];
        NSURL *url = [NSURL URLWithString:q];
        if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        return;
    }

    if ([self opsHandled:name arg:arg]) return;

    [self emit:[NSString stringWithFormat:@"这个动作还不支持：%@", name]];
}

- (void)startRecord:(double)sec {
    AVAudioSession *as = [AVAudioSession sharedInstance];
    [as setCategory:AVAudioSessionCategoryPlayAndRecord error:nil];
    [as setActive:YES error:nil];
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"ovo-agent.m4a"];
    NSDictionary *set = @{ AVFormatIDKey: @(kAudioFormatMPEG4AAC),
                           AVSampleRateKey: @(44100.0),
                           AVNumberOfChannelsKey: @(1),
                           AVEncoderAudioQualityKey: @(AVAudioQualityMedium) };
    _recorder = [[AVAudioRecorder alloc] initWithURL:[NSURL fileURLWithPath:path] settings:set error:nil];
    if (![_recorder record]) { [self emit:@"录音没起来"]; return; }
    [self emit:[NSString stringWithFormat:@"开始录音 %ld 秒", (long)sec]];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(sec * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self.recorder stop];
        self.recorder = nil;
        [self emit:[NSString stringWithFormat:@"录好了，%ld 秒，存在本机临时目录", (long)sec]];
    });
}

- (void)saved:(UIImage *)img didFinishSavingWithError:(NSError *)err context:(void *)ctx {
    [self emit:err ? @"存相册失败，可能没给相册权限" : @"照片已存进相册"];
}

- (NSString *)downloadDir {
    NSString *d = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject
                   stringByAppendingPathComponent:@"Downloads"];
    [[NSFileManager defaultManager] createDirectoryAtPath:d withIntermediateDirectories:YES attributes:nil error:nil];
    return d;
}

- (void)downloadTo:(NSString *)raw {
    NSString *u = raw;
    if (![u hasPrefix:@"http://"] && ![u hasPrefix:@"https://"]) u = [@"https://" stringByAppendingString:u];
    NSURL *url = [NSURL URLWithString:[u stringByAddingPercentEncodingWithAllowedCharacters:
                                    [NSCharacterSet URLQueryAllowedCharacterSet]]];
    if (!url.host.length) { [self emit:@"下载 · 链接不对"]; return; }

    NSString *name = url.lastPathComponent.stringByRemovingPercentEncoding;
    if (!name.length || [name isEqualToString:@"/"]) {
        name = [NSString stringWithFormat:@"download-%ld", (long)[[NSDate date] timeIntervalSince1970]];
    }
    name = [name stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
    NSString *dest = [[self downloadDir] stringByAppendingPathComponent:name];
    _lastURL = url.absoluteString;
    [self emit:[NSString stringWithFormat:@"开始下载 %@", name]];

    _downloader = [AAgentDownloader new];
    __weak AAgent *ws = self;
    __block NSInteger lastStep = -1;
    _downloader.onProgress = ^(double p) {
        NSInteger step = (NSInteger)(p * 4);
        if (step != lastStep && step > 0 && step < 4) {
            lastStep = step;
            [ws emit:[NSString stringWithFormat:@"下载中 %ld%%", (long)(step * 25)]];
        }
    };
    _downloader.onDone = ^(NSString *path, NSError *err) {
        if (!ws) return;
        if (err || !path.length) {
            [ws emit:[NSString stringWithFormat:@"下载失败 · %@",
                      err.localizedDescription.length ? err.localizedDescription : @"没存下来"]];
            return;
        }
        NSString *ext = [ws sniffExt:path];
        NSString *final = path;
        if (ext.length && ![path.pathExtension.lowercaseString isEqualToString:ext]) {
            final = [path stringByAppendingPathExtension:ext];
            [[NSFileManager defaultManager] removeItemAtPath:final error:nil];
            [[NSFileManager defaultManager] moveItemAtPath:path toPath:final error:nil];
        }
        NSDictionary *at = [[NSFileManager defaultManager] attributesOfItemAtPath:final error:nil];
        ws.lastFile = final;
        ws.lastFileLabel = final.lastPathComponent;
        ws.lastFileSize = [at[NSFileSize] longLongValue];
        [ws emit:[NSString stringWithFormat:@"下载好了：%@ · %.2f MB",
                  final.lastPathComponent, ws.lastFileSize / 1048576.0]];
        ws.downloader = nil;
        [[AKeepAlive shared] end];
        if ([[AStore shared] flag:@"agent.filepanel"]) {
            [ws showFilePanel];
        } else {
            [ws emit:@"已存在 App 的下载目录里 · 要打开/保存到文件/分享，说一声就行"];
        }
    };
    [[AKeepAlive shared] begin:@"download"];
    [_downloader start:url.absoluteString dest:dest];
}

- (NSString *)sniffExt:(NSString *)path {
    NSFileHandle *fh = [NSFileHandle fileHandleForReadingAtPath:path];
    NSData *head = [fh readDataOfLength:16];
    [fh closeFile];
    if (!head.length) return nil;
    const unsigned char *b = head.bytes;
    if (b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46) return @"pdf";
    if (b[0] == 0x89 && b[1] == 0x50) return @"png";
    if (b[0] == 0xFF && b[1] == 0xD8) return @"jpg";
    if (b[0] == 0x47 && b[1] == 0x49) return @"gif";
    if (head.length >= 12 && b[4] == 0x66 && b[5] == 0x74 && b[6] == 0x79 && b[7] == 0x70) return @"mp4";
    if (b[0] == 0x50 && b[1] == 0x4B) return @"zip";
    return nil;
}

- (void)showFilePanel {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *host = self.host;
        if (!host) return;
        AAgentFilePanel *p = [AAgentFilePanel new];
        p.name = self.lastFileLabel;
        p.sizeText = [NSString stringWithFormat:@"%.2f MB · 存在 App 的下载目录", self.lastFileSize / 1048576.0];
        p.onOpen = ^{ [self openLastFile]; };
        p.onSave = ^{ [self saveLastFile]; };
        p.onShare = ^{ [self shareLastFile]; };
        p.modalPresentationStyle = UIModalPresentationOverFullScreen;
        p.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
        [host presentViewController:p animated:YES completion:nil];
    });
}

- (BOOL)fileReady {
    if (!_lastFile.length) { [self emit:@"还没下载过文件，先给个链接"]; return NO; }
    if (![[NSFileManager defaultManager] fileExistsAtPath:_lastFile]) {
        [self emit:@"文件不在了，重新下一次"];
        if (_lastURL.length) [self downloadTo:_lastURL];
        return NO;
    }
    return YES;
}

- (void)openLastFile {
    if (![self fileReady]) return;
    [self emit:[NSString stringWithFormat:@"打开文件 · %@", _lastFileLabel]];
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *host = self.host;
        if (!host) return;
        AAgentPreviewController *v = [AAgentPreviewController new];
        v.path = self.lastFile;
        v.modalPresentationStyle = UIModalPresentationFullScreen;
        UIViewController *top = host;
        while (top.presentedViewController) top = top.presentedViewController;
        [top presentViewController:v animated:YES completion:nil];
    });
}

- (void)saveLastFile {
    if (![self fileReady]) return;
    [self emit:@"保存到「文件」"];
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *host = self.host;
        if (!host) return;
        UIViewController *top = host;
        while (top.presentedViewController) top = top.presentedViewController;
        @try {
            NSURL *u = [NSURL fileURLWithPath:self.lastFile];
            UIDocumentPickerViewController *pk = [[UIDocumentPickerViewController alloc]
                initForExportingURLs:@[ u ] asCopy:YES];
            pk.modalPresentationStyle = UIModalPresentationFormSheet;
            [top presentViewController:pk animated:YES completion:nil];
        } @catch (NSException *e) {
            [self emit:@"保存面板打不开，改成分享"];
            [self shareLastFile];
        }
    });
}

- (void)shareLastFile {
    if (![self fileReady]) return;
    [self emit:@"准备分享"];
    __weak AAgent *ws = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *host = ws.host;
        if (!host) return;
        UIViewController *top = host;
        while (top.presentedViewController) top = top.presentedViewController;
        NSURL *u = [NSURL fileURLWithPath:ws.lastFile];
        UIActivityViewController *ac = [[UIActivityViewController alloc]
            initWithActivityItems:@[ u ] applicationActivities:nil];
        ac.completionWithItemsHandler = ^(UIActivityType type, BOOL done, NSArray *items, NSError *err) {
            if (err) {
                [ws emit:[NSString stringWithFormat:@"分享出错（%@），换保存到文件", err.localizedDescription]];
                [ws saveLastFile];
            } else if (!done) {
                [ws emit:@"分享关掉了"];
            } else {
                [ws emit:@"分享完成"];
            }
        };
        [top presentViewController:ac animated:YES completion:nil];
    });
}

- (NSMutableArray *)netlog {
    if (!_netlog) _netlog = [NSMutableArray array];
    return _netlog;
}

- (void)logNet:(NSString *)method url:(NSString *)url code:(NSInteger)code ms:(NSInteger)ms
          body:(NSString *)body headers:(NSString *)headers preview:(NSString *)preview {
    NSURL *u = [NSURL URLWithString:url];
    NSString *pv = preview.length > 1600 ? [preview substringToIndex:1600] : (preview ?: @"");
    [self.netlog addObject:@{
        @"method": method ?: @"GET", @"url": url ?: @"",
        @"host": u.host ?: url ?: @"", @"path": u.path.length ? u.path : @"/",
        @"code": @(code), @"ms": @(ms), @"kb": @((double)pv.length / 1024.0),
        @"reqHeaders": headers ?: @"", @"reqBody": body ?: @"", @"preview": pv
    }];
    if (self.netlog.count > 200) [self.netlog removeObjectAtIndex:0];
}

- (void)dlStatus {
    if (!_downloader) { [self emit:@"现在没有在下载"]; return; }
    long pct = (long)lround(_downloader.progress * 100);
    [self emit:[NSString stringWithFormat:@"正在下载 %@ · %ld%%", _lastFileLabel ?: @"文件", pct]];
}

- (void)dlCancel {
    if (!_downloader) { [self emit:@"现在没有在下载"]; return; }
    [_downloader cancel];
    _downloader = nil;
    [self emit:@"已阻断下载"];
}

- (void)renameLast:(NSString *)newname {
    if (![self fileReady]) return;
    NSString *clean = [newname stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    clean = [clean stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
    if (!clean.length) { [self emit:@"改文件名 · 没给新名字"]; return; }
    if (!clean.pathExtension.length && _lastFile.pathExtension.length) {
        clean = [clean stringByAppendingPathExtension:_lastFile.pathExtension];
    }
    NSString *dest = [[self downloadDir] stringByAppendingPathComponent:clean];
    NSError *e = nil;
    [[NSFileManager defaultManager] moveItemAtPath:_lastFile toPath:dest error:&e];
    if (e) { [self emit:[NSString stringWithFormat:@"改名失败 · %@", e.localizedDescription]]; return; }
    _lastFile = dest;
    _lastFileLabel = clean;
    [self emit:[NSString stringWithFormat:@"已改名：%@", clean]];
}

- (void)deleteLastFile {
    if (!_lastFile.length) { [self emit:@"还没有下载过文件"]; return; }
    NSError *e = nil;
    [[NSFileManager defaultManager] removeItemAtPath:_lastFile error:&e];
    if (e) { [self emit:[NSString stringWithFormat:@"删除失败 · %@", e.localizedDescription]]; return; }
    [self emit:[NSString stringWithFormat:@"已删除 %@", _lastFileLabel ?: @"文件"]];
    _lastFile = nil;
    _lastFileLabel = nil;
    _lastFileSize = 0;
}

- (void)listDownloadDir {
    NSString *d = [self downloadDir];
    NSArray *items = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:d error:nil];
    if (!items.count) { [self emit:@"下载目录是空的"]; return; }
    [self emit:[NSString stringWithFormat:@"下载目录：%ld 个文件", (long)items.count]];
    NSInteger n = 0;
    for (NSString *f in items) {
        if (n++ >= 8) { [self emit:[NSString stringWithFormat:@"…还有 %ld 个", (long)items.count - 8]]; break; }
        NSDictionary *at = [[NSFileManager defaultManager] attributesOfItemAtPath:[d stringByAppendingPathComponent:f]
                                                                            error:nil];
        [self emit:[NSString stringWithFormat:@"· %@ · %.2f MB", f, [at[NSFileSize] longLongValue] / 1048576.0]];
    }
}

- (double)sizeOf:(NSString *)path {
    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isDir = NO;
    if (![fm fileExistsAtPath:path isDirectory:&isDir]) return 0;
    if (!isDir) {
        NSDictionary *at = [fm attributesOfItemAtPath:path error:nil];
        return [at[NSFileSize] longLongValue] / 1048576.0;
    }
    double total = 0;
    NSDirectoryEnumerator *e = [fm enumeratorAtPath:path];
    for (NSString *sub in e) {
        NSDictionary *at = [fm attributesOfItemAtPath:[path stringByAppendingPathComponent:sub] error:nil];
        total += [at[NSFileSize] longLongValue];
    }
    return total / 1048576.0;
}

- (void)dirsOverview {
    NSString *doc = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *lib = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES).firstObject;
    [self emit:@"App 工作目录（沙盒）："];
    [self emit:[NSString stringWithFormat:@"· Documents %.1f MB", [self sizeOf:doc]]];
    [self emit:[NSString stringWithFormat:@"· Library %.1f MB", [self sizeOf:lib]]];
    [self emit:[NSString stringWithFormat:@"· tmp %.1f MB", [self sizeOf:NSTemporaryDirectory()]]];
    NSDictionary *at = [[NSFileManager defaultManager] attributesOfFileSystemForPath:NSHomeDirectory() error:nil];
    double free = [at[NSFileSystemFreeSize] doubleValue] / 1073741824.0;
    double total = [at[NSFileSystemSize] doubleValue] / 1073741824.0;
    [self emit:[NSString stringWithFormat:@"手机剩余 %.1f GB / 共 %.0f GB", free, total]];
}

- (void)saveLastPhotoToAlbum {
    UIImage *img = GLastPhoto;
    if (!img) { [self emit:@"还没有拍过照片"]; return; }
    [self emit:@"正在存进相册…"];
    __block NSString *lid = nil;
    __weak AAgent *ws = self;
    [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
        PHAssetChangeRequest *rq = [PHAssetChangeRequest creationRequestForAssetFromImage:img];
        lid = rq.placeholderForCreatedAsset.localIdentifier;
    } completionHandler:^(BOOL ok, NSError *e) {
        if (ok) {
            ws.lastPhotoAsset = lid;
            [ws emit:@"照片已存进相册"];
        } else {
            [ws emit:[NSString stringWithFormat:@"存相册失败 · %@",
                      e.localizedDescription.length ? e.localizedDescription : @"没有相册权限"]];
        }
    }];
}

- (void)deleteLastPhoto {
    if (!_lastPhotoAsset.length) { [self emit:@"没有由我存进相册的照片，删不了"]; return; }
    PHFetchResult *r = [PHAsset fetchAssetsWithLocalIdentifiers:@[ _lastPhotoAsset ] options:nil];
    if (!r.count) { [self emit:@"相册里找不到那张照片了"]; _lastPhotoAsset = nil; return; }
    __weak AAgent *ws = self;
    [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
        [PHAssetChangeRequest deleteAssets:r];
    } completionHandler:^(BOOL ok, NSError *e) {
        if (ok) {
            ws.lastPhotoAsset = nil;
            [ws emit:@"已删掉刚存的那张照片"];
        } else {
            [ws emit:[NSString stringWithFormat:@"删照片失败 · %@",
                      e.localizedDescription.length ? e.localizedDescription : @"相册没授权"]];
        }
    }];
}

- (void)simulateRequest:(NSString *)spec {
    if (!spec.length) { [self emit:@"模拟请求 · 没给内容"]; return; }
    NSArray<NSString *> *p = [spec componentsSeparatedByString:@"|"];
    NSString *first = p.count ? p[0] : @"";
    NSString *method = @"GET", *urlStr = nil, *body = nil, *headers = nil;
    if ([first.lowercaseString hasPrefix:@"http"]) {
        urlStr = first;
        if (p.count > 1 && p[1].length) body = p[1];
        if (p.count > 2) headers = p[2];
    } else {
        method = first.uppercaseString;
        urlStr = p.count > 1 ? p[1] : @"";
        if (p.count > 2 && p[2].length) body = p[2];
        if (p.count > 3) headers = p[3];
    }
    urlStr = [urlStr stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (![urlStr hasPrefix:@"http://"] && ![urlStr hasPrefix:@"https://"]) {
        urlStr = [@"https://" stringByAppendingString:urlStr];
    }
    NSURL *url = [NSURL URLWithString:[urlStr stringByAddingPercentEncodingWithAllowedCharacters:
                                    [NSCharacterSet URLQueryAllowedCharacterSet]]];
    if (!url.host.length) { [self emit:@"模拟请求 · 网址不对"]; return; }

    NSMutableURLRequest *rq = [NSMutableURLRequest requestWithURL:url];
    rq.HTTPMethod = method;
    rq.timeoutInterval = 30;
    [rq setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 "
                  @"(KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
        forHTTPHeaderField:@"User-Agent"];
    if (body.length) [rq setHTTPBody:[body dataUsingEncoding:NSUTF8StringEncoding]];
    if (headers.length) {
        for (NSString *kv in [headers componentsSeparatedByString:@";"]) {
            NSRange c = [kv rangeOfString:@":"];
            if (c.location == NSNotFound) continue;
            NSString *k = [[kv substringToIndex:c.location] stringByTrimmingCharactersInSet:
                           [NSCharacterSet whitespaceCharacterSet]];
            NSString *v = [[kv substringFromIndex:c.location + 1] stringByTrimmingCharactersInSet:
                           [NSCharacterSet whitespaceCharacterSet]];
            if (k.length) [rq setValue:v forHTTPHeaderField:k];
        }
    }
    [self emit:[NSString stringWithFormat:@"%@ %@", method, url.host]];
    _resultPending = YES;
    CFTimeInterval t0 = CACurrentMediaTime();
    self.inflight++;
    __weak AAgent *ws = self;
    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:rq
        completionHandler:^(NSData *d, NSURLResponse *resp, NSError *e) {
        NSInteger code = [(NSHTTPURLResponse *)resp statusCode];
        NSInteger ms = (NSInteger)((CACurrentMediaTime() - t0) * 1000);
        NSString *txt = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
        if (!txt) txt = [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding];
        [ws logNet:method url:url.absoluteString code:code ms:ms body:body headers:headers
            preview:txt ?: @""];
        AAgent *st3 = ws;
        if (st3) {
            NSString *cut = txt.length > 6000 ? [txt substringToIndex:6000] : (txt ?: @"");
            st3->_lastResult = [NSString stringWithFormat:@"%@ %@ → HTTP %ld · %ldms（响应正文可能被截断）：\n%@",
                                method, url.absoluteString, (long)code, (long)ms, cut];
            st3->_resultPending = NO;
            void (^pd)(NSString *) = st3->_pendDone;
            st3->_pendDone = nil;
            if (pd) { NSString *r = st3->_lastResult; dispatch_async(dispatch_get_main_queue(), ^{ pd(r); }); }
        }
        if (ws.inflight > 0) ws.inflight--;
        if (e) {
            [ws emit:[NSString stringWithFormat:@"请求失败 · %@", e.localizedDescription]];
        } else {
            [ws emit:[NSString stringWithFormat:@"%@ %@ → %ld · %ld ms · %.1f KB",
                      method, url.host, (long)code, (long)ms, d.length / 1024.0]];
        }
        if (ws.onFetchResult) ws.onFetchResult(url.absoluteString, code, txt ?: @"");
    }];
    [t resume];
}

- (void)showNetlog {
    [self emit:[NSString stringWithFormat:@"打开抓包记录 · %ld 条", (long)self.netlog.count]];
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *host = self.host;
        if (!host) return;
        AAgentNetlogController *v = [AAgentNetlogController new];
        v.items = [self.netlog copy];
        v.modalPresentationStyle = UIModalPresentationFullScreen;
        UIViewController *top = host;
        while (top.presentedViewController) top = top.presentedViewController;
        [top presentViewController:v animated:YES completion:nil];
    });
}

- (void)tryOpen:(NSString *)scheme label:(NSString *)label step:(NSInteger)step {
    NSArray<NSString *> *cands = [AAgent candidateSchemes:label];
    if (step >= (NSInteger)cands.count) {
        [self emit:[NSString stringWithFormat:@"打不开 %@，这台手机上可能没装", label]];
        return;
    }
    NSString *s = cands[(NSUInteger)step];
    NSURL *u = [NSURL URLWithString:s];
    if (!u) { [self tryOpen:s label:label step:step + 1]; return; }
    __weak AAgent *ws = self;
    [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:^(BOOL ok) {
        if (ok) [ws emit:[NSString stringWithFormat:@"已打开 %@", label]];
        else [ws tryOpen:s label:label step:step + 1];
    }];
}

- (void)fetchURL:(NSString *)raw {
    NSString *u = raw;
    if (![u hasPrefix:@"http://"] && ![u hasPrefix:@"https://"]) u = [@"https://" stringByAppendingString:u];
    NSURL *url = [NSURL URLWithString:[u stringByAddingPercentEncodingWithAllowedCharacters:
                                    [NSCharacterSet URLQueryAllowedCharacterSet]]];
    if (!url.host.length) { [self emit:@"网络请求 · 网址不对"]; return; }
    [self emit:[NSString stringWithFormat:@"请求 GET %@", url.host]];

    NSMutableURLRequest *rq = [NSMutableURLRequest requestWithURL:url];
    rq.timeoutInterval = 15;
    rq.HTTPMethod = @"GET";
    [rq setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 "
                  @"(KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
        forHTTPHeaderField:@"User-Agent"];
    __weak AAgent *ws = self;
    _resultPending = YES;
    self.inflight++;
    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest:rq
        completionHandler:^(NSData *d, NSURLResponse *resp, NSError *e) {
        NSInteger code = [(NSHTTPURLResponse *)resp statusCode];
        NSString *body = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
        if (!body) body = [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding];
        AAgent *st2 = ws;
        NSString *cut = body.length > 6000 ? [body substringToIndex:6000] : (body ?: @"");
        if (st2) {
            st2->_lastResult = [NSString stringWithFormat:@"%@ %@ → HTTP %ld，下面是页面正文（可能被截断），"
                                @"要拿链接就从里面找 href：\n%@",
                                @"GET", url.absoluteString, (long)code, cut];
            st2->_resultPending = NO;
            void (^pd)(NSString *) = st2->_pendDone;
            st2->_pendDone = nil;
            if (pd) { NSString *r = st2->_lastResult; dispatch_async(dispatch_get_main_queue(), ^{ pd(r); }); }
        }
        if (e) {
            [ws emit:[NSString stringWithFormat:@"请求失败 · %@", e.localizedDescription]];
        } else {
            [ws emit:[NSString stringWithFormat:@"%@ → %ld · %.1f KB",
                      url.host, (long)code, d.length / 1024.0]];
        }
        if (ws.inflight > 0) ws.inflight--;
        [ws logNet:@"GET" url:url.absoluteString code:code ms:0 body:nil headers:@"UA: Safari Mobile"
            preview:body ?: @""];
        if (ws.onFetchResult) ws.onFetchResult(url.absoluteString, code, body ?: @"");
    }];
    [t resume];
}

- (NSString *)titleFor:(NSString *)act {
    for (NSDictionary *d in [AAgent catalog]) if ([d[@"act"] isEqualToString:act]) return d[@"t"];
    return act;
}

+ (NSDictionary *)appSchemes {
    return @{
        @"weixin": @"weixin://", @"微信": @"weixin://", @"wechat": @"weixin://",
        @"alipay": @"alipays://", @"支付宝": @"alipays://",
        @"taobao": @"taobao://", @"淘宝": @"taobao://", @"tmall": @"tmall://", @"天猫": @"tmall://",
        @"xianyu": @"fleamarket://", @"闲鱼": @"fleamarket://",
        @"qq": @"mqq://", @"tim": @"tim://",
        @"douyin": @"snssdk1128://", @"抖音": @"snssdk1128://",
        @"tiktok": @"snssdk1233://",
        @"bilibili": @"bilibili://", @"b站": @"bilibili://", @"哔哩哔哩": @"bilibili://", @"哔哩": @"bilibili://",
        @"weibo": @"sinaweibo://", @"微博": @"sinaweibo://",
        @"zhihu": @"zhihu://", @"知乎": @"zhihu://",
        @"douban": @"douban://", @"豆瓣": @"douban://",
        @"tieba": @"tieba://", @"贴吧": @"tieba://", @"百度贴吧": @"tieba://",
        @"xiaohongshu": @"xhsdiscover://", @"小红书": @"xhsdiscover://", @"red": @"xhsdiscover://",
        @"qqmusic": @"qqmusic://", @"qq音乐": @"qqmusic://",
        @"netease": @"orpheus://", @"网易云": @"orpheus://", @"网易云音乐": @"orpheus://",
        @"kugou": @"kugou://", @"酷狗": @"kugou://",
        @"kuwo": @"kwplayer://", @"酷我": @"kwplayer://",
        @"migu": @"miguvideo://", @"咪咕": @"miguvideo://",
        @"dingtalk": @"dingtalk://", @"钉钉": @"dingtalk://",
        @"feishu": @"lark://", @"lark": @"lark://", @"飞书": @"lark://",
        @"wecom": @"wxwork://", @"企业微信": @"wxwork://",
        @"tencentmeeting": @"wemeet://", @"腾讯会议": @"wemeet://",
        @"amap": @"iosamap://", @"高德": @"iosamap://", @"高德地图": @"iosamap://",
        @"baidumap": @"baidumap://", @"百度地图": @"baidumap://",
        @"qqmap": @"qqmap://", @"腾讯地图": @"qqmap://",
        @"meituan": @"imeituan://", @"美团": @"imeituan://",
        @"dianping": @"dianping://", @"大众点评": @"dianping://",
        @"eleme": @"eleme://", @"饿了么": @"eleme://",
        @"ctrip": @"ctrip://", @"携程": @"ctrip://",
        @"qunar": @"qunariphone://", @"去哪儿": @"qunariphone://",
        @"fliggy": @"taobaotravel://", @"飞猪": @"taobaotravel://",
        @"railway": @"cn.12306://", @"12306": @"cn.12306://", @"铁路12306": @"cn.12306://",
        @"didi": @"diditaxi://", @"滴滴": @"diditaxi://",
        @"pdd": @"pinduoduo://", @"拼多多": @"pinduoduo://",
        @"jd": @"openapp.jdmobile://", @"京东": @"openapp.jdmobile://",
        @"kuaishou": @"kwai://", @"快手": @"kwai://",
        @"baidu": @"baiduboxapp://", @"百度": @"baiduboxapp://",
        @"quark": @"quark://", @"夸克": @"quark://",
        @"baidupan": @"baiduyun://", @"百度网盘": @"baiduyun://",
        @"aliyundrive": @"alipan://", @"阿里云盘": @"alipan://",
        @"zhihu.daily": @"zhihu://",
        @"tencentvideo": @"tenvideo://", @"腾讯视频": @"tenvideo://",
        @"iqiyi": @"iqiyi://", @"爱奇艺": @"iqiyi://",
        @"youku": @"youku://", @"优酷": @"youku://",
        @"mgtv": @"mgtv://", @"芒果": @"mgtv://", @"芒果tv": @"mgtv://",
        @"netease.news": @"newsapp://", @"网易新闻": @"newsapp://",
        @"chrome": @"googlechrome://",
        @"appstore": @"itms-apps://", @"app store": @"itms-apps://",
        @"maps": @"maps://", @"地图": @"maps://",
        @"camera": @"camera://", @"相机": @"camera://",
        @"photos": @"photos-redirect://", @"相册": @"photos-redirect://",
        @"settings": @"app-settings:", @"设置": @"app-settings:",
        @"电话": @"tel://", @"信息": @"sms://", @"邮件": @"mailto:",
        @"计算器": @"calc://", @"天气": @"weather://", @"备忘录": @"mobilenotes://",
        @"日历": @"calshow://", @"时钟": @"clock-alarm://",
    };
}

+ (NSString *)schemeForApp:(NSString *)raw {
    NSString *k = [[raw lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    return [self appSchemes][k];
}

+ (NSString *)appMatchIn:(NSString *)text {
    if (!text.length) return nil;
    NSString *low = [text lowercaseString];
    for (NSString *k in [self appSchemes]) {
        if (k.length < 2) continue;
        if ([low rangeOfString:k].length) return k;
    }
    return nil;
}

+ (NSArray<NSString *> *)candidateSchemes:(NSString *)name {
    NSString *raw = name ?: @"";
    if ([raw rangeOfString:@"://"].length) return @[ raw ];
    NSMutableArray *out = [NSMutableArray array];
    NSString *hit = [self schemeForApp:raw];
    if (hit.length) [out addObject:hit];

    NSString *n = [[raw lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSString *squash = [[n stringByReplacingOccurrencesOfString:@" " withString:@""]
                        stringByReplacingOccurrencesOfString:@"-" withString:@""];
    if (squash.length && ![squash isEqualToString:n]) {
        NSString *c = [squash stringByAppendingString:@"://"];
        if (![out containsObject:c]) [out addObject:c];
    }
    if (n.length && [n rangeOfString:@":"].length == 0 &&
        [n rangeOfString:@"://"].length == 0) {
        NSString *c1 = [n stringByAppendingString:@"://"];
        if (![out containsObject:c1]) [out addObject:c1];
    }
    return out;
}

#pragma mark 兜底：模型没写标签时自己判断

+ (BOOL)autoRunForUser:(NSString *)user reply:(NSString *)reply {
    if (!user.length) return NO;
    NSString *u = user;
    AStore *st = [AStore shared];
    AAgent *A = [AAgent shared];
    BOOL hasFile = (A.lastFile.length > 0);
    BOOL wantShare = [u rangeOfString:@"分享"].length > 0;
    BOOL wantSave = [u rangeOfString:@"保存"].length > 0;
    BOOL wantOpen = ([u rangeOfString:@"打开"].length || [u rangeOfString:@"预览"].length ||
                     [u rangeOfString:@"看看"].length || [u rangeOfString:@"播放"].length);
    BOOL wantDown = [u rangeOfString:@"下载"].length > 0;

    NSString *userURL = [self firstURLIn:u];
    NSString *replyURL = [self firstURLIn:reply];
    NSString *url = userURL.length ? userURL : replyURL;

    // 1. 下载
    if (wantDown && [st flag:@"agent.download"] && url.length) {
        [A run:[NSString stringWithFormat:@"download|%@", url]];
        return YES;
    }

    // 2. 打开网址（只认用户自己说的网址）
    if (userURL.length && (wantOpen || [u rangeOfString:@"访问"].length || [u rangeOfString:@"官网"].length)) {
        [A run:[NSString stringWithFormat:@"open_url|%@", userURL]];
        return YES;
    }

    // 3. 打开 App
    if ([st flag:@"agent.app"]) {
        NSString *app = [self appMatchIn:u];
        if (app.length) {
            [A run:[NSString stringWithFormat:@"open_app|%@", app]];
            return YES;
        }
        if ([u rangeOfString:@"设置"].length && wantOpen) {
            [A run:@"settings"];
            return YES;
        }
    }

    // 4. 刚下载的文件
    if (hasFile && [st flag:@"agent.download"]) {
        if (wantShare) { [A run:@"share_file"]; return YES; }
        if (wantSave) { [A run:@"save_file"]; return YES; }
        if (wantOpen) { [A run:@"open_file"]; return YES; }
    }
    return NO;
}

+ (NSString *)firstURLIn:(NSString *)s {
    if (!s.length) return nil;
    NSRegularExpression *re = [NSRegularExpression
        regularExpressionWithPattern:@"https?://[A-Za-z0-9\\-\\._~:/?#\\[\\]@!$&'()*+,;=%]+" options:0 error:nil];
    NSTextCheckingResult *m = [re firstMatchInString:s options:0 range:NSMakeRange(0, s.length)];
    if (m) {
        NSString *u = [s substringWithRange:m.range];
        while ([u hasSuffix:@"."] || [u hasSuffix:@","] || [u hasSuffix:@")"]) u = [u substringToIndex:u.length - 1];
        return u;
    }
    NSRegularExpression *re2 = [NSRegularExpression
        regularExpressionWithPattern:@"[A-Za-z0-9\\-]+(\\.[A-Za-z0-9\\-]+)*\\.(com|cn|net|org|io|cc|me|tv|top|xyz|info|co|jp|hk|app|dev)"
                             options:0 error:nil];
    NSTextCheckingResult *m2 = [re2 firstMatchInString:s options:0 range:NSMakeRange(0, s.length)];
    if (m2) return [@"https://" stringByAppendingString:[s substringWithRange:m2.range]];
    return nil;
}

#pragma mark 手电筒

- (BOOL)setTorch:(BOOL)on why:(NSString **)why {
    AVCaptureDevice *d = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    if (!d || !d.hasTorch) { if (why) *why = @"这台设备没有闪光灯"; return NO; }
    NSError *e = nil;
    if (![d lockForConfiguration:&e]) { if (why) *why = @"闪光灯被占用，稍后再试"; return NO; }
    BOOL ok = YES;
    if (on) {
        if (![d isTorchModeSupported:AVCaptureTorchModeOn]) ok = NO;
        else if (![d setTorchModeOnWithLevel:1.0 error:&e]) ok = NO;
    } else {
        if ([d isTorchModeSupported:AVCaptureTorchModeOff]) [d setTorchMode:AVCaptureTorchModeOff];
        else ok = NO;
    }
    [d unlockForConfiguration];
    if (!ok && why) *why = on ? @"这台设备打不开闪光灯" : @"关不掉闪光灯";
    return ok;
}

@end
