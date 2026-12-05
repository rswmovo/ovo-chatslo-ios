#import "AppearanceViewController.h"

@implementation AppearanceViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"界面美化");
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 108, w - 32, 40),
                              @"主题、语言与底部导航栏样式，点击立即生效。",
                              12, UIFontWeightRegular, M3Variant())];
    UITableView *table = LGAddTable(self, self, CGRectMake(0, 152, w, self.view.bounds.size.height - 152));
    table.rowHeight = 66;
    self.table = table;
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)materialIconsToggle:(UISwitch *)sender {
    if (!sender.on) {
        [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"lg.matIcons"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self.table reloadData];
        LGRequestReload();
        return;
    }
    LGToast(@"正在下载 Material 图标库…");
    __weak typeof(self) weakSelf = self;
    LGDownloadMaterialIcons(^(BOOL ok) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!ok) {
            if (!LGMaterialIconsRegister()) {
                sender.on = NO;
                [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"lg.matIcons"];
                LGToast(@"图标库下载失败，请检查网络后重试");
                return;
            }
            LGToast(@"下载失败，已改用内置图标库");
        } else {
            LGToast(@"图标库已应用");
        }
        [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:@"lg.matIcons"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self_.table reloadData];
        LGRequestReload();
    });
}

- (void)dynamicToggle:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setInteger:sender.on ? 1 : 0 forKey:@"lg.dynamicColor"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    if (sender.on) { LGRefreshSeedFromAvatar(); }
    LGRequestReload();
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 5; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) { return LGT(@"主题"); }
    if (section == 1) { return LGT(@"语言"); }
    if (section == 2) { return @"设计语言"; }
    if (section == 3) { return @"图标风格"; }
    return @"底部导航栏";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) { return 4; }
    if (section == 1) { return 1; }
    if (section == 2) { return 2; }
    if (section == 3) { return 1; }
    return 10;
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    if ([view isKindOfClass:[UITableViewHeaderFooterView class]]) {
        UITableViewHeaderFooterView *header = (UITableViewHeaderFooterView *)view;
        header.textLabel.textColor = M3Variant();
        header.textLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        header.contentView.backgroundColor = [UIColor clearColor];
    }
}

- (NSArray *)barNames {
    return @[@"悬浮底栏", @"Flexible navigation bar", @"玻璃胶囊", @"极简下划线", @"圆角宽条",
             @"通栏下划线", @"极窄胶囊", @"高光玻璃条", @"卡片式", @"圆形按钮"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"appearance"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"appearance"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        [UISwitch appearance].onTintColor = M3Primary();
        cell.detailTextLabel.textColor = M3Variant();
        cell.detailTextLabel.numberOfLines = 2;
    }
    NSInteger theme = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.theme"];
    if (indexPath.section == 0) {
        if (indexPath.row == 3) {
            cell.textLabel.text = @"动态取色（跟头像）";
            cell.detailTextLabel.text = @"从头像提取主色，重算整套 Material 配色";
            UISwitch *toggle = [[UISwitch alloc] init];
            toggle.onTintColor = M3Primary();
            toggle.on = LGDynamicColor();
            toggle.tag = 9100;
            [toggle addTarget:self action:@selector(dynamicToggle:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = toggle;
            cell.accessoryType = UITableViewCellAccessoryNone;
            return cell;
        }
        NSArray *names = @[LGT(@"跟随系统"), LGT(@"浅色"), LGT(@"深色")];
        cell.textLabel.text = names[indexPath.row];
        cell.detailTextLabel.text = @[@"自动跟随系统外观", @"始终使用浅色界面", @"始终使用深色界面"][indexPath.row];
        cell.accessoryType = (indexPath.row == theme) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        return cell;
    }
    if (indexPath.section == 1) {
        NSString *code = LGLanguage();
        NSDictionary *labels = @{@"zh-Hans": @"简体中文", @"zh-Hant": @"繁體中文", @"en": @"English",
                                 @"ja": @"日本語", @"ko": @"한국어", @"fr": @"Français",
                                 @"de": @"Deutsch", @"es": @"Español", @"ru": @"Русский", @"ar": @"العربية"};
        cell.textLabel.text = LGT(@"语言");
        cell.detailTextLabel.text = labels[code] ?: code;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    if (indexPath.section == 2) {
        NSInteger design = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.designM3"];
        cell.textLabel.text = indexPath.row == 0 ? @"系统原生（iOS）" : @"Material 3（全局）";
        cell.detailTextLabel.text = indexPath.row == 0
            ? @"胶囊按钮、圆角输入框、原生列表"
            : @"方块按钮、描边输入框、扁平大标题，整站切到 M3";
        cell.accessoryType = (indexPath.row == design) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        return cell;
    }
    if (indexPath.section == 3) {
        cell.textLabel.text = @"Material 3 图标";
        cell.detailTextLabel.text = LGMatIconsEnabled()
            ? @"已启用 · 使用的是 Material Icons 字体"
            : @"开启后自动下载图标库并替换全站图标";
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.onTintColor = M3Primary();
        toggle.on = LGMatIconsEnabled() && gMaterialIconsReady;
        [toggle addTarget:self action:@selector(materialIconsToggle:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        cell.accessoryType = UITableViewCellAccessoryNone;
        return cell;
    }
    NSInteger style = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.barStyle"];
    NSArray *descs = @[@"圆角胶囊、两侧留白、投影明显（默认）",
                       @"贴底通栏、毛玻璃背景、上圆角",
                       @"半透明磨砂胶囊、细描边、轻投影",
                       @"透明底只显图标，选中项底部一条短线",
                       @"加宽圆角条，选中项用方块高亮",
                       @"整条贴底、无圆角，选中项整格下划线",
                       @"更矮更窄的细胶囊，图标与文字都变小",
                       @"毛玻璃加顶部渐变高光，像一层薄玻璃",
                       @"透明底，每个 Tab 是独立小卡片",
                       @"只留圆形图标按钮，选中项套一个圆环"];
    cell.textLabel.text = ([self barNames])[indexPath.row];
    cell.detailTextLabel.text = descs[indexPath.row];
    cell.accessoryType = (indexPath.row == style) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (void)applyTheme:(NSInteger)theme {
    [[NSUserDefaults standardUserDefaults] setInteger:theme forKey:@"lg.theme"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    UIUserInterfaceStyle style = UIUserInterfaceStyleUnspecified;
    if (theme == 1) { style = UIUserInterfaceStyleLight; }
    else if (theme == 2) { style = UIUserInterfaceStyleDark; }
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        window.overrideUserInterfaceStyle = style;
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) {
        [self applyTheme:indexPath.row];
        [tableView reloadData];
        LGToast(@[LGT(@"跟随系统"), LGT(@"浅色"), LGT(@"深色")][indexPath.row]);
        return;
    }
    if (indexPath.section == 1) {
        LanguageViewController *page = [[LanguageViewController alloc] init];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    if (indexPath.section == 0 && indexPath.row == 3) { return; }
    if (indexPath.section == 2) {
        [[NSUserDefaults standardUserDefaults] setInteger:indexPath.row forKey:@"lg.designM3"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [tableView reloadData];
        LGRequestReload();
        return;
    }
    if (indexPath.section == 3) { return; }
    if (indexPath.section != 4) { return; }
    [[NSUserDefaults standardUserDefaults] setInteger:indexPath.row forKey:@"lg.barStyle"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGBarStyleChanged" object:nil];
    [tableView reloadData];
    LGToast([NSString stringWithFormat:@"已切换为 %@", ([self barNames])[indexPath.row]]);
}

@end
