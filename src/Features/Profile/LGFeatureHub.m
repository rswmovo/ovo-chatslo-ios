#import "LGUmbrella.h"
#import "Features/Settings/LGSettingKit.h"

#pragma mark - 功能中心

@implementation FeatureHubViewController

- (NSString *)pageTitle { return LGT(@"功能中心"); }

- (NSArray *)entries {
    return @[
        @{@"title": @"我的资料", @"desc": @"昵称、头像、签名", @"symbol": @"person.crop.circle.fill", @"cls": @"ProfileEditViewController"},
        @{@"title": @"修改密码", @"desc": @"账号安全", @"symbol": @"lock.rotation", @"cls": @"ChangePasswordViewController"},
        @{@"title": @"黑名单", @"desc": @"查看与解除拉黑", @"symbol": @"hand.raised.fill", @"cls": @"BlockListViewController"},
        @{@"title": @"公告", @"desc": @"查看系统公告", @"symbol": @"megaphone.fill", @"cls": @"AnnouncementViewController"},
        @{@"title": @"每日签到", @"desc": @"签到、连续天数、排行榜", @"symbol": @"checkmark.seal.fill", @"cls": @"CheckinViewController"},
        @{@"title": @"更换字体", @"desc": @"上传字体文件并全局切换", @"symbol": @"textformat", @"cls": @"FontSettingsViewController"},
        @{@"title": @"插件广场", @"desc": @"列表 / 我的 / 上传", @"symbol": @"puzzlepiece.extension.fill", @"cls": @"PluginsViewController"},
        @{@"title": @"关于", @"desc": @"版本信息与官方群", @"symbol": @"info.circle.fill", @"cls": @"AboutViewController"}
    ];
}

- (NSArray<LGSettingSection *> *)buildSections {
    NSArray *all = [self entries];
    NSArray *account = @[all[0], all[1], all[2]];
    NSArray *content = @[all[3], all[4]];
    NSArray *app = @[all[5], all[6], all[7]];

    NSMutableArray *sections = [NSMutableArray array];
    NSArray *groups = @[@[@"账号与安全", account], @[@"内容", content], @[@"应用", app]];
    for (NSArray *g in groups) {
        NSString *gtitle = g[0];
        NSMutableArray *rows = [NSMutableArray array];
        for (NSDictionary *e in g[1]) {
            NSString *clsName = STR(e[@"cls"]);
            LGSettingRow *row = [LGSettingRow title:STR(e[@"title"])
                                               sub:STR(e[@"desc"])
                                            symbol:STR(e[@"symbol"])
                                              tint:M3Primary()
                                               acc:LGSettingAccessoryChevron];
            __weak typeof(self) weakSelf = self;
            row.onTap = ^(LGSettingRow *r) { [weakSelf openClass:clsName]; };
            [rows addObject:row];
        }
        [sections addObject:[LGSettingSection title:gtitle rows:rows]];
    }
    return sections;
}

- (void)openClass:(NSString *)clsName {
    Class klass = NSClassFromString(clsName);
    if (!klass) { LGToast(@"页面不存在"); return; }
    UIViewController *page = [[klass alloc] init];
    if (!page) { LGToast(@"页面不存在"); return; }
    [self.navigationController pushViewController:page animated:YES];
}

@end
