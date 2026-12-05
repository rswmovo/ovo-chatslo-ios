#import "VaccNotifViewController.h"

@implementation VaccNotifViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"视频号通知");
    CGFloat w = self.view.bounds.size.width;
    UIButton *all = BTN(CGRectMake(w - 104, 54, 92, 32), @"全部已读", self, @selector(readAll));
    all.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:all];
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 100));
    self.table.rowHeight = 76;
    self.emptyLabel = LBL(CGRectMake(20, 200, w - 40, 30), @"", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vnotif" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.list = [json[@"notifs"] isKindOfClass:[NSArray class]] ? json[@"notifs"] : @[];
            self_.emptyLabel.text = self_.list.count ? @"" : @"暂时没有通知";
            [self_.table reloadData];
        });
    }];
}

- (void)readAll {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/vnotif" body:@{@"all": @YES} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            [self_ load];
            LGToast(@"已全部标为已读");
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.list.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"notif"];
    NSDictionary *n = self.list[indexPath.row];
    NSString *text = STR(n[@"text"]);
    NSString *fromName = STR(n[@"from_name"]);
    cell.textLabel.text = fromName.length ? [NSString stringWithFormat:@"%@ %@", fromName, text] : text;
    cell.textLabel.font = [UIFont systemFontOfSize:14 weight:([n[@"read"] boolValue] ? UIFontWeightRegular : UIFontWeightSemibold)];
    cell.detailTextLabel.text = LGTimeText([n[@"ts"] doubleValue]);
    cell.detailTextLabel.textColor = M3Variant();
    cell.backgroundColor = M3Container();
    cell.accessoryView = [n[@"read"] boolValue] ? nil : [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 8)];
    if (![n[@"read"] boolValue]) {
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 8)];
        dot.backgroundColor = [UIColor colorWithRed:1 green:0.18 blue:0.33 alpha:1];
        dot.layer.cornerRadius = 4;
        cell.accessoryView = dot;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *n = self.list[indexPath.row];
    NSString *nid = STR(n[@"id"]);
    if (nid.length) {
        [LGAPI post:@"/vnotif" body:@{@"id": nid} completion:^(NSDictionary *json, NSError *error) { }];
    }
    [self load];
}

@end
