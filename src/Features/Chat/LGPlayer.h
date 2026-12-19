#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPlayer : NSObject
@property (nonatomic, strong) AVAudioPlayer *player;
/** 当前播放的消息 id，撤回时判断该不该停 */
@property (nonatomic, copy) NSString *currentKey;
+ (instancetype)shared;
- (void)playURL:(NSString *)url;
- (void)playURL:(NSString *)url key:(NSString *)key;
- (void)playFile:(NSString *)path;
- (void)playFile:(NSString *)path key:(NSString *)key;
- (void)stop;
@end
