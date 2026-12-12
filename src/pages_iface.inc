@interface APICenterViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@end

@interface APIRequestViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *entry;
@property (nonatomic, strong) NSMutableArray *fields;
- (instancetype)initWithEntry:(NSDictionary *)entry;
@end

@interface AddFriendViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *uidField;
@property (nonatomic, strong) UITextField *msgField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *candidates;
@property (nonatomic, copy) void (^onDone)(void);
@end

@interface CreateGroupViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *friends;
@property (nonatomic, strong) NSMutableSet *selected;
@property (nonatomic, copy) void (^onDone)(NSString *gid);
@end

@interface FriendsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@end

@interface UserProfileViewController : UIViewController
@property (nonatomic, strong) NSDictionary *user;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *signLabel;
@property (nonatomic, strong) UILabel *idLabel;
- (instancetype)initWithUser:(NSDictionary *)user;
@end
