#import "LGPlayer.h"

@implementation LGPlayer

+ (instancetype)shared {
    static LGPlayer *instance = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[LGPlayer alloc] init]; });
    return instance;
}

- (void)stop {
    [self.player stop];
    self.player = nil;
}

- (void)playFile:(NSString *)path {
    if (!path.length) { return; }
    [self stop];
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback error:nil];
    [session setActive:YES error:nil];
    AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithContentsOfURL:[NSURL fileURLWithPath:path] error:nil];
    if (!player) { return; }
    self.player = player;
    [player play];
}

- (void)playURL:(NSString *)url {
    if (!url.length) { return; }
    [self stop];
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback error:nil];
    [session setActive:YES error:nil];
    __weak typeof(self) weakSelf = self;
    [[[NSURLSession sharedSession] dataTaskWithURL:[NSURL URLWithString:url]
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (!data.length) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:data error:nil];
                if (!player) { return; }
                weakSelf.player = player;
                [player play];
            });
        }] resume];
}

@end
