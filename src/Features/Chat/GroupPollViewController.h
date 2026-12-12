#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface GroupPollViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *polls;
- (instancetype)initWithGid:(NSInteger)gid;
@end
