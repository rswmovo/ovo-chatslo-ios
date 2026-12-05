#import "UserProfileViewController.h"

@implementation UserProfileViewController

- (instancetype)initWithUser:(NSDictionary *)user {
    self = [super init];
    if (self) { _user = [user copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIButton *back = BTN(CGRectMake(8, 50, 44, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [self.view addSubview:back];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake((w - 96) / 2, 96, 96, 96)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 24;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.tag = 870;
    [self.view addSubview:avatar];

    UILabel *initial = LBL(avatar.bounds, @"", 30, UIFontWeightBold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 871;
    [avatar addSubview:initial];

    self.nameLabel = LBL(CGRectMake(24, 204, w - 48, 30), @"", 22, UIFontWeightBold, M3OnSurface());
    self.nameLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.nameLabel];

    self.signLabel = LBL(CGRectMake(24, 236, w - 48, 40), @"", 13, UIFontWeightRegular, M3Variant());
    self.signLabel.textAlignment = NSTextAlignmentCenter;
    self.signLabel.numberOfLines = 2;
    [self.view addSubview:self.signLabel];

    self.idLabel = LBL(CGRectMake(24, 280, w - 48, 18), @"", 12, UIFontWeightRegular, M3Variant());
    self.idLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.idLabel];

    [self.view addSubview:FILLED(CGRectMake(24, 320, w - 48, 48), @"发消息", self, @selector(messageTapped))];
    [self.view addSubview:BTN(CGRectMake(24, 380, (w - 60) / 2, 44), @"添加好友", self, @selector(addTapped))];
    [self.view addSubview:BTN(CGRectMake(36 + (w - 60) / 2, 380, (w - 60) / 2, 44), @"拉黑", self, @selector(blockTapped))];
    [self.view addSubview:BTN(CGRectMake(24, 436, w - 48, 44), @"删除好友", self, @selector(deleteTapped))];

    [self applyUser:self.user];
    [self reloadProfile];
}

- (void)applyUser:(NSDictionary *)user {
    NSString *name = STR(user[@"name"]);
    NSString *uid = STR(user[@"id"]);
    self.nameLabel.text = name.length ? name : @"未命名";
    self.signLabel.text = STR(user[@"signature"]);
    self.idLabel.text = [NSString stringWithFormat:@"UID %@", uid];
    UIImageView *avatar = (UIImageView *)[self.view viewWithTag:870];
    UILabel *initial = (UILabel *)[self.view viewWithTag:871];
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *url = AbsoluteURL(user[@"avatar"]);
    if (url.length) {
        [LGMedia imageFor:url completion:^(UIImage *image) {
            if (image) { avatar.image = image; initial.text = @""; }
        }];
    }
}

- (void)reloadProfile {
    NSString *uid = STR(self.user[@"id"]);
    if (!uid.length) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (row) { self_.user = row; [self_ applyUser:row]; }
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)messageTapped {
    NSString *key = [NSString stringWithFormat:@"u:%@", STR(self.user[@"id"])];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:key];
    [self.navigationController pushViewController:chat animated:YES];
}

- (void)addTapped {
    NSString *uid = STR(self.user[@"id"]);
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": @"你好"} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送"));
        });
    }];
}

- (void)blockTapped {
    NSString *uid = STR(self.user[@"id"]);
    [LGAPI post:@"/block" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已加入黑名单"); });
    }];
}

- (void)deleteTapped {
    NSString *uid = STR(self.user[@"id"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_delete" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            LGToast(@"已删除好友");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end
