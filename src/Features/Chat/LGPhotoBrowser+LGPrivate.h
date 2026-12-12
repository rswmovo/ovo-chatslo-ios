#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPhotoBrowser (LGPrivate)
- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView;
- (void)closeTapped;
- (void)presentImage:(UIImage *)image;
- (void)saveTapped;
- (void)viewDidLoad;
@end
