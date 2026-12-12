#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGVideoFullscreenViewController (LGPrivate)
- (BOOL)prefersStatusBarHidden;
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation;
- (UIInterfaceOrientationMask)supportedInterfaceOrientations;
- (instancetype)initWithPath:(NSString *)path startTime:(double)startTime moment:(NSDictionary *)moment;
- (void)closeTapped;
- (void)dealloc;
- (void)reachedEnd:(NSNotification *)note;
- (void)togglePlay;
- (void)viewDidAppear:(BOOL)animated;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
@end
