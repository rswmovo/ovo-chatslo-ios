#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface ChatCell : UITableViewCell
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *textLabel2;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UIImageView *mediaView;
@property (nonatomic, strong) UILabel *avatarInitial;
@property (nonatomic, strong) UILabel *recallLabel;
@property (nonatomic, strong) UILabel *reactionLabel;
@property (nonatomic, strong) UIView *quoteView;
@property (nonatomic, strong) UILabel *quoteLabel;
@property (nonatomic, copy) NSString *quoteMessageId;
@property (nonatomic, strong) UIView *replyBar;
@property (nonatomic, strong) UIButton *replyField;
@property (nonatomic, copy) void (^onReact)(void);
@property (nonatomic, copy) void (^onImageEmoji)(NSString *emoji);
@property (nonatomic, copy) void (^onImageReply)(void);
@property (nonatomic, copy) void (^onPat)(void);
@property (nonatomic, copy) void (^onQuoteTap)(NSString *messageId);
@property (nonatomic, strong) CAShapeLayer *ringLayer;
@property (nonatomic, strong) CAGradientLayer *audioGradient;
@property (nonatomic, strong) UIView *audioBars;
@property (nonatomic, strong) UILabel *audioTime;
@property (nonatomic, strong) UIImageView *audioIcon;
- (void)configureAudio:(BOOL)isAudio message:(NSDictionary *)message mine:(BOOL)mine;
- (void)showUploadRing:(double)progress;
- (void)hideUploadRing;
@end
