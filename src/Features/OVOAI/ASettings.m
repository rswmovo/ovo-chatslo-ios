#import "ACore.h"

#pragma mark - 卡片式设置单元

@interface ASetCell : UITableViewCell
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *sep;
@property (nonatomic, strong) UILabel *title;
@property (nonatomic, strong) UILabel *value;
@property (nonatomic, strong) UISwitch *sw;
@property (nonatomic, strong) UISlider *slider;
@property (nonatomic, strong) UILabel *valLbl;
@property (nonatomic, assign) BOOL sliderRow;
@property (nonatomic, assign) BOOL hideSep;
@end

@implementation ASetCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    self = [super initWithStyle:style reuseIdentifier:rid];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _card = [UIView new];
        _card.backgroundColor = ASurfaceHigh();
        [self.contentView addSubview:_card];

        _title = ALabel(CGRectZero, @"", 14, UIFontWeightMedium, AText());
        [_card addSubview:_title];

        _value = ALabel(CGRectZero, @"", 13, UIFontWeightRegular, ASub());
        _value.textAlignment = NSTextAlignmentRight;
        [_card addSubview:_value];

        _sw = [UISwitch new];
        _sw.onTintColor = APrimary();
        [_card addSubview:_sw];

        _slider = [UISlider new];
        _slider.minimumTrackTintColor = APrimary();
        _slider.maximumTrackTintColor = AOutline();
        [_card addSubview:_slider];

        _valLbl = ALabel(CGRectZero, @"", 12, UIFontWeightSemibold, APrimary());
        _valLbl.textAlignment = NSTextAlignmentRight;
        [_card addSubview:_valLbl];

        _sep = [UIView new];
        _sep.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.06];
        [_card addSubview:_sep];
    }
    return self;
}

- (void)setCorner:(NSInteger)pos {
    _card.layer.cornerRadius = 20;
    _card.layer.cornerCurve = kCACornerCurveCircular;
    if (pos == 0) {
        _card.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner |
                                    kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    } else if (pos == 1) {
        _card.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    } else if (pos == 3) {
        _card.layer.maskedCorners = kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    } else {
        _card.layer.cornerRadius = 0;
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    _card.frame = CGRectMake(12, 0, w - 24, h);
    CGFloat cw = _card.bounds.size.width;

    _title.frame = CGRectMake(16, _sliderRow ? 12 : 16, cw - 150, 22);
    _value.frame = CGRectMake(cw - 250, 16, 206, 22);
    _sw.frame = CGRectMake(cw - 16 - 51, 12, 51, 31);
    _slider.frame = CGRectMake(16, 40, cw - 32, 24);
    _valLbl.frame = CGRectMake(cw - 110, 12, 90, 20);
    _sep.frame = CGRectMake(16, h - 0.5, cw - 32, 0.5);
    _sep.hidden = _hideSep;
}

@end

#pragma mark - 设置页

@interface ASettingsController () <UITableViewDelegate, UITableViewDataSource>
@property (nonatomic, strong) UIView *top;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *groups;
@end

@implementation ASettingsController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ASurface();
    _groups = ASettingGroups();

    _top = [UIView new];
    _top.backgroundColor = ASurface();
    [self.view addSubview:_top];

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.delegate = self;
    _table.dataSource = self;
    _table.rowHeight = 56;
    _table.sectionHeaderHeight = 44;
    _table.contentInset = UIEdgeInsetsMake(4, 0, 40, 0);
    [self.view addSubview:_table];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;
    CGFloat topH = safe.top + 56;
    _top.frame = CGRectMake(0, 0, w, topH);

    if (!_top.subviews.count) {
        UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
        back.frame = CGRectMake(12, safe.top + 8, 40, 40);
        [back setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
        back.tintColor = AText();
        back.backgroundColor = ASurfaceHigh();
        ARound(back, 14);
        [back addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
        [_top addSubview:back];

        UILabel *t = ALabel(CGRectMake(64, safe.top + 10, w - 190, 24), @"设置", 19, UIFontWeightBold, AText());
        [_top addSubview:t];

        long total = [[AStore shared] settingCount];
        UILabel *pill = ALabel(CGRectZero, [NSString stringWithFormat:@"%ld 项", total],
                               11, UIFontWeightSemibold, APrimary());
        pill.textAlignment = NSTextAlignmentCenter;
        pill.backgroundColor = [APrimary() colorWithAlphaComponent:0.14];
        pill.frame = CGRectMake(w - 24 - 80, safe.top + 14, 80, 24);
        ARound(pill, 12);
        [_top addSubview:pill];
    }
    _table.frame = CGRectMake(0, topH, w, self.view.bounds.size.height - topH);
}

- (void)close {
    if (_onClose) _onClose();
    [self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark 表格

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return (NSInteger)_groups.count + 1; }

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    if (s == (NSInteger)_groups.count) return 2;
    return (NSInteger)[_groups[(NSUInteger)s][@"rows"] count];
}

- (UIView *)tableView:(UITableView *)tv viewForHeaderInSection:(NSInteger)s {
    CGFloat w = tv.bounds.size.width;
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    BOOL last = (s == (NSInteger)_groups.count);
    NSString *t = last ? @"接口自检" : _groups[(NSUInteger)s][@"title"];
    UILabel *l = ALabel(CGRectMake(20, 20, 240, 18), t, 12, UIFontWeightBold, ASub());
    [v addSubview:l];

    NSInteger n = last ? 2 : (NSInteger)[_groups[(NSUInteger)s][@"rows"] count];
    UILabel *c = ALabel(CGRectMake(w - 20 - 44, 20, 44, 18),
                        [NSString stringWithFormat:@"%ld 项", (long)n], 10, UIFontWeightMedium,
                        [ASub() colorWithAlphaComponent:0.8]);
    c.textAlignment = NSTextAlignmentRight;
    [v addSubview:c];
    return v;
}

- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    if (ip.section == (NSInteger)_groups.count) return 58;
    NSDictionary *r = _groups[(NSUInteger)ip.section][@"rows"][(NSUInteger)ip.row];
    return [r[@"type"] isEqualToString:@"slider"] ? 76 : 56;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *cid = @"set";
    ASetCell *c = [tv dequeueReusableCellWithIdentifier:cid];
    if (!c) c = [[ASetCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];

    [c.sw removeTarget:self action:@selector(swChanged:) forControlEvents:UIControlEventValueChanged];
    [c.slider removeTarget:self action:@selector(slChanged:) forControlEvents:UIControlEventValueChanged];
    [c.slider removeTarget:self action:@selector(slDone:) forControlEvents:UIControlEventTouchUpInside |
                                                         UIControlEventTouchUpOutside];

    NSInteger count = (NSInteger)[self tableView:tv numberOfRowsInSection:ip.section];
    NSInteger pos = (count == 1) ? 0 : (ip.row == 0 ? 1 : (ip.row == count - 1 ? 3 : 2));
    [c setCorner:pos];
    c.sliderRow = NO;
    c.hideSep = (ip.row == count - 1);
    c.sw.hidden = YES;
    c.value.hidden = YES;
    c.slider.hidden = YES;
    c.valLbl.hidden = YES;
    c.accessoryType = UITableViewCellAccessoryNone;
    c.title.textColor = AText();

    BOOL last = (ip.section == (NSInteger)_groups.count);
    if (last) {
        c.title.text = ip.row == 0 ? @"测试接口连通性" : @"重新拉取模型列表";
        c.title.textColor = APrimary();
        c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        [c setNeedsLayout];
        return c;
    }

    NSDictionary *r = _groups[(NSUInteger)ip.section][@"rows"][(NSUInteger)ip.row];
    NSString *type = r[@"type"];
    AStore *st = [AStore shared];
    id val = [st get:r[@"k"]];

    c.title.text = r[@"t"];

    if ([type isEqualToString:@"switch"]) {
        c.sw.hidden = NO;
        c.sw.on = [val boolValue];
        c.sw.accessibilityIdentifier = r[@"k"];
        [c.sw addTarget:self action:@selector(swChanged:) forControlEvents:UIControlEventValueChanged];
    } else if ([type isEqualToString:@"slider"]) {
        c.sliderRow = YES;
        c.slider.hidden = NO;
        c.valLbl.hidden = NO;
        c.slider.minimumValue = [r[@"min"] floatValue];
        c.slider.maximumValue = [r[@"max"] floatValue];
        c.slider.value = [val floatValue];
        c.slider.accessibilityIdentifier = r[@"k"];
        [c.slider addTarget:self action:@selector(slChanged:) forControlEvents:UIControlEventValueChanged];
        [c.slider addTarget:self action:@selector(slDone:) forControlEvents:UIControlEventTouchUpInside |
                                                             UIControlEventTouchUpOutside];
        c.valLbl.text = [self textFor:r value:val];
    } else {
        c.value.hidden = NO;
        NSString *s = [self textFor:r value:val];
        if ([type isEqualToString:@"text"]) {
            if ([r[@"k"] isEqualToString:@"api.key"] && s.length) s = @"已填写";
            if (!s.length) s = @"未填写";
        }
        c.value.text = s;
        c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    [c setNeedsLayout];
    return c;
}

- (NSString *)textFor:(NSDictionary *)r value:(id)val {
    NSString *type = r[@"type"];
    if ([type isEqualToString:@"slider"]) {
        double v = [val doubleValue];
        double mx = [r[@"max"] doubleValue];
        if (mx >= 100) return [NSString stringWithFormat:@"%ld", (long)lround(v)];
        return [NSString stringWithFormat:@"%.2f", v];
    }
    if ([type isEqualToString:@"text"]) {
        NSString *s = [val isKindOfClass:[NSString class]] ? val : @"";
        if (s.length > 24) s = [[s substringToIndex:24] stringByAppendingString:@"…"];
        return s;
    }
    if ([type isEqualToString:@"choice"]) return [val isKindOfClass:[NSString class]] ? val : @"";
    if ([type isEqualToString:@"model"]) {
        NSString *m = [val isKindOfClass:[NSString class]] ? val : @"";
        return m.length ? m : @"点这里拉取列表";
    }
    return [val boolValue] ? @"开" : @"关";
}

- (void)swChanged:(UISwitch *)sw {
    NSString *k = sw.accessibilityIdentifier;
    if (!k.length) return;
    [[AStore shared] set:@(sw.on) for:k];
    if ([[AStore shared] flag:@"ui.haptic"]) {
        UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [g impactOccurred];
    }
}

- (void)slChanged:(UISlider *)sl {
    NSString *k = sl.accessibilityIdentifier;
    NSDictionary *r = ASettingRow(k);
    if (!r) return;
    NSIndexPath *ip = [self indexPathForRow:k];
    if (!ip) return;
    ASetCell *cell = (ASetCell *)[_table cellForRowAtIndexPath:ip];
    cell.valLbl.text = [self textFor:r value:@(sl.value)];
}

- (void)slDone:(UISlider *)sl {
    NSString *k = sl.accessibilityIdentifier;
    if (!k.length) return;
    [[AStore shared] set:@(sl.value) for:k];
    if ([[AStore shared] flag:@"ui.haptic"]) {
        UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleSoft];
        [g impactOccurred];
    }
}

- (NSIndexPath *)indexPathForRow:(NSString *)key {
    for (NSInteger s = 0; s < (NSInteger)_groups.count; s++) {
        NSArray *rows = _groups[(NSUInteger)s][@"rows"];
        for (NSInteger i = 0; i < (NSInteger)rows.count; i++) {
            if ([rows[(NSUInteger)i][@"k"] isEqualToString:key]) return [NSIndexPath indexPathForRow:i inSection:s];
        }
    }
    return nil;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:NO];

    if (ip.section == (NSInteger)_groups.count) {
        if (ip.row == 0) [self testAPI];
        else [self fetchModels];
        return;
    }

    NSDictionary *r = _groups[(NSUInteger)ip.section][@"rows"][(NSUInteger)ip.row];
    NSString *type = r[@"type"];
    NSString *k = r[@"k"];
    AStore *st = [AStore shared];
    id val = [st get:k];

    if ([type isEqualToString:@"switch"]) {
        BOOL on = ![val boolValue];
        [st set:@(on) for:k];
        [tv reloadRowsAtIndexPaths:@[ ip ] withRowAnimation:UITableViewRowAnimationNone];
        return;
    }

    if ([type isEqualToString:@"choice"]) {
        NSArray *opts = r[@"opts"];
        NSInteger cur = (NSInteger)[opts indexOfObject:val];
        if (cur == NSNotFound) cur = 0;
        [ASheet options:opts title:r[@"t"] current:cur pick:^(NSInteger i) {
            [st set:opts[(NSUInteger)i] for:k];
            [tv reloadRowsAtIndexPaths:@[ ip ] withRowAnimation:UITableViewRowAnimationNone];
            if ([k isEqualToString:@"ui.accent"]) {
                [self viewDidLayoutSubviews];
                [tv reloadData];
            }
        }];
        return;
    }

    if ([type isEqualToString:@"model"]) { [self fetchModels]; return; }

    if ([type isEqualToString:@"text"]) {
        NSString *v = [val isKindOfClass:[NSString class]] ? val : @"";
        BOOL multi = [k isEqualToString:@"persona.system"];
        [ASheet input:r[@"t"] value:v secure:[k isEqualToString:@"api.key"] multiline:multi
                 done:^(NSString *t) {
            [st set:t for:k];
            [tv reloadRowsAtIndexPaths:@[ ip ] withRowAnimation:UITableViewRowAnimationNone];
            if ([k isEqualToString:@"api.key"] && t.length) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{ [self fetchModels]; });
            }
        }];
    }
}

#pragma mark 自检

- (void)fetchModels {
    AStore *st = [AStore shared];
    if (![st str:@"api.base"].length) { AToast(@"先填接口地址"); return; }
    if (![st str:@"api.key"].length) { AToast(@"还没填 API Key"); return; }
    AHUD(@"正在获取模型列表…", YES);
    __weak ASettingsController *ws = self;
    [AModels fetch:^(NSArray<NSString *> *ids, NSString *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            AHUD(@"", NO);
            ASettingsController *ss = ws;
            if (!ss) return;
            if (!ids.count) {
                AToast(err.length ? [NSString stringWithFormat:@"没拿到模型：%@", err] : @"这家接口没给出模型列表");
                return;
            }
            NSString *curModel = [st str:@"api.model"];
            NSInteger cur = (NSInteger)[ids indexOfObject:curModel];
            if (cur == NSNotFound) cur = -1;
            [ASheet list:ids title:@"选择对话模型" current:cur pick:^(NSInteger i) {
                NSString *mid = ids[(NSUInteger)i];
                [st set:mid for:@"api.model"];
                [ss.table reloadData];
                AToast([NSString stringWithFormat:@"已选择 %@", mid]);
            }];
        });
    }];
}

- (void)testAPI {
    AStore *st = [AStore shared];
    NSString *base = [st str:@"api.base"];
    if (!base.length) { AToast(@"先填接口地址"); return; }
    if (![st str:@"api.key"].length) { AToast(@"还没填 API Key"); return; }
    if (![st str:@"api.model"].length) { AToast(@"先选一个对话模型"); return; }
    AToast(@"正在请求…");

    AMsg *m = [AMsg new];
    m.role = @"user";
    m.text = @"只回复两个字：在线";
    AChatClient *c = [AChatClient new];
    [c sendMessages:@[ m ] onDelta:^(NSString *content, NSString *reason) {
    } onDone:^(NSString *err) {
        if (err.length) AToast([NSString stringWithFormat:@"失败：%@", err]);
        else AToast(@"接口通了，能正常回复");
    }];
}

@end
