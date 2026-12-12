#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface PickFriendsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *groupName;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableSet *selected;
@end
