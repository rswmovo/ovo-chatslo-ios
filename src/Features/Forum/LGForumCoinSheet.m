#import "LGUmbrella.h"

static UIColor *LGGold(void) { return [UIColor colorWithRed:0.96 green:0.72 blue:0.25 alpha:1.0]; }
static UIColor *LGGoldDeep(void) { return [UIColor colorWithRed:0.85 green:0.58 blue:0.12 alpha:1.0]; }

@interface LGForumCoinSheet ()
@property (nonatomic, strong) UIView *dim;
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UILabel *subtitle;
@property (nonatomic, strong) UIButton *oneChip;
@property (nonatomic, strong) UIButton *twoChip;
@property (nonatomic, strong) UIButton *confirm;
@property (nonatomic, copy) void (^onPick)(NSInteger count);
@property (nonatomic, assign) NSInteger total;
@property (nonatomic, assign) NSInteger mine;
@property (nonatomic, assign) NSInteger picked;
@property (nonatomic, assign) BOOL closing;
@end

@implementation LGForumCoinSheet

+ (void)presentFrom:(UIViewController *)host
          totalCoins:(NSInteger)total
             myCoins:(NSInteger)mine
              onPick:(void (^)(NSInteger count))onPick {
    if (!host) { return; }
    LGForumCoinSheet *sheet = [[LGForumCoinSheet alloc] init];
    sheet.total = total;
    sheet.mine = mine;
    sheet.picked = 1;
    sheet.onPick = onPick;
    sheet.modalPresentationStyle = UIModalPresentationOverFullScreen;
    sheet.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    [host presentViewController:sheet animated:NO completion:nil];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    self.dim = [[UIView alloc] initWithFrame:self.view.bounds];
    self.dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.0];
    self.dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.dim];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissSheet)];
    [self.dim addGestureRecognizer:tap];

    [self buildCard];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat cardW = w;                     /* 贴底整宽，小屏也放得下 */
    CGFloat topPad = 10, side = 20;
    CGFloat contentW = cardW - side * 2;

    CGFloat y = topPad;
    UIView *grabber = [self.card viewWithTag:9101];
    grabber.frame = CGRectMake((cardW - 36) / 2, y, 36, 4);
    y += 18;

    UIView *badge = [self.card viewWithTag:9102];
    badge.frame = CGRectMake(side, y, 44, 44);
    badge.layer.cornerRadius = 22;
    UILabel *glyph = (UILabel *)[badge viewWithTag:9103];
    glyph.frame = badge.bounds;
    UIView *face = [badge viewWithTag:9105];
    face.frame = badge.bounds;
    UIView *peek = [self.card viewWithTag:9106];
    peek.frame = CGRectMake(cardW - 74, 8, 46, 30);

    UILabel *title = (UILabel *)[self.card viewWithTag:9104];
    title.frame = CGRectMake(side + 56, y + 3, contentW - 56, 22);
    self.subtitle.frame = CGRectMake(side + 56, y + 25, contentW - 56, 16);
    y += 44 + 18;

    CGFloat chipW = (contentW - 12) / 2.0;
    CGFloat chipH = w < 350 ? 60 : 66;      /* 小屏矮一点，别把按钮顶出屏幕 */
    self.oneChip.frame = CGRectMake(side, y, chipW, chipH);
    self.twoChip.frame = CGRectMake(side + chipW + 12, y, chipW, chipH);
    [self restyleChip:self.oneChip selected:(self.picked == 1)];
    [self restyleChip:self.twoChip selected:(self.picked == 2)];
    [self layoutChip:self.oneChip count:1];
    [self layoutChip:self.twoChip count:2];
    y += chipH + 16;

    self.confirm.frame = CGRectMake(side, y, contentW, 52);
    y += 52 + 10;

    UIButton *cancel = (UIButton *)[self.card viewWithTag:9109];
    cancel.frame = CGRectMake(side, y, contentW, 40);
    y += 40;

    CGFloat safe = 0;
    if (@available(iOS 11.0, *)) { safe = self.view.safeAreaInsets.bottom; }
    y += MAX(14, safe - 4);

    self.card.frame = CGRectMake(0, self.view.bounds.size.height - y, cardW, y);
    [self updateConfirmTitle];
}

- (void)buildCard {
    self.card = [[UIView alloc] initWithFrame:CGRectMake(0, self.view.bounds.size.height, self.view.bounds.size.width, 320)];
    self.card.backgroundColor = M3Container();
    self.card.layer.cornerRadius = 28;
    self.card.layer.cornerCurve = kCACornerCurveContinuous;
    self.card.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    [self.view addSubview:self.card];

    UIView *grabber = [[UIView alloc] initWithFrame:CGRectZero];
    grabber.tag = 9101;
    grabber.backgroundColor = [M3Variant() colorWithAlphaComponent:0.35];
    grabber.layer.cornerRadius = 2;
    [self.card addSubview:grabber];

    UIView *badge = [[UIView alloc] initWithFrame:CGRectZero];
    badge.tag = 9102;
    badge.backgroundColor = LGGold();
    badge.layer.cornerRadius = 22;
    badge.layer.shadowColor = LGGoldDeep().CGColor;
    badge.layer.shadowOpacity = 0.35;
    badge.layer.shadowRadius = 10;
    badge.layer.shadowOffset = CGSizeMake(0, 4);
    [self.card addSubview:badge];
    UILabel *glyph = LBL(CGRectZero, @"₿", 24, UIFontWeightBold, [UIColor whiteColor]);
    glyph.tag = 9103;
    glyph.textAlignment = NSTextAlignmentCenter;
    [badge addSubview:glyph];
    if (LGKawaiiOn()) {
        UIImage *face = LGKawaiiImage(@"kw_btn_usagi.png");
        if (face) {
            badge.backgroundColor = [UIColor whiteColor];
            glyph.hidden = YES;
            UIImageView *iv = [[UIImageView alloc] initWithImage:face];
            iv.frame = badge.bounds;
            iv.contentMode = UIViewContentModeScaleAspectFill;
            iv.layer.cornerRadius = 22;
            iv.clipsToBounds = YES;
            iv.tag = 9105;
            [badge addSubview:iv];
        }
        UIView *peek = LGKawaiiPeekView(@"kw_peek_usagi.png", 46);
        if (peek) {
            peek.frame = CGRectMake(self.view.bounds.size.width - 74, 8, 46, 30);
            peek.tag = 9106;
            [self.card addSubview:peek];
        }
    }

    UILabel *title = LBL(CGRectZero, @"给这个帖子投币", 17, UIFontWeightSemibold, M3OnSurface());
    title.tag = 9104;
    [self.card addSubview:title];
    self.subtitle = LBL(CGRectZero, @"", 12, UIFontWeightRegular, M3Variant());
    [self.card addSubview:self.subtitle];
    self.subtitle.text = [NSString stringWithFormat:@"单次最多 2 颗 · 本帖已收 %ld 颗", (long)self.total];

    self.oneChip = [self chipButtonWithCount:1];
    self.twoChip = [self chipButtonWithCount:2];
    [self.card addSubview:self.oneChip];
    [self.card addSubview:self.twoChip];

    self.confirm = [UIButton buttonWithType:UIButtonTypeSystem];
    self.confirm.backgroundColor = M3Primary();
    self.confirm.layer.cornerRadius = 26;
    self.confirm.layer.cornerCurve = kCACornerCurveContinuous;
    [self.confirm setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.confirm.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    self.confirm.layer.shadowColor = M3Primary().CGColor;
    self.confirm.layer.shadowOpacity = 0.30;
    self.confirm.layer.shadowRadius = 12;
    self.confirm.layer.shadowOffset = CGSizeMake(0, 6);
    [self.confirm addTarget:self action:@selector(confirmTapped) forControlEvents:UIControlEventTouchUpInside];
    if (LGKawaiiOn()) {
        self.confirm.backgroundColor = LGKawaiiColor(3);
        self.confirm.layer.borderWidth = 2;
        self.confirm.layer.borderColor = [UIColor whiteColor].CGColor;
        self.confirm.layer.shadowColor = [UIColor colorWithRed:0.71 green:0.55 blue:0.55 alpha:1].CGColor;
        self.confirm.layer.shadowOpacity = 0.22;
    }
    [self.card addSubview:self.confirm];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.tag = 9109;
    [cancel setTitle:@"再想想" forState:UIControlStateNormal];
    [cancel setTitleColor:M3Variant() forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [cancel addTarget:self action:@selector(dismissSheet) forControlEvents:UIControlEventTouchUpInside];
    [self.card addSubview:cancel];
}

- (UIButton *)chipButtonWithCount:(NSInteger)count {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.tag = 9200 + count;
    btn.layer.cornerRadius = 18;
    btn.layer.cornerCurve = kCACornerCurveContinuous;
    btn.layer.borderWidth = 1.5;
    btn.clipsToBounds = NO;
    [btn addTarget:self action:@selector(chipTapped:) forControlEvents:UIControlEventTouchUpInside];

    UILabel *glyph = LBL(CGRectZero, @"₿", 20, UIFontWeightBold, LGGold());
    glyph.tag = 9301;
    glyph.textAlignment = NSTextAlignmentCenter;
    glyph.userInteractionEnabled = NO;
    [btn addSubview:glyph];

    UILabel *amount = LBL(CGRectZero, [NSString stringWithFormat:@"%ld 颗", (long)count], 20, UIFontWeightBold, M3OnSurface());
    amount.tag = 9302;
    amount.userInteractionEnabled = NO;
    [btn addSubview:amount];

    UILabel *hint = LBL(CGRectZero, (count == 1 ? @"试试水" : @"一次到位"), 10, UIFontWeightMedium, M3Variant());
    hint.tag = 9303;
    hint.userInteractionEnabled = NO;
    [btn addSubview:hint];
    return btn;
}

- (void)layoutChip:(UIButton *)chip count:(NSInteger)count {
    BOOL compact = chip.bounds.size.height < 64;
    UIView *glyph = [chip viewWithTag:9301];
    UIView *amount = [chip viewWithTag:9302];
    UIView *hint = [chip viewWithTag:9303];
    CGFloat h = chip.bounds.size.height;
    CGFloat w = chip.bounds.size.width;
    glyph.frame = CGRectMake(14, (h - 24) / 2, 22, 24);
    amount.frame = CGRectMake(CGRectGetMaxX(glyph.frame) + 6, compact ? 12 : 13, w - 60, 26);
    hint.frame = CGRectMake(14, compact ? h - 20 : h - 24, w - 28, 14);
}

- (void)restyleChip:(UIButton *)chip selected:(BOOL)selected {
    chip.backgroundColor = selected ? [M3Primary() colorWithAlphaComponent:0.12] : M3High();
    chip.layer.borderColor = (selected ? M3Primary() : [M3Variant() colorWithAlphaComponent:0.25]).CGColor;
    UILabel *amount = (UILabel *)[chip viewWithTag:9302];
    amount.textColor = selected ? M3Primary() : M3OnSurface();
}

- (void)updateConfirmTitle {
    [self.confirm setTitle:[NSString stringWithFormat:@"投 %ld 颗", (long)self.picked] forState:UIControlStateNormal];
}

- (void)chipTapped:(UIButton *)sender {
    NSInteger count = sender.tag - 9200;
    if (count != 1 && count != 2) { return; }
    self.picked = count;
    LGKawaiiSound(@"kw_click");
    [self restyleChip:self.oneChip selected:(count == 1)];
    [self restyleChip:self.twoChip selected:(count == 2)];
    [self updateConfirmTitle];
    [UIView animateWithDuration:0.16 animations:^{
        sender.transform = CGAffineTransformMakeScale(0.96, 0.96);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.2 animations:^{ sender.transform = CGAffineTransformIdentity; }];
    }];
}

- (void)confirmTapped {
    NSInteger count = self.picked;
    LGKawaiiSound(@"kw_coin");
    [UIView animateWithDuration:0.12 animations:^{
        self.confirm.transform = CGAffineTransformMakeScale(0.94, 0.94);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.22 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.6
                            options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.confirm.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
    if (self.onPick) { self.onPick(count); }
    [self dismissSheet];
}

- (void)dismissSheet {
    if (self.closing) { return; }
    self.closing = YES;
    [UIView animateWithDuration:0.22 animations:^{
        self.dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.0];
        self.card.transform = CGAffineTransformMakeTranslation(0, self.card.bounds.size.height + 40);
    } completion:^(BOOL finished) {
        [self dismissViewControllerAnimated:NO completion:nil];
    }];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    self.card.transform = CGAffineTransformMakeTranslation(0, self.card.bounds.size.height + 40);
    [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.86 initialSpringVelocity:0.4
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.card.transform = CGAffineTransformIdentity;
        self.dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45];
    } completion:nil];
}


@end
