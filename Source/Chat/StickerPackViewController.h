#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface StickerPackViewController : UIViewController
@property (nonatomic, strong) NSDictionary *pack;
@property (nonatomic, strong) UILabel *info;
@property (nonatomic, strong) UIScrollView *grid;
- (instancetype)initWithPack:(NSDictionary *)pack;
@end
