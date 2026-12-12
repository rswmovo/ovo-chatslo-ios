#import "LGUmbrella.h"

#pragma mark - 二维码登录

@implementation QRLoginViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"二维码登录");
    CGFloat w = self.view.bounds.size.width;
    self.codeLabel = LBL(CGRectMake(16, 130, w - 32, 60), @"", 28, UIFontWeightBold, M3Primary());
    self.codeLabel.textAlignment = NSTextAlignmentCenter;
    self.codeLabel.numberOfLines = 2;
    [self.view addSubview:self.codeLabel];
    self.statusLabel = LBL(CGRectMake(16, 200, w - 32, 22), @"", 13, UIFontWeightRegular, M3Variant());
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];
    [self.view addSubview:FILLED(CGRectMake(16, 250, w - 32, 48), @"生成登录码", self, @selector(newCode))];
    [self.view addSubview:BTN(CGRectMake(16, 310, w - 32, 44), @"查询状态", self, @selector(pollStatus))];
    [self.view addSubview:BTN(CGRectMake(16, 368, w - 32, 44), @"取消登录", self, @selector(cancelCode))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)newCode {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/qr_new" body:@{} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.code = STR(json[@"qr"]);
            self_.codeLabel.text = STR(json[@"qr"]);
            self_.statusLabel.text = @"等待扫码…";
        });
    }];
}

- (void)pollStatus {
    __weak typeof(self) weakSelf = self;
    if (!self.code.length) { LGToast(@"先生成登录码"); return; }
    [LGAPI get:[NSString stringWithFormat:@"/qr_poll?qr=%@", self.code] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) weakSelf_ = weakSelf;
            if (!weakSelf_) { return; }
            weakSelf_.statusLabel.text = [NSString stringWithFormat:@"状态：%@", STR(json[@"status"])];
        });
    }];
}

- (void)cancelCode {
    [LGAPI post:@"/qr_cancel" body:@{@"qr": self.code ?: @""} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已取消"); });
    }];
}

@end
