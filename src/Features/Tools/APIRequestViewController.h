#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface APIRequestViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *entry;
@property (nonatomic, strong) NSMutableArray *fields;
- (instancetype)initWithEntry:(NSDictionary *)entry;
@end
