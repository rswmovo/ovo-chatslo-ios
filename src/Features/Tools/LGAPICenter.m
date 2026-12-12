#import "LGUmbrella.h"

#pragma mark - 接口中心

@implementation APICenterViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 90, 34), @"接口中心", 24, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:LBL(CGRectMake(16, 88, w - 32, 20),
                             [NSString stringWithFormat:@"后端 0.php 全部 %lu 个接口，点进去填参数即可真实调用", (unsigned long)APICatalog().count],
                             11, UIFontWeightRegular, M3Variant())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 112, w, self.view.bounds.size.height - 112) style:UITableViewStylePlain];
    table.backgroundColor = [UIColor clearColor];
    table.separatorStyle = UITableViewCellSeparatorStyleNone;
    table.dataSource = self;
    table.delegate = self;
    table.rowHeight = 56;
    table.tag = 800;
    [self.view addSubview:table];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (NSArray *)groups {
    NSMutableArray *groups = [NSMutableArray array];
    for (NSString *name in @[@"消息", @"好友", @"群聊", @"视频与动态", @"表情", @"账号与系统", @"插件", @"素材与管理"]) {
        NSMutableArray *rows = [NSMutableArray array];
        for (NSDictionary *entry in APICatalog()) {
            if ([STR(entry[@"group"]) isEqualToString:name]) { [rows addObject:entry]; }
        }
        if (rows.count) { [groups addObject:@{@"name": name, @"rows": rows}]; }
    }
    return groups;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return [self groups].count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [[self groups][section][@"rows"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    NSDictionary *group = [self groups][section];
    return [NSString stringWithFormat:@"%@（%lu）", STR(group[@"name"]), (unsigned long)[group[@"rows"] count]];
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    UITableViewHeaderFooterView *header = (UITableViewHeaderFooterView *)view;
    header.textLabel.textColor = M3Primary();
    header.textLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"api"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"api"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *entry = [self groups][indexPath.section][@"rows"][indexPath.row];
    cell.textLabel.text = STR(entry[@"path"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSArray *fields = entry[@"fields"];
    cell.detailTextLabel.text = fields.count ? [NSString stringWithFormat:@"参数：%@", [fields componentsJoinedByString:@", "]] : @"无参数";
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *entry = [self groups][indexPath.section][@"rows"][indexPath.row];
    APIRequestViewController *page = [[APIRequestViewController alloc] initWithEntry:entry];
    [self.navigationController pushViewController:page animated:YES];
}

@end
