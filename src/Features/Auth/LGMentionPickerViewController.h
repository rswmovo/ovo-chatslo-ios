#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGMentionPickerViewController : UIViewController
@property (nonatomic, strong) NSArray *members;
@property (nonatomic, copy) void (^onPick)(NSDictionary *member);
@end
