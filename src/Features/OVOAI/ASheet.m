#import "ACore.h"
#import <objc/runtime.h>

@interface ASheet () <UITableViewDelegate, UITableViewDataSource>
@property (nonatomic, strong) UIView *dim;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UITextView *field;
@property (nonatomic, strong) UITextField *line;
@property (nonatomic, copy) void (^onText)(NSString *);
@property (nonatomic, assign) CGFloat panelH;
@property (nonatomic, assign) CGFloat hostH;
@property (nonatomic, assign) CGRect restRect;
@property (nonatomic, assign) BOOL watchingKeyboard;
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, assign) NSInteger currentIdx;
@property (nonatomic, strong) UITableView *listTable;
@end

@implementation ASheet

static ASheet *GSheet = nil;

#pragma mark - 位置

+ (CGRect)panelRectIn:(UIView *)host height:(CGFloat)hh {
    CGFloat w = host.bounds.size.width;
    CGFloat h = host.bounds.size.height;
    CGFloat bottom = 12;
    if (@available(iOS 11.0, *)) {
        CGFloat s = host.safeAreaInsets.bottom;
        if (s <= 0) s = UIApplication.sharedApplication.keyWindow.safeAreaInsets.bottom;
        if (s > 0) bottom = MAX(12, s);
    }
    return CGRectMake(12, h - hh - bottom, w - 24, hh);
}

- (void)buildDim {
    self.backgroundColor = [UIColor clearColor];
    _dim = [[UIView alloc] initWithFrame:self.bounds];
    _dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
    _dim.alpha = 0;
    [self addSubview:_dim];
    [_dim addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismiss)]];
}

- (void)showSlide {
    _panel.transform = CGAffineTransformMakeTranslation(0, _panelH + 60);
    [UIView animateWithDuration:0.32 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0.2
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.dim.alpha = 1;
        self.panel.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)showFade {
    _panel.alpha = 0;
    _panel.transform = CGAffineTransformIdentity;
    [UIView animateWithDuration:0.2 animations:^{
        self.dim.alpha = 1;
        self.panel.alpha = 1;
    }];
}

#pragma mark - 选项

+ (void)options:(NSArray<NSString *> *)opts
          title:(NSString *)title
        current:(NSInteger)cur
           pick:(void (^)(NSInteger))pick {
    UIView *host = UIApplication.sharedApplication.keyWindow;
    if (!host) return;
    ASheet *s = [[ASheet alloc] initWithFrame:host.bounds];
    [s buildDim];

    CGFloat w = host.bounds.size.width;
    CGFloat rowH = 50;
    CGFloat hh = 64 + rowH * opts.count + 14;
    s.panelH = hh;
    s.hostH = host.bounds.size.height;
    s.panel = [[UIView alloc] initWithFrame:[ASheet panelRectIn:host height:hh]];
    s.restRect = s.panel.frame;
    s.panel.backgroundColor = ASurfaceTop();
    ARound(s.panel, 24);
    [s addSubview:s.panel];

    [s.panel addSubview:ALabel(CGRectMake(20, 16, w - 64, 22), title, 15, UIFontWeightSemibold, AText())];

    CGFloat y = 52;
    for (NSInteger i = 0; i < (NSInteger)opts.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.frame = CGRectMake(8, y, w - 40, rowH - 6);
        b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        b.titleEdgeInsets = UIEdgeInsetsMake(0, 14, 0, -14);
        [b setTitle:opts[(NSUInteger)i] forState:UIControlStateNormal];
        [b setTitleColor:(i == cur ? APrimary() : AText()) forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:15 weight:(i == cur ? UIFontWeightBold : UIFontWeightMedium)];
        b.tag = i;
        [b addTarget:s action:@selector(pickTapped:) forControlEvents:UIControlEventTouchUpInside];
        ARound(b, 14);
        if (i == cur) b.backgroundColor = [APrimary() colorWithAlphaComponent:0.16];
        [s.panel addSubview:b];
        if (i == cur) {
            UIImageView *ck = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"checkmark"]];
            ck.tintColor = APrimary();
            ck.frame = CGRectMake(w - 24 - 46, y + (rowH - 6 - 16) / 2, 16, 16);
            [s.panel addSubview:ck];
        }
        y += rowH;
    }

    objc_setAssociatedObject(s, "pick", [pick copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
    [host addSubview:s];
    GSheet = s;
    [s showSlide];
}

- (void)pickTapped:(UIButton *)b {
    void (^blk)(NSInteger) = objc_getAssociatedObject(self, "pick");
    NSInteger i = b.tag;
    [self dismissThen:^{ if (blk) blk(i); }];
}


#pragma mark - 长列表（模型列表）

+ (void)list:(NSArray<NSString *> *)items
       title:(NSString *)title
     current:(NSInteger)cur
        pick:(void (^)(NSInteger))pick {
    UIView *host = UIApplication.sharedApplication.keyWindow;
    if (!host || !items.count) return;
    ASheet *s = [[ASheet alloc] initWithFrame:host.bounds];
    [s buildDim];

    CGFloat w = host.bounds.size.width;
    CGFloat h = host.bounds.size.height;
    CGFloat hh = MIN(h * 0.72, 78 + items.count * 46 + 12);
    s.panelH = hh;
    s.hostH = h;
    s.items = items;
    s.currentIdx = cur;
    s.panel = [[UIView alloc] initWithFrame:[ASheet panelRectIn:host height:hh]];
    s.restRect = s.panel.frame;
    s.panel.backgroundColor = ASurfaceTop();
    ARound(s.panel, 24);
    [s addSubview:s.panel];

    [s.panel addSubview:ALabel(CGRectMake(20, 16, w - 150, 22), title, 15, UIFontWeightSemibold, AText())];
    UILabel *cnt = ALabel(CGRectMake(w - 24 - 110, 18, 90, 18),
                          [NSString stringWithFormat:@"共 %ld 个", (long)items.count],
                          11, UIFontWeightRegular, ASub());
    cnt.textAlignment = NSTextAlignmentRight;
    [s.panel addSubview:cnt];

    s.listTable = [[UITableView alloc] initWithFrame:CGRectMake(8, 52, w - 24 - 16, hh - 62)
                                              style:UITableViewStylePlain];
    s.listTable.backgroundColor = [UIColor clearColor];
    s.listTable.separatorStyle = UITableViewCellSeparatorStyleNone;
    s.listTable.rowHeight = 46;
    s.listTable.delegate = s;
    s.listTable.dataSource = s;
    s.listTable.showsVerticalScrollIndicator = YES;
    s.listTable.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    [s.panel addSubview:s.listTable];

    objc_setAssociatedObject(s, "pick", [pick copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
    [host addSubview:s];
    GSheet = s;
    [s showSlide];

    if (cur >= 0 && cur < (NSInteger)items.count) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [s.listTable scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:cur inSection:0]
                               atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
        });
    }
}

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)sec {
    return (NSInteger)_items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *cid = @"li";
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:cid];
    if (!c) {
        c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
        c.backgroundColor = [UIColor clearColor];
        c.contentView.backgroundColor = [UIColor clearColor];
        c.selectionStyle = UITableViewCellSelectionStyleNone;
        c.textLabel.font = [UIFont systemFontOfSize:14];
    }
    BOOL on = (ip.row == _currentIdx);
    c.textLabel.text = _items[(NSUInteger)ip.row];
    c.textLabel.textColor = on ? APrimary() : AText();
    c.textLabel.font = [UIFont systemFontOfSize:14 weight:(on ? UIFontWeightBold : UIFontWeightRegular)];
    c.accessoryType = on ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    c.tintColor = APrimary();
    c.backgroundColor = on ? [APrimary() colorWithAlphaComponent:0.14] : [UIColor clearColor];
    return c;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:NO];
    void (^blk)(NSInteger) = objc_getAssociatedObject(self, "pick");
    NSInteger i = ip.row;
    [self dismissThen:^{ if (blk) blk(i); }];
}

#pragma mark - 文本输入（确定键固定在面板顶部，键盘压不到）


+ (void)input:(NSString *)title
        value:(NSString *)value
       secure:(BOOL)secure
    multiline:(BOOL)multiline
         done:(void (^)(NSString *))done {
    UIView *host = UIApplication.sharedApplication.keyWindow;
    if (!host) return;
    ASheet *s = [[ASheet alloc] initWithFrame:host.bounds];
    [s buildDim];

    CGFloat w = host.bounds.size.width;
    CGFloat hh = multiline ? 250 : 152;
    s.panelH = hh;
    s.hostH = host.bounds.size.height;
    s.panel = [[UIView alloc] initWithFrame:[ASheet panelRectIn:host height:hh]];
    s.restRect = s.panel.frame;
    s.panel.backgroundColor = ASurfaceTop();
    ARound(s.panel, 24);
    [s addSubview:s.panel];

    [s.panel addSubview:ALabel(CGRectMake(20, 14, w - 190, 22), title, 15, UIFontWeightSemibold, AText())];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeCustom];
    cancel.frame = CGRectMake(w - 24 - 132, 8, 58, 34);
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    [cancel setTitleColor:ASub() forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    cancel.backgroundColor = ASurfaceHigh();
    ARound(cancel, 11);
    [cancel addTarget:s action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [s.panel addSubview:cancel];

    UIButton *ok = [UIButton buttonWithType:UIButtonTypeCustom];
    ok.frame = CGRectMake(w - 24 - 66, 8, 58, 34);
    [ok setTitle:@"确定" forState:UIControlStateNormal];
    [ok setTitleColor:AOnPrimary() forState:UIControlStateNormal];
    ok.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    ok.backgroundColor = APrimary();
    ARound(ok, 11);
    [ok addTarget:s action:@selector(okTapped) forControlEvents:UIControlEventTouchUpInside];
    [s.panel addSubview:ok];

    if (multiline) {
        s.field = [[UITextView alloc] initWithFrame:CGRectMake(16, 50, w - 56, hh - 62)];
        s.field.backgroundColor = ASurfaceHigh();
        s.field.textColor = AText();
        s.field.font = [UIFont systemFontOfSize:14];
        s.field.text = value ?: @"";
        s.field.tintColor = APrimary();
        s.field.keyboardAppearance = UIKeyboardAppearanceDark;
        ARound(s.field, 14);
        s.field.textContainerInset = UIEdgeInsetsMake(10, 10, 10, 10);
        [s.panel addSubview:s.field];
    } else {
        s.line = [[UITextField alloc] initWithFrame:CGRectMake(16, 50, w - 56, 44)];
        s.line.backgroundColor = ASurfaceHigh();
        s.line.textColor = AText();
        s.line.font = [UIFont systemFontOfSize:14];
        s.line.text = value ?: @"";
        s.line.secureTextEntry = secure;
        s.line.tintColor = APrimary();
        s.line.keyboardAppearance = UIKeyboardAppearanceDark;
        s.line.autocapitalizationType = UITextAutocapitalizationTypeNone;
        s.line.autocorrectionType = UITextAutocorrectionTypeNo;
        s.line.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 44)];
        s.line.leftViewMode = UITextFieldViewModeAlways;
        ARound(s.line, 14);
        [s.panel addSubview:s.line];
    }

    s.onText = [done copy];
    [host addSubview:s];
    GSheet = s;
    [s showFade];

    s.watchingKeyboard = YES;
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:s selector:@selector(kbShow:) name:UIKeyboardWillShowNotification object:nil];
    [nc addObserver:s selector:@selector(kbHide:) name:UIKeyboardWillHideNotification object:nil];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (multiline) [s.field becomeFirstResponder];
        else [s.line becomeFirstResponder];
    });
}

- (void)okTapped {
    NSString *t = _field ? _field.text : _line.text;
    void (^blk)(NSString *) = _onText;
    _onText = nil;
    [self dismissThen:^{ if (blk) blk(t ?: @""); }];
}

#pragma mark - 键盘

- (void)kbShow:(NSNotification *)n {
    if (!_watchingKeyboard) return;
    CGRect r = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat kb = r.size.height;
    CGFloat top = 8;
    if (@available(iOS 11.0, *)) {
        CGFloat s = UIApplication.sharedApplication.keyWindow.safeAreaInsets.top;
        if (s > 0) top = s + 6;
    }
    CGFloat y = MIN(_restRect.origin.y, self.hostH - kb - 10 - _panelH);
    y = MAX(top, y);
    CGRect target = CGRectMake(_restRect.origin.x, y, _restRect.size.width, _panelH);
    self.panel.transform = CGAffineTransformIdentity;
    [UIView animateWithDuration:0.24 animations:^{ self.panel.frame = target; }];
}

- (void)kbHide:(NSNotification *)n {
    if (!_watchingKeyboard) return;
    [UIView animateWithDuration:0.2 animations:^{ self.panel.frame = self.restRect; }];
}

#pragma mark - 关闭

- (void)dismiss {
    [self dismissThen:nil];
}

- (void)dismissThen:(void (^)(void))blk {
    [self endEditing:YES];
    [UIView animateWithDuration:0.22 animations:^{
        self.dim.alpha = 0;
        self.panel.transform = CGAffineTransformMakeTranslation(0, self.panelH + 80);
    } completion:^(BOOL f) {
        [self removeFromSuperview];
        if (GSheet == self) GSheet = nil;
        if (blk) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.02 * NSEC_PER_SEC)),
                                dispatch_get_main_queue(), blk);
    }];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
