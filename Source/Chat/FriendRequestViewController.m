#import "FriendRequestViewController.h"

@implementation FriendRequestViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 200, 34), @"添加好友", 24, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped))];

    [self.view addSubview:LBL(CGRectMake(16, 116, w - 32, 16), @"对方 UID", 11, UIFontWeightSemibold, M3Primary())];
    self.uidField = FIELD(CGRectMake(16, 136, w - 32, 46), @"例如 42", NO);
    self.uidField.keyboardType = UIKeyboardTypeNumberPad;
    [self.view addSubview:self.uidField];

    [self.view addSubview:LBL(CGRectMake(16, 194, w - 32, 16), @"验证消息", 11, UIFontWeightSemibold, M3Primary())];
    self.msgField = FIELD(CGRectMake(16, 214, w - 32, 46), @"我是…", NO);
    [self.view addSubview:self.msgField];

    self.sendButton = FILLED(CGRectMake(16, 282, w - 32, 46), @"发送好友请求", self, @selector(sendTapped));
    [self.view addSubview:self.sendButton];
    self.keeper = [LGKeyboardKeeper keep:self.sendButton gap:12];
    self.hint = LBL(CGRectMake(16, 344, w - 32, 40), @"", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.hint];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)sendTapped {
    NSString *uid = [self.uidField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (uid.length < 1) { self.hint.text = @"请填写对方 UID"; return; }
    if ([uid isEqualToString:LGMeId()]) { self.hint.text = @"不能添加自己"; return; }
    self.hint.text = @"正在发送…";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": self.msgField.text ?: @""}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.hint.text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发送失败");
            return;
        }
        self_.hint.text = @"请求已发送，等待对方同意";
        [[LGChatStore shared] refreshMeta];
    }];
}

@end
