#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGRecorder : NSObject
@property (nonatomic, strong) AVAudioRecorder *recorder;
@property (nonatomic, strong) NSString *path;
@property (nonatomic, assign) CFAbsoluteTime startAt;
@property (nonatomic, assign) BOOL recording;
+ (instancetype)shared;
- (BOOL)start;
- (NSData *)stopWithDuration:(double *)duration;
- (void)cancel;
- (double)currentSeconds;
@end
