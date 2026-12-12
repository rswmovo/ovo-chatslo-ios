#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface FeedViewController (LGPrivate)
- (LGVideoCell *)cellForMoment:(NSDictionary *)moment;
- (void)appendNewMoments:(NSArray *)feed;
- (void)hideProfileLoading;
- (void)layoutCells;
- (void)loadCachedFeed;
- (void)loadFeed;
- (void)pausePlayback;
- (void)prepareNextTwo:(NSInteger)index;
- (void)renderMoments:(NSArray *)moments;
- (void)resumePlayback;
- (void)saveFeedToCache:(NSArray *)moments;
- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView;
- (void)showProfileLoading;
- (void)showVaccEntry;
- (void)vaccTapped;
- (void)viewDidAppear:(BOOL)animated;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
- (void)viewWillDisappear:(BOOL)animated;
@end
