#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGAntiBot (LGPrivate)
+ (BOOL)hasCookie;
+ (BOOL)isChallenge:(NSString *)text;
+ (instancetype)shared;
+ (void)refresh:(void (^)(BOOL ok))completion;
- (void)ensure:(void (^)(BOOL))completion;
- (void)finish:(BOOL)ok;
- (void)harvest:(BOOL)gotJS;
- (void)poll;
- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation;
@end
