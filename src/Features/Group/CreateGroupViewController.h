#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface CreateGroupViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *friends;
@property (nonatomic, strong) NSMutableSet *selected;
@property (nonatomic, copy) void (^onDone)(NSString *gid);
@property (nonatomic, strong) UIButton *createButton;
@property (nonatomic, strong) LGKeyboardKeeper *keeper;
@end
