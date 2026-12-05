#import "BuddyViewController.h"

@implementation BuddyViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"搭子投稿");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 200));
    self.table.rowHeight = 74;

    self.submitButton = FILLED(CGRectMake(16, self.view.bounds.size.height - 92, w - 32, 46), @"写一条投稿", self, @selector(formTapped));
    [self.view addSubview:self.submitButton];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/buddy_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.items = [json[@"buddies"] isKindOfClass:[NSArray class]] ? json[@"buddies"] : @[];
        [self_.table reloadData];
    }];
}

- (void)formTapped {
    BuddyFormViewController *page = [[BuddyFormViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^{ [weakSelf load]; };
    [self.navigationController pushViewController:page animated:YES];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count ? self.items.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.items.count) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"empty"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.text = @"还没有人投稿";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    }
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"buddy"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"buddy"];
    }
    cell.backgroundColor = M3Container();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSDictionary *row = self.items[indexPath.row];
    NSString *name = STR(row[@"name"]);
    NSString *tagline = STR(row[@"tagline"]);
    cell.textLabel.text = tagline.length ? tagline : (name.length ? name : @"未命名投稿");
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3OnSurface();

    NSMutableArray *tags = [NSMutableArray array];
    if ([row[@"tags"] isKindOfClass:[NSArray class]]) {
        for (id tag in row[@"tags"]) { if (STR(tag).length) { [tags addObject:STR(tag)]; } }
    }
    NSMutableString *detail = [NSMutableString string];
    if (name.length) { [detail appendFormat:@"%@  ", name]; }
    if (tags.count) { [detail appendFormat:@"#%@", [tags componentsJoinedByString:@" #"]]; }
    if ([row[@"online"] boolValue]) { [detail appendString:@"  ● 在线"]; }
    cell.detailTextLabel.text = detail.length ? detail : @"";
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    return cell;
}

@end
