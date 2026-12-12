#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface MainTabController (LGPrivate)
- (void)barStyleChanged;
- (void)callEvent:(NSNotification *)note;
- (void)checkVacc;
- (void)feedLoaded:(NSNotification *)note;
- (void)navigationController:(UINavigationController *)navigationController willShowViewController:(UIViewController *)viewController animated:(BOOL)animated;
- (void)refreshBadge;
- (void)switchTo:(NSInteger)index;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
@end
