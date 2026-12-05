#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface ForumDetailViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *post;
@property (nonatomic, strong) NSMutableArray *replies;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UILabel *replyTargetLabel;
@property (nonatomic, assign) NSInteger replyParent;
@property (nonatomic, copy) NSString *replyToName;
@property (nonatomic, assign) CGFloat keyboardTop;
@property (nonatomic, assign) NSInteger detailTries;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) NSMutableSet *expanded;
@property (nonatomic, copy) void (^onChanged)(void);
- (instancetype)initWithPost:(NSDictionary *)post;
@end
