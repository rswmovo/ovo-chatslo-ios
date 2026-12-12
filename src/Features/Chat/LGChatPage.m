#import "LGUmbrella.h"

#pragma mark - 聊天页




#pragma mark - 消息长按浮层菜单（贴气泡弹出，不用系统底部栏）


@implementation LGContextMenuView {
    UIView *_card;
    NSArray *_items;
}

+ (void)showInView:(UIView *)host anchor:(CGRect)anchor items:(NSArray<NSDictionary *> *)items
           handler:(void (^)(NSInteger index))handler {
    UIView *window = host.window ?: host;
    LGContextMenuView *menu = [[LGContextMenuView alloc] initWithFrame:window.bounds];
    menu->_items = items;
    menu.onPick = handler;
    [window addSubview:menu];
    [menu buildCardWithAnchor:anchor];
    menu.alpha = 0;
    [UIView animateWithDuration:0.14 animations:^{ menu.alpha = 1; }];
}

- (void)buildCardWithAnchor:(CGRect)anchor {
    self.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.04];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismiss)];
    [self addGestureRecognizer:tap];

    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    CGFloat cardW = 168, rowH = 42, pad = 6;
    CGFloat cardH = _items.count * rowH + pad * 2;
    CGFloat x = (CGRectGetMidX(anchor) > w / 2) ? CGRectGetMinX(anchor) - cardW - 10 : CGRectGetMaxX(anchor) + 10;
    if (x < 10) { x = CGRectGetMaxX(anchor) + 10; }
    if (x + cardW > w - 10) { x = CGRectGetMinX(anchor) - cardW - 10; }
    if (x < 10) { x = 10; }
    CGFloat y = CGRectGetMidY(anchor) - cardH / 2;
    y = MAX(14, MIN(y, h - cardH - 14));

    _card = [[UIView alloc] initWithFrame:CGRectMake(x, y, cardW, cardH)];
    _card.backgroundColor = M3Container();
    _card.layer.cornerRadius = 16;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    _card.layer.shadowColor = [UIColor blackColor].CGColor;
    _card.layer.shadowOpacity = 0.18;
    _card.layer.shadowRadius = 20;
    _card.layer.shadowOffset = CGSizeMake(0, 8);
    [self addSubview:_card];

    for (NSInteger i = 0; i < (NSInteger)_items.count; i++) {
        NSDictionary *item = _items[i];
        BOOL danger = [item[@"danger"] boolValue];
        UIButton *row = [UIButton buttonWithType:UIButtonTypeSystem];
        row.frame = CGRectMake(pad, pad + i * rowH, cardW - pad * 2, rowH - 2);
        row.tag = i;
        row.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        row.contentEdgeInsets = UIEdgeInsetsMake(0, 8, 0, 8);
        UIImage *ic = [UIImage systemImageNamed:STR(item[@"icon"])];
        if (ic) { [row setImage:ic forState:UIControlStateNormal]; }
        [row setTitle:[NSString stringWithFormat:@"  %@", STR(item[@"title"])] forState:UIControlStateNormal];
        UIColor *tint = danger ? [UIColor colorWithRed:0.90 green:0.24 blue:0.28 alpha:1.0] : M3OnSurface();
        row.tintColor = danger ? tint : M3Primary();
        [row setTitleColor:tint forState:UIControlStateNormal];
        row.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        row.layer.cornerRadius = 10;
        row.layer.cornerCurve = kCACornerCurveContinuous;
        [row addTarget:self action:@selector(rowTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_card addSubview:row];
    }

    _card.transform = CGAffineTransformMakeScale(0.9, 0.9);
    [UIView animateWithDuration:0.18 delay:0 usingSpringWithDamping:0.86 initialSpringVelocity:0.3
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self->_card.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)rowTapped:(UIButton *)sender {
    NSInteger index = sender.tag;
    void (^pick)(NSInteger) = self.onPick;
    [self dismiss];
    if (pick) { pick(index); }
}

- (void)dismiss {
    [UIView animateWithDuration:0.12 animations:^{ self.alpha = 0; } completion:^(BOOL finished) {
        [self removeFromSuperview];
    }];
}

@end


#pragma mark - 转发（自绘，不用系统弹窗）


@implementation LGForwardViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 96)];
    bar.backgroundColor = M3Surface();
    [self.view addSubview:bar];

    UIButton *cancel = BTN(CGRectMake(8, 50, 58, 36), @"取消", self, @selector(closeTapped));
    cancel.backgroundColor = [UIColor clearColor];
    cancel.layer.cornerRadius = 0;
    [cancel setTitleColor:M3Primary() forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    [bar addSubview:cancel];

    UILabel *title = LBL(CGRectMake(80, 54, w - 160, 28), @"转发给", 17, UIFontWeightSemibold, M3OnSurface());
    title.textAlignment = NSTextAlignmentCenter;
    [bar addSubview:title];

    self.search = FIELD(CGRectMake(16, 100, w - 32, 40), @"搜索好友", NO);
    self.search.delegate = self;
    [self.search addTarget:self action:@selector(searchChanged) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:self.search];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 152, w, self.view.bounds.size.height - 152 - 96)
                                              style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 64;
    [self.view addSubview:self.table];

    self.sendButton = FILLED(CGRectMake(16, self.view.bounds.size.height - 74, w - 32, 48), @"发送", self, @selector(sendTapped));
    self.sendButton.alpha = 0.45;
    self.sendButton.enabled = NO;
    [self.view addSubview:self.sendButton];

    self.picked = [NSMutableArray array];
    self.friends = @[];
    [self loadFriends];
}

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)loadFriends {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *list = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        self_.friends = list;
        [self_.table reloadData];
    }];
}

- (void)searchChanged {
    self.keyword = [self.search.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self.table reloadData];
}

- (NSArray *)shownFriends {
    if (!self.keyword.length) { return self.friends; }
    NSMutableArray *out = [NSMutableArray array];
    for (NSDictionary *u in self.friends) {
        NSString *name = LGRemarkGet([u[@"id"] integerValue]) ?: STR(u[@"name"]);
        if ([name rangeOfString:self.keyword options:NSCaseInsensitiveSearch].location != NSNotFound) { [out addObject:u]; }
    }
    return out;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self shownFriends].count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"fwd";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UIImageView *av = [[UIImageView alloc] initWithFrame:CGRectMake(16, 12, 42, 42)];
        av.tag = 9101;
        av.layer.cornerRadius = 21;
        av.layer.cornerCurve = kCACornerCurveContinuous;
        av.clipsToBounds = YES;
        av.contentMode = UIViewContentModeScaleAspectFill;
        av.backgroundColor = M3PrimaryContainer();
        [cell.contentView addSubview:av];
        UILabel *nm = LBL(CGRectMake(70, 0, tableView.bounds.size.width - 140, 64), @"", 15, UIFontWeightMedium, M3OnSurface());
        nm.tag = 9102;
        [cell.contentView addSubview:nm];
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(tableView.bounds.size.width - 44, 20, 24, 24)];
        dot.tag = 9103;
        dot.layer.cornerRadius = 12;
        dot.layer.borderWidth = 1.2;
        dot.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.5].CGColor;
        [cell.contentView addSubview:dot];
        UILabel *tick = LBL(dot.bounds, @"✓", 13, UIFontWeightBold, [UIColor whiteColor]);
        tick.tag = 9104;
        tick.textAlignment = NSTextAlignmentCenter;
        tick.hidden = YES;
        [dot addSubview:tick];
    }
    NSDictionary *u = [self shownFriends][indexPath.row];
    NSInteger uid = [u[@"id"] integerValue];
    NSString *name = LGRemarkGet(uid) ?: STR(u[@"name"]);
    if (!name.length) { name = [NSString stringWithFormat:@"UID %ld", (long)uid]; }
    UILabel *nm = (UILabel *)[cell.contentView viewWithTag:9102];
    nm.text = name;
    UIImageView *av = (UIImageView *)[cell.contentView viewWithTag:9101];
    av.image = nil;
    UILabel *tick = (UILabel *)[cell.contentView viewWithTag:9104];
    UIView *dot = [cell.contentView viewWithTag:9103];
    BOOL on = [self.picked containsObject:@(uid)];
    dot.backgroundColor = on ? M3Primary() : [UIColor clearColor];
    dot.layer.borderColor = on ? M3Primary().CGColor : [M3Variant() colorWithAlphaComponent:0.5].CGColor;
    tick.hidden = !on;
    NSString *avatar = AbsoluteURL(STR(u[@"avatar"]));
    if (avatar.length) {
        [LGMedia imageFor:avatar completion:^(UIImage *image) {
            if (image) { av.image = image; }
        }];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *u = [self shownFriends][indexPath.row];
    NSNumber *uid = @([u[@"id"] integerValue]);
    if ([self.picked containsObject:uid]) { [self.picked removeObject:uid]; }
    else { [self.picked addObject:uid]; }
    BOOL can = self.picked.count > 0;
    self.sendButton.enabled = can;
    self.sendButton.alpha = can ? 1.0 : 0.45;
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)sendTapped {
    if (!self.picked.count) { return; }
    NSArray *ids = [self.picked copy];
    NSString *text = self.text ?: @"";
    __weak typeof(self) weakSelf = self;
    __block NSInteger left = (NSInteger)ids.count;
    __block BOOL anyOk = NO;
    NSString *fwdType = STR(self.payload[@"type"]);
    if (!fwdType.length) { fwdType = @"text"; }
    NSDictionary *extra = [self.payload[@"extra"] isKindOfClass:[NSDictionary class]] ? self.payload[@"extra"] : @{};
    for (NSNumber *uid in ids) {
        NSMutableDictionary *body = [NSMutableDictionary dictionary];
        body[@"to"] = uid;
        body[@"content"] = text;
        body[@"type"] = fwdType;
        [extra enumerateKeysAndObjectsUsingBlock:^(id k, id v, BOOL *stop) { body[k] = v; }];
        [LGAPI post:@"/send" body:body
         completion:^(NSDictionary *json, NSError *error) {
            if (!error && [json[@"ok"] boolValue] != NO) { anyOk = YES; }
            left -= 1;
            if (left > 0) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (self_.onDone) { self_.onDone(anyOk); }
                [self_ dismissViewControllerAnimated:YES completion:^{
                    LGToast(anyOk ? @"已转发" : @"转发失败");
                }];
            });
        }];
    }
}

@end
