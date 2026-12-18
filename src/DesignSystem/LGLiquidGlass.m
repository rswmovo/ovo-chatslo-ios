#import "LGLiquidGlass.h"
#import "LGExterns.h"
#import <objc/runtime.h>

/* 液态玻璃：不用自己画玻璃，直接向系统要 UIGlassEffect 材质。
   系统没有这个材质（iOS 26 以下）或者签名时没开启，界面保持原样。 */

static NSInteger gGlassOn = -1;

static BOOL LGGlassTruthy(id v) {
    if (!v) { return NO; }
    if ([v respondsToSelector:@selector(boolValue)]) { return [v boolValue]; }
    NSString *s = [v description].lowercaseString;
    return [s isEqualToString:@"1"] || [s isEqualToString:@"true"] || [s isEqualToString:@"yes"] || [s isEqualToString:@"on"];
}

/** 系统有没有液态玻璃材质可用 */
static BOOL LGGlassSystemAvailable(void) {
    return NSClassFromString(@"UIGlassEffect") != nil || NSClassFromString(@"_UIGlassEffect") != nil;
}

BOOL LGLiquidGlassEnabled(void) {
    if (gGlassOn >= 0) { return gGlassOn == 1; }
    BOOL on = NO;
    NSDictionary *info = [[NSBundle mainBundle] infoDictionary] ?: @{};
    for (NSString *key in @[@"OVOLiquidGlass", @"LiquidGlass", @"LiquidGlassEnabled", @"EnableLiquidGlass"]) {
        if (info[key] != nil) { on = LGGlassTruthy(info[key]); break; }
    }
    if (!on) {
        /* 签名时关掉兼容模式，就是要系统用液态玻璃外观 */
        id compat = info[@"UIDesignRequiresCompatibility"];
        if (compat != nil && !LGGlassTruthy(compat)) { on = YES; }
    }
    /* 系统压根没有这个材质就当作没开，别自己糊一层假的 */
    if (on && !LGGlassSystemAvailable()) { on = NO; }
    gGlassOn = on ? 1 : 0;
    return on;
}

static const NSInteger kLGGlassTag = 0x4C47335A;

void LGLiquidGlassApply(UIView *view) {
    if (!view || !LGLiquidGlassEnabled()) { return; }
    UIView *holder = [view viewWithTag:kLGGlassTag];
    if (!holder) {
        holder = [[UIView alloc] initWithFrame:view.bounds];
        holder.tag = kLGGlassTag;
        holder.userInteractionEnabled = NO;
        holder.clipsToBounds = YES;
        holder.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        /* 底层留着页面原本的底色，玻璃要采样它才有厚度 */
        holder.backgroundColor = view.backgroundColor ?: [UIColor clearColor];

        id effect = LGMakeGlassEffect();
        if (effect) {
            UIVisualEffectView *glass = [[UIVisualEffectView alloc] initWithEffect:(UIVisualEffect *)effect];
            glass.tag = kLGGlassTag + 2;
            glass.frame = holder.bounds;
            glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [holder addSubview:glass];
        }
        [view insertSubview:holder atIndex:0];
        view.backgroundColor = [UIColor clearColor];
    }
    holder.frame = view.bounds;
    UIView *glass = [holder viewWithTag:kLGGlassTag + 2];
    if (glass) { glass.frame = holder.bounds; }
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
}
