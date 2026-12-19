#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGBar : UIView
@property (nonatomic, copy) void (^onSelect)(NSInteger index);
@property (nonatomic, copy) void (^onLongPress)(NSInteger index);
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, strong) UIView *indicator;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) UIView *dot;
@property (nonatomic, assign) NSInteger badgeIndex;
@property (nonatomic, assign) NSInteger style;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIVisualEffect *commonEffect;
@property (nonatomic, strong) UIVisualEffectView *glassHost;
/* 概念版炫彩底栏：只在这个版本打开 */
@property (nonatomic, assign) BOOL conceptOn;
@property (nonatomic, strong) UIView *conceptRing;
@property (nonatomic, strong) UIView *conceptHalo;
@property (nonatomic, strong) UIView *conceptSheen;
@property (nonatomic, strong) CAGradientLayer *conceptRingGradient;
@property (nonatomic, strong) CAGradientLayer *conceptHaloGradient;
@property (nonatomic, strong) CAGradientLayer *conceptSheenGradient;
@property (nonatomic, strong) CAShapeLayer *conceptRingMask;
@property (nonatomic, strong) CAShapeLayer *conceptHaloMask;
@property (nonatomic, strong) CAShapeLayer *conceptSheenMask;
- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated;
- (void)lgApplyStyle:(NSInteger)style;
- (void)setBadgeHidden:(BOOL)hidden;
- (void)lgEnableConceptGlow;
+ (NSArray *)lgConceptColors;
@end
