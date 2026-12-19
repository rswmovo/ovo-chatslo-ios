#import "LGReadStatusCard.h"
#import "LGUmbrella.h"

@interface LGReadStatusCard ()
@property (nonatomic, strong) UIView *card;
@end

@implementation LGReadStatusCard

+ (void)showInView:(UIView *)host
             title:(NSString *)title
         readNames:(NSArray<NSString *> *)readNames
       unreadNames:(NSArray<NSString *> *)unreadNames {
    UIView *parent = host.window ?: host;
    LGReadStatusCard *sheet = [[LGReadStatusCard alloc] initWithFrame:parent.bounds];
    sheet.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [parent addSubview:sheet];
    [sheet buildWithTitle:title readNames:readNames unreadNames:unreadNames];
    sheet.alpha = 0;
    sheet.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
    [UIView animateWithDuration:0.16 animations:^{
        sheet.alpha = 1;
        sheet.card.transform = CGAffineTransformIdentity;
    }];
}

- (void)buildWithTitle:(NSString *)title
             readNames:(NSArray<NSString *> *)readNames
           unreadNames:(NSArray<NSString *> *)unreadNames {
    self.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.28];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismiss)];
    [self addGestureRecognizer:tap];

    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    CGFloat cardW = MIN(w - 48, 340);
    CGFloat cardH = MIN(h - 160, 420);
    _card = [[UIView alloc] initWithFrame:CGRectMake((w - cardW) / 2, (h - cardH) / 2, cardW, cardH)];
    _card.backgroundColor = M3Container();
    _card.layer.cornerRadius = 18;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    [self addSubview:_card];

    UILabel *titleLabel = LBL(CGRectMake(18, 16, cardW - 36, 22), title.length ? title : @"已读情况", 15, UIFontWeightSemibold, M3OnSurface());
    [_card addSubview:titleLabel];

    UILabel *summary = LBL(CGRectMake(18, 42, cardW - 36, 18),
                           [NSString stringWithFormat:@"已读 %lu 人 · 未读 %lu 人",
                            (unsigned long)readNames.count, (unsigned long)unreadNames.count],
                           11.5, UIFontWeightRegular, M3Variant());
    [_card addSubview:summary];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 68, cardW, cardH - 68 - 56)];
    scroll.showsVerticalScrollIndicator = YES;
    [_card addSubview:scroll];

    CGFloat y = 0;
    y = [self addSection:@"已读" names:readNames color:M3Primary() into:scroll y:y width:cardW];
    y = [self addSection:@"未读" names:unreadNames color:[UIColor colorWithRed:0.62 green:0.62 blue:0.66 alpha:1.0] into:scroll y:y width:cardW];
    if (y == 0) {
        UILabel *empty = LBL(CGRectMake(18, 6, cardW - 36, 20), @"还没有人读这条", 12.5, UIFontWeightRegular, M3Variant());
        [scroll addSubview:empty];
        y = 30;
    }
    scroll.contentSize = CGSizeMake(cardW, MAX(y + 8, scroll.bounds.size.height));

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0, cardH - 52, cardW, 0.5)];
    line.backgroundColor = M3High();
    [_card addSubview:line];

    UIButton *close = BTN(CGRectMake(0, cardH - 51, cardW, 51), @"知道了", self, @selector(dismiss));
    close.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    [close setTitleColor:M3Primary() forState:UIControlStateNormal];
    [_card addSubview:close];
}

/* 一段名单：标题 + 名字换行排 */
- (CGFloat)addSection:(NSString *)name
                names:(NSArray<NSString *> *)names
                color:(UIColor *)color
                 into:(UIScrollView *)scroll
                    y:(CGFloat)y
                width:(CGFloat)cardW {
    if (!names.count) { return y; }

    UILabel *head = LBL(CGRectMake(18, y + 6, cardW - 36, 18),
                        [NSString stringWithFormat:@"%@ · %lu 人", name, (unsigned long)names.count],
                        11, UIFontWeightSemibold, color);
    [scroll addSubview:head];
    y += 26;

    NSMutableString *text = [NSMutableString string];
    for (NSString *one in names) {
        if (text.length) { [text appendString:@"、"]; }
        [text appendString:one.length ? one : @"未知"];
    }
    NSMutableParagraphStyle *p = [[NSMutableParagraphStyle alloc] init];
    p.lineSpacing = 5;
    CGFloat textW = cardW - 36;
    NSAttributedString *attr = [[NSAttributedString alloc] initWithString:text attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightRegular],
        NSForegroundColorAttributeName: M3OnSurface(),
        NSParagraphStyleAttributeName: p
    }];
    CGRect rr = [attr boundingRectWithSize:CGSizeMake(textW, CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin context:nil];
    UILabel *body = [[UILabel alloc] initWithFrame:CGRectMake(18, y, textW, ceil(rr.size.height) + 4)];
    body.numberOfLines = 0;
    body.attributedText = attr;
    [scroll addSubview:body];
    y += body.bounds.size.height + 12;
    return y;
}

- (void)dismiss {
    [UIView animateWithDuration:0.14 animations:^{
        self.alpha = 0;
    } completion:^(BOOL finished) {
        [self removeFromSuperview];
    }];
}

@end
