#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPlayer : NSObject
@property (nonatomic, strong) AVAudioPlayer *player;
+ (instancetype)shared;
- (void)playURL:(NSString *)url;
- (void)playFile:(NSString *)path;
- (void)stop;
@end
