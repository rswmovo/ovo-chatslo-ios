#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, LGThemeMode) {
    LGThemeModeLiquid = 0,
    LGThemeModeMaterial = 1
};

extern NSString *const LGThemeDidChangeNotification;

@interface LGTheme : NSObject
+ (LGThemeMode)mode;
+ (void)setMode:(LGThemeMode)mode;
@end

/// 单个工具的面板（每个 index 对应一套真功能）
@interface ToolPanelViewController : UIViewController
- (instancetype)initWithToolIndex:(NSInteger)index title:(NSString *)title;
@end

/// 设置页：液态玻璃 / Material 3 Expressive
@interface SettingsViewController : UIViewController
@end
