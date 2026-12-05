#import "FeatureHubViewController.h"

@implementation FeatureHubViewController

- (NSArray *)entries {
    return @[
        @{@"title": @"表情商店", @"desc": @"表情包浏览 / 下载 / 上传", @"cls": @"StickerStoreViewController"},
        @{@"title": @"发布动态和视频", @"desc": @"/moments 发布，含图片、视频、可见范围", @"cls": @"PublishViewController"},
        @{@"title": @"我的资料", @"desc": @"昵称、头像、签名（/profile）", @"cls": @"ProfileEditViewController"},
        @{@"title": @"公告", @"desc": @"/announcement，管理员可发布", @"cls": @"AnnouncementViewController"},
        @{@"title": @"每日签到", @"desc": @"签到、连续天数、排行榜", @"cls": @"CheckinViewController"},
        @{@"title": @"黑名单", @"desc": @"/blocks /block /unblock", @"cls": @"BlockListViewController"},
        @{@"title": @"修改密码", @"desc": @"/change_password", @"cls": @"ChangePasswordViewController"},
        @{@"title": @"插件广场", @"desc": @"列表 / 我的 / 上传 / 审核", @"cls": @"PluginsViewController"},

        @{@"title": @"二维码登录", @"desc": @"/qr_new /qr_poll /qr_cancel", @"cls": @"QRLoginViewController"},
        @{@"title": @"更换字体", @"desc": @"上传字体文件并全局切换", @"cls": @"FontSettingsViewController"},
        @{@"title": @"关于", @"desc": @"版本信息与官方 QQ 群 1125435355", @"cls": @"AboutViewController"},
        @{@"title": @"自动更新", @"desc": @"从 GitHub 检查并下载新版本", @"symbol": @"arrow.triangle.2.circlepath", @"cls": @"LGUpdateViewController"},
        @{@"title": @"贡献者", @"desc": @"/contributors", @"cls": @"ContributorsViewController"},
        @{@"title": @"管理员", @"desc": @"封禁 / 下架 / 备份", @"cls": @"AdminViewController"}
    ];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"功能中心");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self entries].count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"hub"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"hub"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *entry = [self entries][indexPath.row];
    cell.textLabel.text = STR(entry[@"title"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = STR(entry[@"desc"]);
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *cls = STR([self entries][indexPath.row][@"cls"]);
    Class klass = NSClassFromString(cls);
    if (!klass) { LGToast(@"页面不存在"); return; }
    UIViewController *page = [[klass alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

@end
