#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGContactsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *friends;
@property (nonatomic, assign) NSInteger notifUnread;
@property (nonatomic, copy) void (^onNotifyLoaded)(NSInteger unread);
@property (nonatomic, copy) void (^onOpenForum)(void);
@property (nonatomic, copy) void (^onOpenNotif)(void);
- (void)reload;
@end
