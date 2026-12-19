#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface CheckinViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UILabel *statLabel;
@property (nonatomic, strong) NSArray *rank;
@property (nonatomic, strong) UILabel *bigStreakLabel;
@property (nonatomic, strong) UILabel *totalLabel;
@property (nonatomic, strong) UILabel *bestLabel;
@property (nonatomic, strong) UILabel *coinChipLabel;
@property (nonatomic, strong) UIButton *checkButton;
@end
