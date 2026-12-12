#import "LGUmbrella.h"

#pragma mark - 插件

@implementation PluginsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"插件广场");
    CGFloat w = self.view.bounds.size.width;
    self.mode = 0;
    UISegmentedControl *segment = [[UISegmentedControl alloc] initWithItems:@[@"广场", @"我的"]];
    segment.frame = CGRectMake(16, 100, 160, 32);
    segment.selectedSegmentIndex = 0;
    [segment addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:segment];
    UIButton *upload = BTN(CGRectMake(w - 100, 100, 84, 32), @"上传插件", self, @selector(uploadTapped));
    upload.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:upload];
    self.table = LGAddTable(self, self, CGRectMake(0, 144, w, self.view.bounds.size.height - 144));
    [self loadMode];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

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
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"plugin"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"plugin"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · v%@ · %@", STR(row[@"author"]), STR(row[@"version"]), STR(row[@"desc"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = self.items[indexPath.row];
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
