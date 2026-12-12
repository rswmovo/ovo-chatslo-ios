#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGBar : UIView
@property (nonatomic, copy) void (^onSelect)(NSInteger index);
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, strong) UIView *indicator;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) UIView *dot;
@property (nonatomic, assign) NSInteger badgeIndex;
@property (nonatomic, assign) NSInteger style;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIVisualEffect *commonEffect;
@property (nonatomic, strong) UIVisualEffectView *glassHost;
- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated;
- (void)lgApplyStyle:(NSInteger)style;
- (void)setBadgeHidden:(BOOL)hidden;
@end
