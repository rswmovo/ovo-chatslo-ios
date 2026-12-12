#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGContactCardViewController (LGPrivate)
- (instancetype)initWithCard:(NSDictionary *)card;
- (void)actionTapped;
- (void)dismissSelf;
- (void)viewDidLoad;
- (void)viewWillLayoutSubviews;
@end
