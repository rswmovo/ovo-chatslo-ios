#import "LGLegalViewController.h"

@implementation LGLegalViewController {
    UITextView *_text;
    UIButton *_check;
    UIButton *_agreeButton;
    BOOL _checked;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    UILabel *title = LBL(CGRectMake(20, 54, w - 40, 30), @"用户守则与隐私政策", 20, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];
    UILabel *sub = LBL(CGRectMake(20, 86, w - 40, 18),
                       self.readOnly ? @"请完整阅读以下条款" : @"请阅读并同意以下条款后继续使用", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:sub];

    _text = [[UITextView alloc] initWithFrame:CGRectMake(14, 112, w - 28, h - 112 - (self.readOnly ? 96 : 176))];
    _text.editable = NO;
    _text.selectable = YES;
    _text.backgroundColor = M3Container();
    _text.layer.cornerRadius = 16;
    _text.layer.cornerCurve = kCACornerCurveContinuous;
    _text.textContainerInset = UIEdgeInsetsMake(14, 12, 18, 12);
    _text.font = [UIFont systemFontOfSize:12.5];
    _text.textColor = M3OnSurface();
    NSString *all = [NSString stringWithFormat:@"%@\n\n————————————\n\n%@", LGUserRuleText(), LGPrivacyText()];
    NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
    ps.lineSpacing = 3.5;
    _text.attributedText = [[NSAttributedString alloc] initWithString:all attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12.5],
        NSForegroundColorAttributeName: M3OnSurface(),
        NSParagraphStyleAttributeName: ps
    }];
    [self.view addSubview:_text];

    if (self.readOnly) {
        UIButton *back = FILLED(CGRectMake(20, h - 66, w - 40, 48), @"返回", self, @selector(backTapped));
        [self.view addSubview:back];
        return;
    }

    _check = BTN(CGRectMake(20, h - 156, 26, 26), @"", self, @selector(checkTapped));
    _check.backgroundColor = M3Container();
    _check.layer.cornerRadius = 7;
    _check.layer.borderWidth = 1.2;
    _check.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.5].CGColor;
    _check.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
    [self.view addSubview:_check];

    UIButton *txt = BTN(CGRectMake(52, h - 158, w - 72, 30), @"我已阅读并同意《用户守则》和《隐私政策》", self, @selector(checkTapped));
    txt.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    txt.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [txt setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [self.view addSubview:txt];

    _agreeButton = FILLED(CGRectMake(20, h - 110, w - 40, 48), @"同意并继续", self, @selector(agreeTapped));
    [self.view addSubview:_agreeButton];

    UIButton *no = BTN(CGRectMake(20, h - 54, w - 40, 30), @"不同意", self, @selector(declineTapped));
    no.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [no setTitleColor:M3Variant() forState:UIControlStateNormal];
    [self.view addSubview:no];
    [self refreshCheck];
}

- (void)refreshCheck {
    [_check setTitle:(_checked ? @"✓" : @"") forState:UIControlStateNormal];
    [_check setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _check.backgroundColor = _checked ? M3Primary() : M3Container();
    _check.layer.borderColor = (_checked ? M3Primary() : [M3Variant() colorWithAlphaComponent:0.5]).CGColor;
    _agreeButton.enabled = _checked;
    _agreeButton.alpha = _checked ? 1.0 : 0.45;
}

- (void)checkTapped {
    _checked = !_checked;
    [self refreshCheck];
}

- (void)agreeTapped {
    if (!_checked) { [self checkTapped]; return; }
    if (self.onAgree) { self.onAgree(); }
}

- (void)declineTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"需要同意才能使用"
                                                                   message:@"《用户守则》与《隐私政策》是本应用提供服务的基础，不同意将无法使用。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"再看一遍" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"退出应用" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        if (weakSelf.onDecline) { weakSelf.onDecline(); }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)backTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
