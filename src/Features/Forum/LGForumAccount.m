#import "LGUmbrella.h"

/* 服务端分享码：查他人主页时带上，返回里会多出 IP 归属 */
static NSString *const LGForumShareCode = @"2AADU6GCOD";

NSString *LGForumValueIP(NSDictionary *d) {
    if (![d isKindOfClass:[NSDictionary class]]) { return nil; }
    /* 服务端给省就显示省；只给了 IP 也照实显示，不要整条空着 */
    NSArray *keys = @[@"province", @"region", @"area", @"provinceName", @"regionName",
                      @"location", @"ipLocation", @"ip_area", @"ipArea", @"city",
                      @"ip", @"loginIp", @"addr", @"address"];
    for (NSString *k in keys) {
        id v = d[k];
        NSString *t = nil;
        if ([v isKindOfClass:[NSString class]]) {
            t = [(NSString *)v stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        } else if ([v isKindOfClass:[NSNumber class]] && [v longValue] != 0) {
            t = [v stringValue];
        }
        if (!t.length) { continue; }
        if ([t isEqualToString:@"null"] || [t isEqualToString:@"0"] || [t isEqualToString:@"未知"]) { continue; }
        for (NSString *junk in @[@"IP属地：", @"IP属地:", @"IP：", @"IP:", @"IP ", @"IP"]) {
            if ([t hasPrefix:junk]) { t = [[t substringFromIndex:junk.length] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]; }
        }
        if (t.length) { return t; }
    }
    return nil;
}

#import "LGForumAccount.h"

BOOL LGForumNeedAccountError(NSError *error) {
    if (!error) { return NO; }
    NSString *msg = error.localizedDescription ?: @"";
    if ([msg rangeOfString:@"帖子账户"].location != NSNotFound) { return YES; }
    if ([msg rangeOfString:@"facc"].location != NSNotFound) { return YES; }
    return NO;
}

void LGForumNeedAccount(UIViewController *host, NSString *actionName) {
    if (!host) { return; }
    NSString *what = actionName.length ? actionName : @"这个操作";
    NSString *message = [NSString stringWithFormat:@"%@需要先创建帖子账户。\n\n帖子账户是你在论坛里显示的名字和头像，跟聊天昵称分开，不影响好友和聊天。", what];
    UIAlertController *ask = [UIAlertController alertControllerWithTitle:@"先创建帖子账户"
                                                                message:message
                                                         preferredStyle:UIAlertControllerStyleAlert];
    [ask addAction:[UIAlertAction actionWithTitle:@"以后再说" style:UIAlertActionStyleCancel handler:nil]];
    [ask addAction:[UIAlertAction actionWithTitle:@"去创建" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        LGForumAccountEditVC *page = [[LGForumAccountEditVC alloc] init];
        page.onSaved = ^{
            [host dismissViewControllerAnimated:YES completion:nil];
            LGToast(@"帖子账户已创建，再试一次刚才的操作");
        };
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
        nav.navigationBarHidden = YES;
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        [host presentViewController:nav animated:YES completion:nil];
    }]];
    UIViewController *top = host;
    while (top.presentedViewController) { top = top.presentedViewController; }
    [top presentViewController:ask animated:YES completion:nil];
}

void LGOpenForumHome(UIViewController *from, NSString *uid) {
    if (!from) { return; }
    LGForumAccountVC *page = [[LGForumAccountVC alloc] initWithUid:uid];
    if (from.navigationController) {
        [from.navigationController pushViewController:page animated:YES];
        return;
    }
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [from presentViewController:nav animated:YES completion:nil];
}

#pragma mark - 帖子主页

@implementation LGForumAccountVC {
    NSString *_uid;
    NSDictionary *_account;
    BOOL _exists;
    NSMutableArray *_posts;
    NSMutableSet *_expanded;
    NSInteger _page;
    BOOL _hasMore;
    BOOL _loading;
    UITableView *_table;
    UIView *_header;
    UIImageView *_bgView;
    UIImageView *_avatarView;
    UILabel *_avatarLetter;
    UILabel *_nameLabel;
    UILabel *_bioLabel;
    UILabel *_statLabel;
    UILabel *_ipLabel;
    UIButton *_actionButton;
    UIButton *_dmButton;
    UIView *_footer;
    UILabel *_footerLabel;
    UIActivityIndicatorView *_spinner;
}

- (instancetype)initWithUid:(NSString *)uid {
    self = [super init];
    if (self) {
        NSString *mine = STR([LGSession user][@"id"]);
        /* 传到自己的 uid 也当本人主页，自己不能关注自己 */
        if (uid.length && !(mine.length && [uid isEqualToString:mine])) _uid = [uid copy];
    }
    return self;
}

- (BOOL)isMine { return _uid.length == 0; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    _posts = [NSMutableArray array];
    _expanded = [NSMutableSet set];
    _page = 0;
    _hasMore = YES;

    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    _table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, h) style:UITableViewStylePlain];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.dataSource = self;
    _table.delegate = self;
    _table.rowHeight = UITableViewAutomaticDimension;
    _table.estimatedRowHeight = 160;
    _table.contentInset = UIEdgeInsetsMake(0, 0, 40, 0);
    [self.view addSubview:_table];

    [self buildHeader];

    if (!self.embedded) {
        UIButton *back = BTN(CGRectMake(12, 54, 38, 34), @"‹", self, @selector(backTapped));
        back.titleLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightMedium];
        [back setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        back.backgroundColor = [UIColor colorWithWhite:0 alpha:0.30];
        back.layer.cornerRadius = 17;
        [self.view addSubview:back];
    }

    _spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _spinner.color = M3Primary();
    _spinner.hidesWhenStopped = YES;
    _spinner.center = CGPointMake(w / 2, 300);
    [self.view addSubview:_spinner];

    [self loadAccount];
}

- (void)buildHeader {
    CGFloat w = self.view.bounds.size.width;
    _header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 400)];

    _bgView = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, w, 206)];
    _bgView.backgroundColor = M3Container();
    _bgView.contentMode = UIViewContentModeScaleAspectFill;
    _bgView.clipsToBounds = YES;
    [_header addSubview:_bgView];

    UIView *shade = [[UIView alloc] initWithFrame:_bgView.bounds];
    shade.backgroundColor = [UIColor colorWithWhite:0 alpha:0.22];
    shade.userInteractionEnabled = NO;
    [_header addSubview:shade];

    _avatarView = [[UIImageView alloc] initWithFrame:CGRectMake((w - 88) / 2, 158, 88, 88)];
    _avatarView.backgroundColor = M3PrimaryContainer();
    _avatarView.layer.cornerRadius = 44;
    _avatarView.layer.borderWidth = 3;
    _avatarView.layer.borderColor = M3Surface().CGColor;
    _avatarView.clipsToBounds = YES;
    _avatarView.contentMode = UIViewContentModeScaleAspectFill;
    [_header addSubview:_avatarView];

    _avatarLetter = LBL(_avatarView.bounds, @"", 30, UIFontWeightBold, M3Primary());
    _avatarLetter.textAlignment = NSTextAlignmentCenter;
    [_avatarView addSubview:_avatarLetter];

    _nameLabel = LBL(CGRectMake(24, 256, w - 48, 26), @"", 19, UIFontWeightBold, M3OnSurface());
    _nameLabel.textAlignment = NSTextAlignmentCenter;
    [_header addSubview:_nameLabel];

    _bioLabel = LBL(CGRectMake(28, 284, w - 56, 20), @"", 12.5, UIFontWeightRegular, M3Variant());
    _bioLabel.textAlignment = NSTextAlignmentCenter;
    _bioLabel.numberOfLines = 2;
    [_header addSubview:_bioLabel];

    _statLabel = LBL(CGRectMake(24, 310, w - 48, 18), @"", 12, UIFontWeightMedium, M3Variant());
    _statLabel.textAlignment = NSTextAlignmentCenter;
    [_header addSubview:_statLabel];

    _ipLabel = LBL(CGRectMake(24, 330, w - 48, 16), @"", 11, UIFontWeightMedium, M3Variant());
    _ipLabel.textAlignment = NSTextAlignmentCenter;
    _ipLabel.hidden = YES;
    [_header addSubview:_ipLabel];

    _actionButton = FILLED(CGRectMake((w - 160) / 2 - 46, 350, 160, 40), @"编辑资料", self, @selector(actionTapped));
    _actionButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [_header addSubview:_actionButton];

    /* 别人的主页：关注旁边一个私聊，互关才进得去 */
    _dmButton = BTN(CGRectMake((w - 160) / 2 + 118, 350, 52, 40), @"私聊", self, @selector(dmTapped));
    _dmButton.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    [_dmButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    _dmButton.backgroundColor = M3Container();
    _dmButton.layer.cornerRadius = 20;
    _dmButton.layer.cornerCurve = kCACornerCurveContinuous;
    _dmButton.hidden = YES;
    [_header addSubview:_dmButton];

    _table.tableHeaderView = _header;

}

- (void)deleteForumAccount {
    LGAccountDeleteVC *page = [[LGAccountDeleteVC alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDeleted = ^{
        typeof(self) self_ = weakSelf;
        if (self_) { [self_ loadAccount]; }
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)openSettings {
    LGForumAccountSettingsVC *page = [[LGForumAccountSettingsVC alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onChanged = ^{ [weakSelf loadAccount]; };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)applyAccount:(NSDictionary *)acc exists:(BOOL)exists {
    _account = [acc isKindOfClass:[NSDictionary class]] ? acc : @{};
    _exists = exists;
    BOOL mine = [self isMine];
    NSString *name = STR(_account[@"name"]);
    _nameLabel.text = name.length ? name : (mine ? @"我" : @"用户");
    _avatarLetter.text = name.length ? [name substringToIndex:1] : @"?";
    _avatarLetter.hidden = NO;
    _avatarView.image = nil;

    NSString *avatar = AbsoluteURL(STR(_account[@"avatar"]));
    if (avatar.length) {
        UIImageView *iv = _avatarView;
        UILabel *letter = _avatarLetter;
        [LGMedia imageFor:avatar completion:^(UIImage *img) {
            if (!img) { return; }
            iv.image = img;
            letter.hidden = YES;
        }];
    }
    NSString *bg = AbsoluteURL(STR(_account[@"bg"]));
    if (bg.length) {
        UIImageView *bgv = _bgView;
        [LGMedia imageFor:bg completion:^(UIImage *img) { if (img) { bgv.image = img; } }];
    }

    NSString *bio = STR(_account[@"bio"]);
    if (bio.length) {
        _bioLabel.text = bio;
    } else if (!exists) {
        _bioLabel.text = mine ? @"创建后就会出现在论坛里" : @"这个人还没创建帖子主页";
    } else {
        _bioLabel.text = mine ? @"点「编辑资料」写一句简介" : @"这个人还没写简介";
    }

    if (exists) {
        _statLabel.text = [NSString stringWithFormat:@"%ld 帖子 · %ld 粉丝 · %ld 关注",
                           (long)[_account[@"postCount"] integerValue],
                           (long)[_account[@"followers"] integerValue],
                           (long)[_account[@"following"] integerValue]];
    } else {
        _statLabel.text = mine ? @"论坛里的帖子和评论都会用这里的名字和头像" : @"没有帖子主页";
    }

    NSString *ip = LGForumValueIP(_account);
    _ipLabel.text = ip;
    _ipLabel.hidden = ip.length == 0;

    [self refreshActionButton];

    if (!exists && !mine) {
        _hasMore = NO;
        [_posts removeAllObjects];
        [self buildFooter];
        _footerLabel.text = @"TA 还没有创建帖子主页";
        [_table reloadData];
    }
}

- (void)refreshActionButton {
    if ([self isMine]) {
        /* 自己的主页不摆设置齿轮：没建就创建，建好了直接编辑 */
        _actionButton.hidden = NO;
        [_actionButton setTitle:(_exists ? @"编辑资料" : @"创建帖子主页") forState:UIControlStateNormal];
        _actionButton.backgroundColor = M3Primary();
        [_actionButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        return;
    }
    BOOL following = [_account[@"isFollowing"] boolValue];
    [_actionButton setTitle:(following ? @"已关注" : @"关注") forState:UIControlStateNormal];
    _dmButton.hidden = !_exists;
    _actionButton.backgroundColor = following ? M3High() : M3PrimaryContainer();
    if (following) { [_actionButton setTitleColor:M3OnSurface() forState:UIControlStateNormal]; }
}

- (void)loadAccount {
    [_spinner startAnimating];
    NSString *path = [self isMine] ? @"/facc" : [NSString stringWithFormat:@"/facc_of?id=%@&sharecode=%@", _uid, LGForumShareCode];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_->_spinner stopAnimating];
        if (error) {
            LGShowNetFailDialog(self_, ^{ [self_ loadAccount]; }, ^{
                if (self_.navigationController) { [self_.navigationController popViewControllerAnimated:YES]; }
                else { [self_ dismissViewControllerAnimated:YES completion:nil]; }
            });
            return;
        }
        id acc = json[@"account"];
        if (![acc isKindOfClass:[NSDictionary class]] && [json[@"name"] isKindOfClass:[NSString class]]) { acc = json; }
        BOOL exists = [acc isKindOfClass:[NSDictionary class]] && STR(((NSDictionary *)acc)[@"name"]).length > 0;
        [self_ applyAccount:(exists ? acc : nil) exists:exists];
        if (exists) { [self_ loadPostsReset]; }
        /* 自己的 /facc 不一定带归属地，用 facc_of 再问一次 */
        NSString *myUid = STR([LGSession user][@"id"]);
        if (self_.isMine && myUid.length) {
            [LGAPI get:[NSString stringWithFormat:@"/facc_of?id=%@&sharecode=%@", myUid, LGForumShareCode] completion:^(NSDictionary *j2, NSError *e2) {
                typeof(self) me = self_;
                if (!me || e2) { return; }
                NSDictionary *a2 = [j2[@"account"] isKindOfClass:[NSDictionary class]] ? j2[@"account"] : j2;
                NSString *ip2 = LGForumValueIP(a2);
                if (!ip2.length) { return; }
                me->_ipLabel.text = ip2;
                me->_ipLabel.hidden = NO;
            }];
        }
        else { self_->_hasMore = NO; [self_->_table reloadData]; }
    }];
}

- (void)buildFooter {
    if (_footer) { return; }
    CGFloat w = self.view.bounds.size.width;
    BOOL showDelete = [self isMine] && _exists;
    _footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, showDelete ? 124 : 74)];
    _footerLabel = LBL(CGRectMake(24, 26, w - 48, 22), @"还没有发过帖子", 13, UIFontWeightRegular, M3Variant());
    _footerLabel.textAlignment = NSTextAlignmentCenter;
    [_footer addSubview:_footerLabel];
    if (showDelete) {
        UIButton *del = BTN(CGRectMake((w - 150) / 2.0, 76, 150, 32), @"注销帖子账号", self, @selector(deleteForumAccount));
        del.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
        [del setTitleColor:[UIColor colorWithRed:0.85 green:0.20 blue:0.22 alpha:1] forState:UIControlStateNormal];
        [_footer addSubview:del];
    }
    _table.tableFooterView = _footer;
}

- (void)loadPostsReset {
    [self buildFooter];
    _page = 0;
    _hasMore = YES;
    [self loadPosts:1];
}

- (void)loadPosts:(NSInteger)page {
    if (_loading) { return; }
    _loading = YES;
    NSString *pid = [self isMine] ? LGMeId() : _uid;
    NSString *path = [NSString stringWithFormat:@"/facc_posts?id=%@&page=%ld&size=10", pid ?: @"", (long)page];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_->_loading = NO;
        if (error) { return; }
        NSArray *list = [json[@"posts"] isKindOfClass:[NSArray class]] ? json[@"posts"] : @[];
        if (page <= 1) { [self_->_posts removeAllObjects]; }
        [self_->_posts addObjectsFromArray:list];
        self_->_page = page;
        self_->_hasMore = [json[@"hasMore"] boolValue];
        [self_ buildFooter];
        self_->_footerLabel.text = self_->_posts.count
            ? (self_->_hasMore ? @"上拉加载更多" : @"没有更多了")
            : @"还没有发过帖子";
        [self_->_table reloadData];
    }];
}

- (void)backTapped {
    if (self.navigationController) { [self.navigationController popViewControllerAnimated:YES]; }
    else { [self dismissViewControllerAnimated:YES completion:nil]; }
}

- (void)dmTapped {
    LGOpenForumChat(self, _uid, STR(_account[@"name"]), STR(_account[@"avatar"]));
}

- (void)actionTapped {
    if ([self isMine]) {
        __weak typeof(self) weakSelf = self;
        LGForumAccountEditVC *page = [[LGForumAccountEditVC alloc] init];
        page.onSaved = ^{
            typeof(self) self_ = weakSelf;
            if (self_) { [self_ loadAccount]; }
        };
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
        nav.navigationBarHidden = YES;
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        [self presentViewController:nav animated:YES completion:nil];
        return;
    }
    NSString *uid = _uid;
    NSString *mine = STR([LGSession user][@"id"]);
    if (!uid.length) { return; }
    if (mine.length && [uid isEqualToString:mine]) { LGToast(@"不能关注自己"); return; }
    _actionButton.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/facc_follow" body:@{@"to": uid} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_->_actionButton.enabled = YES;
        if (error) {
            LGToast(error.localizedDescription);
            return;
        }
        NSMutableDictionary *acc = [self_->_account mutableCopy] ?: [NSMutableDictionary dictionary];
        BOOL following = [json[@"following"] boolValue];
        acc[@"isFollowing"] = @(following);
        if (json[@"followers"]) { acc[@"followers"] = json[@"followers"]; }
        self_->_account = acc;
        [self_ applyAccount:acc exists:YES];
        LGToast(following ? @"已关注" : @"已取消关注");
    }];
}

#pragma mark 帖子

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return _posts.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *post = _posts[indexPath.row];
    BOOL expanded = [_expanded containsObject:(post[@"id"] ?: @0)];
    return [LGForumCell heightForPost:post width:tableView.bounds.size.width expanded:expanded];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    LGForumCell *cell = [tableView dequeueReusableCellWithIdentifier:@"forum-home"];
    if (!cell) { cell = [[LGForumCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"forum-home"]; }
    NSDictionary *post = _posts[indexPath.row];
    BOOL expanded = [_expanded containsObject:(post[@"id"] ?: @0)];
    [cell applyPost:post width:tableView.bounds.size.width expanded:expanded target:self];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    ForumDetailViewController *page = [[ForumDetailViewController alloc] initWithPost:_posts[indexPath.row]];
    page.onChanged = ^{ };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (!_hasMore || _loading || _posts.count == 0) { return; }
    if (scrollView.contentOffset.y + scrollView.bounds.size.height > scrollView.contentSize.height - 240) {
        [self loadPosts:_page + 1];
    }
}

- (void)forumAuthorTapped:(UITapGestureRecognizer *)sender {
    NSInteger uid = sender.view.tag;
    if (uid <= 0) { return; }
    NSString *uidText = [NSString stringWithFormat:@"%ld", (long)uid];
    if ([uidText isEqualToString:STR(LGMeId())]) { return; }
    LGOpenForumHome(self, uidText);
}

- (void)forumExpandTapped:(UIButton *)sender {
    NSNumber *key = @(sender.tag);
    if ([_expanded containsObject:key]) { [_expanded removeObject:key]; }
    else { [_expanded addObject:key]; }
    [_table reloadData];
}

- (void)forumLikeTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    NSInteger index = NSNotFound;
    for (NSInteger i = 0; i < (NSInteger)_posts.count; i++) {
        if ([_posts[i][@"id"] integerValue] == pid) { index = i; break; }
    }
    if (index == NSNotFound) { return; }
    NSMutableDictionary *post = [_posts[index] mutableCopy];
    BOOL liked = ![post[@"liked"] boolValue];
    post[@"liked"] = @(liked);
    post[@"likeCount"] = @([post[@"likeCount"] integerValue] + (liked ? 1 : -1));
    _posts[index] = post;
    [_table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:index inSection:0]] withRowAnimation:UITableViewRowAnimationNone];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_like" body:@{@"pid": @(pid)} completion:^(NSDictionary *json, NSError *error) {
        if (LGForumNeedAccountError(error)) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (self_) { LGForumNeedAccount(self_, @"点赞"); }
            });
        }
    }];
}

- (void)forumReplyTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    for (NSInteger i = 0; i < (NSInteger)_posts.count; i++) {
        if ([_posts[i][@"id"] integerValue] == pid) {
            [self tableView:_table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:i inSection:0]];
            return;
        }
    }
}

- (void)forumFavTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    NSDictionary *target = nil;
    for (NSDictionary *p in _posts) {
        if ([p[@"id"] integerValue] == pid) { target = p; break; }
    }
    if (!target) { return; }
    BOOL on = LGForumFavToggle(target);
    LGToast(on ? @"已收藏" : @"已取消收藏");
    [_table reloadData];
}

@end

#pragma mark - 帖子账户编辑

@implementation LGForumAccountEditVC {
    UIImageView *_bgPreview;
    UIImageView *_avatarPreview;
    UILabel *_avatarLetter;
    UITextField *_nameField;
    UITextField *_bioField;
    UILabel *_hintLabel;
    UILabel *_nameHint;
    NSString *_avatarURL;
    NSString *_bgURL;
    NSString *_originName;
    NSInteger _pickTarget;   /* 1 头像 2 背景 */
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"帖子主页资料");
    CGFloat w = self.view.bounds.size.width;

    CGFloat bgH = 150;
    _bgPreview = [[UIImageView alloc] initWithFrame:CGRectMake(0, 100, w, bgH)];
    _bgPreview.backgroundColor = M3Container();
    _bgPreview.contentMode = UIViewContentModeScaleAspectFill;
    _bgPreview.clipsToBounds = YES;
    _bgPreview.userInteractionEnabled = YES;
    [_bgPreview addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(pickBg)]];
    [self.view addSubview:_bgPreview];

    UILabel *bgHint = LBL(CGRectMake(16, 100 + bgH - 30, 132, 22), @"点这里换背景图", 11.5, UIFontWeightMedium, [UIColor whiteColor]);
    bgHint.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    bgHint.textAlignment = NSTextAlignmentCenter;
    bgHint.layer.cornerRadius = 10;
    bgHint.layer.cornerCurve = kCACornerCurveContinuous;
    bgHint.clipsToBounds = YES;
    [self.view addSubview:bgHint];

    _avatarPreview = [[UIImageView alloc] initWithFrame:CGRectMake((w - 76) / 2, 100 + bgH - 38, 76, 76)];
    _avatarPreview.backgroundColor = M3PrimaryContainer();
    _avatarPreview.layer.cornerRadius = 38;
    _avatarPreview.layer.borderWidth = 3;
    _avatarPreview.layer.borderColor = M3Surface().CGColor;
    _avatarPreview.clipsToBounds = YES;
    _avatarPreview.contentMode = UIViewContentModeScaleAspectFill;
    _avatarPreview.userInteractionEnabled = YES;
    [_avatarPreview addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(pickAvatar)]];
    [self.view addSubview:_avatarPreview];

    _avatarLetter = LBL(_avatarPreview.bounds, @"头", 26, UIFontWeightBold, M3Primary());
    _avatarLetter.textAlignment = NSTextAlignmentCenter;
    [_avatarPreview addSubview:_avatarLetter];

    CGFloat y = 100 + bgH + 56;
    _nameField = FIELD(CGRectMake(16, y, w - 32, 46), @"帖子账户名字（论坛里显示这个）", NO);
    _nameField.delegate = self;
    [self.view addSubview:_nameField];

    _nameHint = LBL(CGRectMake(20, y + 48, w - 40, 16), @"", 11, UIFontWeightRegular, M3Variant());
    [self.view addSubview:_nameHint];

    _bioField = FIELD(CGRectMake(16, y + 72, w - 32, 46), @"简介（一句话就够了）", NO);
    [self.view addSubview:_bioField];

    _hintLabel = LBL(CGRectMake(20, y + 126, w - 40, 32), @"名字和头像只影响论坛，不影响聊天昵称", 11.5, UIFontWeightRegular, M3Variant());
    [self.view addSubview:_hintLabel];

    [self.view addSubview:FILLED(CGRectMake(16, y + 168, w - 32, 48), @"保存", self, @selector(saveTapped))];

    [self loadExisting];
}

- (void)backTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)loadExisting {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/facc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *acc = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (!acc) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *name = STR(acc[@"name"]);
            self_->_originName = name;
            if (!self_->_nameField.text.length) { self_->_nameField.text = name; }
            self_->_bioField.text = STR(acc[@"bio"]);
            self_->_avatarURL = STR(acc[@"avatar"]);
            self_->_bgURL = STR(acc[@"bg"]);
            self_->_avatarLetter.text = name.length ? [name substringToIndex:1] : @"头";
            NSString *av = AbsoluteURL(self_->_avatarURL);
            if (av.length) {
                UIImageView *iv = self_->_avatarPreview;
                UILabel *letter = self_->_avatarLetter;
                [LGMedia imageFor:av completion:^(UIImage *img) {
                    if (!img) { return; }
                    iv.image = img;
                    letter.hidden = YES;
                }];
            }
            NSString *bg = AbsoluteURL(self_->_bgURL);
            if (bg.length) {
                UIImageView *bv = self_->_bgPreview;
                [LGMedia imageFor:bg completion:^(UIImage *img) { if (img) { bv.image = img; } }];
            }
        });
    }];
}

- (void)pickAvatar { _pickTarget = 1; [self openPicker]; }
- (void)pickBg { _pickTarget = 2; [self openPicker]; }

- (void)openPicker {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    NSInteger target = _pickTarget;
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        typeof(self) self_ = weakSelf;
        if (!self_ || !image) { return; }
        if (target == 1) {
            self_->_avatarPreview.image = image;
            self_->_avatarLetter.hidden = YES;
        } else {
            self_->_bgPreview.image = image;
        }
        self_->_hintLabel.text = @"上传中 0%";
        LGUploadImageProgress(image, ^(double progress) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self2 = weakSelf;
                if (!self2) { return; }
                self2->_hintLabel.text = [NSString stringWithFormat:@"上传中 %d%%", (int)(progress * 100)];
            });
        }, ^(NSString *url) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self2 = weakSelf;
                if (!self2) { return; }
                if (!url.length) {
                    self2->_hintLabel.text = @"上传失败，点图重试";
                    LGToast(@"图片上传失败");
                    return;
                }
                if (target == 1) { self2->_avatarURL = url; } else { self2->_bgURL = url; }
                self2->_hintLabel.text = @"图片已上传，点保存生效";
            });
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    NSString *name = [_nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (name.length < 2) {
        LGToast(@"名字至少 2 个字");
        return;
    }
    _nameHint.text = @"";
    _hintLabel.text = @"正在检查名字…";
    NSString *encoded = [name stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/facc_check?name=%@", encoded] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) {
                self_->_hintLabel.text = @"检查名字失败，再点一次保存";
                LGToast(@"网络异常，稍后再试");
                return;
            }
            BOOL taken = [json[@"taken"] boolValue];
            BOOL sameAsMine = self_->_originName.length && [name isEqualToString:self_->_originName];
            if (taken && !sameAsMine) {
                self_->_nameHint.text = @"这个名字已经被别人用了，换一个";
                self_->_hintLabel.text = @"";
                LGToast(@"名字已被占用");
                return;
            }
            [self_ submitWithName:name];
        });
    }];
}

- (void)submitWithName:(NSString *)name {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = name;
    body[@"bio"] = _bioField.text ?: @"";
    if (_avatarURL.length) { body[@"avatar"] = _avatarURL; }
    if (_bgURL.length) { body[@"bg"] = _bgURL; }
    _hintLabel.text = @"保存中…";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/facc" body:body completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) {
                self_->_hintLabel.text = @"保存失败，再点一次";
                LGToast(error.localizedDescription);
                return;
            }
            LGToast(@"已保存");
            if (self_->_onSaved) { self_->_onSaved(); return; }
            [self_ dismissViewControllerAnimated:YES completion:nil];
        });
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

@end

#pragma mark - 帖子主页设置

@implementation LGForumAccountSettingsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    LGAddHeader(self, self, @"帖子设置");
    UIButton *back = BTN(CGRectMake(8, 48, 40, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [back setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [self.view addSubview:back];

    NSArray *rows = @[@[@"编辑帖子资料", @"改名字、头像、背景和简介", @"edit"],
                      @[@"注销帖子账号", @"清空这个账号的全部数据", @"delete"]];
    CGFloat y = 116;
    for (NSArray *row in rows) {
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, y, w - 32, 62)];
        card.backgroundColor = M3Container();
        card.layer.cornerRadius = 14;
        card.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:card];

        UILabel *t = LBL(CGRectMake(16, 12, w - 60, 20), row[0], 15, UIFontWeightSemibold, M3OnSurface());
        [card addSubview:t];
        UILabel *d = LBL(CGRectMake(16, 33, w - 60, 16), row[1], 11.5, UIFontWeightRegular, M3Variant());
        [card addSubview:d];
        UILabel *arrow = LBL(CGRectMake(card.bounds.size.width - 28, 20, 16, 20), @"›", 18, UIFontWeightRegular, M3Variant());
        [card addSubview:arrow];

        UIButton *hit = BTN(card.bounds, @"", self, [row[2] isEqualToString:@"edit"] ? @selector(editTapped) : @selector(deleteTapped));
        [card addSubview:hit];
        y += 72;
    }

    UILabel *tip = LBL(CGRectMake(20, y + 4, w - 40, 40), @"帖子和评论都用这里的名字和头像显示，跟聊天昵称互不影响。", 11.5, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    [self.view addSubview:tip];
}

- (void)backTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)editTapped {
    LGForumAccountEditVC *page = [[LGForumAccountEditVC alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onSaved = ^{
        LGForumAccountSettingsVC *strongSelf = weakSelf;
        if (strongSelf.onChanged) { strongSelf.onChanged(); }
        LGToast(@"已保存");
    };
    [self.navigationController pushViewController:page animated:YES];
}

- (void)deleteTapped {
    LGAccountDeleteVC *page = [[LGAccountDeleteVC alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDeleted = ^{
        LGForumAccountSettingsVC *strongSelf = weakSelf;
        if (strongSelf.onChanged) { strongSelf.onChanged(); }
        [weakSelf dismissViewControllerAnimated:YES completion:nil];
    };
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 注销账号

@implementation LGAccountDeleteVC {
    UITextField *_password;
    UILabel *_hint;
    UIButton *_confirm;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"注销账号");
    CGFloat w = self.view.bounds.size.width;

    NSString *text = @"注销后会发生这些事：\n\n• 这个账号立刻无法登录，所有设备下线\n• 昵称、头像、密码、邮箱清空，账号名和邮箱可以重新注册\n• 好友、群成员、帖子主页与帖子、点赞收藏投币、推送全部清空\n• 你在别人聊天记录里显示为「已注销用户」\n\n这个操作不能撤销。只想换号请用「退出登录」。";
    UILabel *body = LBL(CGRectMake(20, 110, w - 40, 250), text, 13, UIFontWeightRegular, M3Variant());
    body.numberOfLines = 0;
    [self.view addSubview:body];

    _password = FIELD(CGRectMake(16, 366, w - 32, 46), @"输入当前密码确认", YES);
    _password.delegate = self;
    [self.view addSubview:_password];

    _hint = LBL(CGRectMake(20, 418, w - 40, 18), @"", 11.5, UIFontWeightRegular, M3Variant());
    [self.view addSubview:_hint];

    _confirm = FILLED(CGRectMake(16, 448, w - 32, 48), @"确认注销", self, @selector(deleteTapped));
    _confirm.backgroundColor = [UIColor colorWithRed:0.86 green:0.25 blue:0.25 alpha:1.0];
    _confirm.layer.cornerRadius = 24;
    [_confirm setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.view addSubview:_confirm];
}

- (void)backTapped {
    if (self.navigationController) { [self.navigationController popViewControllerAnimated:YES]; }
    else { [self dismissViewControllerAnimated:YES completion:nil]; }
}

- (void)deleteTapped {
    NSString *password = _password.text ?: @"";
    if (password.length < 1) { LGToast(@"请输入密码"); return; }
    UIAlertController *ask = [UIAlertController alertControllerWithTitle:@"确定注销？"
                                                                message:@"账号一旦注销无法恢复，数据全部清空。"
                                                         preferredStyle:UIAlertControllerStyleAlert];
    [ask addAction:[UIAlertAction actionWithTitle:@"再想想" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [ask addAction:[UIAlertAction actionWithTitle:@"注销" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        typeof(self) self_ = weakSelf;
        if (self_) { [self_ doDelete:password]; }
    }]];
    [self presentViewController:ask animated:YES completion:nil];
}

- (void)doDelete:(NSString *)password {
    _confirm.enabled = NO;
    _hint.text = @"正在注销…";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/account_delete" body:@{@"password": password} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) {
                self_->_confirm.enabled = YES;
                self_->_hint.text = error.localizedDescription;
                return;
            }
            self_->_hint.text = @"已注销";
            [self_ finishDelete];
        });
    }];
}

- (void)finishDelete {
    LGChatResetAll();
    [LGSession clear];
    if (_onDeleted) { _onDeleted(); return; }
    UIWindow *window = self.view.window;
    Class loginClass = NSClassFromString(@"AccountViewController");
    if (window && loginClass) {
        window.rootViewController = [[loginClass alloc] init];
        [UIView transitionWithView:window duration:0.3 options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{ [window makeKeyAndVisible]; } completion:nil];
    }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

@end

#pragma mark - 帖子搜索

@implementation LGForumSearchVC {
    UITextField *_field;
    UITableView *_table;
    NSMutableArray *_results;
    UILabel *_tip;
    UIActivityIndicatorView *_spinner;
    NSString *_query;
    NSInteger _page;
    BOOL _hasMore;
    BOOL _loading;
    NSInteger _scanned;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    _results = [NSMutableArray array];

    UIButton *back = BTN(CGRectMake(10, 54, 40, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightMedium];
    [back setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [self.view addSubview:back];

    _field = FIELD(CGRectMake(54, 52, w - 70, 40), @"搜帖子标题、正文、作者", NO);
    _field.delegate = self;
    _field.returnKeyType = UIReturnKeySearch;
    _field.backgroundColor = M3Container();
    _field.layer.cornerRadius = 20;
    _field.layer.cornerCurve = kCACornerCurveContinuous;
    _field.borderStyle = UITextBorderStyleNone;
    _field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 40)];
    _field.leftViewMode = UITextFieldViewModeAlways;
    [_field addTarget:self action:@selector(queryChanged) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:_field];

    _tip = LBL(CGRectMake(16, 100, w - 32, 18), @"", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:_tip];

    _table = [[UITableView alloc] initWithFrame:CGRectMake(0, 124, w, h - 124) style:UITableViewStylePlain];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.dataSource = self;
    _table.delegate = self;
    [self.view addSubview:_table];

    _spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _spinner.color = M3Primary();
    _spinner.hidesWhenStopped = YES;
    _spinner.center = CGPointMake(w / 2, 180);
    [self.view addSubview:_spinner];
}

- (void)backTapped {
    if (self.navigationController) { [self.navigationController popViewControllerAnimated:YES]; }
    else { [self dismissViewControllerAnimated:YES completion:nil]; }
}

- (void)queryChanged {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(startSearch) object:nil];
    [self performSelector:@selector(startSearch) withObject:nil afterDelay:0.45];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(startSearch) object:nil];
    [self startSearch];
    return YES;
}

- (void)startSearch {
    NSString *q = [_field.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    _query = q;
    [_results removeAllObjects];
    [_table reloadData];
    _scanned = 0;
    _page = 0;
    _hasMore = YES;
    if (!q.length) { _tip.text = @"输入关键词开始搜"; return; }
    _tip.text = @"正在翻查帖子…";
    [_spinner startAnimating];
    [self fetchNext];
}

- (void)fetchNext {
    if (_loading) { return; }
    if (!_hasMore || _page >= 25) {
        [_spinner stopAnimating];
        _tip.text = _results.count
            ? [NSString stringWithFormat:@"找到 %ld 条（翻查了 %ld 条帖子）", (long)_results.count, (long)_scanned]
            : @"没有找到，换个词试试";
        [_table reloadData];
        return;
    }
    _loading = YES;
    _page += 1;
    NSString *q = _query;
    NSString *path = [NSString stringWithFormat:@"/forum_posts?page=%ld&size=20", (long)_page];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_->_loading = NO;
        if (error || ![json isKindOfClass:[NSDictionary class]]) {
            self_->_hasMore = NO;
            [self_ fetchNextDone];
            return;
        }
        NSArray *list = [json[@"posts"] isKindOfClass:[NSArray class]] ? json[@"posts"] : @[];
        NSString *lower = [q lowercaseString];
        for (NSDictionary *p in list) {
            if (![p isKindOfClass:[NSDictionary class]]) { continue; }
            self_->_scanned += 1;
            NSString *hay = [NSString stringWithFormat:@"%@ %@ %@",
                             STR(p[@"text"]), STR(p[@"name"]), STR(p[@"tags"])];
            if ([[hay lowercaseString] containsString:lower]) { [self_->_results addObject:p]; }
        }
        self_->_hasMore = [json[@"hasMore"] boolValue] && list.count > 0;
        [self_ fetchNext];
    }];
}

- (void)fetchNextDone {
    [_spinner stopAnimating];
    _tip.text = _results.count
        ? [NSString stringWithFormat:@"找到 %ld 条（翻查了 %ld 条帖子）", (long)_results.count, (long)_scanned]
        : @"没有找到，换个词试试";
    [_table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return _results.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *p = _results[indexPath.row];
    CGFloat w = tableView.bounds.size.width - 32 - 24;
    CGFloat th = LGForumTextH(STR(p[@"text"]), w, [UIFont systemFontOfSize:13], 2);
    return 16 + 18 + 6 + th + 10;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    CGFloat w = tableView.bounds.size.width;
    NSDictionary *p = _results[indexPath.row];
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 6, w - 32, [self tableView:tableView heightForRowAtIndexPath:indexPath] - 8)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];
    NSString *nm = STR(p[@"name"]);
    [card addSubview:LBL(CGRectMake(12, 10, w - 80, 16), nm.length ? nm : @"用户", 12, UIFontWeightSemibold, M3Primary())];
    UILabel *body = LBL(CGRectMake(12, 30, w - 56, card.bounds.size.height - 38), STR(p[@"text"]), 13, UIFontWeightRegular, M3OnSurface());
    body.numberOfLines = 2;
    [card addSubview:body];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    ForumDetailViewController *page = [[ForumDetailViewController alloc] initWithPost:_results[indexPath.row]];
    if (self.navigationController) { [self.navigationController pushViewController:page animated:YES]; }
    else {
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
        nav.navigationBarHidden = YES;
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        [self presentViewController:nav animated:YES completion:nil];
    }
}

@end
