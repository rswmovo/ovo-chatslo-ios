#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface SpeedTestViewController : UIViewController <UITableViewDataSource>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) UIButton *runButton;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) NSUInteger downloadBytes;
@property (nonatomic, assign) NSInteger downloadRequests;
@property (nonatomic, assign) CFAbsoluteTime downloadStart;
@end
