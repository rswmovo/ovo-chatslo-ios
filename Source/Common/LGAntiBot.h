#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGAntiBot : NSObject <WKNavigationDelegate>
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
