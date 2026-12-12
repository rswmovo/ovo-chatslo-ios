#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGChatSearchViewController : UIViewController
@property (nonatomic, copy) NSString *convKey;
@property (nonatomic, copy) NSArray *messages;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *results;
@end
