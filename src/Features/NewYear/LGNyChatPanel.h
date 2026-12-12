#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGNyChatPanel : UIView <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *messages;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, copy) void (^onCollapse)(void);
@end
