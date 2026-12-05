#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface AIChatViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, copy) void (^onMessages)(void);
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIView *inputBar;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, assign) CGFloat keyboardTop;
@property (nonatomic, assign) CGFloat bottomInset;
@property (nonatomic, assign) BOOL pending;
@end
