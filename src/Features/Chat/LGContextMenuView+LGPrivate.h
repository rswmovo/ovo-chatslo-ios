#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGContextMenuView (LGPrivate)
+ (void)showInView:(UIView *)host anchor:(CGRect)anchor items:(NSArray<NSDictionary *> *)items handler:(void (^)(NSInteger index))handler;
- (void)buildCardWithAnchor:(CGRect)anchor;
- (void)dismiss;
- (void)rowTapped:(UIButton *)sender;
@end
