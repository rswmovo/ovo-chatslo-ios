#import "SplashViewController.h"

@implementation SplashViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.07 green:0.06 blue:0.09 alpha:1.0];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;

    UIImage *appIcon = [UIImage imageNamed:@"Icon-60@3x.png"];
    if (!appIcon) { appIcon = [UIImage imageNamed:@"Icon-60@2x.png"]; }
    if (!appIcon) {
        appIcon = [UIImage imageWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"Icon-60@3x" ofType:@"png"]];
    }
    if (appIcon) {
        UIImageView *logo = [[UIImageView alloc] initWithFrame:CGRectMake(w / 2 - 44, h / 2 - 120, 88, 88)];
        logo.image = appIcon;
        logo.contentMode = UIViewContentModeScaleAspectFill;
        logo.clipsToBounds = YES;
        logo.layer.cornerRadius = 22;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
    } else {
        UIView *logo = [[UIView alloc] initWithFrame:CGRectMake(w / 2 - 44, h / 2 - 120, 88, 88)];
        logo.backgroundColor = [UIColor colorWithRed:0.31 green:0.22 blue:0.55 alpha:1.0];
        logo.layer.cornerRadius = 24;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
        UILabel *mark = LBL(logo.bounds, @"L", 44, UIFontWeightBold, [UIColor whiteColor]);
        mark.textAlignment = NSTextAlignmentCenter;
        [logo addSubview:mark];
    }

    UILabel *title = LBL(CGRectMake(24, h / 2 - 20, w - 48, 34), @"ovo-chatslo", 24, UIFontWeightBold, [UIColor whiteColor]);
    title.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:title];

    UILabel *status = LBL(CGRectMake(24, h / 2 + 14, w - 48, 20), @"正在检查登录状态…", 13, UIFontWeightRegular,
                          [UIColor colorWithWhite:1 alpha:0.6]);
    status.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:status];

    if (LGIsM3()) {
        NSArray *tones = @[M3Primary(), M3PrimaryContainer(), M3Variant()];
        for (NSInteger i = 0; i < 3; i++) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
            dot.center = CGPointMake(w / 2 + (i - 1) * 20, h / 2 + 70);
            dot.backgroundColor = tones[i % tones.count];
            dot.layer.cornerRadius = 5;
            dot.tag = 8800 + i;
            [self.view addSubview:dot];
            CABasicAnimation *scale = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
            scale.fromValue = @0.6; scale.toValue = @1.15;
            scale.duration = 0.55; scale.autoreverses = YES; scale.repeatCount = HUGE_VALF;
            scale.beginTime = CACurrentMediaTime() + i * 0.16;
            [dot.layer addAnimation:scale forKey:@"pulse"];
        }
    } else {
        UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
        spinner.center = CGPointMake(w / 2, h / 2 + 70);
        spinner.color = [UIColor colorWithWhite:1 alpha:0.7];
        [spinner startAnimating];
        [self.view addSubview:spinner];
    }

    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.onReady) { self.onReady(); }
    });
}

@end
