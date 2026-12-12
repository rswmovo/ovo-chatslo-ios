#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface APIRequestViewController (LGPrivate)
- (instancetype)initWithEntry:(NSDictionary *)entry;
- (void)backTapped;
- (void)runTapped;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
@end
