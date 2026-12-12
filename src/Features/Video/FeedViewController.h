#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface FeedViewController : UIViewController <UIScrollViewDelegate>
@property (nonatomic, assign) BOOL onScreen;
@property (nonatomic, assign) BOOL profileLoading;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) NSMutableArray *cells;
@property (nonatomic, strong) NSArray *moments;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIRefreshControl *refresh;
- (void)resumePlayback;
- (void)pausePlayback;
@end
