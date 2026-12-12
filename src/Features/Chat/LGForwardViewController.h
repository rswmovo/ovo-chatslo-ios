#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGForwardViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, copy) NSString *text;
@property (nonatomic, strong) NSDictionary *payload;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *friends;
@property (nonatomic, copy) NSString *keyword;
@property (nonatomic, strong) UITextField *search;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) NSMutableArray *picked;
@property (nonatomic, copy) void (^onDone)(BOOL ok);
@end
