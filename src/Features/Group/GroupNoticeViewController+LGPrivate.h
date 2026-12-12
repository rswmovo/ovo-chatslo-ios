#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface GroupNoticeViewController (LGPrivate)
- (instancetype)initWithGid:(NSInteger)gid notice:(NSString *)notice;
- (void)backTapped;
- (void)saveTapped;
- (void)viewDidLoad;
@end
