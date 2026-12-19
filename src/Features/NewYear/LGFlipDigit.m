#import "LGUmbrella.h"
#import <QuartzCore/QuartzCore.h>

/** 翻页时钟的一格：白卡上下对开，换数字时上半翻下去、下半展开新值 */
@interface LGFlipDigit : UIView
- (void)setText:(NSString *)text;
- (NSString *)text;
@end

@implementation LGFlipDigit {
    NSString *_text;
    NSString *_previous;
    CGFloat _progress;
    CADisplayLink *_link;
    CFTimeInterval _startTime;
    BOOL _running;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _text = @"--";
        _previous = @"--";
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
    }
    return self;
}

- (NSString *)text { return _text; }

- (void)setText:(NSString *)text {
    if (text == nil) { return; }
    if ([text isEqualToString:_text]) { return; }
    _previous = _text;
    _text = text;

    if (_link) { [_link invalidate]; _link = nil; }
    _progress = 0.001f;
    _running = YES;
    _startTime = CACurrentMediaTime();
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(step)];
    [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    [self setNeedsDisplay];
}

- (void)step {
    CFTimeInterval elapsed = CACurrentMediaTime() - _startTime;
    _progress = (CGFloat)(elapsed / 0.32);
    if (_progress >= 1.0f) {
        _progress = 0.0f;
        _running = NO;
        [_link invalidate];
        _link = nil;
    }
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGFloat mid = h / 2.0f;

    UIBezierPath *card = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:14];
    [[UIColor whiteColor] setFill];
    [card fill];

    BOOL turning = _running && _progress > 0.0f && _progress < 1.0f;
    BOOL firstHalf = turning && _progress < 0.5f;
    NSString *topText = turning ? (firstHalf ? _previous : _text) : _text;
    NSString *bottomText = turning ? (firstHalf ? _previous : _text) : _text;

    /* 上半 */
    CGContextSaveGState(ctx);
    CGContextClipToRect(ctx, CGRectMake(0, 0, w, mid));
    if (turning && firstHalf) {
        CGContextTranslateCTM(ctx, 0, mid);
        CGContextScaleCTM(ctx, 1.0, MAX(0.02, 1.0 - _progress * 2.0));
        CGContextTranslateCTM(ctx, 0, -mid);
    }
    [self drawNumber:topText];
    CGContextRestoreGState(ctx);

    /* 下半 */
    CGContextSaveGState(ctx);
    CGContextClipToRect(ctx, CGRectMake(0, mid, w, h - mid));
    if (turning && !firstHalf) {
        CGContextTranslateCTM(ctx, 0, mid);
        CGContextScaleCTM(ctx, 1.0, MAX(0.02, (_progress - 0.5f) * 2.0));
        CGContextTranslateCTM(ctx, 0, -mid);
    }
    [self drawNumber:bottomText];
    CGContextRestoreGState(ctx);

    /* 折缝 */
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0 alpha:0.10].CGColor);
    CGContextFillRect(ctx, CGRectMake(0, mid - 0.5f, w, 1.0f));
}

- (void)drawNumber:(NSString *)value {
    if (!value.length) { return; }
    UIColor *color = LGConceptUIEnabled() ? [UIColor whiteColor] : [UIColor blackColor];
    UIFont *font = [UIFont systemFontOfSize:38 weight:UIFontWeightHeavy];
    NSDictionary *attrs = @{NSFontAttributeName: font, NSForegroundColorAttributeName: color};
    CGSize size = [value sizeWithAttributes:attrs];
    [value drawAtPoint:CGPointMake((self.bounds.size.width - size.width) / 2.0f,
                                   (self.bounds.size.height - size.height) / 2.0f)
        withAttributes:attrs];
}

- (void)dealloc {
    [_link invalidate];
}

@end

/* C 层构造入口，头文件里由调用方前向声明 */
UIView *LGFlipDigitMake(void) {
    return [[LGFlipDigit alloc] initWithFrame:CGRectZero];
}

void LGFlipDigitSetText(UIView *digit, NSString *text) {
    if ([digit isKindOfClass:[LGFlipDigit class]]) {
        [(LGFlipDigit *)digit setText:text];
    }
}
