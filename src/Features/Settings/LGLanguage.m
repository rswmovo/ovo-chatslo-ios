#import "LGUmbrella.h"

#pragma mark - 语言选择

@implementation LanguageViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"语言");
    CGFloat w = self.view.bounds.size.width;
    UITableView *table = LGAddTable(self, self, CGRectMake(0, 104, w, self.view.bounds.size.height - 104));
    table.rowHeight = 64;
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSArray *)languageCodes {
    return @[@"zh-Hans", @"zh-Hant", @"en", @"ja", @"ko", @"fr", @"de", @"es", @"ru", @"ar"];
}

- (NSArray *)languageNames {
    return @[@"简体中文", @"繁體中文", @"English", @"日本語", @"한국어",
             @"Français", @"Deutsch", @"Español", @"Русский", @"العربية"];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return 10; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"lang"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"lang"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSArray *codes = self.languageCodes;
    NSArray *names = self.languageNames;
    NSString *code = LGLanguage();
    cell.textLabel.text = names[indexPath.row];
    cell.detailTextLabel.text = codes[indexPath.row];
    cell.accessoryType = [code isEqualToString:codes[indexPath.row]] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray *codes = self.languageCodes;
    NSString *code = codes[indexPath.row];
    [[NSUserDefaults standardUserDefaults] setObject:code forKey:@"lg.lang"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [tableView reloadData];
    LGRequestReload();
}

@end
