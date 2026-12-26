#import "LGSettingKit.h"
#import "LGUmbrella.h"
#import <objc/runtime.h>

UIColor *LGSettingCardBG(void) { return M3Container(); }

UIColor *LGSettingCardBorder(void) {
    return [M3Variant() colorWithAlphaComponent:0.18];
}

UIColor *LGSettingIconBG(UIColor *tint) {
    UIColor *t = tint ?: M3Primary();
    return [t colorWithAlphaComponent:0.16];
}

#pragma mark - 数据

@implementation LGSettingRow

+ (instancetype)title:(NSString *)title sub:(NSString *)sub symbol:(NSString *)symbol tint:(UIColor *)tint acc:(LGSettingAccessory)acc {
    LGSettingRow *r = [LGSettingRow new];
    r.title = title;
    r.subtitle = sub;
    r.symbol = symbol;
    r.tint = tint ?: M3Primary();
    r.accessory = acc;
    return r;
}

@end

@implementation LGSettingSection

+ (instancetype)title:(NSString *)title rows:(NSArray<LGSettingRow *> *)rows {
    LGSettingSection *s = [LGSettingSection new];
    s.title = title;
    s.rows = [rows mutableCopy] ?: [NSMutableArray array];
    return s;
}

@end

#pragma mark - 行视图

@interface LGSettingRowView : UIControl
@property (nonatomic, strong) LGSettingRow *row;
@property (nonatomic, strong) UIView *iconBox;
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UIImageView *chevron;
@property (nonatomic, strong) UISwitch *toggle;
@property (nonatomic, strong) UIImageView *check;
@property (nonatomic, strong) UIView *sep;
@end

@implementation LGSettingRowView

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor clearColor];

        _iconBox = [UIView new];
        _iconBox.layer.cornerRadius = 10;
        _iconBox.userInteractionEnabled = NO;
        [self addSubview:_iconBox];

        _iconView = [UIImageView new];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        [_iconBox addSubview:_iconView];

        _titleLabel = [UILabel new];
        _titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightMedium];
        [self addSubview:_titleLabel];

        _subLabel = [UILabel new];
        _subLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightRegular];
        [self addSubview:_subLabel];

        _valueLabel = [UILabel new];
        _valueLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightRegular];
        _valueLabel.textAlignment = NSTextAlignmentRight;
        [self addSubview:_valueLabel];

        _chevron = [UIImageView new];
        _chevron.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:_chevron];

        _toggle = [UISwitch new];
        _toggle.onTintColor = M3Primary();
        [_toggle addTarget:self action:@selector(switchChanged) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_toggle];

        _check = [UIImageView new];
        _check.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:_check];

        _sep = [UIView new];
        [self addSubview:_sep];
    }
    return self;
}

- (void)switchChanged {
    if (self.row.onSwitch) self.row.onSwitch(self.row, self.toggle.isOn);
}

- (void)setRow:(LGSettingRow *)row {
    _row = row;
    self.titleLabel.text = row.title;
    self.titleLabel.textColor = M3OnSurface();
    self.subLabel.text = row.subtitle;
    self.subLabel.textColor = M3Variant();
    self.subLabel.hidden = (row.subtitle.length == 0);

    self.iconBox.hidden = (row.symbol.length == 0);
    if (row.symbol.length) {
        self.iconView.image = [UIImage systemImageNamed:row.symbol];
        self.iconView.tintColor = row.tint ?: M3Primary();
        self.iconBox.backgroundColor = LGSettingIconBG(row.tint);
    }

    self.toggle.hidden = (row.accessory != LGSettingAccessorySwitch);
    self.toggle.on = row.on;
    self.check.hidden = (row.accessory != LGSettingAccessoryCheck);
    if (!self.check.hidden) {
        self.check.image = [UIImage systemImageNamed:@"checkmark"];
        self.check.tintColor = M3Primary();
    }
    self.chevron.hidden = (row.accessory != LGSettingAccessoryChevron);
    if (!self.chevron.hidden) {
        self.chevron.image = [UIImage systemImageNamed:@"chevron.right"];
        self.chevron.tintColor = [M3Variant() colorWithAlphaComponent:0.55];
    }
    self.valueLabel.hidden = (row.accessory != LGSettingAccessoryValue);
    self.valueLabel.text = row.value;
    self.valueLabel.textColor = M3Variant();
    self.sep.backgroundColor = LGSettingCardBorder();
    [self setNeedsLayout];
}

- (void)setSeparatorVisible:(BOOL)vis {
    self.sep.hidden = !vis;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    CGFloat pad = 14;
    CGFloat x = pad;

    if (!self.iconBox.hidden) {
        CGFloat s = 34;
        self.iconBox.frame = CGRectMake(pad, (h - s) / 2.0, s, s);
        self.iconView.frame = CGRectMake(8, 8, s - 16, s - 16);
        x = pad + s + 12;
    }

    CGFloat rightReserve = 16;
    if (!self.chevron.hidden) rightReserve = 32;
    if (!self.toggle.hidden) rightReserve = 64;
    if (!self.check.hidden) rightReserve = 38;

    CGFloat textW = MAX(40, w - x - rightReserve - 12);
    if (self.subLabel.hidden) {
        self.titleLabel.frame = CGRectMake(x, 0, textW, h);
        self.subLabel.frame = CGRectZero;
    } else {
        self.titleLabel.frame = CGRectMake(x, h / 2.0 - 21, textW, 22);
        self.subLabel.frame = CGRectMake(x, h / 2.0 + 1, textW, 17);
    }

    self.chevron.frame = CGRectMake(w - 16 - 8, (h - 14) / 2.0, 8, 14);
    self.toggle.frame = CGRectMake(w - 14 - 51, (h - 31) / 2.0, 51, 31);
    self.check.frame = CGRectMake(w - 16 - 20, (h - 20) / 2.0, 20, 20);
    if (!self.valueLabel.hidden) {
        CGFloat vw = MIN(220, textW * 0.7);
        self.valueLabel.frame = CGRectMake(w - 16 - vw, (h - 20) / 2.0, vw, 20);
    } else {
        self.valueLabel.frame = CGRectZero;
    }
    self.sep.frame = CGRectMake(x, h - 0.5, MAX(0, w - x - 14), 0.5);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor = highlighted ? [M3OnSurface() colorWithAlphaComponent:0.06] : [UIColor clearColor];
}

@end

#pragma mark - 页面

@interface LGSettingListController ()
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIView *content;
@property (nonatomic, strong) UILabel *bigTitle;
@property (nonatomic, strong) NSMutableArray *items; /* 每项：view + kind + rows */
@property (nonatomic, strong) UIView *accessoryView;
@end

@implementation LGSettingListController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.items = [NSMutableArray array];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    [back setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    back.tintColor = M3OnSurface();
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:back];
    back.tag = 9001;

    self.bigTitle = [UILabel new];
    self.bigTitle.text = [self pageTitle];
    self.bigTitle.font = [UIFont systemFontOfSize:26 weight:UIFontWeightBold];
    self.bigTitle.textColor = M3OnSurface();
    [self.view addSubview:self.bigTitle];

    self.scroll = [UIScrollView new];
    self.scroll.alwaysBounceVertical = YES;
    self.scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:self.scroll];

    self.content = [UIView new];
    [self.scroll addSubview:self.content];

    [self refreshSections];
}

- (CGFloat)headerTop {
    CGFloat top = 44;
    if (@available(iOS 11.0, *)) top = MAX(52, self.view.safeAreaInsets.top + 8);
    return top;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    CGFloat top = [self headerTop];
    UIView *back = [self.view viewWithTag:9001];
    back.frame = CGRectMake(8, top - 6, 44, 44);
    self.bigTitle.frame = CGRectMake(20, top + 6, w - 40, 34);

    CGFloat accH = 0;
    UIView *acc = [self headerAccessoryView];
    if (acc) {
        if (acc.superview != self.view) { [self.view addSubview:acc]; }
        if (self.accessoryView && self.accessoryView != acc) { [self.accessoryView removeFromSuperview]; }
        self.accessoryView = acc;
        CGRect af = acc.frame;
        af.origin.x = 16;
        af.origin.y = top + 46;
        af.size.width = w - 32;
        if (af.size.height < 32) af.size.height = 40;
        acc.frame = af;
        accH = af.size.height + 8;
    } else if (self.accessoryView) {
        [self.accessoryView removeFromSuperview];
        self.accessoryView = nil;
    }

    self.scroll.frame = CGRectMake(0, top + 48 + accH, w, h - top - 48 - accH);
    [self layoutPass];
}

- (NSString *)pageTitle { return @"设置"; }

- (UIView *)headerAccessoryView { return nil; }

- (void)reloadHeaderAccessory {
    [self.accessoryView removeFromSuperview];
    self.accessoryView = nil;
    [self.view setNeedsLayout];
}

- (NSArray<LGSettingSection *> *)buildSections { return @[]; }

- (void)goBack {
    if (self.navigationController) [self.navigationController popViewControllerAnimated:YES];
    else [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)refreshSections {
    if (!self.content) return;
    [self.items removeAllObjects];
    for (UIView *v in [self.content.subviews copy]) [v removeFromSuperview];

    NSArray<LGSettingSection *> *sections = [self buildSections];

    for (LGSettingSection *sec in sections) {
        if (sec.title.length) {
            UILabel *head = [UILabel new];
            head.text = sec.title;
            head.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
            head.textColor = M3Variant();
            [self.content addSubview:head];
            [self.items addObject:@{@"kind": @"head", @"view": head}];
        }

        if (sec.rows.count) {
            UIView *card = [UIView new];
            card.backgroundColor = LGSettingCardBG();
            card.layer.cornerRadius = 18;
            card.layer.borderWidth = 0.5;
            card.layer.borderColor = LGSettingCardBorder().CGColor;
            card.layer.masksToBounds = YES;
            [self.content addSubview:card];

            NSMutableArray *views = [NSMutableArray array];
            NSUInteger i = 0;
            for (LGSettingRow *r in sec.rows) {
                LGSettingRowView *rv = [LGSettingRowView new];
                rv.row = r;
                [rv setSeparatorVisible:(i + 1 < sec.rows.count)];
                objc_setAssociatedObject(rv, "lg.row", r, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                [rv addTarget:self action:@selector(rowTouched:) forControlEvents:UIControlEventTouchUpInside];
                [card addSubview:rv];
                [views addObject:rv];
                i++;
            }
            [self.items addObject:@{@"kind": @"card", @"view": card, @"rows": views, @"model": sec.rows}];
        }

        if (sec.footer.length) {
            UILabel *ft = [UILabel new];
            ft.text = sec.footer;
            ft.numberOfLines = 0;
            ft.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightRegular];
            ft.textColor = M3Variant();
            [self.content addSubview:ft];
            [self.items addObject:@{@"kind": @"foot", @"view": ft}];
        }
    }
    [self layoutPass];
}

- (void)layoutPass {
    CGFloat w = self.view.bounds.size.width;
    CGFloat margin = 16;
    CGFloat cardW = MAX(200, w - margin * 2);
    CGFloat cursor = 4;

    for (NSDictionary *item in self.items) {
        NSString *kind = item[@"kind"];
        UIView *v = item[@"view"];
        if ([kind isEqualToString:@"head"]) {
            v.frame = CGRectMake(margin + 4, cursor + 12, cardW - 8, 16);
            cursor = CGRectGetMaxY(v.frame) + 8;
        } else if ([kind isEqualToString:@"card"]) {
            NSArray *views = item[@"rows"];
            NSArray *models = item[@"model"];
            CGFloat y = 0;
            for (NSUInteger i = 0; i < views.count; i++) {
                LGSettingRow *r = (i < models.count) ? models[i] : nil;
                CGFloat rh = (r && r.subtitle.length) ? 68 : 56;
                UIView *rv = views[i];
                rv.frame = CGRectMake(0, y, cardW, rh);
                y += rh;
            }
            v.frame = CGRectMake(margin, cursor, cardW, y);
            cursor = CGRectGetMaxY(v.frame) + 4;
        } else {
            UILabel *ft = (UILabel *)v;
            CGSize fit = [ft sizeThatFits:CGSizeMake(cardW - 8, 999)];
            ft.frame = CGRectMake(margin + 4, cursor + 8, cardW - 8, fit.height);
            cursor = CGRectGetMaxY(ft.frame) + 8;
        }
    }

    CGFloat contentH = MAX(cursor + 28, self.scroll.bounds.size.height);
    self.content.frame = CGRectMake(0, 0, w, contentH);
    self.scroll.contentSize = CGSizeMake(w, contentH);
}

- (void)rowTouched:(LGSettingRowView *)sender {
    LGSettingRow *row = objc_getAssociatedObject(sender, "lg.row");
    if (!row) return;
    if (row.accessory == LGSettingAccessorySwitch) return;
    UIImpactFeedbackGenerator *fb = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [fb impactOccurred];
    if (row.onTap) row.onTap(row);
}

@end
