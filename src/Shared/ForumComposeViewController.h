#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ForumComposeViewController : UIViewController <UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UILabel *placeholder;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UITextField *tagField;
@property (nonatomic, strong) NSMutableArray *imageURLs;
@property (nonatomic, strong) NSMutableArray *imageViews;
@property (nonatomic, strong) UIButton *addImageButton;
@property (nonatomic, strong) UIButton *addVideoButton;
@property (nonatomic, strong) NSString *videoURLString;
@property (nonatomic, strong) UIButton *publishButton;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, assign) BOOL uploading;
@property (nonatomic, copy) void (^onPublished)(void);
@end
