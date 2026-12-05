#import "ProfileQRCodeViewController.h"

@implementation ProfileQRCodeViewController
- (void)viewDidLoad {
    self.payload = [NSString stringWithFormat:@"ovo-chatslo://user?id=%@", LGMeId()];
    self.titleText = @"我的二维码";
    [super viewDidLoad];
}
@end
