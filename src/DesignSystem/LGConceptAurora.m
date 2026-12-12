#import "LGUmbrella.h"

#pragma mark - 概念版极光背景

@implementation LGConceptAurora {
    NSMutableArray<UIView *> *_blobs;
    BOOL _started;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) { return nil; }
    self.backgroundColor = [UIColor colorWithRed:0.024 green:0.016 blue:0.047 alpha:1.0];
    self.userInteractionEnabled = NO;
    self.clipsToBounds = YES;

    _blobs = [NSMutableArray array];
    for (NSInteger i = 0; i < 4; i++) {
        UIView *blob = [[UIView alloc] initWithFrame:CGRectZero];
        blob.userInteractionEnabled = NO;
        blob.backgroundColor = [UIColor clearColor];
        blob.tag = 400 + i;

        UIColor *neon = LGConceptNeon(i);
        CAGradientLayer *gradient = [CAGradientLayer layer];
        gradient.type = kCAGradientLayerRadial;
        gradient.colors = @[(__bridge id)[neon colorWithAlphaComponent:0.55].CGColor,
                            (__bridge id)[neon colorWithAlphaComponent:0.20].CGColor,
                            (__bridge id)[neon colorWithAlphaComponent:0.0].CGColor];
        gradient.locations = @[@0, @0.52, @1];
        gradient.startPoint = CGPointMake(0.5, 0.5);
        gradient.endPoint = CGPointMake(1.0, 1.0);
        [blob.layer addSublayer:gradient];

        [self addSubview:blob];
        [_blobs addObject:blob];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    if (w <= 1 || h <= 1) { return; }

    CGFloat size = MAX(w, h) * 0.86;
    NSArray<NSValue *> *anchors = @[[NSValue valueWithCGPoint:CGPointMake(w * 0.05, h * 0.06)],
                                    [NSValue valueWithCGPoint:CGPointMake(w * 0.92, h * 0.28)],
                                    [NSValue valueWithCGPoint:CGPointMake(w * 0.10, h * 0.78)],
                                    [NSValue valueWithCGPoint:CGPointMake(w * 0.80, h * 0.92)]];

    for (NSInteger i = 0; i < (NSInteger)_blobs.count; i++) {
        UIView *blob = _blobs[i];
        blob.bounds = CGRectMake(0, 0, size, size);
        blob.center = anchors[i].CGPointValue;
        blob.layer.cornerRadius = size / 2;
        for (CALayer *layer in blob.layer.sublayers) {
            if ([layer isKindOfClass:[CAGradientLayer class]]) {
                [CATransaction begin];
                [CATransaction setDisableActions:YES];
                layer.frame = blob.bounds;
                [CATransaction commit];
            }
        }
    }

    if (!_started) {
        _started = YES;
        [self startMotion];
    }
}

- (void)startMotion {
    NSArray<NSNumber *> *durations = @[@26, @34, @29, @38];
    NSArray<NSNumber *> *scales = @[@1.0, @0.82, @1.12, @0.9];

    for (NSInteger i = 0; i < (NSInteger)_blobs.count; i++) {
        UIView *blob = _blobs[i];
        CGPoint base = blob.center;
        CGFloat span = MAX(self.bounds.size.width, self.bounds.size.height) * 0.16;

        UIBezierPath *loop = [UIBezierPath bezierPath];
        [loop moveToPoint:base];
        [loop addCurveToPoint:CGPointMake(base.x - span * 0.6, base.y + span)
                controlPoint1:CGPointMake(base.x + span, base.y + span * 0.2)
                controlPoint2:CGPointMake(base.x + span * 0.2, base.y + span * 1.2)];
        [loop addCurveToPoint:CGPointMake(base.x + span * 0.4, base.y - span * 0.8)
                controlPoint1:CGPointMake(base.x - span * 1.2, base.y + span * 0.4)
                controlPoint2:CGPointMake(base.x - span * 0.4, base.y - span * 1.1)];
        [loop addCurveToPoint:base
                controlPoint1:CGPointMake(base.x + span * 1.1, base.y - span * 0.3)
                controlPoint2:CGPointMake(base.x + span * 0.5, base.y - span * 0.1)];

        CAKeyframeAnimation *drift = [CAKeyframeAnimation animationWithKeyPath:@"position"];
        drift.path = loop.CGPath;
        drift.duration = durations[i].doubleValue;
        drift.repeatCount = HUGE_VALF;
        drift.calculationMode = kCAAnimationPaced;
        drift.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        drift.beginTime = CACurrentMediaTime() + i * 1.3;
        [blob.layer addAnimation:drift forKey:@"conceptDrift"];

        CABasicAnimation *breath = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        breath.fromValue = @(scales[i].doubleValue * 0.9);
        breath.toValue = @(scales[i].doubleValue * 1.12);
        breath.duration = 9.0 + i * 2.4;
        breath.autoreverses = YES;
        breath.repeatCount = HUGE_VALF;
        breath.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [blob.layer addAnimation:breath forKey:@"conceptBreath"];
    }
}

@end
