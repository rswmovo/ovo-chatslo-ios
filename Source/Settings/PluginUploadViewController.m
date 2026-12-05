#import "PluginUploadViewController.h"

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
