#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGMiniProfileViewController (LGPrivate)
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)addFriendTapped;
- (void)closeSelf;
- (void)loadProfile;
- (void)messageTapped;
- (void)viewDidLoad;
- (void)viewWillLayoutSubviews;
@end
