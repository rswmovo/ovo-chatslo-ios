#import "GroupNoticeViewController.h"

@implementation GroupNoticeViewController

- (instancetype)initWithGid:(NSInteger)gid notice:(NSString *)notice {
    self = [super init];
    if (self) { _gid = gid; _notice = [notice copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"群公告");
    CGFloat w = self.view.bounds.size.width;
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(16, 110, w - 32, 220)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont systemFontOfSize:14];
    text.text = self.notice ?: @"";
    text.layer.cornerRadius = 16;
    text.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:text];
    self.textView = text;
    [self.view addSubview:FILLED(CGRectMake(16, 348, w - 32, 48), @"保存公告", self, @selector(saveTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)saveTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_notice" body:@{@"gid": @(self.gid), @"notice": self.textView.text ?: @""} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            LGToast(@"公告已更新");
            if (weakSelf.onDone) { weakSelf.onDone(); }
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end
