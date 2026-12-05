#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGUploadHUD ()
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *percentLabel;
@property (nonatomic, strong) UILabel *detailLabel;
@property (nonatomic, strong) UIView *track;
@property (nonatomic, strong) UIView *fill;
@property (nonatomic, assign) NSUInteger totalBytes;
@property (nonatomic, assign) CFAbsoluteTime startTime;
@property (nonatomic, assign) double lastProgress;
@property (nonatomic, assign) BOOL finished;
@end
