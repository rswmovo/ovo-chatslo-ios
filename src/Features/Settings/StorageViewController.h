#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface StorageViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, assign) unsigned long long cacheSize;
@property (nonatomic, assign) unsigned long long mediaSize;
@property (nonatomic, assign) unsigned long long dbSize;
@property (nonatomic, strong) UILabel *totalLabel;
@end
