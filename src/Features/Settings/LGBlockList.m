#import "LGUmbrella.h"

#pragma mark - 黑名单

@implementation BlockListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"黑名单");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 200));
    self.emptyLabel = LBL(CGRectMake(24, 140, w - 48, 40), @"黑名单是空的（在好友列表点「⋯」拉黑）", 13, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];
    [self loadBlocks];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadBlocks {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/blocks" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.blocks = [json[@"blocks"] isKindOfClass:[NSArray class]] ? json[@"blocks"] : @[];
        self_.emptyLabel.hidden = self_.blocks.count > 0;
        [self_.table reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.blocks.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"block"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"block"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSString *uid = STR(self.blocks[indexPath.row]);
    NSDictionary *user = [LGChatStore shared].people[uid];
    cell.textLabel.text = [NSString stringWithFormat:@"%@（UID %@）", STR(user[@"name"]).length ? STR(user[@"name"]) : @"用户", uid];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    UIButton *unblock = BTN(CGRectMake(tableView.bounds.size.width - 86, 14, 70, 34), @"解除", self, @selector(unblockTapped:));
    unblock.tag = [uid integerValue];
    unblock.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [cell.contentView addSubview:unblock];
    return cell;
}

- (void)unblockTapped:(UIButton *)sender {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/unblock" body:@{@"uid": @(sender.tag)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : @"已解除");
            [weakSelf loadBlocks];
        });
    }];
}

@end
