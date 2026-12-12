#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface VideoComposeViewController : UIViewController <UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, copy) NSString *vaccName;
@property (nonatomic, copy) void (^onPublished)(void);
@property (nonatomic, strong) NSData *videoData;
@property (nonatomic, assign) double videoDuration;
@property (nonatomic, strong) UIImageView *preview;
@property (nonatomic, strong) UILabel *previewHint;
@property (nonatomic, strong) UIImageView *playIcon;
@property (nonatomic, strong) UITextView *captionView;
@property (nonatomic, strong) UILabel *placeholder;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UISegmentedControl *visibility;
@property (nonatomic, strong) UIButton *publishButton;
@property (nonatomic, strong) id keeper;
@end
