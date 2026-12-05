#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGForumCell : UITableViewCell
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *avatarLetter;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UILabel *bodyLabel;
@property (nonatomic, strong) UIButton *expandButton;
@property (nonatomic, strong) UILabel *tagLabel;
@property (nonatomic, strong) UIImageView *image1;
@property (nonatomic, strong) UIImageView *image2;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) UIButton *replyButton;
+ (CGFloat)heightForPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded;
- (void)applyPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded target:(id)target;
@end
