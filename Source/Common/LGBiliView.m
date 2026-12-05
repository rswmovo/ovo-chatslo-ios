#import "LGBiliView.h"

@implementation LGBiliView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.984 green:0.447 blue:0.600 alpha:1.0];
        self.layer.cornerRadius = 9;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.opaque = NO;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextSetLineWidth(ctx, 2.0);
    
    CGRect tv = CGRectInset(rect, 6.5, 12.0);
    tv.size.height = rect.size.height - 19.0;
    UIBezierPath *box = [UIBezierPath bezierPathWithRoundedRect:tv cornerRadius:3.5];
    CGContextAddPath(ctx, box.CGPath);
    CGContextStrokePath(ctx);
    
    CGPoint top = CGPointMake(CGRectGetMidX(tv), CGRectGetMinY(tv));
    CGContextMoveToPoint(ctx, top.x, top.y);
    CGContextAddLineToPoint(ctx, top.x - 6, top.y - 6);
    CGContextMoveToPoint(ctx, top.x, top.y);
    CGContextAddLineToPoint(ctx, top.x + 6, top.y - 6);
    CGContextStrokePath(ctx);
    
    CGContextSetFillColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(CGRectGetMidX(tv) - 6.5, CGRectGetMidY(tv) - 1.6, 3.4, 3.4));
    CGContextFillEllipseInRect(ctx, CGRectMake(CGRectGetMidX(tv) + 3.0, CGRectGetMidY(tv) - 1.6, 3.4, 3.4));
    
    CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextSetLineWidth(ctx, 1.4);
    CGContextAddArc(ctx, CGRectGetMidX(tv), CGRectGetMidY(tv) + 1.5, 4.2, 0.25, M_PI - 0.25, NO);
    CGContextStrokePath(ctx);
}

@end
