#import "LGUploadHUD.h"

@implementation LGUploadHUD

+ (instancetype)showInView:(UIView *)view totalBytes:(NSUInteger)total {
    if (!view) { return nil; }
    LGUploadHUD *hud = [[LGUploadHUD alloc] initWithFrame:view.bounds];
    hud.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    hud.totalBytes = total;
    hud.startTime = CFAbsoluteTimeGetCurrent();
    [view addSubview:hud];
    return hud;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.18];
        CGFloat w = MIN(300, frame.size.width - 44);
        self.card = [[UIView alloc] initWithFrame:CGRectMake((frame.size.width - w) / 2, frame.size.height / 2 - 82, w, 164)];
        self.card.backgroundColor = M3Container();
        self.card.layer.cornerRadius = 20;
        self.card.layer.cornerCurve = kCACornerCurveContinuous;
        self.card.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
        [self addSubview:self.card];
        self.titleLabel = LBL(CGRectMake(18, 16, w - 36, 24), @"上传视频", 15, UIFontWeightSemibold, M3OnSurface());
        [self.card addSubview:self.titleLabel];
        self.percentLabel = LBL(CGRectMake(18, 42, w - 36, 34), @"0%", 26, UIFontWeightBold, M3Primary());
        [self.card addSubview:self.percentLabel];
        self.track = [[UIView alloc] initWithFrame:CGRectMake(18, 88, w - 36, 6)];
        self.track.backgroundColor = M3High();
        self.track.layer.cornerRadius = 3;
        self.track.clipsToBounds = YES;
        [self.card addSubview:self.track];
        self.fill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, 6)];
        self.fill.backgroundColor = M3Primary();
        self.fill.layer.cornerRadius = 3;
        [self.track addSubview:self.fill];
        self.detailLabel = LBL(CGRectMake(18, 104, w - 36, 34), @"0 MB / 0 MB", 11, UIFontWeightRegular, M3Variant());
        self.detailLabel.numberOfLines = 2;
        [self.card addSubview:self.detailLabel];
    }
    return self;
}

- (void)updateProgress:(double)progress {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.finished) { return; }
        double p = MAX(0, MIN(1, progress));
        self.lastProgress = p;
        CGFloat w = self.track.bounds.size.width;
        self.fill.frame = CGRectMake(0, 0, w * p, 6);
        self.percentLabel.text = [NSString stringWithFormat:@"%.0f%%", p * 100];
        unsigned long long sent = (unsigned long long)(self.totalBytes * p);
        double elapsed = CFAbsoluteTimeGetCurrent() - self.startTime;
        double speed = (elapsed > 0.35) ? (sent / elapsed) : 0;
        NSString *eta = @"计算中";
        if (speed > 1 && p < 0.99) {
            double remain = (self.totalBytes - sent) / speed;
            if (remain < 1) { eta = @"即将完成"; }
            else if (remain < 60) { eta = [NSString stringWithFormat:@"约 %.0f 秒", remain]; }
            else { eta = [NSString stringWithFormat:@"约 %.0f 分", remain / 60]; }
        } else if (p >= 0.99) {
            eta = @"正在处理";
        }
        NSString *size = [NSString stringWithFormat:@"%.1f MB / %.1f MB", sent / 1048576.0, self.totalBytes / 1048576.0];
        self.detailLabel.text = [NSString stringWithFormat:@"%@ · 剩余 %@", size, eta];
    });
}

- (void)finishSuccess:(BOOL)success message:(NSString *)message {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.finished) { return; }
        self.finished = YES;
        self.titleLabel.text = success ? @"上传完成" : @"上传失败";
        self.percentLabel.text = success ? @"100%" : [NSString stringWithFormat:@"%.0f%%", self.lastProgress * 100];
        self.detailLabel.text = message.length ? message : (success ? @"视频已上传" : @"请检查网络后重试");
        if (success) {
            self.fill.frame = CGRectMake(0, 0, self.track.bounds.size.width, 6);
        } else {
            self.fill.backgroundColor = [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1];
        }
        [UIView animateWithDuration:1.2 delay:0.6 options:UIViewAnimationOptionCurveEaseIn animations:^{
            self.alpha = 0;
        } completion:^(BOOL finished) {
            [self removeFromSuperview];
        }];
    });
}

@end
