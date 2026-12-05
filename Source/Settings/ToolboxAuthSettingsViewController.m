#import "ToolboxAuthSettingsViewController.h"

@implementation ToolboxAuthSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"授权管理");
    CGFloat w = self.view.bounds.size.width;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 112, w - 32, 108)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];
    UIView *iconBox = [[UIView alloc] initWithFrame:CGRectMake(14, 18, 52, 52)];
    iconBox.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    iconBox.layer.cornerRadius = 15;
    iconBox.layer.cornerCurve = kCACornerCurveContinuous;
    [card addSubview:iconBox];
    UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(12, 12, 28, 28)];
    icon.image = [UIImage systemImageNamed:@"square.grid.2x2.fill"];
    icon.tintColor = [UIColor whiteColor];
    [iconBox addSubview:icon];
    [card addSubview:LBL(CGRectMake(80, 20, w - 130, 24), @"OVO 工具箱", 17, UIFontWeightSemibold, M3OnSurface())];
    self.stateLabel = LBL(CGRectMake(80, 46, w - 130, 20), @"", 12, UIFontWeightRegular, M3Variant());
    [card addSubview:self.stateLabel];

    self.actionButton = FILLED(CGRectMake(24, 252, w - 48, 50), @"", self, @selector(actionTapped));
    [self.view addSubview:self.actionButton];
    UILabel *tip = LBL(CGRectMake(24, 316, w - 48, 44), @"取消授权后，工具箱会立即退出登录，只保留前 63 个工具。重新授权需要从工具箱发起。",
                       12, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    [self.view addSubview:tip];
    [self refresh];
}

- (void)refresh {
    BOOL authorized = [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.toolbox.authorized"];
    self.stateLabel.text = authorized ? @"已授权 · 工具箱可使用全部工具" : @"未授权 · 工具箱仅开放前 63 个工具";
    [self.actionButton setTitle:(authorized ? @"取消对 OVO 工具箱的授权" : @"去工具箱重新授权") forState:UIControlStateNormal];
    self.actionButton.backgroundColor = authorized ? [UIColor colorWithRed:0.72 green:0.20 blue:0.25 alpha:1.0] : M3Primary();
}

- (void)actionTapped {
    BOOL authorized = [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.toolbox.authorized"];
    if (authorized) {
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"lg.toolbox.authorized"];
        NSURL *url = [NSURL URLWithString:@"ovotoolbox://auth?revoke=1"];
        if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
        [self refresh];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"已取消授权"
                                                                       message:@"OVO 工具箱已退出登录，只保留前 63 个工具。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    } else {
        NSURL *url = [NSURL URLWithString:@"ovotoolbox://auth?prompt=1"];
        if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
    }
}

@end
