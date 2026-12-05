#import "ForumViewController.h"

@implementation ForumViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.posts = [NSMutableArray array];
    self.expandedIds = [NSMutableSet set];
    self.page = 0;
    self.hasMore = YES;
    CGFloat w = self.view.bounds.size.width;

    UILabel *title = LBL(CGRectMake(24, 62, 200, 30), @"论坛", 26, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];

    UIButton *search = [UIButton buttonWithType:UIButtonTypeSystem];
    search.frame = CGRectMake(w - 124, 62, 40, 32);
    [search setImage:[UIImage systemImageNamed:@"magnifyingglass"] forState:UIControlStateNormal];
    search.tintColor = M3Primary();
    search.backgroundColor = M3Container();
    search.layer.cornerRadius = 16;
    search.layer.cornerCurve = kCACornerCurveContinuous;
    [search addTarget:self action:@selector(searchTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:search];

    UIButton *compose = [UIButton buttonWithType:UIButtonTypeSystem];
    compose.frame = CGRectMake(w - 76, 62, 56, 32);
    [compose setImage:[UIImage systemImageNamed:@"square.and.pencil"] forState:UIControlStateNormal];
    compose.tintColor = [UIColor whiteColor];
    compose.backgroundColor = M3Primary();
    compose.layer.cornerRadius = 16;
    compose.layer.cornerCurve = kCACornerCurveContinuous;
    [compose addTarget:self action:@selector(composeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:compose];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.estimatedRowHeight = 160;
    [self.view addSubview:self.table];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(reloadPosts) forControlEvents:UIControlEventValueChanged];
    self.table.refreshControl = refresh;

    self.emptyLabel = LBL(CGRectZero, @"还没有帖子，点右上角发第一条", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.color = M3Primary();
    self.spinner.hidesWhenStopped = YES;
    [self.view addSubview:self.spinner];

    [self reloadPosts];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.table.frame = CGRectMake(0, 100, w, h - 100 - 96);
    self.emptyLabel.frame = CGRectMake(24, 180, w - 48, 24);
    self.spinner.center = CGPointMake(w / 2, 160);
}

- (void)reloadPosts {
    self.page = 0;
    self.hasMore = YES;
    [self loadPage:1];
}

- (void)loadPage:(NSInteger)page {
    if (self.loading) { return; }
    self.loading = YES;
    if (page > 1) { [self.spinner startAnimating]; }
    NSMutableString *path = [NSMutableString stringWithFormat:@"/forum_posts?page=%ld&size=9", (long)page];
    if (self.tag.length) {
        [path appendFormat:@"&tag=%@", [self.tag stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]]];
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.loading = NO;
        [self_.spinner stopAnimating];
        [self_.table.refreshControl endRefreshing];
        if (error || [json[@"ok"] isEqual:@NO]) {
            if (page == 1) { self_.hasMore = NO; [self_.table reloadData]; }
            return;
        }
        NSArray *list = [json[@"posts"] isKindOfClass:[NSArray class]] ? json[@"posts"] : @[];
        if (page == 1) { [self_.posts removeAllObjects]; }
        [self_.posts addObjectsFromArray:list];
        self_.page = page;
        self_.hasMore = [json[@"hasMore"] boolValue];
        self_.emptyLabel.hidden = self_.posts.count > 0;
        [self_.table reloadData];
        if (page == 1) { LGForumReplyCacheReset(); }
        [self_ prefetchReplies:list];
    }];
}

- (void)prefetchReplies:(NSArray *)list {
    NSInteger limit = MIN((NSInteger)list.count, 9);
    for (NSInteger i = 0; i < limit; i++) {
        NSInteger pid = [list[i][@"id"] integerValue];
        if (pid <= 0) { continue; }
        NSString *key = [NSString stringWithFormat:@"%ld", (long)pid];
        if (LGForumReplyCache()[key]) { continue; }
        [LGAPI get:[NSString stringWithFormat:@"/forum_replies?id=%ld&page=1&size=20", (long)pid] completion:^(NSDictionary *json, NSError *error) {
            if (error || [json[@"ok"] isEqual:@NO]) { return; }
            NSArray *replies = [json[@"replies"] isKindOfClass:[NSArray class]] ? json[@"replies"] : @[];
            dispatch_async(dispatch_get_main_queue(), ^{
                LGForumReplyCache()[key] = replies;
            });
        }];
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.posts.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *post = self.posts[indexPath.row];
    BOOL expanded = [self.expandedIds containsObject:(post[@"id"] ?: @0)];
    return [LGForumCell heightForPost:post width:tableView.bounds.size.width expanded:expanded];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    LGForumCell *cell = [tableView dequeueReusableCellWithIdentifier:@"forum"];
    if (!cell) { cell = [[LGForumCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"forum"]; }
    NSDictionary *post = self.posts[indexPath.row];
    BOOL expanded = [self.expandedIds containsObject:(post[@"id"] ?: @0)];
    [cell applyPost:post width:tableView.bounds.size.width expanded:expanded target:self];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [self openDetail:self.posts[indexPath.row]];
}

- (void)openDetail:(NSDictionary *)post {
    ForumDetailViewController *page = [[ForumDetailViewController alloc] initWithPost:post];
    page.onChanged = ^{
        
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)forumExpandTapped:(UIButton *)sender {
    NSNumber *key = @(sender.tag);
    if ([self.expandedIds containsObject:key]) { [self.expandedIds removeObject:key]; }
    else { [self.expandedIds addObject:key]; }
    [self.table reloadData];
}

- (void)forumLikeTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    NSInteger index = NSNotFound;
    for (NSInteger i = 0; i < (NSInteger)self.posts.count; i++) {
        if ([self.posts[i][@"id"] integerValue] == pid) { index = i; break; }
    }
    if (index == NSNotFound) { return; }
    NSMutableDictionary *post = [self.posts[index] mutableCopy];
    BOOL liked = ![post[@"liked"] boolValue];
    post[@"liked"] = @(liked);
    post[@"likeCount"] = @([post[@"likeCount"] integerValue] + (liked ? 1 : -1));
    self.posts[index] = post;
    [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:index inSection:0]]
                      withRowAnimation:UITableViewRowAnimationNone];
    [LGAPI post:@"/forum_like" body:@{@"pid": @(pid)} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)forumReplyTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    for (NSDictionary *post in self.posts) {
        if ([post[@"id"] integerValue] == pid) { [self openDetail:post]; return; }
    }
}

- (void)searchTapped { if (self.onSearch) { self.onSearch(); } }

- (void)composeTapped {
    ForumComposeViewController *page = [[ForumComposeViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onPublished = ^{
        [weakSelf performSelector:@selector(reloadPosts) withObject:nil afterDelay:0.35];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (!self.hasMore || self.loading) { return; }
    CGFloat offset = scrollView.contentOffset.y;
    CGFloat total = scrollView.contentSize.height;
    if (offset + scrollView.bounds.size.height > total - 200) {
        [self loadPage:self.page + 1];
    }
}

@end
