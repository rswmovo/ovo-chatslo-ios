#import <UIKit/UIKit.h>

/* 已读情况浮层：不用系统弹窗，自己画一张卡片 */
@interface LGReadStatusCard : UIView

+ (void)showInView:(UIView *)host
             title:(NSString *)title
         readNames:(NSArray<NSString *> *)readNames
       unreadNames:(NSArray<NSString *> *)unreadNames;

@end
