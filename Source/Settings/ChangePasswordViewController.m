#import "ChangePasswordViewController.h"

@implementation ChangePasswordViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"修改密码");
    CGFloat w = self.view.bounds.size.width;
    self.oldField = FIELD(CGRectMake(16, 110, w - 32, 44), @"原密码", YES);
    [self.view addSubview:self.oldField];
    self.freshField = FIELD(CGRectMake(16, 166, w - 32, 44), @"新密码", YES);
    [self.view addSubview:self.freshField];
    [self.view addSubview:FILLED(CGRectMake(16, 230, w - 32, 48), @"保存", self, @selector(saveTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)saveTapped {
    if (self.freshField.text.length < 3) { LGToast(@"新密码至少 3 位"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/change_password" body:@{@"old_password": self.oldField.text ?: @"", @"new_password": self.freshField.text}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"密码已修改"));
            if (!error && [json[@"ok"] isEqual:@YES]) { [weakSelf.navigationController popViewControllerAnimated:YES]; }
        });
    }];
}

@end
