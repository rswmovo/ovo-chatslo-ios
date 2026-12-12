#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface CallViewController (LGPrivate)
+ (CallViewController *)current;
- (instancetype)initWithPeer:(NSInteger)peer name:(NSString *)name kind:(NSString *)kind room:(NSString *)room incoming:(BOOL)incoming;
- (void)acceptTapped;
- (void)becomeActive;
- (void)buttonAt:(CGPoint)center color:(UIColor *)color image:(NSString *)image action:(SEL)action title:(NSString *)title;
- (void)cancelTapped;
- (void)cancelWithReason:(NSString *)reason;
- (void)dealloc;
- (void)finishAfter:(double)delay;
- (void)hangupTapped;
- (void)muteTapped;
- (void)placeOutgoingCall;
- (void)rejectTapped;
- (void)signal:(NSNotification *)note;
- (void)speakerTapped;
- (void)startCallTimer:(NSInteger)limit countdown:(BOOL)countdown;
- (void)startCameraPreview;
- (void)startRinging;
- (void)stopRinging;
- (void)viewDidLoad;
- (void)viewWillDisappear:(BOOL)animated;
@end
