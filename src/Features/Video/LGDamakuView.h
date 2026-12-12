#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGDamakuView : UIView
@property (nonatomic, copy) NSString *mid;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) NSMutableSet *emitted;
@property (nonatomic, strong) NSMutableArray *live;
@property (nonatomic, strong) CADisplayLink *link;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) NSInteger laneCursor;
@property (nonatomic, assign) double lastTime;
@property (nonatomic, copy) double (^timeProvider)(void);
@property (nonatomic, copy) void (^onError)(NSString *message);
- (void)bindMoment:(NSDictionary *)moment;
- (void)setRunning:(BOOL)running;
- (void)sendText:(NSString *)text completion:(void (^)(BOOL ok, NSString *error))completion;
@end
