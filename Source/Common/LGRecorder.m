#import "LGRecorder.h"

@implementation LGRecorder

+ (instancetype)shared {
    static LGRecorder *recorder = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ recorder = [[LGRecorder alloc] init]; });
    return recorder;
}

- (BOOL)start {
    [self cancel];
    AVAudioSession *session = [AVAudioSession sharedInstance];
    NSError *error = nil;
    [session setCategory:AVAudioSessionCategoryPlayAndRecord
              withOptions:AVAudioSessionCategoryOptionDefaultToSpeaker error:&error];
    [session setActive:YES error:&error];
    if (error) { LGToast(@"麦克风不可用"); return NO; }
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"lg_voice.m4a"];
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    NSDictionary *settings = @{
        AVFormatIDKey: @(kAudioFormatMPEG4AAC),
        AVSampleRateKey: @22050,
        AVNumberOfChannelsKey: @1,
        AVEncoderAudioQualityKey: @(AVAudioQualityMedium)
    };
    AVAudioRecorder *recorder = [[AVAudioRecorder alloc] initWithURL:[NSURL fileURLWithPath:path]
                                                             settings:settings error:&error];
    if (error || ![recorder record]) { LGToast(@"录音启动失败"); return NO; }
    self.recorder = recorder;
    self.path = path;
    self.startAt = CFAbsoluteTimeGetCurrent();
    self.recording = YES;
    return YES;
}

- (double)currentSeconds {
    if (!self.recording) { return 0; }
    return CFAbsoluteTimeGetCurrent() - self.startAt;
}

- (NSData *)stopWithDuration:(double *)duration {
    if (!self.recording) { return nil; }
    double seconds = [self currentSeconds];
    [self.recorder stop];
    self.recording = NO;
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setActive:NO withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:nil];
    NSData *data = [NSData dataWithContentsOfFile:self.path];
    if (duration) { *duration = seconds; }
    return data;
}

- (void)cancel {
    if (self.recorder && self.recording) { [self.recorder stop]; }
    self.recording = NO;
    if (self.path.length) { [[NSFileManager defaultManager] removeItemAtPath:self.path error:nil]; }
    self.recorder = nil;
}

@end
