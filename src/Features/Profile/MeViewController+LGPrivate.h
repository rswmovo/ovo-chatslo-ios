#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface MeViewController (LGPrivate)
- (NSArray *)featureItems;
- (void)apiTapped;
- (void)applyCheckin:(BOOL)done;
- (void)buildFeatureList;
- (void)checkinTapped;
- (void)coinsChanged:(NSNotification *)note;
- (void)doLogout;
- (void)featureRowTapped:(UIControl *)sender;
- (void)featureTapped;
- (void)friendsTapped;
- (void)loadProfile;
- (void)logoutTapped;
- (void)profileChanged:(NSNotification *)note;
- (void)refreshCheckinState;
- (void)viewDidLoad;
- (void)profileEditTapped;
- (void)checkinCardTapped;
@end
