#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface StickerPackViewController : UIViewController
@property (nonatomic, strong) NSDictionary *pack;
@property (nonatomic, strong) UILabel *info;
@property (nonatomic, strong) UIScrollView *grid;
- (instancetype)initWithPack:(NSDictionary *)pack;
@end
