#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface GroupPollViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *polls;
- (instancetype)initWithGid:(NSInteger)gid;
@end
