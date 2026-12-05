#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface NotifViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, copy) void (^onLoaded)(NSInteger unread);
- (void)loadNotifs;
@end
