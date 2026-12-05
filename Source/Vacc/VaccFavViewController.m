#import "VaccFavViewController.h"

@implementation VaccFavViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"我的收藏");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.table.rowHeight = 92;
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vfav_list" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.list = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.list.count ? self.list.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"fav"];
    if (!self.list.count) {
        cell.textLabel.text = @"还没有收藏的视频";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        return cell;
    }
    NSDictionary *m = self.list[indexPath.row];
    NSString *content = STR(m[@"content"]);
    cell.textLabel.text = content.length ? content : @"收藏的视频";
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSDictionary *author = [m[@"author"] isKindOfClass:[NSDictionary class]] ? m[@"author"] : nil;
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(author[@"name"]).length ? STR(author[@"name"]) : @"视频号", LGTimeText([m[@"ts"] doubleValue])];
    cell.detailTextLabel.textColor = M3Variant();
    cell.backgroundColor = M3Container();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (!self.list.count) { return; }
    NSDictionary *m = self.list[indexPath.row];
    NSDictionary *video = [m[@"video"] isKindOfClass:[NSDictionary class]] ? m[@"video"] : ([m[@"video"] isKindOfClass:[NSString class]] ? @{@"url": m[@"video"]} : nil);
    if (!STR(video[@"url"]).length) { LGToast(@"这条收藏没有视频地址"); return; }
    MomentPlayerViewController *page = [[MomentPlayerViewController alloc] init];
    page.videoURLString = AbsoluteURL(video[@"url"]);
    page.moment = m;
    page.vaccName = self.vaccName;
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

@end
