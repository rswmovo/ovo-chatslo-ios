#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ForumViewController (LGPrivate)
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)composeTapped;
- (void)favEntryTapped;
- (void)forumBackTapped;
- (void)forumExpandTapped:(UIButton *)sender;
- (void)forumCoinTapped:(UIButton *)sender;
- (void)forumFavTapped:(UIButton *)sender;
- (void)forumLikeTapped:(UIButton *)sender;
- (void)forumReplyTapped:(UIButton *)sender;
- (void)askCoinForPid:(NSInteger)pid;
- (void)applyCoinResult:(NSDictionary *)json pid:(NSInteger)pid;
- (void)sendCoinForPid:(NSInteger)pid count:(NSInteger)count;
- (void)loadPage:(NSInteger)page;
- (void)openDetail:(NSDictionary *)post;
- (void)prefetchReplies:(NSArray *)list;
- (void)reloadPosts;
- (void)scrollViewDidScroll:(UIScrollView *)scrollView;
- (void)searchTapped;
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
@end
