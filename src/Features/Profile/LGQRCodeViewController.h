#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGQRCodeViewController : UIViewController
@property (nonatomic, copy) NSString *payload;
@property (nonatomic, copy) NSString *titleText;
@property (nonatomic, strong) UIImageView *qrView;
@property (nonatomic, strong) UILabel *payloadLabel;
@end
