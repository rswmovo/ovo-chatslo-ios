#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGMessageSearchViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *allResults;
@property (nonatomic, strong) NSArray *results;
@end
