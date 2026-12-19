#import <UIKit/UIKit.h>

/* 聊天背景：自定义图片 + 磨砂（模糊 + 薄雾 + 细噪点），只存本机 */
@interface LGChatBackground : NSObject

/** 会话背景 key：直接用会话标识，群 g123 / 单聊 u456 */
+ (NSString *)keyForConversation:(NSString *)convKey;

/** 这个会话是否有背景（会话自己的，或全局的） */
+ (BOOL)hasForConversation:(NSString *)convKey;

/** 存一张图给这个会话，失败返回 NO */
+ (BOOL)saveImage:(UIImage *)image forConversation:(NSString *)convKey;

/** 直接存一张图作为"所有聊天通用"背景 */
+ (BOOL)saveImageAsAll:(UIImage *)image;

/** 把当前会话的背景复制成"所有聊天通用" */
+ (BOOL)saveAsAllForConversation:(NSString *)convKey;

/** 清掉某个会话的背景（不动全局） */
+ (void)clearForConversation:(NSString *)convKey;

/** 清掉全部（含全局与本地文件） */
+ (void)clearAll;

/** 取磨砂后的背景图，没有背景返回 nil */
+ (UIImage *)frostedImageForConversation:(NSString *)convKey dark:(BOOL)dark;

@end
