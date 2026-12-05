#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface CallViewController () <AVCaptureVideoDataOutputSampleBufferDelegate>
@property (nonatomic, assign) NSInteger peer;
@property (nonatomic, copy) NSString *peerName;
@property (nonatomic, copy) NSString *kind;
@property (nonatomic, copy) NSString *room;
@property (nonatomic, assign) BOOL incoming;
@property (nonatomic, assign) BOOL active;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *timerLabel;
@property (nonatomic, strong) NSMutableArray *actionButtons;
@property (nonatomic, strong) NSTimer *tickTimer;
@property (nonatomic, strong) NSTimer *ringTimer;
@property (nonatomic, assign) NSInteger seconds;
@property (nonatomic, strong) AVCaptureSession *capture;
@property (nonatomic, strong) AVCaptureVideoPreviewLayer *preview;
@end
