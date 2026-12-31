#import "ADrawer.h"

@interface ADrawer () <UITableViewDelegate, UITableViewDataSource>
@property (nonatomic, strong) UIView *dim;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *list;
@property (nonatomic, strong) AConv *current;
@property (nonatomic, strong) UIButton *gear;
@end

@implementation ADrawer

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        _list = [[AStore shared].convs copy];

        _dim = [[UIView alloc] initWithFrame:self.bounds];
        _dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.5];
        _dim.alpha = 0;
        [self addSubview:_dim];
        [_dim addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(hide)]];

        CGFloat w = MIN(310, frame.size.width * 0.84);
        _panel = [[UIView alloc] initWithFrame:CGRectMake(-w, 0, w, frame.size.height)];
        _panel.backgroundColor = ASurfaceTop();
        _panel.layer.shadowColor = [UIColor blackColor].CGColor;
        _panel.layer.shadowOpacity = 0.4;
        _panel.layer.shadowRadius = 18;
        _panel.layer.shadowOffset = CGSizeMake(4, 0);
        [self addSubview:_panel];

        UIEdgeInsets safe = UIEdgeInsetsZero;
        if (@available(iOS 11.0, *)) safe = UIApplication.sharedApplication.keyWindow.safeAreaInsets;
        CGFloat top = safe.top > 0 ? safe.top : 44;

        UILabel *t = ALabel(CGRectMake(20, top + 8, w - 90, 34), @"对话", 26, UIFontWeightBold, AText());
        [_panel addSubview:t];

        UIButton *nb = [UIButton buttonWithType:UIButtonTypeCustom];
        nb.frame = CGRectMake(w - 22 - 44, top + 8, 44, 36);
        [nb setImage:[UIImage systemImageNamed:@"plus.bubble"] forState:UIControlStateNormal];
        nb.tintColor = APrimary();
        nb.backgroundColor = [APrimary() colorWithAlphaComponent:0.14];
        ARound(nb, 12);
        [nb addTarget:self action:@selector(newTapped) forControlEvents:UIControlEventTouchUpInside];
        [_panel addSubview:nb];

        CGFloat bottomSafe = safe.bottom;
        CGFloat tableBottom = frame.size.height - bottomSafe - 64;

        _table = [[UITableView alloc] initWithFrame:CGRectMake(0, top + 50, w, tableBottom - top - 50)
                                              style:UITableViewStylePlain];
        _table.backgroundColor = [UIColor clearColor];
        _table.separatorStyle = UITableViewCellSeparatorStyleNone;
        _table.delegate = self;
        _table.dataSource = self;
        _table.rowHeight = 62;
        _table.contentInset = UIEdgeInsetsMake(4, 0, 10, 0);
        [_panel addSubview:_table];

        _gear = [UIButton buttonWithType:UIButtonTypeCustom];
        _gear.frame = CGRectMake(w - 22 - 46, frame.size.height - bottomSafe - 56, 46, 46);
        [_gear setImage:[UIImage systemImageNamed:@"gearshape"] forState:UIControlStateNormal];
        _gear.tintColor = AText();
        _gear.backgroundColor = ASurfaceHigh();
        ARound(_gear, 15);
        [_gear addTarget:self action:@selector(gearTapped) forControlEvents:UIControlEventTouchUpInside];
        [_panel addSubview:_gear];

        UILabel *vl = ALabel(CGRectMake(20, frame.size.height - bottomSafe - 44, 120, 20), @"OVO AI 1.15.5", 11,
                             UIFontWeightRegular, ASub());
        [_panel addSubview:vl];

        self.alpha = 1;
    }
    return self;
}

- (void)setCurrentConv:(AConv *)c {
    _current = c;
    [_table reloadData];
}

- (void)show {
    if (!self.superview) return;
    [UIView animateWithDuration:0.3 delay:0 usingSpringWithDamping:0.92 initialSpringVelocity:0.3
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.dim.alpha = 1;
        self.panel.transform = CGAffineTransformMakeTranslation(self.panel.bounds.size.width, 0);
    } completion:nil];
}

- (void)hide {
    [UIView animateWithDuration:0.24 animations:^{
        self.dim.alpha = 0;
        self.panel.transform = CGAffineTransformIdentity;
    } completion:^(BOOL f) { [self removeFromSuperview]; }];
}

- (void)newTapped { [self hideThen:^{ if (self.onNew) self.onNew(); }]; }
- (void)gearTapped { [self hideThen:^{ if (self.onSettings) self.onSettings(); }]; }

- (void)hideThen:(void (^)(void))blk {
    [UIView animateWithDuration:0.22 animations:^{
        self.dim.alpha = 0;
        self.panel.transform = CGAffineTransformIdentity;
    } completion:^(BOOL f) {
        [self removeFromSuperview];
        if (blk) blk();
    }];
}

#pragma mark 表格

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    return (NSInteger)_list.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *cid = @"row";
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:cid];
    if (!c) {
        c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
        c.backgroundColor = [UIColor clearColor];
        c.selectionStyle = UITableViewCellSelectionStyleNone;
        c.textLabel.textColor = AText();
        c.detailTextLabel.textColor = ASub();
    }
    AConv *cv = _list[(NSUInteger)ip.row];
    c.textLabel.text = cv.title.length ? cv.title : @"新对话";
    c.textLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    c.indentationLevel = 1;
    c.indentationWidth = 6;
    AMsg *last = cv.msgs.lastObject;
    NSString *sub = last.text.length ? last.text : @"（空）";
    if (sub.length > 18) sub = [[sub substringToIndex:18] stringByAppendingString:@"…"];
    c.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", ATimeText(last.stamp), sub];
    c.detailTextLabel.font = [UIFont systemFontOfSize:11];
    BOOL on = [_current.cid isEqualToString:cv.cid];
    c.contentView.backgroundColor = on ? [APrimary() colorWithAlphaComponent:0.14] : [UIColor clearColor];
    if (on) c.textLabel.textColor = APrimary();
    else c.textLabel.textColor = AText();
    return c;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:NO];
    AConv *cv = _list[(NSUInteger)ip.row];
    [self hideThen:^{ if (self.onPick) self.onPick(cv); }];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tv
    trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)ip {
    if (![[AStore shared] flag:@"behavior.swipeDelete"]) return nil;
    AConv *cv = _list[(NSUInteger)ip.row];
    UIContextualAction *del = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive
                                                                      title:@"删除"
                                                                    handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        if ([[AStore shared] flag:@"behavior.confirmDelete"]) {
            [ASheet options:@[ @"取消", @"删除" ] title:@"删除这段对话？" current:-1 pick:^(NSInteger i) {
                if (i == 1) {
                    if (self.onDelete) self.onDelete(cv);
                    self.list = [[AStore shared].convs copy];
                    [self.table reloadData];
                }
            }];
        } else {
            if (self.onDelete) self.onDelete(cv);
            self.list = [[AStore shared].convs copy];
            [self.table reloadData];
        }
        done(YES);
    }];
    del.backgroundColor = [UIColor colorWithRed:0.6 green:0.2 blue:0.24 alpha:1];
    return [UISwipeActionsConfiguration configurationWithActions:@[ del ]];
}

@end
