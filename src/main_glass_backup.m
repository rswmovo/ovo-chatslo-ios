#import <UIKit/UIKit.h>
#import <MetalKit/MetalKit.h>
#import <QuartzCore/QuartzCore.h>
#include "ShaderSource.h"
#import "Tools.h"

#pragma mark - Material 3 调色板

static BOOL LGIsMaterial(void) {
    return [LGTheme mode] == LGThemeModeMaterial;
}

static UIColor *M3Surface(void)        { return [UIColor colorWithRed:0.110 green:0.106 blue:0.122 alpha:1.0]; } // #1C1B1F
static UIColor *M3SurfaceContainer(void){ return [UIColor colorWithRed:0.129 green:0.125 blue:0.149 alpha:1.0]; } // #211F26
static UIColor *M3SurfaceHigh(void)    { return [UIColor colorWithRed:0.169 green:0.165 blue:0.192 alpha:1.0]; } // #2B2930
static UIColor *M3PrimaryContainer(void){ return [UIColor colorWithRed:0.310 green:0.216 blue:0.545 alpha:1.0]; } // #4F378B
static UIColor *M3OnSurface(void)      { return [UIColor colorWithRed:0.902 green:0.882 blue:0.914 alpha:1.0]; } // #E6E1E9
static UIColor *M3OnSurfaceVariant(void){ return [UIColor colorWithRed:0.792 green:0.769 blue:0.816 alpha:1.0]; } // #CAC4D0
static UIColor *M3Outline(void)        { return [UIColor colorWithRed:0.286 green:0.271 blue:0.310 alpha:1.0]; } // #49454F


static const NSUInteger kTabCount = 5;
static NSString *const kTabSymbols[kTabCount] = {
    @"house.fill", @"square.grid.2x2.fill", @"magnifyingglass", @"bell.fill", @"person.crop.circle.fill"
};
static NSString *const kTabTitles[kTabCount] = { @"首页", @"分类", @"搜索", @"消息", @"我的" };

#pragma mark - 玻璃层

@interface GlassBarView : MTKView <MTKViewDelegate>
@property (nonatomic, strong) id<MTLDevice> gpu;
@property (nonatomic, strong) id<MTLCommandQueue> queue;
@property (nonatomic, strong) id<MTLRenderPipelineState> pipeline;
@property (nonatomic, strong) id<MTLSamplerState> sampler;
@property (nonatomic, strong) id<MTLTexture> backgroundTexture;
@property (nonatomic, assign) float cornerRadius;
@property (nonatomic, assign) float refractionStrength;
@property (nonatomic, assign) float blurRadius;
@property (nonatomic, strong) UIView *fallbackBlur;
- (void)refreshBackground;
@end

@implementation GlassBarView

- (instancetype)initWithFrame:(CGRect)frame {
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    self = [super initWithFrame:frame device:device];
    if (!self) { return nil; }

    self.gpu = device;
    self.cornerRadius = 32.f;
    self.refractionStrength = 26.f;
    self.blurRadius = 9.f;

    self.opaque = NO;
    self.backgroundColor = [UIColor clearColor];
    self.layer.opaque = NO;
    self.framebufferOnly = YES;
    self.paused = YES;
    self.enableSetNeedsDisplay = YES;
    self.clearColor = MTLClearColorMake(0, 0, 0, 0);
    self.colorPixelFormat = MTLPixelFormatBGRA8Unorm;
    self.delegate = self;

    if (!device) {
        [self installFallback];
        return self;
    }

    self.queue = [device newCommandQueue];

    NSError *error = nil;
    id<MTLLibrary> library = [device newLibraryWithSource:[NSString stringWithUTF8String:kLiquidGlassMSL]
                                                  options:nil
                                                    error:&error];
    if (!library) {
        NSLog(@"[liquid] 着色器编译失败: %@", error);
        [self installFallback];
        return self;
    }

    MTLRenderPipelineDescriptor *desc = [MTLRenderPipelineDescriptor new];
    desc.vertexFunction = [library newFunctionWithName:@"glass_vertex"];
    desc.fragmentFunction = [library newFunctionWithName:@"glass_fragment"];
    desc.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
    desc.colorAttachments[0].blendingEnabled = YES;
    desc.colorAttachments[0].sourceRGBBlendFactor = MTLBlendFactorSourceAlpha;
    desc.colorAttachments[0].destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    desc.colorAttachments[0].sourceAlphaBlendFactor = MTLBlendFactorOne;
    desc.colorAttachments[0].destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;

    self.pipeline = [device newRenderPipelineStateWithDescriptor:desc error:&error];
    if (!self.pipeline) {
        NSLog(@"[liquid] 管线创建失败: %@", error);
        [self installFallback];
        return self;
    }

    MTLSamplerDescriptor *sdesc = [MTLSamplerDescriptor new];
    sdesc.minFilter = MTLSamplerMinMagFilterLinear;
    sdesc.magFilter = MTLSamplerMinMagFilterLinear;
    sdesc.sAddressMode = MTLSamplerAddressModeClampToEdge;
    sdesc.tAddressMode = MTLSamplerAddressModeClampToEdge;
    self.sampler = [device newSamplerStateWithDescriptor:sdesc];

    return self;
}

- (void)installFallback {
    UIBlurEffect *effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
    self.fallbackBlur = [[UIVisualEffectView alloc] initWithEffect:effect];
    self.fallbackBlur.frame = self.bounds;
    self.fallbackBlur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.fallbackBlur.userInteractionEnabled = NO;
    [self addSubview:self.fallbackBlur];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.fallbackBlur) {
        self.fallbackBlur.frame = self.bounds;
        self.fallbackBlur.layer.cornerRadius = self.cornerRadius;
        self.fallbackBlur.layer.cornerCurve = kCACornerCurveContinuous;
        self.fallbackBlur.clipsToBounds = YES;
    }
    [self refreshBackground];
}

// 抓取底栏后面的内容，做成 Metal 纹理
- (void)refreshBackground {
    if (!self.pipeline) { return; }
    UIView *host = self.superview;
    if (!host) { return; }

    BOOL wasHidden = self.hidden;
    self.hidden = YES;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithBounds:host.bounds format:format];
    UIImage *snapshot = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [host drawViewHierarchyInRect:host.bounds afterScreenUpdates:NO];
    }];
    self.hidden = wasHidden;

    if (!snapshot.CGImage) { return; }
    NSError *error = nil;
    MTKTextureLoader *loader = [[MTKTextureLoader alloc] initWithDevice:self.gpu];
    self.backgroundTexture = [loader newTextureWithCGImage:snapshot.CGImage
                                                    options:@{MTKTextureLoaderOptionSRGB: @NO,
                                                              MTKTextureLoaderOptionTextureUsage: @(MTLTextureUsageShaderRead)}
                                                      error:&error];
    if (error) { NSLog(@"[liquid] 纹理失败: %@", error); }
    [self setNeedsDisplay];
}

- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {
    [self refreshBackground];
}

- (void)drawInMTKView:(MTKView *)view {
    if (!self.pipeline || !self.backgroundTexture) { return; }
    id<MTLCommandBuffer> buffer = [self.queue commandBuffer];
    MTLRenderPassDescriptor *pass = view.currentRenderPassDescriptor;
    if (!pass) { [buffer commit]; return; }

    pass.colorAttachments[0].loadAction = MTLLoadActionClear;
    pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0);

    id<MTLRenderCommandEncoder> encoder = [buffer renderCommandEncoderWithDescriptor:pass];
    [encoder setRenderPipelineState:self.pipeline];

    CGSize drawable = view.drawableSize;
    CGSize points = self.bounds.size;
    CGFloat scale = points.width > 0 ? drawable.width / points.width : 2.f;

    CGRect inWindow = [self.superview convertRect:self.frame toView:nil];
    CGSize windowSize = self.window ? self.window.bounds.size : points;
    float uniform[6] = {
        (float)drawable.width,
        (float)drawable.height,
        (float)(windowSize.width * scale),
        (float)(windowSize.height * scale),
        (float)(inWindow.origin.x * scale),
        (float)(inWindow.origin.y * scale)
    };
    [encoder setFragmentBytes:uniform length:sizeof(uniform) atIndex:0];

    float corner = (float)(self.cornerRadius * scale);
    float refraction = (float)(self.refractionStrength * scale);
    float blur = (float)(self.blurRadius * scale);
    [encoder setFragmentBytes:&corner length:sizeof(float) atIndex:3];
    [encoder setFragmentBytes:&refraction length:sizeof(float) atIndex:4];
    [encoder setFragmentBytes:&blur length:sizeof(float) atIndex:5];

    [encoder setFragmentTexture:self.backgroundTexture atIndex:0];
    [encoder setFragmentSamplerState:self.sampler atIndex:0];
    [encoder drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];

    [encoder endEncoding];
    [buffer presentDrawable:view.currentDrawable];
    [buffer commit];
}

@end

#pragma mark - 底栏

@interface LiquidTabBar : UIView
@property (nonatomic, copy) void (^onSelect)(NSUInteger index);
@property (nonatomic, assign) NSUInteger selectedIndex;
@property (nonatomic, strong) GlassBarView *glass;
@property (nonatomic, strong) UIView *indicator;
@property (nonatomic, strong) NSMutableArray<UIView *> *items;
@property (nonatomic, assign) BOOL materialStyle;
- (void)applyTheme;
- (void)setSelectedIndex:(NSUInteger)index animated:(BOOL)animated;
- (void)applyTheme;
@end

@implementation LiquidTabBar

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) { return nil; }

    self.glass = [[GlassBarView alloc] initWithFrame:self.bounds];
    self.glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:self.glass];

    self.indicator = [[UIView alloc] initWithFrame:CGRectZero];
    self.indicator.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
    self.indicator.layer.cornerRadius = 24;
    self.indicator.layer.cornerCurve = kCACornerCurveContinuous;
    self.indicator.layer.borderWidth = 0.8;
    self.indicator.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.38].CGColor;
    self.indicator.userInteractionEnabled = NO;
    [self addSubview:self.indicator];

    self.items = [NSMutableArray array];
    for (NSUInteger i = 0; i < kTabCount; i++) {
        UIView *item = [[UIView alloc] initWithFrame:CGRectZero];
        item.tag = (NSInteger)i;
        item.userInteractionEnabled = NO;

        UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:kTabSymbols[i]]];
        icon.contentMode = UIViewContentModeScaleAspectFit;
        icon.tag = 100;
        icon.tintColor = LGIsMaterial() ? [UIColor colorWithRed:0.792 green:0.769 blue:0.816 alpha:1.0]
                                        : [UIColor colorWithWhite:1.0 alpha:0.55];
        [item addSubview:icon];

        UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
        label.text = kTabTitles[i];
        label.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        label.textAlignment = NSTextAlignmentCenter;
        label.textColor = LGIsMaterial() ? [UIColor colorWithRed:0.792 green:0.769 blue:0.816 alpha:1.0]
                                         : [UIColor colorWithWhite:1.0 alpha:0.55];
        label.tag = 101;
        [item addSubview:label];

        [self addSubview:item];
        [self.items addObject:item];
    }

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
    [self addGestureRecognizer:tap];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme)
                                                 name:LGThemeDidChangeNotification object:nil];
    self.selectedIndex = 0;
    [self applyTheme];
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    LGThemeMode mode = [LGTheme mode];
    self.materialStyle = (mode == LGThemeModeMaterial);
    if (self.materialStyle) {
        self.glass.hidden = YES;
        self.backgroundColor = M3SurfaceContainer();
        self.layer.cornerRadius = 28;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.35;
        self.layer.shadowRadius = 18;
        self.layer.shadowOffset = CGSizeMake(0, 6);
        self.indicator.backgroundColor = M3PrimaryContainer();
        self.indicator.layer.borderWidth = 0;
    } else {
        self.glass.hidden = NO;
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = 0;
        self.layer.shadowOpacity = 0;
        self.indicator.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
        self.indicator.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.38].CGColor;
        self.indicator.layer.borderWidth = 0.8;
        self.indicator.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.38].CGColor;
    }
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat slot = self.bounds.size.width / kTabCount;
    for (NSUInteger i = 0; i < self.items.count; i++) {
        UIView *item = self.items[i];
        item.frame = CGRectMake(slot * i, 0, slot, self.bounds.size.height);
        UIImageView *icon = (UIImageView *)[item viewWithTag:100];
        UILabel *label = (UILabel *)[item viewWithTag:101];
        icon.frame = CGRectMake((slot - 26) / 2, 10, 26, 26);
        label.frame = CGRectMake(0, 40, slot, 14);
    }
    self.indicator.layer.cornerRadius = (self.bounds.size.height - 12) / 2;
    [self placeIndicatorAnimated:NO];
    [self.glass refreshBackground];
}

- (CGRect)indicatorFrameForIndex:(NSUInteger)index {
    CGFloat slot = self.bounds.size.width / kTabCount;
    return CGRectMake(slot * index + 4, 6, slot - 8, self.bounds.size.height - 12);
}

- (void)placeIndicatorAnimated:(BOOL)animated {
    CGRect target = [self indicatorFrameForIndex:self.selectedIndex];
    if (!animated) {
        self.indicator.frame = target;
        return;
    }
    [UIView animateWithDuration:0.52 delay:0 usingSpringWithDamping:0.72 initialSpringVelocity:0.4
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{ self.indicator.frame = target; } completion:nil];
}

- (void)setSelectedIndex:(NSUInteger)index animated:(BOOL)animated {
    if (index >= kTabCount) { return; }
    _selectedIndex = index;
    [self placeIndicatorAnimated:animated];
    for (NSUInteger i = 0; i < self.items.count; i++) {
        UIView *item = self.items[i];
        UIImageView *icon = (UIImageView *)[item viewWithTag:100];
        UILabel *label = (UILabel *)[item viewWithTag:101];
        BOOL on = (i == index);
        UIColor *tint;
        if (LGIsMaterial()) {
            tint = on ? [UIColor colorWithRed:0.918 green:0.867 blue:1.0 alpha:1.0]
                      : [UIColor colorWithRed:0.792 green:0.769 blue:0.816 alpha:1.0];
        } else {
            tint = on ? [UIColor whiteColor] : [UIColor colorWithWhite:1.0 alpha:0.55];
        }
        [UIView animateWithDuration:0.2 animations:^{
            icon.tintColor = tint;
            label.textColor = tint;
        }];
    }
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [haptic impactOccurred];
    if (self.onSelect) { self.onSelect(index); }
}

- (void)handleTap:(UITapGestureRecognizer *)gesture {
    CGPoint point = [gesture locationInView:self];
    CGFloat slot = self.bounds.size.width / kTabCount;
    NSUInteger index = (NSUInteger)MAX(0, MIN((NSInteger)kTabCount - 1, (NSInteger)(point.x / slot)));
    [self setSelectedIndex:index animated:YES];
}

@end

#pragma mark - 页面

@interface RootViewController : UIViewController <UIScrollViewDelegate>
@property (nonatomic, strong) UILabel *headline;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) LiquidTabBar *bar;
@end

@implementation RootViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];

    [self applyChrome];

    self.headline = [[UILabel alloc] initWithFrame:CGRectMake(24, 80, 320, 34)];
    self.headline.text = LGIsMaterial() ? @"工具箱" : @"液态玻璃";
    self.headline.font = [UIFont systemFontOfSize:30 weight:UIFontWeightBold];
    self.headline.textColor = LGIsMaterial() ? M3OnSurface() : [UIColor whiteColor];
    self.headline.tag = 100;
    [self.view addSubview:self.headline];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(24, 118, 340, 22)];
    sub.text = LGIsMaterial() ? @"Material 3 Expressive · 色调容器"
                              : @"Metal 实时折射 · 运行时编译着色器";
    sub.font = [UIFont systemFontOfSize:13];
    sub.textColor = LGIsMaterial() ? M3OnSurfaceVariant() : [UIColor colorWithWhite:1.0 alpha:0.65];
    sub.tag = 101;
    [self.view addSubview:sub];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged)
                                                 name:LGThemeDidChangeNotification object:nil];

    [self buildHomeContent];

    UIButton *gear = [UIButton buttonWithType:UIButtonTypeSystem];
    gear.frame = CGRectMake(self.view.bounds.size.width - 64, 74, 40, 40);
    gear.tag = 105;
    gear.backgroundColor = LGIsMaterial() ? M3SurfaceHigh() : [UIColor colorWithWhite:1.0 alpha:0.12];
    gear.layer.cornerRadius = 20;
    gear.layer.cornerCurve = kCACornerCurveContinuous;
    [gear setImage:[UIImage systemImageNamed:@"gearshape.fill"] forState:UIControlStateNormal];
    gear.tintColor = LGIsMaterial() ? M3OnSurface() : [UIColor whiteColor];
    [gear addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:gear];

    self.bar = [[LiquidTabBar alloc] initWithFrame:CGRectZero];
    __weak typeof(self) weakSelf = self;
    self.bar.onSelect = ^(NSUInteger index) {
        weakSelf.headline.text = kTabTitles[index];
    };
    [self.view addSubview:self.bar];
}



#pragma mark - 卡片

- (UIView *)glassCardWithFrame:(CGRect)frame {
    UIView *card = [[UIView alloc] initWithFrame:frame];
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;
    if (LGIsMaterial()) {
        card.backgroundColor = M3SurfaceHigh();
        card.layer.borderWidth = 0;
        card.layer.shadowColor = [UIColor blackColor].CGColor;
        card.layer.shadowOpacity = 0.28;
        card.layer.shadowRadius = 10;
        card.layer.shadowOffset = CGSizeMake(0, 3);
    } else {
        card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
        card.layer.borderWidth = 0.7;
        card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
    }
    return card;
}

- (UILabel *)labelWithFrame:(CGRect)frame text:(NSString *)text font:(UIFont *)font color:(UIColor *)color {
    if (LGIsMaterial() && color.CGColor == NULL) {
        color = M3OnSurface();
    } else if (LGIsMaterial() && CGColorGetAlpha(color.CGColor) > 0.9) {
        color = M3OnSurface();
    } else if (LGIsMaterial() && CGColorGetAlpha(color.CGColor) <= 0.9) {
        color = M3OnSurfaceVariant();
    }
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.font = font;
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

- (UIView *)tileWithFrame:(CGRect)frame emoji:(NSString *)emoji title:(NSString *)title desc:(NSString *)desc {
    UIView *tile = [self glassCardWithFrame:frame];
    UILabel *icon = [self labelWithFrame:CGRectMake(14, 12, 40, 34) text:emoji
                                    font:[UIFont systemFontOfSize:26] color:[UIColor whiteColor]];
    [tile addSubview:icon];
    UILabel *name = [self labelWithFrame:CGRectMake(14, 48, frame.size.width - 28, 20) text:title
                                    font:[UIFont systemFontOfSize:14 weight:UIFontWeightSemibold] color:[UIColor whiteColor]];
    [tile addSubview:name];
    UILabel *sub = [self labelWithFrame:CGRectMake(14, 68, frame.size.width - 28, 18) text:desc
                                   font:[UIFont systemFontOfSize:11] color:[UIColor colorWithWhite:1.0 alpha:0.6]];
    [tile addSubview:sub];
    return tile;
}


- (UIView *)miniTileWithFrame:(CGRect)frame emoji:(NSString *)emoji title:(NSString *)title {
    UIView *tile = [self glassCardWithFrame:frame];
    tile.layer.cornerRadius = 18;
    UILabel *icon = [self labelWithFrame:CGRectMake(10, 10, frame.size.width - 20, 30) text:emoji
                                    font:[UIFont systemFontOfSize:22] color:[UIColor whiteColor]];
    icon.textAlignment = NSTextAlignmentCenter;
    [tile addSubview:icon];
    UILabel *name = [self labelWithFrame:CGRectMake(6, 42, frame.size.width - 12, 18) text:title
                                    font:[UIFont systemFontOfSize:12 weight:UIFontWeightMedium]
                                   color:[UIColor whiteColor]];
    name.textAlignment = NSTextAlignmentCenter;
    [tile addSubview:name];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapTool:)];
    [tile addGestureRecognizer:tap];
    return tile;
}

- (void)tapTool:(UITapGestureRecognizer *)gesture {
    NSInteger index = gesture.view.tag - 1000;
    NSArray *titles = @[@"剪贴板", @"秒表", @"倒计时", @"二维码", @"电量", @"设备信息", @"取色器", @"文本统计",
                        @"单位换算", @"测网速", @"随机密码", @"Base64", @"URL 编解码", @"JSON 格式化",
                        @"哈希", @"本机 IP"];
    if (index < 0 || index >= (NSInteger)titles.count) { return; }
    ToolPanelViewController *panel = [[ToolPanelViewController alloc] initWithToolIndex:index title:titles[index]];
    panel.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:panel animated:YES completion:nil];
}

- (void)openSettings {
    SettingsViewController *settings = [[SettingsViewController alloc] init];
    settings.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:settings animated:YES completion:nil];
}

- (void)showToast:(NSString *)text {
    UILabel *toast = [self labelWithFrame:CGRectMake(0, 0, 220, 40) text:text
                                    font:[UIFont systemFontOfSize:13 weight:UIFontWeightMedium]
                                   color:[UIColor whiteColor]];
    toast.textAlignment = NSTextAlignmentCenter;
    toast.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    toast.layer.cornerRadius = 20;
    toast.layer.cornerCurve = kCACornerCurveContinuous;
    toast.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height - 170);
    [self.view addSubview:toast];
    [UIView animateWithDuration:0.28 delay:1.0 options:0 animations:^{ toast.alpha = 0; }
                     completion:^(BOOL finished) { [toast removeFromSuperview]; }];
}


- (void)applyChrome {
    for (UIView *old in self.view.subviews) {
        if (old.tag == 102) { [old removeFromSuperview]; }
    }
    for (CALayer *layer in [self.view.layer.sublayers copy]) {
        if ([layer.name isEqualToString:@"wall"] || [layer.name isEqualToString:@"band"]) {
            [layer removeFromSuperlayer];
        }
    }

    if (LGIsMaterial()) {
        self.view.backgroundColor = M3Surface();
        CAGradientLayer *band = [CAGradientLayer layer];
        band.name = @"band";
        band.frame = CGRectMake(0, 0, self.view.bounds.size.width, 320);
        band.colors = @[(id)[UIColor colorWithRed:0.157 green:0.118 blue:0.278 alpha:1.0].CGColor,
                        (id)[UIColor colorWithRed:0.110 green:0.106 blue:0.122 alpha:0.0].CGColor];
        band.startPoint = CGPointMake(0.5, 0);
        band.endPoint = CGPointMake(0.5, 1);
        [self.view.layer insertSublayer:band atIndex:0];
        return;
    }

    self.view.backgroundColor = [UIColor blackColor];
    CAGradientLayer *wall = [CAGradientLayer layer];
    wall.name = @"wall";
    wall.frame = self.view.bounds;
    wall.colors = @[(id)[UIColor colorWithRed:0.10 green:0.16 blue:0.32 alpha:1.0].CGColor,
                    (id)[UIColor colorWithRed:0.26 green:0.12 blue:0.38 alpha:1.0].CGColor,
                    (id)[UIColor colorWithRed:0.05 green:0.30 blue:0.30 alpha:1.0].CGColor];
    wall.startPoint = CGPointMake(0, 0);
    wall.endPoint = CGPointMake(1, 1);
    [self.view.layer insertSublayer:wall atIndex:0];

    NSArray *blobs = @[@[@0.22, @0.28, @1.0, @0.55, @0.45], @[@0.80, @0.52, @0.95, @0.45, @0.85], @[@0.42, @0.88, @0.55, @0.90, @0.55]];
    for (NSArray *b in blobs) {
        CGFloat w = 300;
        UIView *blob = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, w)];
        blob.center = CGPointMake(self.view.bounds.size.width * [b[0] doubleValue],
                                  self.view.bounds.size.height * [b[1] doubleValue]);
        blob.backgroundColor = [UIColor colorWithRed:[b[2] doubleValue] green:[b[3] doubleValue]
                                                 blue:[b[4] doubleValue] alpha:0.55];
        blob.layer.cornerRadius = w / 2;
        blob.layer.cornerCurve = kCACornerCurveContinuous;
        blob.tag = 102;
        [self.view insertSubview:blob belowSubview:self.headline];
    }
}

- (void)themeChanged {
    [self applyChrome];
    self.headline.text = LGIsMaterial() ? @"工具箱" : @"液态玻璃";
    self.headline.textColor = LGIsMaterial() ? M3OnSurface() : [UIColor whiteColor];
    UILabel *sub = (UILabel *)[self.view viewWithTag:101];
    sub.text = LGIsMaterial() ? @"Material 3 Expressive · 色调容器" : @"Metal 实时折射 · 运行时编译着色器";
    sub.textColor = LGIsMaterial() ? M3OnSurfaceVariant() : [UIColor colorWithWhite:1.0 alpha:0.65];
    [self.scroll removeFromSuperview];
    self.scroll = nil;
    [self buildHomeContent];
    [self.bar applyTheme];
    UIButton *gear = (UIButton *)[self.view viewWithTag:105];
    gear.backgroundColor = LGIsMaterial() ? M3SurfaceHigh() : [UIColor colorWithWhite:1.0 alpha:0.12];
    gear.tintColor = LGIsMaterial() ? M3OnSurface() : [UIColor whiteColor];
    [self.bar.glass refreshBackground];
}

- (void)buildHomeContent {
    CGFloat width = self.view.bounds.size.width;
    CGFloat top = 150.f;
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, top, width, self.view.bounds.size.height - top)];
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.contentInset = UIEdgeInsetsMake(0, 0, 120, 0);
    self.scroll.delegate = self;
    self.scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.scroll];

    // 今日推荐
    UIView *hero = [self glassCardWithFrame:CGRectMake(20, 4, width - 40, 156)];
    [hero addSubview:[self labelWithFrame:CGRectMake(18, 14, 120, 18) text:@"今日推荐"
                                     font:[UIFont systemFontOfSize:12 weight:UIFontWeightMedium]
                                    color:[UIColor colorWithWhite:1.0 alpha:0.7]]];
    [hero addSubview:[self labelWithFrame:CGRectMake(18, 44, 64, 64) text:@"🧊"
                                     font:[UIFont systemFontOfSize:48] color:[UIColor whiteColor]]];
    [hero addSubview:[self labelWithFrame:CGRectMake(92, 46, width - 150, 26) text:@"液态玻璃 3.0"
                                     font:[UIFont systemFontOfSize:22 weight:UIFontWeightBold] color:[UIColor whiteColor]]];
    [hero addSubview:[self labelWithFrame:CGRectMake(92, 76, width - 150, 20) text:@"Metal 实时折射 · 边缘高光"
                                     font:[UIFont systemFontOfSize:12] color:[UIColor colorWithWhite:1.0 alpha:0.65]]];
    [hero addSubview:[self labelWithFrame:CGRectMake(92, 100, width - 150, 20) text:@"无需 metallib · 零第三方依赖"
                                     font:[UIFont systemFontOfSize:12] color:[UIColor colorWithWhite:1.0 alpha:0.65]]];
    UIButton *go = [UIButton buttonWithType:UIButtonTypeSystem];
    go.frame = CGRectMake(92, 120, 96, 30);
    go.backgroundColor = LGIsMaterial() ? M3PrimaryContainer() : [UIColor colorWithWhite:1.0 alpha:0.18];
    go.layer.cornerRadius = 20;
    go.layer.cornerCurve = kCACornerCurveContinuous;
    [go setTitle:@"立即体验" forState:UIControlStateNormal];
    go.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [go setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    go.tag = 999;
    [go addTarget:self action:@selector(tapExperience) forControlEvents:UIControlEventTouchUpInside];
    [hero addSubview:go];
    [self.scroll addSubview:hero];

    // 分区标题
    [self.scroll addSubview:[self labelWithFrame:CGRectMake(24, 178, 200, 22) text:@"热门工具"
                                            font:[UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]
                                           color:[UIColor whiteColor]]];

    // 2×2 小卡
    CGFloat gap = 12.f;
    CGFloat tileW = (width - 40 - gap) / 2;
    CGFloat tileH = 96.f;
    NSArray *tiles = @[
        @[@"🫧", @"弹簧胶囊", @"阻尼 0.72 回弹"],
        @[@"🌈", @"环境取色", @"跟随壁纸明暗"],
        @[@"⚡️", @"零依赖", @"纯 ObjC + MSL"],
        @[@"🎛", @"真实折射", @"SDF 法线采样"]
    ];
    for (NSUInteger i = 0; i < tiles.count; i++) {
        CGFloat x = 20 + (i % 2) * (tileW + gap);
        CGFloat y = 208 + (i / 2) * (tileH + gap);
        NSArray *t = tiles[i];
        [self.scroll addSubview:[self tileWithFrame:CGRectMake(x, y, tileW, tileH)
                                                emoji:t[0] title:t[1] desc:t[2]]];
    }

    // 列表项
    for (NSUInteger i = 0; i < 3; i++) {
        CGFloat y = 208 + 2 * (tileH + gap) + 16 + i * 64;
        UIView *row = [self glassCardWithFrame:CGRectMake(20, y, width - 40, 56)];
        [row addSubview:[self labelWithFrame:CGRectMake(14, 16, 28, 24) text:@[@"📦", @"🧩", @"🔧"][i]
                                        font:[UIFont systemFontOfSize:20] color:[UIColor whiteColor]]];
        [row addSubview:[self labelWithFrame:CGRectMake(52, 12, width - 160, 18)
                                         text:@[@"安装包管理器", @"组件市场", @"签名工具"][i]
                                         font:[UIFont systemFontOfSize:14 weight:UIFontWeightMedium]
                                        color:[UIColor whiteColor]]];
        [row addSubview:[self labelWithFrame:CGRectMake(52, 31, width - 160, 16)
                                         text:@[@"本地 ipa 批量安装", @"扩展与主题一键装", @"自签与描述文件管理"][i]
                                         font:[UIFont systemFontOfSize:11]
                                        color:[UIColor colorWithWhite:1.0 alpha:0.6]]];
        [self.scroll addSubview:row];
    }

    // ===== 小工具 =====
    CGFloat toolsTop = 208 + 2 * (tileH + gap) + 3 * 64 + 26;
    [self.scroll addSubview:[self labelWithFrame:CGRectMake(24, toolsTop, 200, 22) text:@"小工具"
                                            font:[UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]
                                           color:[UIColor whiteColor]]];
    [self.scroll addSubview:[self labelWithFrame:CGRectMake(width - 104, toolsTop + 3, 80, 18) text:@"全部 ›"
                                            font:[UIFont systemFontOfSize:12]
                                           color:[UIColor colorWithWhite:1.0 alpha:0.6]]];

    NSArray *tools = @[
        @[@"📋", @"剪贴板"], @[@"⏱", @"秒表"], @[@"⏳", @"倒计时"], @[@"🔳", @"二维码"],
        @[@"🔋", @"电量"],  @[@"📱", @"设备信息"], @[@"🎨", @"取色器"], @[@"🔤", @"文本统计"],
        @[@"📏", @"单位换算"], @[@"📶", @"测网速"], @[@"🔑", @"随机密码"], @[@"🔡", @"Base64"],
        @[@"🔗", @"URL 编解码"], @[@"🧾", @"JSON"], @[@"#️⃣", @"哈希"], @[@"🌐", @"本机 IP"]
    ];
    CGFloat mgap = 10.f;
    CGFloat mw = (width - 40 - 3 * mgap) / 4;
    CGFloat mh = 78.f;
    for (NSUInteger i = 0; i < tools.count; i++) {
        CGFloat x = 20 + (i % 4) * (mw + mgap);
        CGFloat y = toolsTop + 32 + (i / 4) * (mh + mgap);
        NSArray *t = tools[i];
        UIView *tile = [self miniTileWithFrame:CGRectMake(x, y, mw, mh) emoji:t[0] title:t[1]];
        tile.tag = 1000 + (NSInteger)i;
        [self.scroll addSubview:tile];
    }

    // ===== 最近使用 =====
    CGFloat recentTop = toolsTop + 32 + 4 * (mh + mgap) + 14;
    [self.scroll addSubview:[self labelWithFrame:CGRectMake(24, recentTop, 200, 22) text:@"最近使用"
                                            font:[UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]
                                           color:[UIColor whiteColor]]];
    NSArray *recents = @[@[@"⏱", @"计时器 · 3 分钟前"], @[@"📋", @"剪贴板 · 今天"], @[@"🔋", @"电量 · 昨天"]];
    for (NSUInteger i = 0; i < recents.count; i++) {
        CGFloat y = recentTop + 30 + i * 56;
        UIView *row = [self glassCardWithFrame:CGRectMake(20, y, width - 40, 48)];
        row.layer.cornerRadius = 16;
        [row addSubview:[self labelWithFrame:CGRectMake(14, 12, 26, 24) text:recents[i][0]
                                        font:[UIFont systemFontOfSize:18] color:[UIColor whiteColor]]];
        [row addSubview:[self labelWithFrame:CGRectMake(48, 14, width - 140, 20) text:recents[i][1]
                                        font:[UIFont systemFontOfSize:13] color:[UIColor colorWithWhite:1.0 alpha:0.85]]];
        [self.scroll addSubview:row];
    }

    self.scroll.contentSize = CGSizeMake(width, recentTop + 30 + 3 * 56 + 40);
}

- (void)tapExperience {
    [self showToast:@"已经在这一屏了 ✨"];
}

#pragma mark - 滚动

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    [self.bar.glass refreshBackground];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
    if (!decelerate) { [self.bar.glass refreshBackground]; }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width - 40;
    CGFloat h = 66;
    CGFloat bottomInset = self.view.safeAreaInsets.bottom;
    self.bar.frame = CGRectMake(20, self.view.bounds.size.height - bottomInset - h - 10, w, h);
    [self.bar layoutIfNeeded];
    [self.bar.glass refreshBackground];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self.bar.glass refreshBackground];
}

@end

#pragma mark - 入口

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = [[RootViewController alloc] init];
    [self.window makeKeyAndVisible];
    return YES;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
