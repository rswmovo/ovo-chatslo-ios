#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGFilePickHelper : NSObject <UIDocumentPickerDelegate>
@property (nonatomic, copy) void (^onPick)(NSURL *url);
@end
