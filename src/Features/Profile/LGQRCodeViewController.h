#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGQRCodeViewController : UIViewController
@property (nonatomic, copy) NSString *payload;
@property (nonatomic, copy) NSString *titleText;
/** 二维码下方那行字：只放群号/UID，不放链接原文 */
@property (nonatomic, copy) NSString *qrCaption;
@property (nonatomic, strong) UIImageView *qrView;
@property (nonatomic, strong) UILabel *payloadLabel;
@end
