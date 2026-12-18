#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

/* 液态玻璃外观：只在签名时被显式开启才生效，普通签名打开还是原来的界面 */

/** 签名工具往 Info.plist 里写了开关就算开启 */
BOOL LGLiquidGlassEnabled(void);

/** 启动时调一次：装好全局钩子，让每个页面自动铺玻璃底 */
void LGLiquidGlassInstall(void);

/** 给某个页面铺玻璃底（钩子里自己会调，一般不用手动调） */
void LGLiquidGlassApply(UIView *view);
