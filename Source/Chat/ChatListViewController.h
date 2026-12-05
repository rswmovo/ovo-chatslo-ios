#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface ChatListViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UISegmentedControl *segment;
@property (nonatomic, copy) void (^onUnread)(NSInteger unread);
@property (nonatomic, strong) NSArray *convList;
@property (nonatomic, strong) NSArray *contactList;
@property (nonatomic, strong) NSArray *pendingList;
@property (nonatomic, copy) NSString *keyword;
- (void)reloadAll;
@end
