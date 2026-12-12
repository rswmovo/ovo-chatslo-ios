#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGCommentCell : UITableViewCell
@property (nonatomic, strong) UIView *avatarView;
@property (nonatomic, strong) UIImageView *avatarImageView;
@property (nonatomic, strong) UILabel *avatarLabel;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *contentLabel;
@property (nonatomic, strong) UIImageView *stickerView;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) UIButton *replyButton;
@property (nonatomic, strong) UIButton *repliesButton;
@property (nonatomic, strong) UIButton *pinButton;
@property (nonatomic, assign) BOOL isOwner;
@property (nonatomic, assign) BOOL showUpBadge;
@property (nonatomic, copy) void (^onPin)(void);
@property (nonatomic, strong) UIView *threadLine;
@property (nonatomic, copy) NSString *stickerURLString;
@property (nonatomic, copy) NSString *avatarURLString;
@property (nonatomic, copy) void (^onLike)(void);
@property (nonatomic, copy) void (^onReply)(void);
@property (nonatomic, copy) void (^onToggleReplies)(void);
- (void)configureWithComment:(NSDictionary *)comment
                        reply:(BOOL)isReply
                     expanded:(BOOL)expanded
                   replyCount:(NSInteger)replyCount
                        width:(CGFloat)width;
+ (CGFloat)heightForComment:(NSDictionary *)comment
                      reply:(BOOL)isReply
                replyCount:(NSInteger)replyCount
                      width:(CGFloat)width;
@end
