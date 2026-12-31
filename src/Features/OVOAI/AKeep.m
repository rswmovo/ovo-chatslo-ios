#import "ACore.h"
#import <AVFoundation/AVFoundation.h>

@interface AKeepAlive ()
@property (nonatomic, strong) AVAudioPlayer *player;
@property (nonatomic, strong) NSData *silence;
@property (nonatomic, assign) UIBackgroundTaskIdentifier task;
@property (nonatomic, assign) NSInteger count;
@end

@implementation AKeepAlive

+ (instancetype)shared {
    static AKeepAlive *g = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ g = [AKeepAlive new]; });
    return g;
}

/* 1 秒静音 WAV：44.1k / 单声道 / 16bit 全 0 */
- (NSData *)silenceData {
    if (_silence) return _silence;
    NSInteger rate = 44100, samples = 44100;
    NSInteger dataLen = samples * 2;
    NSMutableData *d = [NSMutableData data];
    [d appendBytes:"RIFF" length:4];
    uint32_t chunk = (uint32_t)(36 + dataLen);
    [d appendBytes:&chunk length:4];
    [d appendBytes:"WAVEfmt " length:8];
    uint32_t fmtLen = 16; [d appendBytes:&fmtLen length:4];
    uint16_t pcm = 1, ch = 1, bits = 16, block = 2;
    uint32_t byteRate = (uint32_t)(rate * 2);
    [d appendBytes:&pcm length:2];
    [d appendBytes:&ch length:2];
    uint32_t r32 = (uint32_t)rate; [d appendBytes:&r32 length:4];
    [d appendBytes:&byteRate length:4];
    [d appendBytes:&block length:2];
    [d appendBytes:&bits length:2];
    [d appendBytes:"data" length:4];
    uint32_t dl = (uint32_t)dataLen; [d appendBytes:&dl length:4];
    [d appendData:[NSMutableData dataWithLength:(NSUInteger)dataLen]];
    _silence = d;
    return _silence;
}

- (void)begin:(NSString *)why {
    __weak AKeepAlive *ws = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        AKeepAlive *s = ws;
        if (!s) return;
        s.count++;
        if (s.player.isPlaying) return;
        AVAudioSession *as = [AVAudioSession sharedInstance];
        [as setCategory:AVAudioSessionCategoryPlayback
            withOptions:AVAudioSessionCategoryOptionMixWithOthers
                  error:nil];
        [as setActive:YES error:nil];
        NSError *e = nil;
        s.player = [[AVAudioPlayer alloc] initWithData:[s silenceData] error:&e];
        s.player.numberOfLoops = -1;
        s.player.volume = 0.35;      // 数据本身是静音，只是别让系统判为“没在放”
        [s.player prepareToPlay];
        [s.player play];
        s.task = [[UIApplication sharedApplication] beginBackgroundTaskWithName:@"OVO-Agent"
                                                            expirationHandler:^{
            [UIApplication sharedApplication].idleTimerDisabled = NO;
        }];
    });
}

- (void)end {
    __weak AKeepAlive *ws = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        AKeepAlive *s = ws;
        if (!s) return;
        if (s.count > 0) s.count--;
        if (s.count > 0) return;
        [s.player stop];
        s.player = nil;
        if (s.task != UIBackgroundTaskInvalid) {
            [[UIApplication sharedApplication] endBackgroundTask:s.task];
            s.task = UIBackgroundTaskInvalid;
        }
    });
}

@end
