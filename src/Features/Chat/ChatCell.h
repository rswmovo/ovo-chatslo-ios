#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ChatCell : UITableViewCell <UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *textLabel2;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *roleBadge;
/** 第二枚角色标签：站长与群主/管理员同时存在时并排显示 */
@property (nonatomic, strong) UILabel *roleBadge2;
@property (nonatomic, strong) UILabel *metaLabel;
/** 已读回执行：一排已读人小头像 + 全部已读/已读 */
@property (nonatomic, strong) UIView *readBar;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UIImageView *mediaView;
@property (nonatomic, strong) UILabel *avatarInitial;
@property (nonatomic, strong) UILabel *recallLabel;
@property (nonatomic, strong) UILabel *reactionLabel;
@property (nonatomic, strong) UIView *quoteView;
@property (nonatomic, strong) UILabel *quoteLabel;
@property (nonatomic, assign) BOOL audioPlaying;
@property (nonatomic, copy) NSString *quoteMessageId;
@property (nonatomic, strong) UIView *replyBar;
@property (nonatomic, strong) UIButton *replyField;
@property (nonatomic, copy) void (^onReact)(void);
@property (nonatomic, copy) void (^onImageEmoji)(NSString *emoji);
@property (nonatomic, copy) void (^onImageReply)(void);
@property (nonatomic, copy) void (^onPat)(void);
/** 点已读回执：看谁读了、谁没读 */
@property (nonatomic, copy) void (^onReadTap)(void);
@property (nonatomic, copy) void (^onQuoteTap)(NSString *messageId);
@property (nonatomic, copy) void (^onSwipeQuote)(void);
@property (nonatomic, copy) void (^onAvatarTap)(void);
@property (nonatomic, strong) CAShapeLayer *ringLayer;
@property (nonatomic, strong) CAGradientLayer *audioGradient;
@property (nonatomic, strong) UIView *audioBars;
@property (nonatomic, strong) UILabel *audioTime;
@property (nonatomic, strong) UIImageView *audioIcon;
@property (nonatomic, strong) UIImageView *cardAvatar;
@property (nonatomic, strong) NSDictionary *filePayload;
@property (nonatomic, copy) void (^onFileTap)(void);
@property (nonatomic, assign) BOOL fileDownloading;
@property (nonatomic, assign) BOOL fileExpired;
- (void)fileHit:(id)sender;
@property (nonatomic, strong) UILabel *cardInitial;
- (void)configureAudio:(BOOL)isAudio message:(NSDictionary *)message mine:(BOOL)mine;
- (void)showUploadRing:(double)progress;
- (void)hideUploadRing;
@end
