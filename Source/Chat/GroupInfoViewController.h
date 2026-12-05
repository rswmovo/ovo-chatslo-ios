#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface GroupInfoViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) NSDictionary *group;
@property (nonatomic, strong) UITableView *table;
- (instancetype)initWithGid:(NSInteger)gid;
- (void)loadGroup;
@end
