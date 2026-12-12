#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface AdminViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *admins;
@property (nonatomic, strong) NSArray *banned;
@property (nonatomic, strong) NSArray *videos;
@property (nonatomic, strong) NSArray *comments;
@property (nonatomic, strong) NSArray *stickers;
@end
