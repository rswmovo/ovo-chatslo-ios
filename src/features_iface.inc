@interface FeatureHubViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@end

@interface ChatSettingsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *convKey;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *muteList;
@property (nonatomic, strong) NSMutableArray *pinList;
- (instancetype)initWithKey:(NSString *)key;
@end

@interface GroupInfoViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) NSDictionary *group;
@property (nonatomic, strong) UITableView *table;
- (instancetype)initWithGid:(NSInteger)gid;
- (void)loadGroup;
@end

@interface GroupNoticeViewController : UIViewController <UITextViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, copy) NSString *notice;
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, copy) void (^onDone)(void);
- (instancetype)initWithGid:(NSInteger)gid notice:(NSString *)notice;
@end

@interface StickerStoreViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UISegmentedControl *segment;
@property (nonatomic, strong) NSArray *packs;
@property (nonatomic, strong) NSArray *mine;
@end

@interface StickerPackViewController : UIViewController
@property (nonatomic, strong) NSDictionary *pack;
@property (nonatomic, strong) UILabel *info;
@property (nonatomic, strong) UIScrollView *grid;
- (instancetype)initWithPack:(NSDictionary *)pack;
@end

@interface PublishViewController : UIViewController <UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextView *contentView;
@property (nonatomic, strong) UITextField *imageField;
@property (nonatomic, strong) UITextField *videoField;
@property (nonatomic, strong) UISegmentedControl *visibility;
@end

@interface ProfileEditViewController : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *signField;
@property (nonatomic, strong) UITextField *avatarField;
@end

@interface ChangePasswordViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *oldField;
@property (nonatomic, strong) UITextField *freshField;
@end

@interface BlockListViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *blocks;
@property (nonatomic, strong) UITextField *uidField;
@end

@interface CheckinViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UILabel *statLabel;
@property (nonatomic, strong) NSArray *rank;
@end

@interface AnnouncementViewController : UIViewController <UITextViewDelegate>
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UITextField *editField;
@end

@interface ContributorsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@end

@interface PluginsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, assign) NSInteger mode;
@end

@interface PluginUploadViewController : UIViewController <UITextViewDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *versionField;
@property (nonatomic, strong) UITextView *codeView;
@property (nonatomic, copy) void (^onDone)(void);
@end

@interface BuddyViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@end

@interface FontViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@end

@interface QRLoginViewController : UIViewController
@property (nonatomic, strong) UILabel *codeLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@interface AdminViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *admins;
@property (nonatomic, strong) NSArray *banned;
@end

@interface MemberPickerViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *friends;
@end
