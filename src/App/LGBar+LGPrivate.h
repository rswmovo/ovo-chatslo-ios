#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGBar (LGPrivate)
- (instancetype)initWithTitles:(NSArray *)titles symbols:(NSArray *)symbols;
- (void)layoutSubviews;
- (void)lgApplyStyle:(NSInteger)style;
- (void)refreshColors;
- (void)setBadgeHidden:(BOOL)hidden;
- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated;
- (void)tapped:(UITapGestureRecognizer *)gesture;
@end
