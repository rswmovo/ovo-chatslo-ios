/* 设置页统一卡片式 UI 组件（3.0.35 起设置内所有页面改用这套） */
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

typedef NS_ENUM(NSInteger, LGSettingAccessory) {
    LGSettingAccessoryNone = 0,
    LGSettingAccessoryChevron,
    LGSettingAccessorySwitch,
    LGSettingAccessoryCheck,
    LGSettingAccessoryValue
};

@interface LGSettingRow : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *value;      /* accessory == Value 时右侧文字 */
@property (nonatomic, copy) NSString *symbol;     /* SF Symbol 名 */
@property (nonatomic, strong) UIColor *tint;      /* 图标底色 */
@property (nonatomic, assign) LGSettingAccessory accessory;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) NSString *key;
@property (nonatomic, strong) id userInfo;
@property (nonatomic, copy) void (^onTap)(LGSettingRow *row);
@property (nonatomic, copy) void (^onSwitch)(LGSettingRow *row, BOOL on);

+ (instancetype)title:(NSString *)title
                  sub:(NSString *)sub
               symbol:(NSString *)symbol
                 tint:(UIColor *)tint
                  acc:(LGSettingAccessory)acc;
@end

@interface LGSettingSection : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *footer;
@property (nonatomic, strong) NSMutableArray<LGSettingRow *> *rows;
+ (instancetype)title:(NSString *)title rows:(NSArray<LGSettingRow *> *)rows;
@end

@interface LGSettingListController : UIViewController
/* 子类覆盖：返回整页的分组数据 */
- (NSArray<LGSettingSection *> *)buildSections;
/* 子类可覆盖：页面标题 */
- (NSString *)pageTitle;
/* 子类可覆盖：标题下方的自定义控件（分段控件、操作按钮等），返回 nil 则不留空 */
- (UIView *)headerAccessoryView;
/* 自定义控件改变了内容，需要重建 */
- (void)reloadHeaderAccessory;
/* 数据变了以后重建整页 */
- (void)refreshSections;
@end

/* 供其它页面复用的配色 */
UIColor *LGSettingCardBG(void);
UIColor *LGSettingCardBorder(void);
UIColor *LGSettingIconBG(UIColor *tint);
