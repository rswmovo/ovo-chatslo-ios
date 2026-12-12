#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGUpdateDownloader : NSObject <NSURLSessionDownloadDelegate, UIDocumentPickerDelegate>
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) NSURLSessionDownloadTask *task;
@property (nonatomic, strong) UIView *overlay;
@property (nonatomic, strong) UIProgressView *bar;
@property (nonatomic, strong) UILabel *progressLabel;
@property (nonatomic, copy) NSString *fileName;
@property (nonatomic, strong) NSURL *savedURL;
@end
