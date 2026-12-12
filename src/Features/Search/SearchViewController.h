#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface SearchViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *all;
@property (nonatomic, strong) NSArray *filtered;
@property (nonatomic, copy) void (^onMessages)(void);
@property (nonatomic, copy) void (^onBack)(void);
@property (nonatomic, strong) UILabel *emptyLabel;
- (instancetype)initWithMoments:(NSArray *)moments;
@end
