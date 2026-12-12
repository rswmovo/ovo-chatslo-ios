#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGShareToFriendViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, strong) NSArray *friends;
@property (nonatomic, strong) UITableView *table;
@end
