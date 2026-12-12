#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGVideoCell (LGPrivate)
- (UIViewController *)hostViewController;
- (instancetype)initWithFrame:(CGRect)frame;
- (void)applyLiked:(BOOL)liked;
- (void)avatarTapped;
- (void)coinTapped;
- (void)commentTapped;
- (void)configure:(NSDictionary *)moment;
- (void)danmakuTapped;
- (void)dealloc;
- (void)fullscreenTapped;
- (void)layoutSubviews;
- (void)likeTapped;
- (void)pause;
- (void)play;
- (void)preload;
- (void)prepare;
- (void)reachedEnd:(NSNotification *)note;
- (void)renderTags;
- (void)reportVideoView;
- (void)soundChanged:(NSNotification *)note;
- (void)startPlayingPath:(NSString *)path autoPlay:(BOOL)autoPlay;
- (void)startTicker;
- (void)tagTapped:(UIButton *)sender;
- (void)toggleMute;
- (void)togglePlay;
@end
