#import "LGUmbrella.h"
#import "LGSettingKit.h"

#pragma mark - 插件

@implementation PluginsViewController

- (NSString *)pageTitle { return LGT(@"插件广场"); }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.mode = 0;
    [self loadMode];
}

- (UIView *)headerAccessoryView {
    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width - 32, 40)];
    bar.backgroundColor = [UIColor clearColor];

    UISegmentedControl *segment = [[UISegmentedControl alloc] initWithItems:@[@"广场", @"我的"]];
    segment.frame = CGRectMake(0, 4, 150, 34);
    segment.selectedSegmentIndex = self.mode;
    [segment addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
    [bar addSubview:segment];

    UIButton *upload = [UIButton buttonWithType:UIButtonTypeSystem];
    upload.frame = CGRectMake(bar.bounds.size.width - 96, 4, 96, 34);
    upload.backgroundColor = M3Primary();
    upload.layer.cornerRadius = 17;
    [upload setTitle:@"上传插件" forState:UIControlStateNormal];
    [upload setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    upload.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [upload addTarget:self action:@selector(uploadTapped) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:upload];
    return bar;
}

- (void)segmentChanged:(UISegmentedControl *)sender {
    self.mode = sender.selectedSegmentIndex;
    [self loadMode];
}

- (void)loadMode {
    NSString *path = self.mode == 0 ? @"/plugin_list" : @"/plugin_mine";
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.items = [json[@"plugins"] isKindOfClass:[NSArray class]] ? json[@"plugins"] : @[];
            [self_ refreshSections];
        });
    }];
}

- (NSArray<LGSettingSection *> *)buildSections {
    NSMutableArray *rows = [NSMutableArray array];
    if (self.items.count == 0) {
        [rows addObject:[LGSettingRow title:(self.mode == 0 ? @"广场还没有插件" : @"你还没上传过插件")
                                        sub:@"点右上角上传插件试一下"
                                     symbol:@"puzzlepiece.extension"
                                       tint:M3Variant()
                                        acc:LGSettingAccessoryNone]];
    } else {
        for (NSDictionary *row in self.items) {
            if (![row isKindOfClass:[NSDictionary class]]) continue;
            NSString *author = STR(row[@"author"]);
            NSString *ver = STR(row[@"version"]);
            NSString *desc = STR(row[@"desc"]);
            NSMutableArray *bits = [NSMutableArray array];
            if (author.length) [bits addObject:author];
            if (ver.length) [bits addObject:[NSString stringWithFormat:@"v%@", ver]];
            if (desc.length) [bits addObject:desc];
            LGSettingRow *r = [LGSettingRow title:STR(row[@"name"]).length ? STR(row[@"name"]) : @"未命名插件"
                                             sub:[bits componentsJoinedByString:@" · "]
                                          symbol:@"puzzlepiece.extension.fill"
                                            tint:M3Primary()
                                             acc:LGSettingAccessoryChevron];
            r.userInfo = row;
            __weak typeof(self) weakSelf = self;
            r.onTap = ^(LGSettingRow *rr) { [weakSelf showActionsFor:(NSDictionary *)rr.userInfo]; };
            [rows addObject:r];
        }
    }
    NSString *head = self.mode == 0 ? @"广场" : @"我上传的";
    LGSettingSection *sec = [LGSettingSection title:head rows:rows];
    sec.footer = self.mode == 0 ? @"点一行查看下载代码与反馈。" : @"点一行可以下载、反馈或删除。";
    return @[sec];
}

- (void)showActionsFor:(NSDictionary *)row {
    if (![row isKindOfClass:[NSDictionary class]]) return;
    NSString *pid = STR(row[@"pid"] ?: row[@"id"]);
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:STR(row[@"name"]) message:STR(row[@"desc"]) preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"下载代码" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [LGAPI get:[NSString stringWithFormat:@"/plugin_download?pid=%@", pid] completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已获取插件代码"); [weakSelf showJSON:json]; });
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"反馈" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        UIAlertController *tip = [UIAlertController alertControllerWithTitle:@"反馈" message:nil preferredStyle:UIAlertControllerStyleAlert];
        [tip addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"问题或建议"; }];
        [tip addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *b) {
            [LGAPI post:@"/plugin_feedback" body:@{@"pid": pid, @"content": tip.textFields.firstObject.text ?: @""} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"反馈已发送"); });
            }];
        }]];
        [weakSelf presentViewController:tip animated:YES completion:nil];
    }]];
    if (self.mode == 1) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"删除插件" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [LGAPI post:@"/plugin_delete" body:@{@"pid": pid, @"id": pid} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已删除"); [weakSelf loadMode]; });
            }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2, 1, 1);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)showJSON:(NSDictionary *)json {
    UIViewController *page = [[UIViewController alloc] init];
    page.view.backgroundColor = M3Surface();
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(16, 80, self.view.bounds.size.width - 32, 400)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont fontWithName:@"Menlo" size:11];
    NSData *data = [NSJSONSerialization dataWithJSONObject:json ?: @{} options:NSJSONWritingPrettyPrinted error:nil];
    text.text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    text.editable = NO;
    text.layer.cornerRadius = 16;
    [page.view addSubview:text];
    [self presentViewController:page animated:YES completion:nil];
}

- (void)uploadTapped {
    PluginUploadViewController *page = [[PluginUploadViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^{ [weakSelf loadMode]; };
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 上传插件

@implementation PluginUploadViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"上传插件");
    CGFloat w = self.view.bounds.size.width;
    self.nameField = FIELD(CGRectMake(16, 100, w - 32, 44), @"插件名", NO);
    [self.view addSubview:self.nameField];
    self.versionField = FIELD(CGRectMake(16, 156, w - 32, 44), @"版本，如 1.0.0", NO);
    [self.view addSubview:self.versionField];
    self.codeView = [[UITextView alloc] initWithFrame:CGRectMake(16, 214, w - 32, 260)];
    self.codeView.backgroundColor = M3Container();
    self.codeView.textColor = M3OnSurface();
    self.codeView.font = [UIFont fontWithName:@"Menlo" size:11];
    self.codeView.layer.cornerRadius = 16;
    self.codeView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:self.codeView];
    [self.view addSubview:FILLED(CGRectMake(16, 486, w - 32, 48), @"提交审核", self, @selector(submitTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)submitTapped {
    if (!self.nameField.text.length || !self.codeView.text.length) { LGToast(@"名字和代码都要填"); return; }
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = self.nameField.text;
    body[@"version"] = self.versionField.text.length ? self.versionField.text : @"1.0.0";
    body[@"lang"] = @"cpl";
    body[@"code"] = self.codeView.text;
    body[@"desc"] = @"";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/plugin_upload" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : @"已提交审核");
            if (!error && weakSelf.onDone) { weakSelf.onDone(); [weakSelf.navigationController popViewControllerAnimated:YES]; }
        });
    }];
}

@end
