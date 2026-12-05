#import "LGQRCodeViewController.h"

@implementation LGQRCodeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.titleText.length ? self.titleText : @"二维码";
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(24, 120, w - 48, w - 48)];
    card.backgroundColor = [UIColor whiteColor];
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];
    UIImageView *qr = [[UIImageView alloc] initWithFrame:CGRectInset(card.bounds, 18, 18)];
    qr.contentMode = UIViewContentModeScaleAspectFit;
    [card addSubview:qr];
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    [filter setValue:[self.payload dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    [filter setValue:@"H" forKey:@"inputCorrectionLevel"];
    CIImage *output = filter.outputImage;
    if (output) {
        CGAffineTransform scale = CGAffineTransformMakeScale(10, 10);
        qr.image = [UIImage imageWithCIImage:[output imageByApplyingTransform:scale]];
    }
    UILabel *tip = LBL(CGRectMake(24, CGRectGetMaxY(card.frame) + 20, w - 48, 50),
                       self.payload, 12, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    tip.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:tip];
}

@end
