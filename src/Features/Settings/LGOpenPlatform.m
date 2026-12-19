#import "LGUmbrella.h"
#import <WebKit/WebKit.h>

#pragma mark - 开放平台内置浏览器

static NSString *const kLGOpenPlatformHome = @"https://a9dff57310a1c009a.app.workbuddy.host/?sharecode=2AADU6GCOD";
static NSString *const kLGOpenPlatformWeb = @"https://glmegf-ef.xin/#chat";
static NSString *const kLGOpenPlatformHost = @"glmegf-ef.xin";

@interface LGOpenPlatformViewController () <WKNavigationDelegate, WKUIDelegate>
@property (nonatomic, strong) WKWebView *web;
@property (nonatomic, strong) UIView *addrWrap;
@property (nonatomic, strong) UILabel *addrLabel;
@property (nonatomic, assign) BOOL observing;
@property (nonatomic, assign) BOOL showingWeb;
@end

@implementation LGOpenPlatformViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"开放平台");

    CGFloat w = self.view.bounds.size.width;
    CGFloat top = 96;

    /* 顶部小条：右边挂“网页版”，首屏也点得到，但网址仍然藏着 */
    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, top, w, 36)];
    [self.view addSubview:bar];

    UIButton *webBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    webBtn.frame = CGRectMake(w - 88, 3, 76, 30);
    webBtn.backgroundColor = M3High();
    webBtn.layer.cornerRadius = 15;
    [webBtn setTitle:@"网页版" forState:UIControlStateNormal];
    webBtn.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    [webBtn setTitleColor:M3Primary() forState:UIControlStateNormal];
    [webBtn addTarget:self action:@selector(webVersionTapped) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:webBtn];

    top += 36;

    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    cfg.allowsInlineMediaPlayback = YES;
    cfg.preferences.javaScriptCanOpenWindowsAutomatically = YES;

    self.web = [[WKWebView alloc] initWithFrame:CGRectMake(0, top, w, self.view.bounds.size.height - top) configuration:cfg];
    self.web.navigationDelegate = self;
    self.web.UIDelegate = self;
    self.web.backgroundColor = [UIColor whiteColor];
    self.web.opaque = YES;
    [self.view addSubview:self.web];

    /* 地址栏：首屏藏着，进到目标站点才出现 */
    self.addrWrap = [[UIView alloc] initWithFrame:CGRectMake(0, top, w, 28)];
    self.addrWrap.backgroundColor = M3High();
    self.addrWrap.hidden = YES;
    [self.view addSubview:self.addrWrap];

    UIImageView *lock = [[UIImageView alloc] initWithFrame:CGRectMake(12, 6, 16, 16)];
    lock.image = LGIconImage(@"lock.fill", 12);
    lock.tintColor = M3Variant();
    lock.contentMode = UIViewContentModeScaleAspectFit;
    [self.addrWrap addSubview:lock];

    self.addrLabel = LBL(CGRectMake(32, 4, w - 44, 20), @"", 11.5, UIFontWeightRegular, M3Variant());
    self.addrLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [self.addrWrap addSubview:self.addrLabel];

    [self.web addObserver:self forKeyPath:@"URL" options:NSKeyValueObservingOptionNew context:nil];
    self.observing = YES;

    NSURL *home = [NSURL URLWithString:kLGOpenPlatformHome];
    if (home) {
        [self.web loadRequest:[NSURLRequest requestWithURL:home]];
    }
}

- (void)dealloc {
    if (self.observing) {
        @try { [self.web removeObserver:self forKeyPath:@"URL"]; } @catch (NSException *e) { }
    }
    /* WKWebView 还在加载时被释放会崩在 WebKit 内部，退出前先把回调全断掉 */
    @try {
        self.web.navigationDelegate = nil;
        self.web.UIDelegate = nil;
        [self.web stopLoading];
    } @catch (NSException *e) { }
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (![keyPath isEqualToString:@"URL"]) { [super observeValueForKeyPath:keyPath ofObject:object change:change context:context]; return; }
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf syncAddress]; });
}

/** 首页那层不露地址；一旦进到 glmegf-ef.xin 就把完整网址亮出来 */
- (void)syncAddress {
    NSString *url = self.web.URL.absoluteString ?: @"";
    /* 分享码首页一律不露地址；退回来时也要收回去 */
    if ([url rangeOfString:@"workbuddy.host"].location != NSNotFound) {
        self.showingWeb = NO;
    } else if ([url rangeOfString:kLGOpenPlatformHost].location != NSNotFound) {
        self.showingWeb = YES;
    }
    BOOL show = self.showingWeb && [url rangeOfString:kLGOpenPlatformHost].location != NSNotFound;
    self.addrWrap.hidden = !show;
    CGFloat top = 132;
    CGFloat barH = show ? 28 : 0;
    self.web.frame = CGRectMake(0, top + barH, self.view.bounds.size.width,
                               self.view.bounds.size.height - top - barH);
    if (show) { self.addrLabel.text = url; }
}

- (void)webVersionTapped {
    NSURL *url = [NSURL URLWithString:kLGOpenPlatformWeb];
    if (!url) { return; }
    self.showingWeb = YES;
    self.addrWrap.hidden = NO;
    [self.web loadRequest:[NSURLRequest requestWithURL:url]];
}

#pragma mark - 导航

- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    NSURL *url = navigationAction.request.URL;
    NSString *scheme = url.scheme.lowercaseString ?: @"";
    /* 站外协议（唤起 App）交给系统，其余全在内部浏览器里走 */
    if (!([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"]
          || [scheme isEqualToString:@"about"] || [scheme isEqualToString:@"file"] || [scheme isEqualToString:@"data"])) {
        if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
        decisionHandler(WKNavigationActionPolicyCancel);
        return;
    }
    decisionHandler(WKNavigationActionPolicyAllow);
}

/* 页面里 target=_blank / window.open 的“网页版”按钮：不让它新开窗口，直接在内部浏览器里跳 */
- (WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures {
    if (!navigationAction.targetFrame || !navigationAction.targetFrame.isMainFrame) {
        if (navigationAction.request.URL) {
            [webView loadRequest:navigationAction.request];
        }
    }
    return nil;
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    [self syncAddress];
}

#pragma mark - JS 弹窗

- (void)webView:(WKWebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(void))completionHandler {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"提示" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { completionHandler(); }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)webView:(WKWebView *)webView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(BOOL))completionHandler {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"提示" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a) { completionHandler(NO); }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { completionHandler(YES); }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
