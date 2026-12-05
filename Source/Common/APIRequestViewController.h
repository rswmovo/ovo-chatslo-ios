#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface APIRequestViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *entry;
@property (nonatomic, strong) NSMutableArray *fields;
- (instancetype)initWithEntry:(NSDictionary *)entry;
@end
