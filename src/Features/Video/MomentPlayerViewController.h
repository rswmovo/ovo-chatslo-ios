#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface MomentPlayerViewController : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, copy) NSString *videoURLString;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, copy) NSString *localPath;
@property (nonatomic, strong) NSDictionary *moment;
@property (nonatomic, copy) NSString *vaccName;
@property (nonatomic, copy) NSString *pendingCaption;
@property (nonatomic, copy) NSString *pendingClientId;
@property (nonatomic, copy) void (^onChanged)(void);
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) UILabel *likeCountLabel;
@property (nonatomic, strong) UIButton *coinButton;
@property (nonatomic, strong) UILabel *coinCountLabel;
@property (nonatomic, assign) BOOL liked;
@end
