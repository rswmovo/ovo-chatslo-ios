#import "ACore.h"

@interface ADrawer : UIView
@property (nonatomic, copy) void (^onPick)(AConv *c);
@property (nonatomic, copy) void (^onNew)(void);
@property (nonatomic, copy) void (^onSettings)(void);
@property (nonatomic, copy) void (^onDelete)(AConv *c);
- (void)setCurrentConv:(AConv *)c;
- (void)show;
@end
