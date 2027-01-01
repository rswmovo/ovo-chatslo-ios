#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ForumViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *posts;
@property (nonatomic, strong) NSMutableSet *expandedIds;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, assign) NSInteger page;
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, copy) NSString *tag;
@property (nonatomic, copy) void (^onSearch)(void);
@property (nonatomic, assign) BOOL embedded;   /* 嵌在 tab 容器里时不画自己的返回键 */
- (void)reloadPosts;
@end
