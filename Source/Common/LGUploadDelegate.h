#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGUploadDelegate : NSObject <NSURLSessionTaskDelegate>
@property (nonatomic, copy) void (^progress)(double);
@property (nonatomic, copy) void (^done)(NSString *url, NSError *error);
@end
