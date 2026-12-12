#import <UIKit/UIKit.h>

/* 吉伊卡哇版：Info.plist 带 LGKawaiiUI 时整套界面换成贴纸皮肤 */
BOOL LGKawaiiOn(void);
UIImage *LGKawaiiImage(NSString *name);
UIColor *LGKawaiiColor(NSInteger index);

/* 贴纸字体：站酷快乐体，没打进去就返回 nil，调用方回落到系统圆体 */
UIFont *LGKawaiiFont(CGFloat size, UIFontWeight weight);
/* 启动时注册一次字体 */
void LGKawaiiPrepare(void);
/* 界面音效：kw_click / kw_send / kw_coin / kw_success */
void LGKawaiiSound(NSString *name);
/* 音效开关：没配过时 Configured 为 NO，用来问一次 */
BOOL LGKawaiiSoundConfigured(void);
BOOL LGKawaiiSoundEnabled(void);
void LGKawaiiSoundSet(BOOL on);
void LGKawaiiAskSoundIfNeeded(UIViewController *host);
/* 三选一的随机小贴纸，同一个 seed 结果固定 */
UIImage *LGKawaiiRandomSticker(NSString *seed);
/* 只露上半身的探头视图，用来“趴”在条子上 */
UIView *LGKawaiiPeekView(NSString *name, CGFloat width);
