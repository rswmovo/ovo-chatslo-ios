#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPlayer (LGPrivate)
+ (instancetype)shared;
- (void)playFile:(NSString *)path;
- (void)playURL:(NSString *)url;
- (void)stop;
@end
