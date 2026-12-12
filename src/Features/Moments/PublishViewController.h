#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface PublishViewController : UIViewController <UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextView *contentView;
@property (nonatomic, strong) UITextField *imageField;
@property (nonatomic, strong) UITextField *videoField;
@property (nonatomic, strong) UISegmentedControl *visibility;
@property (nonatomic, strong) UIImageView *videoPreview;
@property (nonatomic, strong) UIImageView *videoPlayIcon;
@property (nonatomic, strong) UILabel *videoHint;
@property (nonatomic, strong) UILabel *videoMeta;
@property (nonatomic, strong) UIView *uploadTrack;
@property (nonatomic, strong) UIView *uploadFill;
@property (nonatomic, strong) UILabel *uploadLabel;
@property (nonatomic, strong) UILabel *captionPlaceholder;
@property (nonatomic, strong) UILabel *captionCount;
@property (nonatomic, strong) NSData *selectedVideoData;
@property (nonatomic, assign) double selectedDuration;
@property (nonatomic, assign) BOOL uploadingVideo;
@property (nonatomic, strong) UIButton *publishButton;
@property (nonatomic, strong) UIScrollView *scroll;
@end
