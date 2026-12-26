#import "LGUmbrella.h"
#import "LGSettingKit.h"

@interface BlockListViewController ()
@property (nonatomic, strong) NSArray *blocks;
@end

#pragma mark - 黑名单

@implementation BlockListViewController

- (NSString *)pageTitle { return LGT(@"黑名单"); }

- (void)viewDidLoad {
    [super viewDidLoad];
    [self loadBlocks];
}

- (void)loadBlocks {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/blocks" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        id raw = json[@"blocks"];
        self_.blocks = [raw isKindOfClass:[NSArray class]] ? raw : @[];
        dispatch_async(dispatch_get_main_queue(), ^{ [self_ refreshSections]; });
    }];
}

- (void)confirmUnblock:(NSString *)uid name:(NSString *)name {
    __weak typeof(self) weakSelf = self;
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"解除拉黑"
                                                              message:[NSString stringWithFormat:@"解除后 %@ 又可以给你发消息了。", name]
                                                       preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"解除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [LGAPI post:@"/unblock" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                LGToast(error ? error.localizedDescription : @"已解除");
                [weakSelf loadBlocks];
            });
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSArray<LGSettingSection *> *)buildSections {
    NSMutableArray *rows = [NSMutableArray array];

    if (self.blocks.count == 0) {
        LGSettingRow *empty = [LGSettingRow title:@"黑名单是空的" sub:@"在好友列表点头像右侧「⋯」即可拉黑" symbol:@"person.crop.circle.badge.checkmark" tint:M3Variant() acc:LGSettingAccessoryNone];
        [rows addObject:empty];
    } else {
        for (id item in self.blocks) {
            NSString *uid = STR(item);
            NSDictionary *user = [LGChatStore shared].people[uid];
            NSString *name = STR(user[@"name"]);
            if (!name.length) name = [NSString stringWithFormat:@"用户 %@", uid];
            LGSettingRow *row = [LGSettingRow title:name
                                               sub:[NSString stringWithFormat:@"UID %@", uid]
                                            symbol:@"person.crop.circle.badge.xmark"
                                              tint:[UIColor systemRedColor]
                                               acc:LGSettingAccessoryValue];
            row.value = @"解除";
            __weak typeof(self) weakSelf = self;
            row.onTap = ^(LGSettingRow *r) { [weakSelf confirmUnblock:uid name:name]; };
            [rows addObject:row];
        }
    }

    LGSettingSection *sec = [LGSettingSection title:@"已拉黑的用户" rows:rows];
    sec.footer = @"拉黑后对方的消息、帖子互动、通话请求都会被挡掉；解除后恢复正常。";
    return @[sec];
}

@end
