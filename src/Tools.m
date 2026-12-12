#import "Tools.h"
#import <CoreImage/CoreImage.h>
#import <CommonCrypto/CommonDigest.h>
#import <ifaddrs.h>
#import <net/if.h>
#import <arpa/inet.h>

NSString *const LGThemeDidChangeNotification = @"LGThemeDidChangeNotification";

#pragma mark - 主题

@implementation LGTheme

+ (LGThemeMode)mode {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults objectForKey:@"lg.theme.mode"] == nil) { return LGThemeModeMaterial; }
    return [defaults integerForKey:@"lg.theme.mode"] == 0 ? LGThemeModeLiquid : LGThemeModeMaterial;
}

+ (void)setMode:(LGThemeMode)mode {
    [[NSUserDefaults standardUserDefaults] setInteger:(NSInteger)mode forKey:@"lg.theme.mode"];
    [[NSNotificationCenter defaultCenter] postNotificationName:LGThemeDidChangeNotification object:nil];
}

@end

#pragma mark - 小工厂

static UIColor *TPrimary(void)    { return [UIColor colorWithRed:0.796 green:0.737 blue:1.000 alpha:1.0]; }
static UIColor *TOnSurface(void)  { return [UIColor colorWithRed:0.902 green:0.882 blue:0.914 alpha:1.0]; }
static UIColor *TVariant(void)    { return [UIColor colorWithRed:0.792 green:0.769 blue:0.816 alpha:1.0]; }
static UIColor *TSurface(void)    { return [UIColor colorWithRed:0.129 green:0.125 blue:0.149 alpha:1.0]; }
static UIColor *TSurfaceHigh(void){ return [UIColor colorWithRed:0.169 green:0.165 blue:0.192 alpha:1.0]; }
static UIColor *TPrimaryContainer(void) { return [UIColor colorWithRed:0.310 green:0.216 blue:0.545 alpha:1.0]; }

static UILabel *LBL(CGRect frame, NSString *text, CGFloat size, UIFontWeight weight, UIColor *color) {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

static UIButton *BTN(CGRect frame, NSString *title, id target, SEL action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = frame;
    button.backgroundColor = TSurfaceHigh();
    button.layer.cornerRadius = CGRectGetHeight(frame) / 2;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:TOnSurface() forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

static UIButton *PRIMARY_BTN(CGRect frame, NSString *title, id target, SEL action) {
    UIButton *button = BTN(frame, title, target, action);
    button.backgroundColor = TPrimaryContainer();
    [button setTitleColor:[UIColor colorWithRed:0.918 green:0.867 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    return button;
}

#pragma mark - 工具面板

@interface ToolPanelViewController () <UITextViewDelegate, UITextFieldDelegate>
@property (nonatomic, assign) NSInteger toolIndex;
@property (nonatomic, copy) NSString *toolTitle;
@property (nonatomic, strong) UIView *content;

@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, strong) NSTimer *batteryTimer;
@property (nonatomic, assign) NSTimeInterval elapsed;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) NSInteger countdownLeft;
@property (nonatomic, strong) UILabel *clockLabel;
@property (nonatomic, strong) UILabel *batteryLabel;
@property (nonatomic, strong) UILabel *resultLabel;
@property (nonatomic, strong) UILabel *statsLabel;
@property (nonatomic, strong) UIImageView *qrImage;
@property (nonatomic, strong) UIView *colorPreview;
@property (nonatomic, copy) NSString *hexText;
@property (nonatomic, strong) UITextView *inputView;
@property (nonatomic, strong) UISegmentedControl *unitPicker;
@property (nonatomic, strong) UILabel *unitResult;
@property (nonatomic, strong) UITextField *unitField;
@end

@implementation ToolPanelViewController

- (instancetype)initWithToolIndex:(NSInteger)index title:(NSString *)title {
    self = [super init];
    if (self) { _toolIndex = index; _toolTitle = [title copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.071 green:0.067 blue:0.082 alpha:1.0];

    [self.view addSubview:LBL(CGRectMake(24, 62, 260, 30), self.toolTitle, 26, UIFontWeightBold, TOnSurface())];
    [self.view addSubview:BTN(CGRectMake(self.view.bounds.size.width - 76, 62, 54, 32), @"完成", self, @selector(closeTapped))];

    self.content = [[UIView alloc] initWithFrame:CGRectMake(0, 108, self.view.bounds.size.width, self.view.bounds.size.height - 108)];
    [self.view addSubview:self.content];
    [self buildTool];
}

- (void)closeTapped {
    [self.timer invalidate];
    [self.batteryTimer invalidate];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (UITextView *)makeInput:(CGRect)frame text:(NSString *)text editable:(BOOL)editable {
    UITextView *view = [[UITextView alloc] initWithFrame:frame];
    view.backgroundColor = TSurface();
    view.textColor = TOnSurface();
    view.font = [UIFont systemFontOfSize:15];
    view.layer.cornerRadius = 16;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    view.text = text;
    view.editable = editable;
    view.delegate = self;
    view.tintColor = TPrimary();
    return view;
}

- (void)buildTool {
    CGFloat w = self.view.bounds.size.width;
    CGFloat pad = 20;
    CGFloat inner = w - pad * 2;

    switch (self.toolIndex) {
        case 0: {
            self.inputView = [self makeInput:CGRectMake(pad, 8, inner, 210)
                                        text:([UIPasteboard generalPasteboard].string ?: @"") editable:YES];
            [self.content addSubview:self.inputView];
            CGFloat bw = (inner - 24) / 3;
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 232, bw, 44), @"写入", self, @selector(clipWrite))];
            [self.content addSubview:BTN(CGRectMake(pad + bw + 12, 232, bw, 44), @"重新读取", self, @selector(clipRead))];
            [self.content addSubview:BTN(CGRectMake(pad + 2 * (bw + 12), 232, bw, 44), @"清空", self, @selector(clipClear))];
            [self.content addSubview:LBL(CGRectMake(pad, 292, inner, 40), @"写入后可直接去别的 App 粘贴。", 12, UIFontWeightRegular, TVariant())];
            break;
        }
        case 1: {
            self.clockLabel = LBL(CGRectMake(pad, 40, inner, 90), @"00:00.00", 46, UIFontWeightBold, TOnSurface());
            self.clockLabel.textAlignment = NSTextAlignmentCenter;
            [self.content addSubview:self.clockLabel];
            CGFloat bw = (inner - 24) / 3;
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 150, bw, 46), @"开始", self, @selector(stopwatchStart))];
            [self.content addSubview:BTN(CGRectMake(pad + bw + 12, 150, bw, 46), @"暂停", self, @selector(stopwatchPause))];
            [self.content addSubview:BTN(CGRectMake(pad + 2 * (bw + 12), 150, bw, 46), @"归零", self, @selector(stopwatchReset))];
            break;
        }
        case 2: {
            self.clockLabel = LBL(CGRectMake(pad, 40, inner, 90), @"05:00", 46, UIFontWeightBold, TOnSurface());
            self.clockLabel.textAlignment = NSTextAlignmentCenter;
            [self.content addSubview:self.clockLabel];
            CGFloat bw = (inner - 36) / 4;
            NSArray *presets = @[@"1 分", @"5 分", @"15 分", @"25 分"];
            for (NSInteger i = 0; i < 4; i++) {
                UIButton *b = BTN(CGRectMake(pad + i * (bw + 12), 140, bw, 40), presets[i], self, @selector(presetTapped:));
                b.tag = 400 + i;
                [self.content addSubview:b];
            }
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 196, (inner - 12) / 2, 44), @"开始", self, @selector(countdownStart))];
            [self.content addSubview:BTN(CGRectMake(pad + (inner - 12) / 2 + 12, 196, (inner - 12) / 2, 44), @"停止", self, @selector(countdownStop))];
            break;
        }
        case 3: {
            UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(pad, 8, inner, 46)];
            field.backgroundColor = TSurface();
            field.textColor = TOnSurface();
            field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"输入文本或链接"
                                                                          attributes:@{NSForegroundColorAttributeName: TVariant()}];
            field.font = [UIFont systemFontOfSize:15];
            field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 46)];
            field.leftViewMode = UITextFieldViewModeAlways;
            field.layer.cornerRadius = 14;
            field.tag = 200;
            field.returnKeyType = UIReturnKeyDone;
            field.delegate = self;
            [self.content addSubview:field];
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 62, inner, 44), @"生成二维码", self, @selector(makeQR))];
            self.qrImage = [[UIImageView alloc] initWithFrame:CGRectMake((w - 210) / 2, 118, 210, 210)];
            self.qrImage.contentMode = UIViewContentModeScaleAspectFit;
            self.qrImage.backgroundColor = TSurface();
            self.qrImage.layer.cornerRadius = 18;
            self.qrImage.clipsToBounds = YES;
            [self.content addSubview:self.qrImage];
            [self.content addSubview:LBL(CGRectMake(pad, 340, inner, 20), @"生成后可截图或长按保存", 12, UIFontWeightRegular, TVariant())];
            break;
        }
        case 4: {
            self.batteryLabel = LBL(CGRectMake(pad, 20, inner, 130), @"--", 44, UIFontWeightBold, TOnSurface());
            self.batteryLabel.textAlignment = NSTextAlignmentCenter;
            [self.content addSubview:self.batteryLabel];
            self.resultLabel = LBL(CGRectMake(pad, 170, inner, 60), @"", 13, UIFontWeightRegular, TVariant());
            [self.content addSubview:self.resultLabel];
            break;
        }
        case 5: {
            UIDevice *device = [UIDevice currentDevice];
            UIScreen *screen = [UIScreen mainScreen];
            NSProcessInfo *info = [NSProcessInfo processInfo];
            NSString *text = [NSString stringWithFormat:
                              @"机型：%@\n系统：%@ %@\n屏幕：%.0f × %.0f pt（%.0fx）\n物理内存：%.1f GB\n处理器核数：%lu\n语言环境：%@\n时区：%@\n设备名：%@",
                              device.model, device.systemName, device.systemVersion,
                              screen.bounds.size.width, screen.bounds.size.height, screen.scale,
                              info.physicalMemory / 1073741824.0,
                              (unsigned long)info.processorCount,
                              [NSLocale currentLocale].localeIdentifier,
                              [NSTimeZone localTimeZone].name,
                              device.name];
            UITextView *tv = [self makeInput:CGRectMake(pad, 8, inner, 300) text:text editable:NO];
            tv.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightRegular];
            [self.content addSubview:tv];
            [self.content addSubview:BTN(CGRectMake(pad, 318, inner, 44), @"复制全部", self, @selector(copyDeviceInfo))];
            break;
        }
        case 6: {
            self.colorPreview = [[UIView alloc] initWithFrame:CGRectMake(pad, 8, inner, 110)];
            self.colorPreview.layer.cornerRadius = 20;
            self.colorPreview.layer.cornerCurve = kCACornerCurveContinuous;
            [self.content addSubview:self.colorPreview];

            NSArray *names = @[@"R", @"G", @"B"];
            for (NSInteger i = 0; i < 3; i++) {
                [self.content addSubview:LBL(CGRectMake(pad, 128 + i * 46, 18, 20), names[i], 12, UIFontWeightMedium, TVariant())];
                UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(pad + 24, 128 + i * 46, inner - 24, 24)];
                slider.tag = 300 + i;
                slider.minimumValue = 0;
                slider.maximumValue = 1;
                slider.value = i == 0 ? 0.40 : (i == 1 ? 0.55 : 1.0);
                [slider addTarget:self action:@selector(sliderChanged) forControlEvents:UIControlEventValueChanged];
                [self.content addSubview:slider];
            }
            self.resultLabel = LBL(CGRectMake(pad, 272, inner, 26), self.hexText, 18, UIFontWeightSemibold, TOnSurface());
            [self.content addSubview:self.resultLabel];
            [self.content addSubview:BTN(CGRectMake(pad, 308, inner, 44), @"复制 HEX", self, @selector(copyHex))];
            [self sliderChanged];
            break;
        }
        case 7: {
            self.inputView = [self makeInput:CGRectMake(pad, 8, inner, 180) text:@"在这里输入或粘贴文本…" editable:YES];
            [self.content addSubview:self.inputView];
            self.statsLabel = LBL(CGRectMake(pad, 198, inner, 140), @"", 14, UIFontWeightMedium, TOnSurface());
            [self.content addSubview:self.statsLabel];
            [self updateStats];
            break;
        }
        case 8: {
            self.unitPicker = [[UISegmentedControl alloc] initWithItems:@[@"长度", @"重量", @"温度"]];
            self.unitPicker.frame = CGRectMake(pad, 8, inner, 32);
            self.unitPicker.selectedSegmentIndex = 0;
            [self.unitPicker addTarget:self action:@selector(unitChanged) forControlEvents:UIControlEventValueChanged];
            [self.content addSubview:self.unitPicker];

            self.unitField = [[UITextField alloc] initWithFrame:CGRectMake(pad, 54, inner, 50)];
            self.unitField.backgroundColor = TSurface();
            self.unitField.textColor = TOnSurface();
            self.unitField.keyboardType = UIKeyboardTypeDecimalPad;
            self.unitField.font = [UIFont systemFontOfSize:20];
            self.unitField.text = @"1";
            self.unitField.layer.cornerRadius = 14;
            self.unitField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 50)];
            self.unitField.leftViewMode = UITextFieldViewModeAlways;
            [self.unitField addTarget:self action:@selector(unitChanged) forControlEvents:UIControlEventEditingChanged];
            [self.content addSubview:self.unitField];

            self.unitResult = LBL(CGRectMake(pad, 116, inner, 130), @"", 20, UIFontWeightSemibold, TOnSurface());
            [self.content addSubview:self.unitResult];
            [self unitChanged];
            break;
        }
        case 9: {
            self.resultLabel = LBL(CGRectMake(pad, 20, inner, 140), @"点击下方开始测速", 18, UIFontWeightMedium, TOnSurface());
            [self.content addSubview:self.resultLabel];
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 178, inner, 46), @"开始测速（下载 1 MB）", self, @selector(runSpeedTest))];
            [self.content addSubview:LBL(CGRectMake(pad, 236, inner, 60),
                                        @"拉取 Cloudflare 测速端点 1 MB 数据，按实际耗时算下载速度。需要联网。",
                                        12, UIFontWeightRegular, TVariant())];
            break;
        }
        case 10: {
            self.resultLabel = LBL(CGRectMake(pad, 8, inner, 90), @"", 16, UIFontWeightMedium, TOnSurface());
            self.resultLabel.font = [UIFont monospacedSystemFontOfSize:15 weight:UIFontWeightMedium];
            [self.content addSubview:self.resultLabel];
            CGFloat bw = (inner - 12) / 2;
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 104, bw, 44), @"再摇一个", self, @selector(rollPassword))];
            [self.content addSubview:BTN(CGRectMake(pad + bw + 12, 104, bw, 44), @"复制", self, @selector(copyResult))];

            UISlider *len = [[UISlider alloc] initWithFrame:CGRectMake(pad, 166, inner, 28)];
            len.tag = 310;
            len.minimumValue = 8;
            len.maximumValue = 32;
            len.value = 16;
            [len addTarget:self action:@selector(rollPassword) forControlEvents:UIControlEventValueChanged];
            [self.content addSubview:len];
            [self.content addSubview:LBL(CGRectMake(pad, 198, inner, 20), @"长度 8–32，含大小写、数字、符号",
                                        12, UIFontWeightRegular, TVariant())];
            [self rollPassword];
            break;
        }
        case 11: {
            self.inputView = [self makeInput:CGRectMake(pad, 8, inner, 160) text:@"输入文本" editable:YES];
            [self.content addSubview:self.inputView];
            CGFloat bw = (inner - 12) / 2;
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 178, bw, 44), @"编码", self, @selector(base64Encode))];
            [self.content addSubview:BTN(CGRectMake(pad + bw + 12, 178, bw, 44), @"解码", self, @selector(base64Decode))];
            self.resultLabel = LBL(CGRectMake(pad, 232, inner, 120), @"", 14, UIFontWeightRegular, TOnSurface());
            [self.content addSubview:self.resultLabel];
            [self.content addSubview:BTN(CGRectMake(pad, 356, inner, 40), @"复制结果", self, @selector(copyResult))];
            break;
        }
        case 12: {
            self.inputView = [self makeInput:CGRectMake(pad, 8, inner, 150) text:@"https://例子.com/搜索?q=你好" editable:YES];
            [self.content addSubview:self.inputView];
            CGFloat bw = (inner - 12) / 2;
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 168, bw, 44), @"编码", self, @selector(urlEncode))];
            [self.content addSubview:BTN(CGRectMake(pad + bw + 12, 168, bw, 44), @"解码", self, @selector(urlDecode))];
            self.resultLabel = LBL(CGRectMake(pad, 222, inner, 120), @"", 14, UIFontWeightRegular, TOnSurface());
            [self.content addSubview:self.resultLabel];
            [self.content addSubview:BTN(CGRectMake(pad, 348, inner, 40), @"复制结果", self, @selector(copyResult))];
            break;
        }
        case 13: {
            self.inputView = [self makeInput:CGRectMake(pad, 8, inner, 150) text:@"{\"a\":1,\"b\":[1,2]}" editable:YES];
            [self.content addSubview:self.inputView];
            CGFloat bw = (inner - 12) / 2;
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 168, bw, 44), @"格式化", self, @selector(jsonPretty))];
            [self.content addSubview:BTN(CGRectMake(pad + bw + 12, 168, bw, 44), @"压缩", self, @selector(jsonMinify))];
            self.resultLabel = LBL(CGRectMake(pad, 222, inner, 130), @"", 12, UIFontWeightRegular, TOnSurface());
            [self.content addSubview:self.resultLabel];
            [self.content addSubview:BTN(CGRectMake(pad, 356, inner, 40), @"复制结果", self, @selector(copyResult))];
            break;
        }
        case 14: {
            self.inputView = [self makeInput:CGRectMake(pad, 8, inner, 140) text:@"输入要计算哈希的文本" editable:YES];
            [self.content addSubview:self.inputView];
            [self.content addSubview:PRIMARY_BTN(CGRectMake(pad, 158, inner, 44), @"计算 MD5 / SHA1 / SHA256", self, @selector(computeHashes))];
            self.resultLabel = LBL(CGRectMake(pad, 212, inner, 170), @"", 11, UIFontWeightRegular, TOnSurface());
            self.resultLabel.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
            [self.content addSubview:self.resultLabel];
            break;
        }
        case 15: {
            self.resultLabel = LBL(CGRectMake(pad, 20, inner, 200), @"", 14, UIFontWeightRegular, TOnSurface());
            self.resultLabel.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightRegular];
            [self.content addSubview:self.resultLabel];
            [self localIPInfo];
            [self.content addSubview:BTN(CGRectMake(pad, 230, inner, 44), @"重新读取", self, @selector(refreshIP))];
            break;
        }
        default: {
            UILabel *ph = LBL(CGRectMake(pad, 60, inner, 80), @"暂未实现", 18, UIFontWeightMedium, TVariant());
            ph.textAlignment = NSTextAlignmentCenter;
            [self.content addSubview:ph];
            break;
        }
    }
}

#pragma mark 通用

- (void)flash:(NSString *)text {
    UILabel *toast = LBL(CGRectMake(0, 0, 210, 40), text, 13, UIFontWeightMedium, TOnSurface());
    toast.textAlignment = NSTextAlignmentCenter;
    toast.backgroundColor = TSurfaceHigh();
    toast.layer.cornerRadius = 20;
    toast.layer.cornerCurve = kCACornerCurveContinuous;
    toast.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height - 90);
    [self.view addSubview:toast];
    [UIView animateWithDuration:0.25 delay:1.1 options:0 animations:^{ toast.alpha = 0; }
                     completion:^(BOOL finished) { [toast removeFromSuperview]; }];
}

- (void)copyResult {
    NSString *text = self.resultLabel.text ?: @"";
    if (!text.length) { return; }
    [UIPasteboard generalPasteboard].string = text;
    [self flash:@"已复制"];
}

- (void)copyDeviceInfo {
    UITextView *tv = nil;
    for (UIView *sub in self.content.subviews) {
        if ([sub isKindOfClass:[UITextView class]]) { tv = (UITextView *)sub; }
    }
    if (!tv) { return; }
    [UIPasteboard generalPasteboard].string = tv.text ?: @"";
    [self flash:@"设备信息已复制"];
}

#pragma mark 剪贴板

- (void)clipWrite {
    [UIPasteboard generalPasteboard].string = self.inputView.text ?: @"";
    [self flash:@"已写入剪贴板"];
}

- (void)clipRead {
    self.inputView.text = [UIPasteboard generalPasteboard].string ?: @"";
}

- (void)clipClear {
    [UIPasteboard generalPasteboard].string = @"";
    self.inputView.text = @"";
    [self flash:@"剪贴板已清空"];
}

#pragma mark 秒表

- (void)stopwatchStart {
    if (self.running || self.toolIndex != 1) { return; }
    self.running = YES;
    self.timer = [NSTimer scheduledTimerWithTimeInterval:0.04 target:self selector:@selector(stopwatchTick) userInfo:nil repeats:YES];
}

- (void)stopwatchPause {
    self.running = NO;
    [self.timer invalidate];
    self.timer = nil;
}

- (void)stopwatchReset {
    [self stopwatchPause];
    self.elapsed = 0;
    [self renderClock];
}

- (void)stopwatchTick {
    self.elapsed += 0.04;
    [self renderClock];
}

- (void)renderClock {
    NSInteger total = (NSInteger)(self.elapsed * 100);
    self.clockLabel.text = [NSString stringWithFormat:@"%02ld:%02ld.%02ld",
                            (long)(total / 6000), (long)((total / 100) % 60), (long)(total % 100)];
}

#pragma mark 倒计时

- (void)presetTapped:(UIButton *)sender {
    NSArray *minutes = @[@1, @5, @15, @25];
    self.countdownLeft = [minutes[sender.tag - 400] integerValue] * 60;
    self.clockLabel.text = [NSString stringWithFormat:@"%02ld:%02ld", (long)(self.countdownLeft / 60), (long)(self.countdownLeft % 60)];
}

- (void)countdownStart {
    if (self.countdownLeft <= 0) { self.countdownLeft = 300; }
    [self.timer invalidate];
    self.timer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(countdownTick) userInfo:nil repeats:YES];
}

- (void)countdownStop {
    [self.timer invalidate];
    self.timer = nil;
}

- (void)countdownTick {
    self.countdownLeft -= 1;
    if (self.countdownLeft <= 0) {
        [self countdownStop];
        self.clockLabel.text = @"时间到";
        UINotificationFeedbackGenerator *gen = [[UINotificationFeedbackGenerator alloc] init];
        [gen notificationOccurred:UINotificationFeedbackTypeSuccess];
        return;
    }
    self.clockLabel.text = [NSString stringWithFormat:@"%02ld:%02ld", (long)(self.countdownLeft / 60), (long)(self.countdownLeft % 60)];
}

#pragma mark 二维码

- (void)makeQR {
    UITextField *field = (UITextField *)[self.content viewWithTag:200];
    NSString *text = field.text.length ? field.text : @"https://example.com";
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    [filter setValue:[text dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    [filter setValue:@"M" forKey:@"inputCorrectionLevel"];
    CIImage *output = filter.outputImage;
    if (!output) { [self flash:@"生成失败"]; return; }
    CIImage *big = [output imageByApplyingTransform:CGAffineTransformMakeScale(8, 8)];
    CIContext *ctx = [CIContext contextWithOptions:nil];
    CGImageRef cg = [ctx createCGImage:big fromRect:big.extent];
    if (cg) {
        self.qrImage.image = [UIImage imageWithCGImage:cg];
        CGImageRelease(cg);
    }
    [field resignFirstResponder];
}

#pragma mark 电量

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (self.toolIndex == 4) {
        [UIDevice currentDevice].batteryMonitoringEnabled = YES;
        [self refreshBattery];
        self.batteryTimer = [NSTimer scheduledTimerWithTimeInterval:0.5 target:self selector:@selector(refreshBattery) userInfo:nil repeats:YES];
    }
}

- (void)refreshBattery {
    UIDevice *device = [UIDevice currentDevice];
    NSString *state = @"未知";
    switch (device.batteryState) {
        case UIDeviceBatteryStateUnplugged: state = @"未充电"; break;
        case UIDeviceBatteryStateCharging: state = @"充电中"; break;
        case UIDeviceBatteryStateFull: state = @"已充满"; break;
        default: break;
    }
    self.batteryLabel.text = device.batteryLevel < 0 ? @"未知"
        : [NSString stringWithFormat:@"%.0f%%\n%@", device.batteryLevel * 100, state];
    if (self.resultLabel) {
        self.resultLabel.text = (device.batteryLevel >= 0 && device.batteryLevel <= 0.2 &&
                                 device.batteryState != UIDeviceBatteryStateCharging)
            ? @"电量偏低，建议充电" : @"数据来自 UIDevice 实时监听";
    }
}

#pragma mark 取色器

- (void)sliderChanged {
    CGFloat r = [(UISlider *)[self.content viewWithTag:300] value];
    CGFloat g = [(UISlider *)[self.content viewWithTag:301] value];
    CGFloat b = [(UISlider *)[self.content viewWithTag:302] value];
    self.colorPreview.backgroundColor = [UIColor colorWithRed:r green:g blue:b alpha:1.0];
    self.hexText = [NSString stringWithFormat:@"#%02X%02X%02X", (int)(r * 255), (int)(g * 255), (int)(b * 255)];
    self.resultLabel.text = self.hexText;
}

- (void)copyHex {
    if (!self.hexText) { return; }
    [UIPasteboard generalPasteboard].string = self.hexText;
    [self flash:@"HEX 已复制"];
}

#pragma mark 文本统计

- (void)textViewDidChange:(UITextView *)textView {
    if (self.toolIndex == 7) { [self updateStats]; }
}

- (void)updateStats {
    NSString *text = self.inputView.text ?: @"";
    NSInteger lines = text.length ? (NSInteger)[[text componentsSeparatedByString:@"\n"] count] : 0;
    NSInteger cjk = 0, latin = 0, digits = 0, spaces = 0;
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if (c >= 0x4E00 && c <= 0x9FFF) { cjk++; }
        else if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) { latin++; }
        else if (c >= '0' && c <= '9') { digits++; }
        else if (c == ' ' || c == '\t') { spaces++; }
    }
    self.statsLabel.text = [NSString stringWithFormat:@"总字符  %lu\n行数    %ld\n中文    %ld\n字母    %ld\n数字    %ld\n空格    %ld",
                            (unsigned long)text.length, (long)lines, (long)cjk, (long)latin, (long)digits, (long)spaces];
}

#pragma mark 单位换算

- (void)unitChanged {
    double v = [self.unitField.text doubleValue];
    NSString *result;
    switch (self.unitPicker.selectedSegmentIndex) {
        case 0:
            result = [NSString stringWithFormat:@"%.3f 米\n%.3f 英尺\n%.3f 英寸\n%.3f 公里",
                      v, v * 3.28084, v * 39.3701, v / 1000.0];
            break;
        case 1:
            result = [NSString stringWithFormat:@"%.3f 千克\n%.3f 磅\n%.3f 克\n%.3f 盎司",
                      v, v * 2.20462, v * 1000.0, v * 35.274];
            break;
        default:
            result = [NSString stringWithFormat:@"%.1f 摄氏度\n%.1f 华氏度\n%.1f 开尔文",
                      v, v * 9.0 / 5.0 + 32.0, v + 273.15];
            break;
    }
    self.unitResult.text = result;
}

#pragma mark 测网速

- (void)runSpeedTest {
    self.resultLabel.text = @"测速中…";
    self.resultLabel.textColor = TVariant();
    NSURL *url = [NSURL URLWithString:@"https://speed.cloudflare.com/__down?bytes=1048576"];
    NSDate *start = [NSDate date];
    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            NSTimeInterval cost = -[start timeIntervalSinceNow];
            dispatch_async(dispatch_get_main_queue(), ^{
                ToolPanelViewController *strongSelf = weakSelf;
                if (!strongSelf) { return; }
                strongSelf.resultLabel.textColor = TOnSurface();
                if (error || data.length == 0) {
                    strongSelf.resultLabel.text = [NSString stringWithFormat:@"测速失败：%@",
                                                   error.localizedDescription ?: @"无数据"];
                    return;
                }
                double mbs = (data.length / 1048576.0) / MAX(cost, 0.001);
                strongSelf.resultLabel.text = [NSString stringWithFormat:@"下载 %.2f MB\n耗时 %.2f 秒\n≈ %.2f MB/s",
                                               data.length / 1048576.0, cost, mbs];
            });
        }];
    [task resume];
}

#pragma mark 随机密码

- (void)rollPassword {
    NSInteger length = (NSInteger)[(UISlider *)[self.content viewWithTag:310] value];
    NSString *pool = @"abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#$%^&*";
    NSMutableString *password = [NSMutableString string];
    for (NSInteger i = 0; i < length; i++) {
        unichar c = [pool characterAtIndex:arc4random_uniform((uint32_t)pool.length)];
        [password appendFormat:@"%C", c];
    }
    self.resultLabel.text = password;
}

#pragma mark Base64

- (void)base64Encode {
    NSData *data = [self.inputView.text dataUsingEncoding:NSUTF8StringEncoding];
    self.resultLabel.text = [data base64EncodedStringWithOptions:0];
}

- (void)base64Decode {
    NSData *data = [[NSData alloc] initWithBase64EncodedString:self.inputView.text
                                                      options:NSDataBase64DecodingIgnoreUnknownCharacters];
    self.resultLabel.text = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"解码失败";
}

#pragma mark URL

- (void)urlEncode {
    self.resultLabel.text = [(self.inputView.text ?: @"")
        stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
}

- (void)urlDecode {
    self.resultLabel.text = [self.inputView.text stringByRemovingPercentEncoding] ?: @"解码失败";
}

#pragma mark JSON

- (void)jsonPretty {
    NSData *data = [self.inputView.text dataUsingEncoding:NSUTF8StringEncoding];
    id obj = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    if (!obj) { self.resultLabel.text = @"不是合法 JSON"; return; }
    NSData *out = [NSJSONSerialization dataWithJSONObject:obj
                                                  options:NSJSONWritingPrettyPrinted
                                                    error:nil];
    self.resultLabel.text = [[NSString alloc] initWithData:out encoding:NSUTF8StringEncoding];
}

- (void)jsonMinify {
    NSData *data = [self.inputView.text dataUsingEncoding:NSUTF8StringEncoding];
    id obj = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    if (!obj) { self.resultLabel.text = @"不是合法 JSON"; return; }
    NSData *out = [NSJSONSerialization dataWithJSONObject:obj options:0 error:nil];
    self.resultLabel.text = [[NSString alloc] initWithData:out encoding:NSUTF8StringEncoding];
}

#pragma mark 哈希

- (void)computeHashes {
    NSData *data = [(self.inputView.text ?: @"") dataUsingEncoding:NSUTF8StringEncoding];

    unsigned char md5[CC_MD5_DIGEST_LENGTH];
    CC_MD5(data.bytes, (CC_LONG)data.length, md5);
    NSMutableString *md5String = [NSMutableString string];
    for (int i = 0; i < CC_MD5_DIGEST_LENGTH; i++) { [md5String appendFormat:@"%02x", md5[i]]; }

    unsigned char sha1[CC_SHA1_DIGEST_LENGTH];
    CC_SHA1(data.bytes, (CC_LONG)data.length, sha1);
    NSMutableString *sha1String = [NSMutableString string];
    for (int i = 0; i < CC_SHA1_DIGEST_LENGTH; i++) { [sha1String appendFormat:@"%02x", sha1[i]]; }

    unsigned char sha256[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, sha256);
    NSMutableString *sha256String = [NSMutableString string];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) { [sha256String appendFormat:@"%02x", sha256[i]]; }

    self.resultLabel.text = [NSString stringWithFormat:@"MD5\n%@\n\nSHA1\n%@\n\nSHA256\n%@",
                             md5String, sha1String, sha256String];
}

#pragma mark 本机 IP

- (void)localIPInfo {
    NSMutableString *text = [NSMutableString string];
    struct ifaddrs *interfaces = NULL;
    if (getifaddrs(&interfaces) == 0) {
        for (struct ifaddrs *addr = interfaces; addr != NULL; addr = addr->ifa_next) {
            if (addr->ifa_addr == NULL) { continue; }
            int family = addr->ifa_addr->sa_family;
            if (family != AF_INET && family != AF_INET6) { continue; }
            if (!(addr->ifa_flags & IFF_UP)) { continue; }
            if (family == AF_INET6 && (addr->ifa_flags & IFF_LOOPBACK)) { continue; }
            char ip[INET6_ADDRSTRLEN] = {0};
            if (family == AF_INET) {
                struct sockaddr_in *sin = (struct sockaddr_in *)addr->ifa_addr;
                inet_ntop(AF_INET, &sin->sin_addr, ip, sizeof(ip));
            } else {
                struct sockaddr_in6 *sin6 = (struct sockaddr_in6 *)addr->ifa_addr;
                inet_ntop(AF_INET6, &sin6->sin6_addr, ip, sizeof(ip));
            }
            [text appendFormat:@"%@  %s\n", addr->ifa_name, ip];
        }
        freeifaddrs(interfaces);
    }
    self.resultLabel.text = text.length ? text : @"没有读到网络接口";
}

- (void)refreshIP {
    [self localIPInfo];
    [self flash:@"已刷新"];
}

@end

#pragma mark - 设置页

@implementation SettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.071 green:0.067 blue:0.082 alpha:1.0];

    [self.view addSubview:LBL(CGRectMake(24, 62, 260, 30), @"设置", 26, UIFontWeightBold, TOnSurface())];
    [self.view addSubview:BTN(CGRectMake(self.view.bounds.size.width - 76, 62, 54, 32), @"完成", self, @selector(closeTapped))];
    [self.view addSubview:LBL(CGRectMake(24, 106, 320, 22), @"界面风格（即时生效）", 13, UIFontWeightMedium, TVariant())];

    CGFloat w = self.view.bounds.size.width - 40;
    [self.view addSubview:[self optionCard:CGRectMake(20, 136, w, 92)
                                    title:@"Material 3 Expressive"
                                     desc:@"色调容器 · 扁平指示器 · 无折射模糊"
                                   swatch:NO
                                     mode:LGThemeModeMaterial]];
    [self.view addSubview:[self optionCard:CGRectMake(20, 242, w, 92)
                                    title:@"液态玻璃"
                                     desc:@"Metal 实时折射 · 弹簧指示器"
                                   swatch:YES
                                     mode:LGThemeModeLiquid]];

    [self refreshChecks];
}

- (UIView *)optionCard:(CGRect)frame title:(NSString *)title desc:(NSString *)desc swatch:(BOOL)isGlass mode:(LGThemeMode)mode {
    UIView *card = [[UIView alloc] initWithFrame:frame];
    card.backgroundColor = TSurfaceHigh();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.tag = 700 + mode;
    [card addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(optionTapped:)]];

    UIView *preview = [[UIView alloc] initWithFrame:CGRectMake(14, 14, 64, 64)];
    preview.layer.cornerRadius = 16;
    preview.layer.cornerCurve = kCACornerCurveContinuous;
    if (isGlass) {
        preview.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.30];
        preview.layer.borderWidth = 1.0;
        preview.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.7].CGColor;
    } else {
        preview.backgroundColor = TPrimaryContainer();
    }
    [card addSubview:preview];

    [card addSubview:LBL(CGRectMake(90, 16, frame.size.width - 150, 24), title, 15, UIFontWeightSemibold, TOnSurface())];
    [card addSubview:LBL(CGRectMake(90, 42, frame.size.width - 150, 40), desc, 11.5, UIFontWeightRegular, TVariant())];

    UIView *check = [[UIView alloc] initWithFrame:CGRectMake(frame.size.width - 40, 35, 22, 22)];
    check.layer.cornerRadius = 11;
    check.layer.borderWidth = 1.2;
    check.layer.borderColor = TVariant().CGColor;
    check.tag = 800;
    [card addSubview:check];
    return card;
}

- (void)optionTapped:(UITapGestureRecognizer *)gesture {
    UIView *card = gesture.view;
    LGThemeMode mode = (card.tag == 700 + LGThemeModeMaterial) ? LGThemeModeMaterial : LGThemeModeLiquid;
    [LGTheme setMode:mode];
    [self refreshChecks];
}

- (void)refreshChecks {
    LGThemeMode mode = [LGTheme mode];
    for (UIView *card in self.view.subviews) {
        UIView *check = [card viewWithTag:800];
        if (!check) { continue; }
        BOOL on = (card.tag == 700 + mode);
        check.backgroundColor = on ? TPrimary() : [UIColor clearColor];
        check.layer.borderColor = on ? check.backgroundColor.CGColor : TVariant().CGColor;
    }
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
