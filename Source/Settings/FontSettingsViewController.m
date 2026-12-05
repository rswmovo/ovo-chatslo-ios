#import "FontSettingsViewController.h"

@implementation FontSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"更换字体");
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 104, w - 32, 40),
                              @"上传 .ttf / .otf 字体文件后即可全 App 切换；随时可恢复系统字体。",
                              12, UIFontWeightRegular, M3Variant())];
    self.preview = LBL(CGRectMake(16, 148, w - 32, 44), @"预览：Luma 聊天 字体效果 0123 ABCabc",
                       20, UIFontWeightRegular, M3OnSurface());
    self.preview.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.preview];
    self.table = LGAddTable(self, self, CGRectMake(0, 200, w, self.view.bounds.size.height - 200));
    self.table.rowHeight = 56;
    [self.view addSubview:FILLED(CGRectMake(16, self.view.bounds.size.height - 62, (w - 44) / 2, 46), @"上传字体", self, @selector(uploadTapped))];
    [self.view addSubview:BTN(CGRectMake(36 + (w - 44) / 2, self.view.bounds.size.height - 62, (w - 44) / 2, 46), @"恢复系统字体", self, @selector(resetTapped))];
    [self reloadFonts];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)reloadFonts {
    NSArray *installed = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFamilies"] ?: @[];
    BOOL hasCustom = LGSelectedFont().length > 0;
    NSMutableArray *rows = [NSMutableArray array];
    [rows addObject:@{@"title": @"系统默认", @"value": @"", @"checked": @(!hasCustom)}];
    for (NSString *family in installed) {
        [rows addObject:@{@"title": family, @"value": family, @"checked": @([LGSelectedFont() isEqualToString:family])}];
    }
    self.fonts = rows;
    [self.table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.fonts.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"font"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"font"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSDictionary *row = self.fonts[indexPath.row];
    cell.textLabel.text = STR(row[@"title"]);
    cell.accessoryType = [row[@"checked"] boolValue] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    NSString *resolved = LGResolveFontName(STR(row[@"value"]));
    cell.textLabel.font = resolved.length ? ([UIFont fontWithName:resolved size:15] ?: [UIFont systemFontOfSize:15])
                                         : [UIFont systemFontOfSize:15];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *family = STR(self.fonts[indexPath.row][@"value"]);
    if (family.length && !LGResolveFontName(family).length) {
        LGToast(@"这个字体没有注册成功，请重新上传字体文件");
        return;
    }
    if (family.length) { [[NSUserDefaults standardUserDefaults] setObject:family forKey:@"lg.fontName"]; }
    else { [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.fontName"]; }
    [[NSUserDefaults standardUserDefaults] synchronize];
    NSString *resolved = LGResolveFontName(family);
    self.preview.font = resolved.length ? ([UIFont fontWithName:resolved size:20] ?: [UIFont systemFontOfSize:20])
                                       : [UIFont systemFontOfSize:20];
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        LGApplyFontToView(window);
        [window setNeedsLayout];
        [window layoutIfNeeded];
    }
    [self.table reloadData];
    LGToast(family.length ? [NSString stringWithFormat:@"已切换到 %@", family] : @"已恢复系统字体");
}

- (void)uploadTapped {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[@"public.data"] inMode:UIDocumentPickerModeImport];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) { return; }
    NSString *ext = url.pathExtension.lowercaseString;
    if (!([ext isEqualToString:@"ttf"] || [ext isEqualToString:@"otf"] || [ext isEqualToString:@"ttc"])) {
        LGToast(@"只支持 ttf / otf / ttc 字体文件");
        return;
    }
    NSString *dir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dst = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"font-%@.%@", [[NSUUID UUID] UUIDString], ext]];
    NSError *copyError = nil;
    [[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:dst] error:&copyError];
    if (copyError) { LGToast(@"复制失败，请重试"); return; }
    NSArray *before = [UIFont familyNames];
    CFErrorRef cfError = NULL;
    BOOL ok = CTFontManagerRegisterFontsForURL((__bridge CFURLRef)[NSURL fileURLWithPath:dst], kCTFontManagerScopeProcess, &cfError);
    if (!ok) { LGToast(@"字体注册失败，文件可能损坏"); return; }
    NSMutableArray *newFamilies = [NSMutableArray array];
    for (NSString *family in [UIFont familyNames]) { if (![before containsObject:family]) { [newFamilies addObject:family]; } }
    NSMutableArray *stored = [[[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFamilies"] mutableCopy] ?: [NSMutableArray array];
    for (NSString *family in newFamilies) { if (![stored containsObject:family]) { [stored addObject:family]; } }
    [[NSUserDefaults standardUserDefaults] setObject:stored forKey:@"lg.fontFamilies"];
    NSMutableArray *files = [[[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFiles"] mutableCopy] ?: [NSMutableArray array];
    if (![files containsObject:dst]) { [files addObject:dst]; }
    [[NSUserDefaults standardUserDefaults] setObject:files forKey:@"lg.fontFiles"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self reloadFonts];
    LGToast(newFamilies.count ? [NSString stringWithFormat:@"已安装：%@", newFamilies.firstObject] : @"字体已安装");
}

@end
