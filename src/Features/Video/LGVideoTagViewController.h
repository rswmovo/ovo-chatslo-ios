#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGVideoTagViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *tag;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *moments;
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, strong) UILabel *likeStat;
@property (nonatomic, strong) UILabel *viewStat;
@property (nonatomic, strong) UILabel *videoStat;
@end
