#import "LGUmbrella.h"
#import "LGSettingKit.h"


#pragma mark - 字体

@implementation FontViewController

- (NSString *)pageTitle { return LGT(@"字体"); }

- (void)viewDidLoad {
    [super viewDidLoad];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/font_list" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.items = [json[@"fonts"] isKindOfClass:[NSArray class]] ? json[@"fonts"] : @[];
            [self_ refreshSections];
        });
    }];
}

- (NSArray<LGSettingSection *> *)buildSections {
    NSMutableArray *rows = [NSMutableArray array];
    if (self.items.count == 0) {
        [rows addObject:[LGSettingRow title:@"服务器上还没有字体" sub:@"在更换字体页上传 ttf / otf" symbol:@"textformat" tint:M3Variant() acc:LGSettingAccessoryNone]];
    } else {
        for (NSDictionary *item in self.items) {
            if (![item isKindOfClass:[NSDictionary class]]) continue;
            NSString *family = STR(item[@"family"]);
            NSString *author = STR(item[@"author"]);
            NSString *sub = family.length ? family : @"";
            if (author.length) sub = sub.length ? [NSString stringWithFormat:@"%@ · %@", sub, author] : author;
            LGSettingRow *row = [LGSettingRow title:STR(item[@"name"]).length ? STR(item[@"name"]) : @"未命名字体"
                                               sub:sub
                                            symbol:@"textformat.alt"
                                              tint:M3Primary()
                                               acc:LGSettingAccessoryNone];
            [rows addObject:row];
        }
    }
    LGSettingSection *sec = [LGSettingSection title:@"可用字体" rows:rows];
    sec.footer = @"字体列表来自服务器 /font_list。";
    return @[sec];
}

@end
