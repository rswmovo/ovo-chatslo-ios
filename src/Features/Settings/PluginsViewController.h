#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"
#import "LGSettingKit.h"

@interface PluginsViewController : LGSettingListController
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, assign) NSInteger mode;
@end
