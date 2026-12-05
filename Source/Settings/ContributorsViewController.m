#import "ContributorsViewController.h"

@implementation ContributorsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"贡献者");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.status = LBL(CGRectMake(16, 160, self.view.bounds.size.width - 32, 60), @"加载中…", 13, UIFontWeightRegular, M3Variant());
    self.status.textAlignment = NSTextAlignmentCenter;
    self.status.numberOfLines = 0;
    self.status.userInteractionEnabled = YES;
    [self.status addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(retryTapped)]];
    [self.view addSubview:self.status];
    [self loadContributors];
}

- (void)loadContributors {
    self.status.text = @"加载中…";
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/contributors" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                self_.items = @[];
                self_.status.text = [NSString stringWithFormat:@"加载失败：%@\n点这里重试", reason.length ? reason : @"网络异常"];
                [self_.table reloadData];
                return;
            }
            self_.items = [json[@"list"] isKindOfClass:[NSArray class]] ? json[@"list"] : @[];
            self_.status.text = self_.items.count ? @"" : @"还没有贡献者";
            [self_.table reloadData];
        });
    }];
}

- (void)retryTapped { [self loadContributors]; }

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"contrib"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"contrib"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(row[@"tag"]), STR(row[@"bio"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    NSString *avatar = AbsoluteURL(row[@"avatar"]);
    if (avatar.length) { [LGMedia imageFor:avatar completion:^(UIImage *img) { if (img) { cell.imageView.image = img; [cell setNeedsLayout]; } }]; }
    return cell;
}

@end
