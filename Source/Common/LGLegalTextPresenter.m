#import "LGLegalTextPresenter.h"

@implementation LGLegalTextPresenter

+ (void)presentFrom:(UIViewController *)host {
    if (!host) { return; }
    LGLegalViewController *page = [[LGLegalViewController alloc] init];
    page.readOnly = YES;
    page.modalPresentationStyle = UIModalPresentationPageSheet;
    [host presentViewController:page animated:YES completion:nil];
}

@end
