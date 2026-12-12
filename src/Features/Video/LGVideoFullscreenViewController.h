#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGVideoFullscreenViewController : UIViewController
@property (nonatomic, copy) NSString *path;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) AVPlayerLayer *playerLayer;
@property (nonatomic, strong) UIButton *playButton;
@property (nonatomic, assign) double startTime;
@property (nonatomic, copy) void (^onClose)(double time);
@property (nonatomic, strong) NSDictionary *moment;
@property (nonatomic, strong) LGDamakuView *danmakuView;
@property (nonatomic, strong) NSTimer *danmakuTimer;
- (instancetype)initWithPath:(NSString *)path startTime:(double)startTime moment:(NSDictionary *)moment;
@end
