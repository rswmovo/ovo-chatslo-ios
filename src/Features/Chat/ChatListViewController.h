#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ChatListViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UISegmentedControl *segment;
@property (nonatomic, copy) void (^onUnread)(NSInteger unread);
@property (nonatomic, strong) NSArray *convList;
@property (nonatomic, strong) NSArray *contactList;
@property (nonatomic, copy) NSString *listSignature;
@property (nonatomic, strong) NSArray *pendingList;
@property (nonatomic, copy) NSString *keyword;
@property (nonatomic, strong) NSArray *contactLetters;
@property (nonatomic, strong) NSArray *contactGroups;
@property (nonatomic, assign) BOOL reloadScheduled;
@property (nonatomic, strong) UILabel *listTitleLabel;
@property (nonatomic, assign) BOOL listsLoaded;
- (void)updateTitleLabel;
- (void)reloadAll;
- (void)reloadLists;
@end
