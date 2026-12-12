#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface VaccHomeViewController : UIViewController <UIScrollViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, assign) NSInteger uid;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) NSDictionary *account;
@property (nonatomic, strong) NSArray *videos;
@property (nonatomic, strong) UIButton *followButton;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, copy) NSString *pickerKind;
- (instancetype)initWithUid:(NSInteger)uid;
@end
