#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface PluginUploadViewController : UIViewController <UITextViewDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *versionField;
@property (nonatomic, strong) UITextView *codeView;
@property (nonatomic, copy) void (^onDone)(void);
@end
