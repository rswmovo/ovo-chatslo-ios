#import "LGUmbrella.h"

#pragma mark - 签到

@implementation CheckinViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"每日签到");
    CGFloat w = self.view.bounds.size.width;
    self.statLabel = LBL(CGRectMake(16, 100, w - 32, 60), @"加载中…", 14, UIFontWeightRegular, M3OnSurface());
    self.statLabel.numberOfLines = 3;
    [self.view addSubview:self.statLabel];
    [self.view addSubview:FILLED(CGRectMake(16, 168, w - 32, 46), @"签到", self, @selector(checkinTapped))];
    [self.view addSubview:LBL(CGRectMake(16, 224, w - 32, 18), @"连续签到榜", 12, UIFontWeightSemibold, M3Variant())];
    self.table = LGAddTable(self, self, CGRectMake(0, 248, w, self.view.bounds.size.height - 248));
    self.table.rowHeight = 52;
    NSDictionary *cached = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"lg.checkin.cache"];
    if (cached) { [self renderCheckin:cached]; }
    [self loadData];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)renderCheckin:(NSDictionary *)checkin {
    self.statLabel.text = [NSString stringWithFormat:@"当前连续 %@ 天 · 最长 %@ 天 · 累计 %@ 次\n今天%@签到",
                           STR(checkin[@"streak"]), STR(checkin[@"best"]), STR(checkin[@"total"]),
                           [checkin[@"today"] boolValue] ? @"已" : @"还没"];
}

- (void)loadData {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/checkin_my" completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *checkin = [json[@"checkin"] isKindOfClass:[NSDictionary class]] ? json[@"checkin"] : @{};
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.statLabel.text = [NSString stringWithFormat:@"当前连续 %@ 天 · 最长 %@ 天 · 累计 %@ 次\n今天%@签到",
                                    STR(checkin[@"streak"]), STR(checkin[@"best"]), STR(checkin[@"total"]),
                                    [checkin[@"today"] boolValue] ? @"已" : @"还没"];
        });
    }];
    [LGAPI get:@"/checkin_rank" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSArray *rank = [json[@"rank"] isKindOfClass:[NSArray class]] ? json[@"rank"] : @[];
            self_.rank = rank;
            [self_.table reloadData];
        });
    }];
}

- (void)checkinTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/checkin" body:@{} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast([json[@"already"] boolValue] ? @"今天已经签过了" : @"签到成功");
            [weakSelf loadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rank.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"rank"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"rank"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.rank[indexPath.row];
    cell.textLabel.text = [NSString stringWithFormat:@"%ld. %@", (long)(indexPath.row + 1), STR(row[@"name"])];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"连续 %@ 天 · 累计 %@ 次", STR(row[@"streak"]), STR(row[@"total"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

@end
