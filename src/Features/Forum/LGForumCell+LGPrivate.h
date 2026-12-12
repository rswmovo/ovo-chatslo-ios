#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGForumCell (LGPrivate)
+ (CGFloat)cardWidth:(CGFloat)width;
+ (CGFloat)heightForPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded;
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier;
- (void)applyPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded target:(id)target;
@end
