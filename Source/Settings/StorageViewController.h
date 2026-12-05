#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface StorageViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, assign) unsigned long long cacheSize;
@property (nonatomic, assign) unsigned long long mediaSize;
@property (nonatomic, assign) unsigned long long dbSize;
@end
