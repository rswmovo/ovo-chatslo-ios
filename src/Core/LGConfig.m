#import "LGUmbrella.h"

#import <UIKit/UIKit.h>

#import <UIKit/UIKit.h>

#import <AVFoundation/AVFoundation.h>
#import <WebKit/WebKit.h>
#import <CommonCrypto/CommonCryptor.h>
#import <CommonCrypto/CommonDigest.h>
#import <Security/Security.h>
#import <CommonCrypto/CommonHMAC.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <Photos/Photos.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <PhotosUI/PhotosUI.h>
#import <Speech/Speech.h>
#import <UserNotifications/UserNotifications.h>

void LGAddHeader(id target, UIViewController *vc, NSString *title);

#pragma mark - 常量



/* 平台要分享码换 cookie，同域请求统一带上，免得首屏被 403 */
NSString *LGShareURL(NSString *url) {
    if (![url isKindOfClass:[NSString class]] || !url.length) { return url; }
    if ([url rangeOfString:@"sharecode="].location != NSNotFound) { return url; }
    if ([url rangeOfString:@"workbuddy.host"].location == NSNotFound) { return url; }
    NSString *sep = [url rangeOfString:@"?"].location == NSNotFound ? @"?" : @"&";
    return [url stringByAppendingFormat:@"%@sharecode=%@", sep, kShareCode];
}

@class AccountViewController;
@class LGVideoTagViewController;
NSArray *LGTagsFromMoment(NSDictionary *moment);
NSString *LGContentWithoutTags(NSString *content);


@class VaccViewController;
NSString *LGMeId(void);
NSString *LGTimeText(double ts);

NSString *LGCommentAvatarURL(NSString *uid);
void LGToast(NSString *text);
void LGAttachKeyboardScroll(UIScrollView *scroll, UIViewController *vc);
/* 硬币余额全局缓存：投币面板和我的页共用，避免每次点投币都等网络 */
void LGCoinsSet(NSInteger coins, BOOL infinite) {
    LGCoinsValue = coins;
    LGCoinsInfiniteFlag = infinite;
    [[NSUserDefaults standardUserDefaults] setInteger:coins forKey:@"lg.me.coins"];
    [[NSUserDefaults standardUserDefaults] setBool:infinite forKey:@"lg.me.coins.infinite"];
    [[NSNotificationCenter defaultCenter] postNotificationName:LGCoinsChangedNote object:nil];
}
NSDictionary *LGGroupCached(NSInteger gid);





/* 发送名片页：整页选择器，群聊和好友分组，带搜索和每行发送按钮 */


void LGGroupStore(NSInteger gid, NSDictionary *group);
void LGGroupPrefetch(NSInteger gid);
void LGUploadImageProgress(UIImage *image, void (^progress)(double), void (^done)(NSString *url));
void LGUploadFileProgress(NSData *data, NSString *filename, NSString *mime,
                                 void (^progress)(double value), void (^done)(NSString *url));
NSString *LGUploadLastError(void);
