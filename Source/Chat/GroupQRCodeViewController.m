#import "GroupQRCodeViewController.h"

@implementation GroupQRCodeViewController
- (void)viewDidLoad {
    self.payload = [NSString stringWithFormat:@"ovo-chatslo://group?gid=%ld", (long)self.gid];
    self.titleText = @"群二维码";
    [super viewDidLoad];
}
@end
