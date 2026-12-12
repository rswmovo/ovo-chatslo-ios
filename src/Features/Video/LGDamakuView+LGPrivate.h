#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGDamakuView (LGPrivate)
- (instancetype)initWithFrame:(CGRect)frame;
- (void)bindMoment:(NSDictionary *)moment;
- (void)dealloc;
- (void)loadIfNeeded;
- (void)reset;
- (void)sendText:(NSString *)text completion:(void (^)(BOOL, NSString *))completion;
- (void)setRunning:(BOOL)running;
- (void)spawn:(NSDictionary *)item at:(double)now;
- (void)step:(CADisplayLink *)link;
@end
