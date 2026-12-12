#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface GroupNoticeViewController : UIViewController <UITextViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, copy) NSString *notice;
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, copy) void (^onDone)(void);
- (instancetype)initWithGid:(NSInteger)gid notice:(NSString *)notice;
@end
