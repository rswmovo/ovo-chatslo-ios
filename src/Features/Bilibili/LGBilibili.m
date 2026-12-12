#import "LGUmbrella.h"

#pragma mark - 刷 B 站


@implementation LGLiteViewController {
    WKWebView *_web;
    UIView *_progress;
    UILabel *_hint;
    BOOL _hinted;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    [self buildWeb];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    _web.frame = CGRectMake(0, 92, w, h - 92);
    _hint.frame = CGRectMake(16, 100, w - 32, 34);
}

- (void)backTapped {
    if (_web.canGoBack) { [_web goBack]; return; }
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)buildWeb {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    LGAddHeader(self, self, @"B 站");

    UIButton *reload = [UIButton buttonWithType:UIButtonTypeSystem];
    reload.frame = CGRectMake(w - 52, 48, 40, 34);
    [reload setImage:[UIImage systemImageNamed:@"arrow.clockwise"] forState:UIControlStateNormal];
    reload.tintColor = M3Primary();
    [reload addTarget:self action:@selector(reloadWeb) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:reload];

    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    config.allowsInlineMediaPlayback = YES;
    if (@available(iOS 10.0, *)) { config.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone; }

    _web = [[WKWebView alloc] initWithFrame:CGRectMake(0, 92, w, h - 92) configuration:config];
    _web.navigationDelegate = self;
    _web.backgroundColor = [UIColor whiteColor];
    _web.scrollView.backgroundColor = [UIColor whiteColor];
    _web.allowsBackForwardNavigationGestures = YES;
    _web.customUserAgent = @"Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1";
    [_web addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:nil];
    [self.view addSubview:_web];

    _progress = [[UIView alloc] initWithFrame:CGRectMake(0, 92, 0, 2)];
    _progress.backgroundColor = M3Primary();
    [self.view addSubview:_progress];

    _hint = LBL(CGRectMake(16, 100, w - 32, 34), @"网页没加载出来，检查一下网络", 12.5, UIFontWeightMedium, [UIColor whiteColor]);
    _hint.textAlignment = NSTextAlignmentCenter;
    _hint.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.92];
    _hint.layer.cornerRadius = 17;
    _hint.layer.cornerCurve = kCACornerCurveContinuous;
    _hint.clipsToBounds = YES;
    _hint.alpha = 0;
    _hint.userInteractionEnabled = NO;
    [self.view addSubview:_hint];

    NSURL *url = [NSURL URLWithString:@"https://m.bilibili.com/"];
    if (url) { [_web loadRequest:[NSURLRequest requestWithURL:url]]; }
}

- (void)dealloc {
    [_web removeObserver:self forKeyPath:@"estimatedProgress"];
    _web.navigationDelegate = nil;
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (![keyPath isEqualToString:@"estimatedProgress"]) { return; }
    CGFloat p = _web.estimatedProgress;
    CGFloat w = self.view.bounds.size.width;
    _progress.hidden = (p >= 1.0 || p <= 0.02);
    CGRect f = _progress.frame;
    f.size.width = w * MAX(0.02, MIN(1.0, p));
    _progress.frame = f;
}

- (void)reloadWeb {
    if (_web.URL) { [_web reload]; }
    else { [_web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"https://m.bilibili.com/"]]]; }
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if (_hinted) { return; }
    _hinted = YES;
    [UIView animateWithDuration:0.2 animations:^{ self->_hint.alpha = 1; } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.3 delay:2.4 options:0 animations:^{ self->_hint.alpha = 0; } completion:nil];
    }];
}

@end
