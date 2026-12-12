#import "LGUmbrella.h"

#pragma mark - 公告

@implementation AnnouncementViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"公告");
    CGFloat w = self.view.bounds.size.width;
    self.textView = [[UITextView alloc] initWithFrame:CGRectMake(16, 104, w - 32, 160)];
    self.textView.backgroundColor = M3Container();
    self.textView.textColor = M3OnSurface();
    self.textView.font = [UIFont systemFontOfSize:14];
    self.textView.editable = NO;
    self.textView.layer.cornerRadius = 16;
    self.textView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:self.textView];
    [LGAPI get:@"/announcement" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSDictionary *notice = [json[@"notice"] isKindOfClass:[NSDictionary class]] ? json[@"notice"] : @{};
            NSString *text = STR(notice[@"text"]);
            self.textView.text = text.length ? text : @"暂无公告";
            BOOL admin = [json[@"is_admin"] boolValue] || (json[@"is_admin"] && [STR(json[@"is_admin"]) integerValue] == 1);
            self.editField.hidden = !admin;
            self.setButton.hidden = !admin;
            self.editField.placeholder = admin ? @"管理员可在此发布公告" : @"";
        });
    }];

    self.editField = FIELD(CGRectMake(16, 282, w - 32, 44), @"管理员可在此发布公告", NO);
    [self.view addSubview:self.editField];
    self.setButton = FILLED(CGRectMake(16, 340, w - 32, 46), @"发布公告（管理员）", self, @selector(setTapped));
    [self.view addSubview:self.setButton];
    [self.view addSubview:BTN(CGRectMake(16, 400, w - 32, 44), @"刷新", self, @selector(refreshTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)refreshTapped {
    [LGAPI get:@"/announcement" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSDictionary *notice = [json[@"notice"] isKindOfClass:[NSDictionary class]] ? json[@"notice"] : @{};
            NSString *text = STR(notice[@"text"]);
            self.textView.text = text.length ? text : @"暂无公告";
        });
    }];
}

- (void)setTapped {
    if (!self.editField.text.length) { LGToast(@"先写公告内容"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/announcement_set" body:@{@"text": self.editField.text, @"force": @NO} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"已发布"));
            [weakSelf refreshTapped];
        });
    }];
}

@end
