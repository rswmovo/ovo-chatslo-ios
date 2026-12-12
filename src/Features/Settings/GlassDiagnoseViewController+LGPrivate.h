#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface GlassDiagnoseViewController (LGPrivate)
- (NSString *)buildReport;
- (void)backTapped;
- (void)copyTapped;
- (void)rescan;
- (void)viewDidLoad;
@end
