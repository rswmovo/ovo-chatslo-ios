#import "LGUmbrella.h"
#import "LGSettingKit.h"

#pragma mark - 语言选择

@implementation LanguageViewController

- (NSString *)pageTitle { return LGT(@"语言"); }

- (NSArray *)languageCodes {
    return @[@"zh-Hans", @"zh-Hant", @"en", @"ja", @"ko", @"fr", @"de", @"es", @"ru", @"ar"];
}

- (NSArray *)languageNames {
    return @[@"简体中文", @"繁體中文", @"English", @"日本語", @"한국어",
             @"Français", @"Deutsch", @"Español", @"Русский", @"العربية"];
}

- (NSArray<LGSettingSection *> *)buildSections {
    NSArray *codes = [self languageCodes];
    NSArray *names = [self languageNames];
    NSString *current = LGLanguage();

    NSMutableArray *rows = [NSMutableArray array];
    for (NSUInteger i = 0; i < codes.count; i++) {
        NSString *code = codes[i];
        BOOL on = [current isEqualToString:code];
        LGSettingRow *row = [LGSettingRow title:names[i]
                                           sub:code
                                        symbol:@"globe"
                                          tint:on ? M3Primary() : M3Variant()
                                           acc:on ? LGSettingAccessoryCheck : LGSettingAccessoryNone];
        __weak typeof(self) weakSelf = self;
        row.onTap = ^(LGSettingRow *r) {
            [[NSUserDefaults standardUserDefaults] setObject:code forKey:@"lg.lang"];
            [[NSUserDefaults standardUserDefaults] synchronize];
            [weakSelf refreshSections];
            LGRequestReload();
            LGToast([NSString stringWithFormat:@"已切换到 %@", names[i]]);
        };
        [rows addObject:row];
    }

    LGSettingSection *sec = [LGSettingSection title:@"界面语言" rows:rows];
    sec.footer = @"界面文字会立即刷新；少数系统弹窗需要重启应用后才换成新语言。";
    return @[sec];
}

@end
