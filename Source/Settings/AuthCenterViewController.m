#import "AuthCenterViewController.h"

@implementation AuthCenterViewController

- (NSArray *)authorizedApps {
    NSMutableArray *apps = [NSMutableArray array];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults boolForKey:@"lg.toolbox.authorized"]) {
        [apps addObject:@{@"name": @"OVO 工具箱", @"bundle": @"ovotoolbox://", @"desc": @"全部工具已解锁"}];
    }
    NSArray *extra = [defaults arrayForKey:@"lg.auth.apps"];
    if ([extra isKindOfClass:[NSArray class]]) {
        for (NSDictionary *item in extra) {
            if (![item isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *name = STR(item[@"name"]);
            if (!name.length) { continue; }
            [apps addObject:@{@"name": name, @"bundle": STR(item[@"bundle"]), @"desc": STR(item[@"desc"])}];
        }
    }
    return apps;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"授权管理";
    self.view.backgroundColor = M3Surface();
    self.apps = [self authorizedApps];
    CGFloat w = self.view.bounds.size.width;
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, self.view.bounds.size.height) style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];

    if (!self.apps.count) {
        UILabel *empty = LBL(CGRectMake(32, 120, w - 64, 60), @"暂无已授权的应用", 15, UIFontWeightMedium, M3Variant());
        empty.textAlignment = NSTextAlignmentCenter;
        empty.numberOfLines = 2;
        [self.view addSubview:empty];
        self.table.hidden = YES;
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.apps.count; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.apps.count ? @"已授权的应用" : nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"auth"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"auth"]; }
    NSDictionary *app = self.apps[indexPath.row];
    cell.textLabel.text = STR(app[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3OnSurface();
    NSString *desc = STR(app[@"desc"]);
    NSString *bundle = STR(app[@"bundle"]);
    cell.detailTextLabel.text = desc.length ? [NSString stringWithFormat:@"%@ · %@", desc, bundle] : bundle;
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    cell.imageView.image = [UIImage systemImageNamed:@"checkmark.shield.fill"];
    cell.imageView.tintColor = M3Primary();
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    return cell;
}

@end
