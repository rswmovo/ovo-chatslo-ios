#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface StickerPackViewController (LGPrivate)
- (instancetype)initWithPack:(NSDictionary *)pack;
- (void)backTapped;
- (void)downloadTapped;
- (void)renderURLs:(NSArray *)urls;
- (void)viewDidLoad;
@end
