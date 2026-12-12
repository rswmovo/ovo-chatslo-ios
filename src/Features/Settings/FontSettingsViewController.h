#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface FontSettingsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UIDocumentPickerDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *fonts;
@property (nonatomic, strong) UILabel *preview;
@end
