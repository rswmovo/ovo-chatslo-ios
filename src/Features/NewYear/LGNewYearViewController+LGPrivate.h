#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGNewYearViewController (LGPrivate)
- (BOOL)prefersStatusBarHidden;
- (NSArray *)timerContentViews;
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation;
- (UIInterfaceOrientationMask)supportedInterfaceOrientations;
- (UILabel *)digitLabel;
- (void)buildSyncView;
- (void)closeSelf;
- (void)composeTapped;
- (void)flyMessage:(NSDictionary *)m;
- (void)hideChatPanel;
- (void)hideSyncView;
- (void)loadInfo;
- (void)pollMessages;
- (void)showChatPanel;
- (void)tick;
- (void)toggleChatPanel;
- (void)viewDidDisappear:(BOOL)animated;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
- (void)viewWillAppear:(BOOL)animated;
@end
