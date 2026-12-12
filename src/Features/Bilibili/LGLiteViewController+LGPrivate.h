#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGLiteViewController (LGPrivate)
- (void)backTapped;
- (void)buildWeb;
- (void)dealloc;
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context;
- (void)reloadWeb;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error;
@end
