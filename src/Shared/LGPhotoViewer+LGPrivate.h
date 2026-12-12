#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPhotoViewer (LGPrivate)
- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView;
- (void)doubleTapped:(UITapGestureRecognizer *)tap;
- (void)tapClose;
- (void)viewDidLoad;
@end
