#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGAntiBot : NSObject <WKNavigationDelegate>
+ (void)refresh:(void (^)(BOOL ok))completion;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) NSMutableArray *waiters;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) NSUInteger downloadBytes;
@property (nonatomic, assign) NSInteger downloadRequests;
@property (nonatomic, assign) CFAbsoluteTime downloadStart;
@property (nonatomic, assign) NSInteger ticks;
+ (instancetype)shared;
+ (BOOL)isChallenge:(NSString *)text;
+ (BOOL)hasCookie;
- (void)ensure:(void (^)(BOOL ok))completion;
@end
