#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"
#import "LGSettingKit.h"

@interface FontViewController : LGSettingListController
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@end
