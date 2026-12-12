#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface UserProfileViewController (LGPrivate)
- (instancetype)initWithUser:(NSDictionary *)user;
- (void)addTapped;
- (void)applyUser:(NSDictionary *)user;
- (void)backTapped;
- (void)blockTapped;
- (void)deleteTapped;
- (void)fallbackLoadFriend:(NSString *)uid;
- (void)fallbackLoadProfile:(NSString *)uid;
- (void)loadPoints;
- (void)messageTapped;
- (void)reloadProfile;
- (void)viewDidLoad;
@end
