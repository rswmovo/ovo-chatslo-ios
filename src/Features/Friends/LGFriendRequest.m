#import "LGUmbrella.h"

#pragma mark - 好友请求


@implementation LGRequestsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIButton *back = BTN(CGRectMake(10, 52, 40, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [self.view addSubview:back];
    [self.view addSubview:LBL(CGRectMake(56, 56, w - 76, 30), @"好友请求", 20, UIFontWeightBold, M3OnSurface())];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 100, w, self.view.bounds.size.height - 100) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 70;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friend_reqs" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *list = [json[@"requests"] isKindOfClass:[NSArray class]] ? json[@"requests"] : @[];
        dispatch_async(dispatch_get_main_queue(), ^{
            self_.rows = list;
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return MAX(1, (NSInteger)self.rows.count);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    CGFloat w = tableView.bounds.size.width;
    if (!self.rows.count) {
        UILabel *empty = LBL(CGRectMake(0, 40, w, 24), @"没有新的好友请求", 13, UIFontWeightRegular, M3Variant());
        empty.textAlignment = NSTextAlignmentCenter;
        [cell.contentView addSubview:empty];
        return cell;
    }
    NSDictionary *req = self.rows[indexPath.row];
    NSDictionary *user = [req[@"user"] isKindOfClass:[NSDictionary class]] ? req[@"user"] : @{};
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 5, w - 32, 60)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(12, 10, 40, 40)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 20;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [card addSubview:avatar];
    NSString *name = STR(user[@"name"]);
    UILabel *initial = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?", 16, UIFontWeightSemibold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:initial];
    NSString *avatarURL = AbsoluteURL(STR(user[@"avatar"]));
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (image) { avatar.image = image; initial.text = @""; }
        }];
    }
    [card addSubview:LBL(CGRectMake(62, 10, w - 210, 20), name.length ? name : @"用户", 15, UIFontWeightSemibold, M3OnSurface())];
    NSString *msg = STR(req[@"msg"]);
    [card addSubview:LBL(CGRectMake(62, 30, w - 210, 18), msg.length ? msg : @"请求加你为好友", 11, UIFontWeightRegular, M3Variant())];

    UIButton *accept = FILLED(CGRectMake(w - 152, 14, 58, 32), @"接受", self, @selector(acceptTapped:));
    accept.tag = indexPath.row;
    accept.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [card addSubview:accept];
    UIButton *reject = BTN(CGRectMake(w - 88, 14, 44, 32), @"拒绝", self, @selector(rejectTapped:));
    reject.tag = indexPath.row;
    [card addSubview:reject];
    return cell;
}

- (void)acceptTapped:(UIButton *)sender { [self respond:@"/friend_accept" index:sender.tag done:@"已添加"]; }
- (void)rejectTapped:(UIButton *)sender { [self respond:@"/friend_reject" index:sender.tag done:@"已拒绝"]; }

- (void)respond:(NSString *)path index:(NSInteger)index done:(NSString *)text {
    if (index < 0 || index >= (NSInteger)self.rows.count) { return; }
    NSInteger from = [self.rows[index][@"from"] integerValue];
    if (from <= 0) { return; }
    [LGAPI post:path body:@{@"from": @(from)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : text);
            [self load];
        });
    }];
}

@end
