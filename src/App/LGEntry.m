#import "LGUmbrella.h"

#pragma mark - 入口


@implementation ToolboxAuthViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.06 alpha:1.0];
    CGFloat w = self.view.bounds.size.width;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(24, 120, w - 48, 360)];
    card.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    card.layer.cornerRadius = 26;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];

    UIView *iconBox = [[UIView alloc] initWithFrame:CGRectMake((w - 48 - 72) / 2, 28, 72, 72)];
    iconBox.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    iconBox.layer.cornerRadius = 20;
    iconBox.layer.cornerCurve = kCACornerCurveContinuous;
    [card addSubview:iconBox];
    UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(18, 18, 36, 36)];
    icon.image = [UIImage systemImageNamed:@"square.grid.2x2.fill"];
    icon.tintColor = [UIColor whiteColor];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    [iconBox addSubview:icon];

    UILabel *title = LBL(CGRectMake(20, 112, w - 88, 26), @"OVO 工具箱", 20, UIFontWeightBold, [UIColor whiteColor]);
    title.textAlignment = NSTextAlignmentCenter;
    [card addSubview:title];
    UILabel *sub = LBL(CGRectMake(20, 140, w - 88, 20), @"申请使用你的 OVO 聊天账号登录", 13, UIFontWeightRegular,
                      [UIColor colorWithWhite:1 alpha:0.65]);
    sub.textAlignment = NSTextAlignmentCenter;
    [card addSubview:sub];

    UIView *userRow = [[UIView alloc] initWithFrame:CGRectMake(20, 182, w - 88, 56)];
    userRow.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    userRow.layer.cornerRadius = 16;
    userRow.layer.cornerCurve = kCACornerCurveContinuous;
    [card addSubview:userRow];
    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(12, 10, 36, 36)];
    avatar.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
    avatar.layer.cornerRadius = 18;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [userRow addSubview:avatar];
    if (self.avatarURL.length && !self.guest) {
        [LGMedia imageFor:self.avatarURL completion:^(UIImage *img) { if (img) { avatar.image = img; } }];
    } else if (self.guest) {
        avatar.image = [UIImage systemImageNamed:@"person.fill"];
        avatar.tintColor = [UIColor colorWithWhite:1 alpha:0.5];
    }
    UILabel *name = LBL(CGRectMake(60, 9, w - 160, 20), self.userName.length ? self.userName : @"当前账号",
                        15, UIFontWeightSemibold, [UIColor whiteColor]);
    [userRow addSubview:name];
    UILabel *role = LBL(CGRectMake(60, 29, w - 160, 18), self.guest ? @"游客身份" : @"OVO 聊天账号",
                        11, UIFontWeightRegular, [UIColor colorWithWhite:1 alpha:0.55]);
    [userRow addSubview:role];

    UILabel *perm = LBL(CGRectMake(20, 250, w - 88, 20), @"将提供：昵称 · 头像 · 账号 ID", 11, UIFontWeightRegular,
                        [UIColor colorWithWhite:1 alpha:0.55]);
    perm.textAlignment = NSTextAlignmentCenter;
    [card addSubview:perm];

    self.actions = [[UIView alloc] initWithFrame:CGRectMake(20, 288, w - 88, 48)];
    [card addSubview:self.actions];
    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.frame = CGRectMake(0, 0, (w - 100) / 2, 48);
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    [cancel setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cancel.backgroundColor = [UIColor colorWithWhite:1 alpha:0.12];
    cancel.layer.cornerRadius = 24;
    [cancel addTarget:self action:@selector(cancelTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.actions addSubview:cancel];
    UIButton *allow = [UIButton buttonWithType:UIButtonTypeSystem];
    allow.frame = CGRectMake((w - 92) / 2, 0, (w - 100) / 2, 48);
    [allow setTitle:@"允许" forState:UIControlStateNormal];
    [allow setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    allow.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    allow.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    allow.layer.cornerRadius = 24;
    [allow addTarget:self action:@selector(allowTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.actions addSubview:allow];

    self.stateLabel = LBL(CGRectMake(20, 300, w - 88, 24), @"", 15, UIFontWeightSemibold, [UIColor whiteColor]);
    self.stateLabel.textAlignment = NSTextAlignmentCenter;
    self.stateLabel.hidden = YES;
    [card addSubview:self.stateLabel];
    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.color = [UIColor whiteColor];
    self.spinner.center = CGPointMake((w - 48) / 2, 300);
    self.spinner.hidesWhenStopped = YES;
    [card addSubview:self.spinner];
}

- (void)cancelTapped {
    __weak typeof(self) weakSelf = self;
    [self dismissViewControllerAnimated:YES completion:^{
        if (weakSelf.onDecision) { weakSelf.onDecision(NO); }
    }];
}

- (void)allowTapped {
    self.actions.hidden = YES;
    self.stateLabel.hidden = NO;
    self.stateLabel.text = @"正在授权…";
    [self.spinner startAnimating];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf.spinner stopAnimating];
        weakSelf.stateLabel.text = @"登录成功";
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf dismissViewControllerAnimated:YES completion:^{
                if (weakSelf.onDecision) { weakSelf.onDecision(YES); }
            }];
        });
    });
}

@end
