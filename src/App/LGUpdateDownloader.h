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
@property (nonatomic, assign) int64_t expectedBytes;
@property (nonatomic, assign) NSUInteger retryCount;
@property (nonatomic, copy) NSString *retryURLString;
@property (nonatomic, assign) UIBackgroundTaskIdentifier bgTask;
/* 移动数据下的超音速下载 */
@property (nonatomic, assign) BOOL turbo;
@property (nonatomic, strong) UIView *rainbow;
@property (nonatomic, strong) NSMutableArray *chunkTasks;
@property (nonatomic, assign) long long chunkTotal;
@property (nonatomic, assign) long long chunkDone;
@property (nonatomic, assign) NSInteger chunksLeft;
@property (nonatomic, copy) NSString *turboPath;
/* 分段的镜像列表与重试次数 */
@property (nonatomic, strong) NSArray *chunkMirrors;
@property (nonatomic, strong) NSMutableDictionary *chunkTries;
@end
