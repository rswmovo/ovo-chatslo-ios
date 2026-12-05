#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface StickerStoreViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UISegmentedControl *segment;
@property (nonatomic, strong) NSArray *packs;
@property (nonatomic, strong) NSArray *mine;
@property (nonatomic, copy) NSString *pendingStickerName;
@end
