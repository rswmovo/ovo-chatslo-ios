#import "LGLiquidGlass.h"
#import <objc/runtime.h>

static NSInteger gGlassOn = -1;

static BOOL LGGlassTruthy(id v) {
    if (!v) { return NO; }
    if ([v respondsToSelector:@selector(boolValue)]) { return [v boolValue]; }
    NSString *s = [v description].lowercaseString;
    return [s isEqualToString:@"1"] || [s isEqualToString:@"true"] || [s isEqualToString:@"yes"] || [s isEqualToString:@"on"];
}

BOOL LGLiquidGlassEnabled(void) {
    if (gGlassOn >= 0) { return gGlassOn == 1; }
    NSDictionary *info = [[NSBundle mainBundle] infoDictionary] ?: @{};
    BOOL on = NO;
    /* 显式开关：签名工具勾了液态玻璃就往 Info.plist 写这几个键里的任意一个 */
    for (NSString *key in @[@"OVOLiquidGlass", @"LiquidGlass", @"LiquidGlassEnabled", @"EnableLiquidGlass"]) {
        if (info[key] != nil) { on = LGGlassTruthy(info[key]); break; }
    }
    if (!on) {
        /* iOS 系统的兼容开关：签名时强制关掉兼容模式，就是要求用液态玻璃外观 */
        id compat = info[@"UIDesignRequiresCompatibility"];
        if (compat != nil && !LGGlassTruthy(compat)) { on = YES; }
    }
    gGlassOn = on ? 1 : 0;
    return on;
}

static const NSInteger kLGGlassTag = 0x4C47335A;

static void LGGlassLayoutHolder(UIView *holder) {
    for (CALayer *l in holder.layer.sublayers) {
        if ([l.name isEqualToString:@"lg.gradient"]) { l.frame = holder.bounds; }
    }
    UIView *blob = [holder viewWithTag:kLGGlassTag + 1];
    if (blob) {
        CGRect f = blob.frame;
        f.origin = CGPointMake(-holder.bounds.size.width * 0.28, -holder.bounds.size.height * 0.16);
        blob.frame = f;
    }
    UIView *frost = [holder viewWithTag:kLGGlassTag + 2];
    if (frost) { frost.frame = holder.bounds; }
}

void LGLiquidGlassApply(UIView *view) {
    if (!view || !LGLiquidGlassEnabled()) { return; }
    UIView *holder = [view viewWithTag:kLGGlassTag];
    if (!holder) {
        holder = [[UIView alloc] initWithFrame:view.bounds];
        holder.tag = kLGGlassTag;
        holder.userInteractionEnabled = NO;
        holder.clipsToBounds = YES;
        holder.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

        CAGradientLayer *gradient = [CAGradientLayer layer];
        gradient.name = @"lg.gradient";
        gradient.colors = @[
            (__bridge id)[UIColor colorWithRed:0.76 green:0.93 blue:0.91 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.85 green:0.89 blue:0.99 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.99 green:0.90 blue:0.93 alpha:1.0].CGColor
        ];
        gradient.locations = @[@0.0, @0.55, @1.0];
        gradient.startPoint = CGPointMake(0.0, 0.0);
        gradient.endPoint = CGPointMake(1.0, 1.0);
        gradient.frame = holder.bounds;
        [holder.layer addSublayer:gradient];

        /* 左上角一团柔光，玻璃才有厚度感 */
        CGFloat side = view.bounds.size.width * 0.9;
        if (side < 220) { side = 220; }
        UIView *blob = [[UIView alloc] initWithFrame:CGRectMake(-side * 0.28, -side * 0.16, side, side)];
        blob.tag = kLGGlassTag + 1;
        blob.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.6];
        blob.layer.cornerRadius = side / 2.0;
        blob.layer.cornerCurve = kCACornerCurveContinuous;
        blob.alpha = 0.75;
        [holder addSubview:blob];

        UIVisualEffectView *frost = [[UIVisualEffectView alloc]
            initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
        frost.tag = kLGGlassTag + 2;
        frost.frame = holder.bounds;
        frost.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [holder addSubview:frost];

        [view insertSubview:holder atIndex:0];
    }
    holder.frame = view.bounds;
    LGGlassLayoutHolder(holder);

    /* 页面底色让位给玻璃，只把滚动容器清掉，卡片自身的颜色保留 */
    view.backgroundColor = [UIColor clearColor];
    for (UIView *sub in view.subviews) {
        if (sub == holder) { continue; }
        if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
            sub.backgroundColor = [UIColor clearColor];
        }
    }
}

static IMP gOrigWillAppear = NULL;
static IMP gOrigDidLayout = NULL;

static void LGGlassWillAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    ((void (*)(id, SEL, BOOL))gOrigWillAppear)(self, _cmd, animated);
    if (LGLiquidGlassEnabled()) { LGLiquidGlassApply(self.view); }
}

static void LGGlassDidLayout(UIViewController *self, SEL _cmd) {
    ((void (*)(id, SEL))gOrigDidLayout)(self, _cmd);
    if (LGLiquidGlassEnabled()) { LGLiquidGlassApply(self.view); }
}

void LGLiquidGlassInstall(void) {
    if (!LGLiquidGlassEnabled()) { return; }
    static BOOL installed = NO;
    if (installed) { return; }
    installed = YES;

    Class cls = [UIViewController class];
    Method willAppear = class_getInstanceMethod(cls, @selector(viewWillAppear:));
    if (willAppear) {
        gOrigWillAppear = method_getImplementation(willAppear);
        method_setImplementation(willAppear, (IMP)LGGlassWillAppear);
    }
    Method didLayout = class_getInstanceMethod(cls, @selector(viewDidLayoutSubviews));
    if (didLayout) {
        gOrigDidLayout = method_getImplementation(didLayout);
        method_setImplementation(didLayout, (IMP)LGGlassDidLayout);
    }

    /* 导航栏和标签栏跟着半透明，别留一条实心白条 */
    [UINavigationBar appearance].translucent = YES;
    [[UINavigationBar appearance] setBackgroundImage:[UIImage new] forBarMetrics:UIBarMetricsDefault];
    [UINavigationBar appearance].shadowImage = [UIImage new];
    [UIToolbar appearance].translucent = YES;
    [UITabBar appearance].translucent = YES;
}
