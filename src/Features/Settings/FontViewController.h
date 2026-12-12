#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface FontViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@end
