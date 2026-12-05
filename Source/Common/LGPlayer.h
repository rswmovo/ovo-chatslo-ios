#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGPlayer : NSObject
@property (nonatomic, strong) AVAudioPlayer *player;
+ (instancetype)shared;
- (void)playURL:(NSString *)url;
- (void)playFile:(NSString *)path;
- (void)stop;
@end
