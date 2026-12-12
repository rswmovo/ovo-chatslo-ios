#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface AddFriendViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *uidField;
@property (nonatomic, strong) UITextField *msgField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *candidates;
@property (nonatomic, copy) void (^onDone)(void);
@end
