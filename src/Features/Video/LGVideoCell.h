#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGVideoCell : UIView
@property (nonatomic, strong) NSDictionary *moment;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) AVPlayerLayer *playerLayer;
@property (nonatomic, strong) UILabel *authorLabel;
@property (nonatomic, strong) UIButton *followButton;
@property (nonatomic, assign) BOOL following;
@property (nonatomic, strong) UILabel *captionLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UIImageView *coverView;
@property (nonatomic, strong) UIView *loadingBar;
@property (nonatomic, strong) UILabel *loadingLabel;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, copy) void (^onComment)(NSDictionary *moment);
@property (nonatomic, copy) void (^onLike)(NSDictionary *moment);
@property (nonatomic, copy) void (^onAuthor)(NSDictionary *moment);
@property (nonatomic, strong) UIButton *playBadge;
@property (nonatomic, strong) UIView *progressTrack;
@property (nonatomic, strong) UIView *progressFill;
@property (nonatomic, copy) NSString *videoURL;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UIScrollView *tagBar;
@property (nonatomic, strong) NSArray *tags;
@property (nonatomic, assign) BOOL tagLocked;
@property (nonatomic, assign) BOOL viewReported;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) NSTimer *ticker;
@property (nonatomic, assign) BOOL ready;
@property (nonatomic, assign) BOOL landscapeVideo;
@property (nonatomic, strong) UIButton *coinButton;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *coinCountLabel;
@property (nonatomic, assign) CGFloat videoAspect;
@property (nonatomic, strong) UIButton *muteButton;
@property (nonatomic, copy) NSString *localPath;
@property (nonatomic, strong) UIButton *fullscreenButton;
@property (nonatomic, strong) LGDamakuView *danmakuView;
@property (nonatomic, strong) UIButton *danmakuButton;
@property (nonatomic, assign) BOOL preloadOnly;
- (void)configure:(NSDictionary *)moment;
- (void)prepare;
- (void)preload;
- (void)play;
- (void)pause;
@end
