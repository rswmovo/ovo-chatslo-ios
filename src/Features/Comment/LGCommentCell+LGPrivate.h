#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGCommentCell (LGPrivate)
+ (CGFloat)heightForComment:(NSDictionary *)comment reply:(BOOL)isReply replyCount:(NSInteger)replyCount width:(CGFloat)width;
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier;
- (void)configureWithComment:(NSDictionary *)comment reply:(BOOL)isReply expanded:(BOOL)expanded replyCount:(NSInteger)replyCount width:(CGFloat)width;
- (void)likeTapped;
- (void)pinTapped;
- (void)prepareForReuse;
- (void)repliesTapped;
- (void)replyTapped;
@end
