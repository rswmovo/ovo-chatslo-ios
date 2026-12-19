#import <Foundation/Foundation.h>

/* 把桌面小组件要显示的数据写进 App Group：
   未读数、最新一条消息、最近帖子、最热帖子（点赞最多）。
   没有 App Group 权限（比如手工签名）时静默跳过，不影响主 App。 */
@interface LGWigetBridge : NSObject
+ (void)start;
+ (void)refresh;
@end
