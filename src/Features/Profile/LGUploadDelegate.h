#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGUploadDelegate : NSObject <NSURLSessionTaskDelegate>
@property (nonatomic, copy) void (^progress)(double);
@property (nonatomic, copy) void (^done)(NSString *url, NSError *error);
@end
