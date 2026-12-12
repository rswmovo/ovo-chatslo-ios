#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface GroupInfoViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) NSDictionary *group;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIScrollView *scroll;
- (instancetype)initWithGid:(NSInteger)gid;
- (void)loadGroup;
@end
