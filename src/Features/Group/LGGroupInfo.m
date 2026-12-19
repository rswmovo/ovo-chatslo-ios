#import "LGUmbrella.h"

/* 禁言/移除字段可能是布尔也可能是名单数组，统一安全取值 */
static BOOL LGGRoupSafeBool(id value) {
    if ([value isKindOfClass:[NSNumber class]]) { return [value boolValue]; }
    if ([value isKindOfClass:[NSString class]]) {
        NSString *lower = [(NSString *)value lowercaseString];
        return ([lower isEqualToString:@"1"] || [lower isEqualToString:@"true"] || [lower isEqualToString:@"yes"]);
    }
    return NO;
}

static BOOL LGGroupFlagListHasMe(id list) {
    if (![list isKindOfClass:[NSArray class]]) { return NO; }
    NSString *me = LGMeId();
    for (id one in (NSArray *)list) {
        if ([one isKindOfClass:[NSDictionary class]]) {
            if ([STR(((NSDictionary *)one)[@"id"]) isEqualToString:me]) { return YES; }
        } else if ([STR(one) isEqualToString:me]) { return YES; }
    }
    return NO;
}

#pragma mark - 群资料


#pragma mark - 群资料缓存（进群即预取）

NSMutableDictionary *LGGroupCacheMap(void) {
    static NSMutableDictionary *map = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ map = [NSMutableDictionary dictionary]; });
    return map;
}

NSString *LGMyGroupRole(NSInteger gid) {
    if (gid <= 0) { return @""; }
    NSString *key = [NSString stringWithFormat:@"lg.myrole.%ld", (long)gid];
    NSString *role = [[NSUserDefaults standardUserDefaults] stringForKey:key];
    return role ?: @"";
}

void LGSetMyGroupRole(NSInteger gid, NSString *role) {
    if (gid <= 0 || !role.length) { return; }
    NSString *key = [NSString stringWithFormat:@"lg.myrole.%ld", (long)gid];
    [[NSUserDefaults standardUserDefaults] setObject:role forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

NSMutableSet *LGGroupLoadingSet(void) {
    static NSMutableSet *set = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ set = [NSMutableSet set]; });
    return set;
}

NSDictionary *LGGroupCached(NSInteger gid) {
    if (gid <= 0) { return nil; }
    NSDictionary *entry = LGGroupCacheMap()[@(gid)];
    if (![entry isKindOfClass:[NSDictionary class]]) { return nil; }
    NSDate *at = entry[@"at"];
    if (at && [[NSDate date] timeIntervalSinceDate:at] > 300) { return nil; }
    NSDictionary *group = entry[@"group"];
    return [group isKindOfClass:[NSDictionary class]] ? group : nil;
}

void LGGroupStore(NSInteger gid, NSDictionary *group) {
    if (gid <= 0 || ![group isKindOfClass:[NSDictionary class]]) { return; }
    LGGroupCacheMap()[@(gid)] = @{@"at": [NSDate date], @"group": group};
}

void LGGroupPrefetch(NSInteger gid) {
    if (gid <= 0 || LGGroupCached(gid)) { return; }
    if ([LGGroupLoadingSet() containsObject:@(gid)]) { return; }
    [LGGroupLoadingSet() addObject:@(gid)];
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)gid]
    completion:^(NSDictionary *json, NSError *error) {
        [LGGroupLoadingSet() removeObject:@(gid)];
        if (error) { return; }
        NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
        if (group) { LGGroupStore(gid, group); }
    }];
}




@interface LGGroupManageViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) NSDictionary *group;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, copy) void (^onChanged)(void);
@end

@implementation LGSharePickerViewController {
    UITableView *_table;
    NSArray *_friends;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"选择好友");
    _table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    _friends = [[[LGChatStore shared].people allValues] sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [STR(a[@"name"]) compare:STR(b[@"name"])];
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return _friends.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"sharepick"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"sharepick"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *p = _friends[indexPath.row];
    cell.textLabel.text = LGRemarkGet([STR(p[@"id"]) integerValue]) ?: STR(p[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(p[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *p = _friends[indexPath.row];
    NSInteger uid = [STR(p[@"id"]) integerValue];
    if (uid <= 0) { return; }
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"to"] = @(uid);
    body[@"type"] = @"card";
    body[@"content"] = [NSString stringWithFormat:@"[名片] %@", STR(self.card[@"name"])];
    body[@"card"] = self.card;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? @"发送失败" : @"已分享");
            [[LGChatStore shared] refreshMeta];
            [self.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

@implementation GroupInfoViewController

- (instancetype)initWithGid:(NSInteger)gid {
    self = [super init];
    if (self) { _gid = gid; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"群资料");
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100)];
    self.scroll.backgroundColor = [UIColor clearColor];
    self.scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:self.scroll];
    self.group = LGGroupCached(self.gid);
    [self buildUI];
    [self loadGroup];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadGroup {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || ![json[@"group"] isKindOfClass:[NSDictionary class]]) {
            LGToast(error ? error.localizedDescription : STR(json[@"error"]));
            return;
        }
        LGGroupStore(self_.gid, json[@"group"]);
        dispatch_async(dispatch_get_main_queue(), ^{
            self_.group = json[@"group"];
            id kickedFlag = json[@"group"][@"kicked"];
            BOOL meKicked = LGGRoupSafeBool(json[@"group"][@"i_am_kicked"]);
            if ([kickedFlag isKindOfClass:[NSArray class]]) { meKicked = meKicked || LGGroupFlagListHasMe(kickedFlag); }
            else if (kickedFlag) { meKicked = meKicked || LGGRoupSafeBool(kickedFlag); }
            if (meKicked) {
                LGToast(@"你已被剔除出该群");
                [[LGChatStore shared].conversations removeObjectForKey:[NSString stringWithFormat:@"g:%ld", (long)self_.gid]];
                [[LGChatStore shared] save];
                [self_.navigationController popViewControllerAnimated:YES];
                return;
            }
            [self_ buildUI];
        });
    }];
}

- (NSArray *)members { return [self.group[@"members"] isKindOfClass:[NSArray class]] ? self.group[@"members"] : @[]; }
/* my_role 服务端没返回时，用 owner 字段和自己成员表里的 role 兜底，别把管理入口藏没了 */
- (NSString *)myRole {
    NSString *role = STR(self.group[@"my_role"]);
    if (role.length) { LGSetMyGroupRole(self.gid, role); return role; }
    NSString *me = LGMeId();
    if ([STR(self.group[@"owner"]) isEqualToString:me]) { LGSetMyGroupRole(self.gid, @"owner"); return @"owner"; }
    for (NSDictionary *one in [self members]) {
        if ([STR(one[@"id"]) isEqualToString:me]) {
            role = STR(one[@"role"]);
            break;
        }
    }
    NSString *cached = LGMyGroupRole(self.gid);
    if (!role.length && cached.length) { role = cached; }
    if (role.length) { LGSetMyGroupRole(self.gid, role); }
    return role.length ? role : @"member";
}
- (BOOL)isOwner { return [[self myRole] isEqualToString:@"owner"]; }
- (BOOL)canManage { NSString *role = [self myRole]; return [role isEqualToString:@"owner"] || [role isEqualToString:@"admin"]; }

/* 统一卡片背景：微信那种深灰大圆角块 */
- (UIView *)cardWithFrame:(CGRect)frame {
    UIView *card = [[UIView alloc] initWithFrame:frame];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    return card;
}

- (void)buildUI {
    for (UIView *v in [self.scroll.subviews copy]) { [v removeFromSuperview]; }
    CGFloat w = self.view.bounds.size.width;
    CGFloat pad = 14;
    CGFloat cw = w - pad * 2;
    CGFloat y = 8;

    /* 1. 群资料卡 */
    CGFloat headH = 196;
    UIView *head = [self cardWithFrame:CGRectMake(pad, y, cw, headH)];
    [self.scroll addSubview:head];

    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake((cw - 76) / 2, 26, 76, 76)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 38;
    avatar.clipsToBounds = YES;
    avatar.tag = 9601;
    [head addSubview:avatar];
    NSString *avatarURL = AbsoluteURL(self.group[@"avatar"]);
    if (avatarURL.length) {
        __weak UIView *weakAvatar = avatar;
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (!image) { return; }
            UIImageView *iv = [[UIImageView alloc] initWithFrame:weakAvatar.bounds];
            iv.image = image;
            iv.contentMode = UIViewContentModeScaleAspectFill;
            [weakAvatar addSubview:iv];
        }];
    } else {
        NSString *name = STR(self.group[@"name"]);
        UILabel *initial = LBL(CGRectMake(0, 0, 76, 76), name.length ? [name substringToIndex:1] : @"群", 30, UIFontWeightSemibold, M3OnSurface());
        initial.textAlignment = NSTextAlignmentCenter;
        [avatar addSubview:initial];
    }

    NSString *gname = STR(self.group[@"name"]);
    if (!gname.length) { gname = @"群聊"; }
    UILabel *nameLabel = LBL(CGRectMake(16, 116, cw - 32, 28), gname, 19, UIFontWeightBold, M3OnSurface());
    nameLabel.textAlignment = NSTextAlignmentCenter;
    [head addSubview:nameLabel];

    UILabel *sub = LBL(CGRectMake(16, 148, cw - 32, 18),
                       [NSString stringWithFormat:@"群号 %ld · %lu 位成员", (long)self.gid, (unsigned long)[self members].count],
                       12, UIFontWeightRegular, M3Variant());
    sub.textAlignment = NSTextAlignmentCenter;
    [head addSubview:sub];

    UITapGestureRecognizer *headTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(renameTapped)];
    [head addGestureRecognizer:headTap];
    y += headH + 12;

    /* 2. 群公告 */
    NSString *notice = STR(self.group[@"notice"]);
    if (!notice.length) { notice = @"还没有群公告"; }
    /* 公告按内容撑高，长公告也要完整显示，不截成两行 */
    UIFont *noticeFont = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    CGFloat noticeW = cw - 32;
    CGFloat noticeH = ceil([notice boundingRectWithSize:CGSizeMake(noticeW, CGFLOAT_MAX)
                                                options:NSStringDrawingUsesLineFragmentOrigin
                                             attributes:@{NSFontAttributeName: noticeFont}
                                                context:nil].size.height);
    CGFloat noticeCardH = 40 + noticeH + 12;
    UIView *noticeCard = [self cardWithFrame:CGRectMake(pad, y, cw, noticeCardH)];
    [self.scroll addSubview:noticeCard];
    UILabel *bell = LBL(CGRectMake(14, 14, 22, 18), @"📢", 13, UIFontWeightRegular, M3OnSurface());
    [noticeCard addSubview:bell];
    UILabel *noticeTitle = LBL(CGRectMake(40, 14, cw - 60, 18), @"群公告", 13.5, UIFontWeightSemibold, M3OnSurface());
    [noticeCard addSubview:noticeTitle];
    UILabel *noticeText = LBL(CGRectMake(16, 40, noticeW, noticeH), notice, 13, UIFontWeightRegular, M3Variant());
    noticeText.numberOfLines = 0;
    [noticeCard addSubview:noticeText];
    if ([self canManage]) {
        UIButton *edit = BTN(CGRectMake(cw - 62, 8, 54, 28), @"编辑", self, @selector(editNoticeTapped));
        edit.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        [edit setTitleColor:M3Primary() forState:UIControlStateNormal];
        edit.tag = 9602;
        [noticeCard addSubview:edit];
    }
    y += noticeCardH + 12;

    /* 3. 群设置：全体禁言 */
    UIView *muteCard = [self cardWithFrame:CGRectMake(pad, y, cw, 54)];
    [self.scroll addSubview:muteCard];
    UILabel *muteTitle = LBL(CGRectMake(16, 17, 150, 20), @"全体禁言", 14, UIFontWeightSemibold, M3OnSurface());
    [muteCard addSubview:muteTitle];
    UILabel *muteHint = LBL(CGRectMake(96, 19, cw - 170, 16),
                            [self canManage] ? @"开启后仅群主/管理员可发言" : @"仅群主/管理员可设置",
                            10.5, UIFontWeightRegular, M3Variant());
    [muteCard addSubview:muteHint];
    UISwitch *muteSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 16 - 51, 11, 51, 31)];
    muteSwitch.onTintColor = M3Primary();
    muteSwitch.on = LGGRoupSafeBool(self.group[@"mute_all"]);
    muteSwitch.tag = 9650;
    muteSwitch.userInteractionEnabled = [self canManage];
    muteSwitch.alpha = [self canManage] ? 1.0 : 0.55;
    [muteSwitch addTarget:self action:@selector(muteAllChanged:) forControlEvents:UIControlEventValueChanged];
    [muteCard addSubview:muteSwitch];
    y += 54 + 12;

    /* 4. 群成员网格 */
    NSArray *members = [self members];
    NSInteger columns = 5;
    CGFloat cellW = (cw - 8) / columns;
    CGFloat cellH = 88;
    NSInteger rows = (members.count + columns - 1) / columns;
    CGFloat gridH = 44 + MAX(1, rows) * cellH;
    UIView *memberCard = [self cardWithFrame:CGRectMake(pad, y, cw, gridH)];
    [self.scroll addSubview:memberCard];
    UILabel *memberTitle = LBL(CGRectMake(16, 14, cw - 100, 20),
                               [NSString stringWithFormat:@"群成员 (%lu)", (unsigned long)members.count],
                               14, UIFontWeightSemibold, M3OnSurface());
    [memberCard addSubview:memberTitle];
    if ([self canManage]) {
        UIButton *invite = BTN(CGRectMake(cw - 74, 8, 64, 28), @"邀请", self, @selector(inviteTapped));
        invite.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        [invite setTitleColor:M3Primary() forState:UIControlStateNormal];
        [memberCard addSubview:invite];
    }
    for (NSInteger i = 0; i < (NSInteger)members.count; i++) {
        NSDictionary *member = members[i];
        NSInteger col = i % columns, row = i / columns;
        CGFloat bx = 4 + col * cellW;
        CGFloat by = 44 + row * cellH;
        UIView *box = [[UIView alloc] initWithFrame:CGRectMake(bx, by, cellW, cellH)];
        box.tag = 8000 + i;
        [memberCard addSubview:box];
        UITapGestureRecognizer *t = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(memberTapped:)];
        [box addGestureRecognizer:t];

        UIView *av = [[UIView alloc] initWithFrame:CGRectMake((cellW - 46) / 2, 0, 46, 46)];
        av.backgroundColor = M3High();
        av.layer.cornerRadius = 23;
        av.clipsToBounds = YES;
        [box addSubview:av];
        NSString *mUrl = AbsoluteURL(member[@"avatar"]);
        if (mUrl.length) {
            __weak UIView *weakAv = av;
            [LGMedia imageFor:mUrl completion:^(UIImage *image) {
                if (!image) { return; }
                UIImageView *iv = [[UIImageView alloc] initWithFrame:weakAv.bounds];
                iv.image = image;
                iv.contentMode = UIViewContentModeScaleAspectFill;
                [weakAv addSubview:iv];
            }];
        } else {
            NSString *mn = STR(member[@"name"]);
            UILabel *ini = LBL(CGRectMake(0, 0, 46, 46), mn.length ? [mn substringToIndex:1] : @"?", 17, UIFontWeightSemibold, M3OnSurface());
            ini.textAlignment = NSTextAlignmentCenter;
            [av addSubview:ini];
        }
        NSString *role = STR(member[@"role"]);
        BOOL iAmTheOwner = ([STR(member[@"id"]) isEqualToString:LGMeId()] && [self isOwner]);
        if ([role isEqualToString:@"owner"] || iAmTheOwner) {
            UILabel *badge = LBL(CGRectMake((cellW - 34) / 2, 48, 34, 14),
                                 [NSString stringWithFormat:@" 群主 "], 8.5, UIFontWeightBold, [UIColor whiteColor]);
            badge.backgroundColor = [UIColor colorWithRed:0.16 green:0.44 blue:0.94 alpha:1.0];
            badge.layer.cornerRadius = 7;
            badge.clipsToBounds = YES;
            badge.textAlignment = NSTextAlignmentCenter;
            [box addSubview:badge];
        }
        BOOL memberMuted = LGGRoupSafeBool(member[@"muted"]) || LGGRoupSafeBool(member[@"mute"]);
        BOOL memberKicked = LGGRoupSafeBool(member[@"kicked"]);
        if (memberMuted || memberKicked) {
            UILabel *flag = LBL(CGRectMake((cellW - 40) / 2, 48, 40, 14),
                                memberKicked ? @" 已移除 " : @" 已禁言 ", 8.5, UIFontWeightBold, [UIColor whiteColor]);
            flag.backgroundColor = memberKicked ? [UIColor colorWithRed:0.72 green:0.72 blue:0.75 alpha:1]
                                                : [UIColor colorWithRed:0.95 green:0.60 blue:0.30 alpha:1];
            flag.layer.cornerRadius = 7;
            flag.clipsToBounds = YES;
            flag.textAlignment = NSTextAlignmentCenter;
            [box addSubview:flag];
        }
        NSString *mn = STR(member[@"name"]);
        UILabel *nl = LBL(CGRectMake(0, 64, cellW, 16), mn.length ? mn : @"用户", 10.5, UIFontWeightRegular, M3Variant());
        nl.textAlignment = NSTextAlignmentCenter;
        nl.lineBreakMode = NSLineBreakByTruncatingTail;
        [box addSubview:nl];
    }
    y += gridH + 12;

    /* 5. 操作项 */
    NSArray *ops = [self actionItems];
    CGFloat rowH = 52;
    UIView *opsCard = [self cardWithFrame:CGRectMake(pad, y, cw, rowH * ops.count)];
    [self.scroll addSubview:opsCard];
    for (NSInteger i = 0; i < (NSInteger)ops.count; i++) {
        NSDictionary *op = ops[i];
        UIControl *row = [[UIControl alloc] initWithFrame:CGRectMake(0, i * rowH, cw, rowH)];
        row.tag = 8200 + i;
        [row addTarget:self action:@selector(opRowTapped:) forControlEvents:UIControlEventTouchUpInside];
        [opsCard addSubview:row];
        BOOL danger = [op[@"danger"] boolValue];
        UILabel *title = LBL(CGRectMake(16, 16, cw - 60, 20), STR(op[@"title"]), 14.5, UIFontWeightRegular,
                             danger ? [UIColor colorWithRed:0.95 green:0.42 blue:0.42 alpha:1] : M3OnSurface());
        [row addSubview:title];
        if (!danger) {
            UILabel *chev = LBL(CGRectMake(cw - 26, 16, 16, 20), @"›", 17, UIFontWeightRegular, M3Variant());
            [row addSubview:chev];
        }
        if (i < (NSInteger)ops.count - 1) {
            UIView *line = [[UIView alloc] initWithFrame:CGRectMake(44, rowH - 0.5, cw - 60, 0.5)];
            line.backgroundColor = M3High();
            [row addSubview:line];
        }
    }
    y += rowH * ops.count + 24;
    self.scroll.contentSize = CGSizeMake(w, y);
}

- (NSArray *)actionItems {
    NSMutableArray *list = [NSMutableArray array];
    if ([self canManage]) {
        [list addObject:@{@"title": @"群成员管理"}];
        [list addObject:@{@"title": @"修改群名称"}];
        [list addObject:@{@"title": @"邀请好友入群"}];
        [list addObject:@{@"title": @"设置群头像"}];
    }
    NSArray *kickedList = [self.group[@"kicked"] isKindOfClass:[NSArray class]] ? self.group[@"kicked"] : @[];
    if ([self canManage] && kickedList.count) {
        [list addObject:@{@"title": [NSString stringWithFormat:@"已移出成员 (%lu)", (unsigned long)kickedList.count]}];
    }
    [list addObject:@{@"title": @"群二维码"}];
    [list addObject:@{@"title": @"清除聊天记录", @"danger": @YES}];
    [list addObject:@{@"title": @"退出群聊", @"danger": @YES}];
    if ([self isOwner]) { [list addObject:@{@"title": @"解散群聊", @"danger": @YES}]; }
    return list;
}

- (void)opRowTapped:(UIControl *)sender {
    NSInteger index = sender.tag - 8200;
    NSArray *ops = [self actionItems];
    if (index < 0 || index >= (NSInteger)ops.count) { return; }
    NSString *title = STR(ops[index][@"title"]);
    if ([title isEqualToString:@"群成员管理"]) { [self openMemberAdmin]; return; }
    if ([title isEqualToString:@"修改群名称"]) { [self renameTapped]; return; }
    if ([title isEqualToString:@"邀请好友入群"]) { [self inviteTapped]; return; }
    if ([title isEqualToString:@"设置群头像"]) { [self avatarTapped]; return; }
    if ([title hasPrefix:@"已移出成员"]) { [self showKickedMembers]; return; }
    if ([title isEqualToString:@"清除聊天记录"]) { [self askClearHistory]; return; }
    if ([title isEqualToString:@"群二维码"]) {
        GroupQRCodeViewController *page = [[GroupQRCodeViewController alloc] init];
        page.gid = self.gid;
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    if ([title isEqualToString:@"退出群聊"]) {
        __weak typeof(self) weakSelf = self;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"退出群聊" message:@"退出后将不再接收该群消息" preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"退出" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [LGAPI post:@"/group_quit" body:@{@"gid": @(weakSelf.gid)} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [[LGChatStore shared] refreshMeta];
                    [weakSelf.navigationController popToRootViewControllerAnimated:YES];
                });
            }];
        }]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    if (![self isOwner]) { LGToast(@"仅群主可解散"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_delete" body:@{@"gid": @(self.gid)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            [weakSelf.navigationController popToRootViewControllerAnimated:YES];
        });
    }];
}

/** 两级确认：先说清影响范围，再确认一次才删 */
- (void)askClearHistory {
    __weak typeof(self) weakSelf = self;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"清除聊天记录"
                                                                  message:@"只清空本机这个群的记录，其他成员的聊天不受影响，服务器也不删。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"继续" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [weakSelf askClearHistoryAgain];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)askClearHistoryAgain {
    __weak typeof(self) weakSelf = self;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"再确认一次"
                                                                  message:@"清除后本机看不到这个群的历史消息；再进会话会从服务器重新拉一份。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"清除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        NSString *key = [NSString stringWithFormat:@"g:%ld", (long)weakSelf.gid];
        [[LGChatStore shared] clearMessagesForKey:key];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        LGToast(@"本群聊天记录已清除");
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)editNoticeTapped {
    if (![self canManage]) { LGToast(@"仅群主/管理员可改公告"); return; }
    GroupNoticeViewController *page = [[GroupNoticeViewController alloc] initWithGid:self.gid notice:STR(self.group[@"notice"])];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^{ [weakSelf loadGroup]; };
    [self.navigationController pushViewController:page animated:YES];
}

- (void)muteAllChanged:(UISwitch *)sender {
    if (![self canManage]) {
        sender.on = ![self.group[@"mute_all"] boolValue];
        LGToast(@"仅群主/管理员可设置");
        return;
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_mute" body:@{@"gid": @(self.gid), @"on": @(sender.on)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error && error.code == NSURLErrorTimedOut) {
                NSMutableDictionary *patched = [self.group mutableCopy] ?: [NSMutableDictionary dictionary];
                patched[@"mute_all"] = @(sender.on);
                weakSelf.group = patched;
                LGGroupStore(weakSelf.gid, patched);
                LGToast(sender.on ? @"已开启全员禁言（服务器响应慢）" : @"已关闭全员禁言（服务器响应慢）");
                [weakSelf loadGroup];
                return;
            }
            if (error || [json[@"ok"] isEqual:@NO]) {
                typeof(self) self_ = weakSelf;
                sender.on = self_ ? [self_.group[@"mute_all"] boolValue] : !sender.on;
                LGToast(STR(json[@"error"]).length ? STR(json[@"error"]) : @"设置失败");
                return;
            }
            NSMutableDictionary *patched = [self.group mutableCopy] ?: [NSMutableDictionary dictionary];
            patched[@"mute_all"] = @(sender.on);
            self.group = patched;
            LGGroupStore(self.gid, patched);
            LGToast(sender.on ? @"已开启全员禁言" : @"已关闭全员禁言");
            [weakSelf loadGroup];
        });
    }];
}

- (void)memberTapped:(UITapGestureRecognizer *)gesture {
    NSInteger index = gesture.view.tag - 8000;
    NSArray *members = [self members];
    if (index < 0 || index >= (NSInteger)members.count) { return; }
    NSDictionary *member = members[index];
    NSString *uid = STR(member[@"id"]);
    if ([uid isEqualToString:LGMeId()]) { return; }
    NSString *targetRole = STR(member[@"role"]);
    BOOL targetIsOwner = [targetRole isEqualToString:@"owner"] || [STR(self.group[@"owner"]) isEqualToString:uid];
    BOOL targetIsAdmin = [targetRole isEqualToString:@"admin"];
    BOOL iAmOwner = [self isOwner];
    BOOL canTouch = iAmOwner ? !targetIsOwner : ([self canManage] && !targetIsOwner && !targetIsAdmin);
    if (canTouch) { [self memberActionForMember:member]; return; }
    LGMiniProfileViewController *page = [[LGMiniProfileViewController alloc] init];
    page.uid = [uid integerValue];
    page.fallbackName = STR(member[@"name"]);
    page.fallbackAvatar = STR(member[@"avatar"]);
    page.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)renameTapped {
    if (![self canManage]) { LGToast(@"仅群主/管理员可改群名"); return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"修改群名称" message:nil
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"新的群名称";
        field.text = STR(self.group[@"name"]);
    }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *name = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:
                          [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!name.length) { return; }
        [LGAPI post:@"/group_rename" body:@{@"gid": @(weakSelf.gid), @"name": name}
          completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error && error.code == NSURLErrorTimedOut) {
                    LGToast(@"服务器响应慢，改名可能已生效，正在刷新");
                    [weakSelf loadGroup];
                    return;
                }
                if (error || [json[@"ok"] isEqual:@NO]) {
                    LGToast(error ? error.localizedDescription : STR(json[@"error"]));
                    return;
                }
                [[LGChatStore shared] refreshMeta];
                [weakSelf loadGroup];
                LGToast(@"群名称已更新");
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)startChainTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发起接龙" message:@"会 @ 全群成员" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"接龙主题，例如：周末聚餐报名"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"发起" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        if (!title.length) { return; }
        NSMutableDictionary *body = [NSMutableDictionary dictionary];
        body[@"gid"] = @(weakSelf.gid);
        body[@"type"] = @"chain";
        body[@"content"] = [NSString stringWithFormat:@"接龙：%@", title];
        body[@"chain"] = @{@"title": title, @"items": @[]};
        body[@"mentions"] = @[@"all"];
        [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"发起失败"); }
                else { LGToast(@"已发起接龙"); }
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)ackNotice {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_notice_ack" body:@{@"gid": @(self.gid)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadGroup]; });
    }];
}

- (void)memberActionForMember:(NSDictionary *)member {
    NSString *uid = STR(member[@"id"]);
    NSString *name = STR(member[@"name"]);
    NSString *role = STR(member[@"role"]);
    BOOL muted = LGGRoupSafeBool(member[@"muted"]) || LGGRoupSafeBool(member[@"mute"]);
    BOOL kicked = LGGRoupSafeBool(member[@"kicked"]);
    BOOL iAmOwner = [self isOwner];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:name message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    if (iAmOwner && [role isEqualToString:@"member"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"设为管理员" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_set_admin" uid:uid]; }]];
    } else if (iAmOwner && [role isEqualToString:@"admin"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"取消管理员" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_unset_admin" uid:uid]; }]];
    }
    if (!kicked) {
        [sheet addAction:[UIAlertAction actionWithTitle:(muted ? @"解除禁言" : @"禁言") style:UIAlertActionStyleDefault
                                                  handler:^(UIAlertAction *a) { [weakSelf muteMember:uid on:!muted]; }]];
        [sheet addAction:[UIAlertAction actionWithTitle:@"移出群聊" style:UIAlertActionStyleDestructive
                                                  handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_kick" uid:uid]; }]];
    } else {
        [sheet addAction:[UIAlertAction actionWithTitle:@"恢复成员" style:UIAlertActionStyleDefault
                                                  handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_unkick" uid:uid]; }]];
    }
    if (iAmOwner) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"转让群主" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_transfer" uid:uid]; }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2, 1, 1);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)muteMember:(NSString *)uid on:(BOOL)on {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_mute_member" body:@{@"gid": @(self.gid), @"uid": @([uid integerValue]), @"on": @(on)}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(STR(json[@"error"]).length ? STR(json[@"error"]) : (error ? error.localizedDescription : @"设置失败"));
                return;
            }
            LGToast(on ? @"已禁言该成员" : @"已解除禁言");
            [self_ loadGroup];
        });
    }];
}

- (void)groupOp:(NSString *)path uid:(NSString *)uid {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:path body:@{@"gid": @(self.gid), @"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            [[LGChatStore shared] refreshMeta];
            [weakSelf loadGroup];
        });
    }];
}

- (void)openMemberAdmin {
    LGGroupManageViewController *page = [[LGGroupManageViewController alloc] init];
    page.gid = self.gid;
    page.onChanged = ^{
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadGroup]; });
    };
    [self.navigationController pushViewController:page animated:YES];
}

- (void)showKickedMembers {
    NSArray *kickedList = [self.group[@"kicked"] isKindOfClass:[NSArray class]] ? self.group[@"kicked"] : @[];
    if (!kickedList.count) { LGToast(@"没有被移出的成员"); return; }
    NSMutableArray *names = [NSMutableArray array];
    for (id one in kickedList) {
        if ([one isKindOfClass:[NSDictionary class]]) {
            NSString *nm = STR(one[@"name"]);
            [names addObject:nm.length ? nm : [NSString stringWithFormat:@"UID %@", STR(one[@"id"])]];
        } else {
            [names addObject:[NSString stringWithFormat:@"UID %@", one]];
        }
    }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"已移出成员"
                                                                  message:[names componentsJoinedByString:@"、"]
                                                           preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (NSInteger i = 0; i < (NSInteger)kickedList.count && i < 8; i++) {
        id one = kickedList[i];
        NSString *uid = [one isKindOfClass:[NSDictionary class]] ? STR(one[@"id"]) : STR(one);
        NSString *nm = names[i];
        [sheet addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"恢复 %@", nm] style:UIAlertActionStyleDefault
                                                  handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_unkick" uid:uid]; }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2, 1, 1);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)shareGroupCard {
    LGSharePickerViewController *page = [[LGSharePickerViewController alloc] init];
    page.card = @{@"kind": @"group", @"id": @(self.gid), @"name": STR(self.group[@"name"]),
                  @"avatar": AbsoluteURL(STR(self.group[@"avatar"])) ?: @"",
                  @"desc": [NSString stringWithFormat:@"%@ 人", STR(self.group[@"member_count"] ?: @"0")]};
    [self.navigationController pushViewController:page animated:YES];
}

- (void)inviteTapped {
    MemberPickerViewController *page = [[MemberPickerViewController alloc] init];
    page.gid = self.gid;
    [self.navigationController pushViewController:page animated:YES];
}

- (void)avatarTapped {
    if (![self canManage]) { LGToast(@"仅群主/管理员可改头像"); return; }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadAvatarImage(image, ^(NSString *url) {
            [LGAPI post:@"/group_avatar" body:@{@"gid": @(weakSelf.gid), @"avatar": url} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (!self_) { return; }
                    if (error || [json[@"ok"] isEqual:@NO]) {
                        LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"头像没保存上"));
                        return;
                    }
                    /* 本地先认：群详情、聊天列表立刻显示新头像 */
                    NSMutableDictionary *local = [self_.group mutableCopy] ?: [NSMutableDictionary dictionary];
                    local[@"avatar"] = url;
                    self_.group = local;
                    LGGroupStore(self_.gid, local);
                    NSMutableDictionary *bucket = [[LGChatStore shared] groups];
                    NSMutableDictionary *row = [bucket[@(self_.gid).stringValue] mutableCopy];
                    if (!row) { row = [NSMutableDictionary dictionary]; }
                    row[@"avatar"] = url;
                    bucket[@(self_.gid).stringValue] = row;
                    [[LGChatStore shared] save];
                    [self_ buildUI];
                    [[LGChatStore shared] refreshMeta];
                    [self_ loadGroup];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - 群公告编辑

@implementation GroupNoticeViewController

- (instancetype)initWithGid:(NSInteger)gid notice:(NSString *)notice {
    self = [super init];
    if (self) { _gid = gid; _notice = [notice copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"群公告");
    CGFloat w = self.view.bounds.size.width;
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(16, 110, w - 32, 220)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont systemFontOfSize:14];
    text.text = self.notice ?: @"";
    text.layer.cornerRadius = 16;
    text.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:text];
    self.textView = text;
    [self.view addSubview:FILLED(CGRectMake(16, 348, w - 32, 48), @"保存公告", self, @selector(saveTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)saveTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_notice" body:@{@"gid": @(self.gid), @"notice": self.textView.text ?: @""} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error && error.code != NSURLErrorTimedOut) {
                LGToast(error.localizedDescription);
                return;
            }
            LGToast(error ? @"公告已提交（服务器响应慢）" : @"公告已更新");
            if (self_.onDone) { self_.onDone(); }
            [self_.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

#pragma mark - 邀请入群

@implementation MemberPickerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"邀请好友");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.friends = [LGChatStore shared].people.allValues ?: @[];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.friends.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pickm"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"pickm"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *user = self.friends[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = STR(self.friends[indexPath.row][@"id"]);
    NSString *who = STR(self.friends[indexPath.row][@"name"]);
    LGToast([NSString stringWithFormat:@"正在邀请 %@…", who]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_add" body:@{@"gid": @(self.gid), @"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : [NSString stringWithFormat:@"%@ 已进群", who]);
            [[LGChatStore shared] refreshMeta];
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end


#pragma mark - 群成员管理（只有群主/管理员进得来）

@implementation LGGroupManageViewController {
    UITextField *_searchField;
    NSString *_keyword;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"群成员管理");

    CGFloat w = self.view.bounds.size.width;
    CGFloat y = 100;

    /* 全员禁言：管理页顶部就能开关，等于全体解除 */
    self.group = LGGroupCached(self.gid);
    UIView *muteCard = [[UIView alloc] initWithFrame:CGRectMake(14, y, w - 28, 54)];
    muteCard.backgroundColor = M3Container();
    muteCard.layer.cornerRadius = 18;
    muteCard.layer.cornerCurve = kCACornerCurveContinuous;
    muteCard.tag = 8700;
    [self.view addSubview:muteCard];

    UILabel *muteLabel = LBL(CGRectMake(16, 17, 160, 20), @"全体禁言", 14, UIFontWeightSemibold, M3OnSurface());
    [muteCard addSubview:muteLabel];
    UISwitch *muteSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(w - 28 - 16 - 51, 11, 51, 31)];
    muteSwitch.onTintColor = M3Primary();
    muteSwitch.on = LGGRoupSafeBool(self.group[@"mute_all"]);
    muteSwitch.tag = 8701;
    [muteSwitch addTarget:self action:@selector(muteAllChanged:) forControlEvents:UIControlEventValueChanged];
    [muteCard addSubview:muteSwitch];
    y += 54 + 10;

    /* 一键解除：把这群所有被单人禁言的人一次性放开 */
    UIButton *clearAll = BTN(CGRectMake(14, y, w - 28, 40), @"解除全部成员禁言", self, @selector(clearAllMutes));
    clearAll.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    clearAll.backgroundColor = M3Container();
    clearAll.layer.cornerRadius = 20;
    clearAll.layer.cornerCurve = kCACornerCurveContinuous;
    [clearAll setTitleColor:M3Primary() forState:UIControlStateNormal];
    clearAll.tag = 8702;
    [self.view addSubview:clearAll];
    y += 40 + 8;

    _searchField = FIELD(CGRectMake(14, y, w - 28, 42), @"搜索昵称或 UID", NO);
    _searchField.backgroundColor = M3Container();
    _searchField.layer.cornerRadius = 21;
    _searchField.layer.cornerCurve = kCACornerCurveContinuous;
    _searchField.clipsToBounds = YES;
    _searchField.returnKeyType = UIReturnKeySearch;
    [_searchField addTarget:self action:@selector(searchChanged:) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:_searchField];
    y += 42 + 8;

    self.table = LGAddTable(self, self, CGRectMake(0, y, w, self.view.bounds.size.height - y));
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self reload];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reload];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)searchChanged:(UITextField *)field {
    _keyword = [field.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self.table reloadData];
}

- (NSString *)myRole {
    NSString *role = STR(self.group[@"my_role"]);
    if (role.length) { return role; }
    NSString *cached = LGMyGroupRole(self.gid);
    if (cached.length) { return cached; }
    NSString *me = LGMeId();
    if ([STR(self.group[@"owner"]) isEqualToString:me]) { return @"owner"; }
    for (NSDictionary *one in [self membersAll]) {
        if ([STR(one[@"id"]) isEqualToString:me]) { return STR(one[@"role"]); }
    }
    return @"member";
}

- (BOOL)isOwner { return [[self myRole] isEqualToString:@"owner"]; }
- (BOOL)canManage { NSString *r = [self myRole]; return [r isEqualToString:@"owner"] || [r isEqualToString:@"admin"]; }

- (NSArray *)membersAll {
    NSArray *list = [self.group[@"members"] isKindOfClass:[NSArray class]] ? self.group[@"members"] : @[];
    NSMutableArray *out = [NSMutableArray array];
    for (id one in list) { if ([one isKindOfClass:[NSDictionary class]]) { [out addObject:one]; } }
    NSArray *kicked = [self.group[@"kicked"] isKindOfClass:[NSArray class]] ? self.group[@"kicked"] : @[];
    for (id one in kicked) {
        if ([one isKindOfClass:[NSDictionary class]]) {
            NSMutableDictionary *copy = [one mutableCopy];
            copy[@"kicked"] = @YES;
            [out addObject:copy];
        }
    }
    return out;
}

- (NSArray *)members {
    NSArray *all = [self membersAll];
    if (!_keyword.length) { return all; }
    NSMutableArray *hit = [NSMutableArray array];
    for (NSDictionary *one in all) {
        NSString *name = STR(one[@"name"]);
        NSString *uid = STR(one[@"id"]);
        if ([name rangeOfString:_keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [uid rangeOfString:_keyword].location != NSNotFound) {
            [hit addObject:one];
        }
    }
    return hit;
}

- (void)reload {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if ([json[@"group"] isKindOfClass:[NSDictionary class]]) {
                self_.group = json[@"group"];
                LGGroupStore(self_.gid, self_.group);
                NSString *role = STR(self_.group[@"my_role"]);
                if (role.length) { LGSetMyGroupRole(self_.gid, role); }
                UISwitch *toggle = (UISwitch *)[self_.view viewWithTag:8701];
                toggle.on = LGGRoupSafeBool(self_.group[@"mute_all"]);
            }
            [self_.table reloadData];
        });
    }];
}

- (void)muteAllChanged:(UISwitch *)sender {
    if (![self canManage]) {
        sender.on = !sender.on;
        LGToast(@"仅群主/管理员可设置");
        return;
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_mute" body:@{@"gid": @(self.gid), @"on": @(sender.on)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                sender.on = !sender.on;
                LGToast(STR(json[@"error"]).length ? STR(json[@"error"]) : @"设置失败");
                return;
            }
            NSMutableDictionary *patched = [self_.group mutableCopy] ?: [NSMutableDictionary dictionary];
            patched[@"mute_all"] = @(sender.on);
            self_.group = patched;
            LGGroupStore(self_.gid, patched);
            LGToast(sender.on ? @"已开启全体禁言" : @"已关闭全体禁言");
            [self_.table reloadData];
            if (self_.onChanged) { self_.onChanged(); }
        });
    }];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return [self members].count; }
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 112; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"gm";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cellId];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *v in [cell.contentView.subviews copy]) { [v removeFromSuperview]; }
    NSDictionary *member = [self members][indexPath.row];
    CGFloat w = self.view.bounds.size.width;
    CGFloat cardW = w - 24;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(12, 5, cardW, 102)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 18;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    NSString *name = STR(member[@"name"]);
    NSString *role = STR(member[@"role"]);
    BOOL kicked = [member[@"kicked"] boolValue];
    BOOL muted = LGGRoupSafeBool(member[@"muted"]) || LGGRoupSafeBool(member[@"mute"]);
    BOOL isMe = [STR(member[@"id"]) isEqualToString:LGMeId()];
    BOOL isTargetOwner = [role isEqualToString:@"owner"] || [STR(self.group[@"owner"]) isEqualToString:STR(member[@"id"])];
    BOOL isTargetAdmin = [role isEqualToString:@"admin"];

    UIView *av = [[UIView alloc] initWithFrame:CGRectMake(12, 16, 44, 44)];
    av.backgroundColor = M3High();
    av.layer.cornerRadius = 22;
    av.clipsToBounds = YES;
    [card addSubview:av];
    NSString *mUrl = AbsoluteURL(member[@"avatar"]);
    if (mUrl.length) {
        __weak UIView *weakAv = av;
        [LGMedia imageFor:mUrl completion:^(UIImage *image) {
            if (!image) { return; }
            UIImageView *iv = [[UIImageView alloc] initWithFrame:weakAv.bounds];
            iv.image = image;
            iv.contentMode = UIViewContentModeScaleAspectFill;
            [weakAv addSubview:iv];
        }];
    } else {
        NSString *iniText = name.length ? [name substringToIndex:1] : @"?";
        UILabel *ini = LBL(CGRectMake(0, 0, 44, 44), iniText, 17, UIFontWeightSemibold, M3OnSurface());
        ini.textAlignment = NSTextAlignmentCenter;
        [av addSubview:ini];
    }

    UILabel *nameLabel = LBL(CGRectMake(66, 12, cardW - 240, 20), name.length ? name : [NSString stringWithFormat:@"UID %@", STR(member[@"id"])],
                             15, UIFontWeightSemibold, M3OnSurface());
    [card addSubview:nameLabel];

    NSMutableArray *tags = [NSMutableArray array];
    if ([STR(member[@"id"]) isEqualToString:@"1"]) { [tags addObject:@"站长"]; }
    if (isTargetOwner || (isMe && [self isOwner])) { [tags addObject:@"群主"]; }
    else if (isTargetAdmin) { [tags addObject:@"管理员"]; }
    if (kicked) { [tags addObject:@"已移除"]; }
    else if (muted) { [tags addObject:@"已禁言"]; }
    if (isMe) { [tags addObject:@"我"]; }
    NSString *tagText = tags.count ? [tags componentsJoinedByString:@" · "] : @"普通成员";
    UILabel *tagLabel = LBL(CGRectMake(66, 34, cardW - 240, 18), tagText, 11.5, UIFontWeightRegular, M3Variant());
    [card addSubview:tagLabel];

    /* 按钮组：群主/管理员才有；普通成员和别人看自己都没有 */
    BOOL canTouch = ([self isOwner] ? !isTargetOwner : (!isTargetOwner && !isTargetAdmin)) && !isMe;
    if (!canTouch) { return cell; }
    if (![self canManage]) { return cell; }

    NSMutableArray *buttons = [NSMutableArray array];
    if (kicked) {
        [buttons addObject:@[@"恢复成员", @(8601)]];
    } else {
        /* 两个键都常显：禁言 / 解除禁言，不靠状态猜 */
        [buttons addObject:@[@"禁言", @(8602)]];
        [buttons addObject:@[@"解除禁言", @(8604)]];
        [buttons addObject:@[@"移出", @(8603)]];
        if ([self isOwner]) {
            [buttons addObject:@[(isTargetAdmin ? @"取消管理员" : @"设为管理员"), @(isTargetAdmin ? 8606 : 8605)]];
        }
    }
    CGFloat bx = 66;
    CGFloat by = 56;
    for (NSArray *info in buttons) {
        NSString *title = info[0];
        NSInteger action = [info[1] integerValue];
        CGSize textSize = [title sizeWithAttributes:@{NSFontAttributeName: [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium]}];
        CGFloat bw = textSize.width + 18;
        if (bx + bw > cardW - 12) { bx = 66; by += 26; }
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.frame = CGRectMake(bx, by, bw, 22);
        [button setTitle:title forState:UIControlStateNormal];
        button.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
        [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        UIColor *bg = M3Primary();
        if (action == 8603) { bg = [UIColor colorWithRed:0.95 green:0.42 blue:0.42 alpha:1]; }
        else if (action == 8602) { bg = [UIColor colorWithRed:0.95 green:0.60 blue:0.30 alpha:1]; }
        else if (action == 8604) { bg = M3Variant(); }
        else if (action == 8605 || action == 8606) { bg = [UIColor colorWithRed:0.16 green:0.44 blue:0.94 alpha:1]; }
        button.backgroundColor = bg;
        button.layer.cornerRadius = 11;
        button.tag = action;
        button.accessibilityIdentifier = STR(member[@"id"]);
        objc_setAssociatedObject(button, "gm.uid", STR(member[@"id"]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [button addTarget:self action:@selector(memberAction:) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:button];
        bx += bw + 8;
    }
    return cell;
}

- (void)memberAction:(UIButton *)sender {
    NSString *uid = objc_getAssociatedObject(sender, "gm.uid");
    if (!uid.length) { return; }
    NSInteger action = sender.tag;
    if (action == 8602) { [self muteMember:uid on:YES]; }
    else if (action == 8604) { [self muteMember:uid on:NO]; }
    else if (action == 8603) { [self groupOp:@"/group_kick" uid:uid]; }
    else if (action == 8601) { [self groupOp:@"/group_unkick" uid:uid]; }
    else if (action == 8605) { [self groupOp:@"/group_set_admin" uid:uid]; }
    else if (action == 8606) { [self groupOp:@"/group_unset_admin" uid:uid]; }
}

- (void)clearAllMutes {
    NSMutableArray *targets = [NSMutableArray array];
    for (NSDictionary *one in [self membersAll]) {
        NSString *role = STR(one[@"role"]);
        if ([role isEqualToString:@"owner"] || [role isEqualToString:@"admin"]) { continue; }
        if (LGGRoupSafeBool(one[@"muted"]) || LGGRoupSafeBool(one[@"mute"])) {
            NSString *uid = STR(one[@"id"]);
            if (uid.length) { [targets addObject:uid]; }
        }
    }
    if (!targets.count) {
        LGToast(@"当前没有单人禁言");
        return;
    }
    LGToast([NSString stringWithFormat:@"正在解除 %lu 人…", (unsigned long)targets.count]);
    __weak typeof(self) weakSelf = self;
    dispatch_group_t group = dispatch_group_create();
    for (NSString *uid in targets) {
        dispatch_group_enter(group);
        [LGAPI post:@"/group_mute_member" body:@{@"gid": @(self.gid), @"uid": @([uid integerValue]), @"on": @0}
          completion:^(NSDictionary *json, NSError *error) {
            dispatch_group_leave(group);
        }];
    }
    dispatch_group_notify(group, dispatch_get_main_queue(), ^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        LGToast(@"已解除全部禁言");
        [self_ reload];
        if (self_.onChanged) { self_.onChanged(); }
    });
}

- (void)muteMember:(NSString *)uid on:(BOOL)on {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_mute_member" body:@{@"gid": @(self.gid), @"uid": @([uid integerValue]), @"on": @(on)}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(STR(json[@"error"]).length ? STR(json[@"error"]) : (error ? error.localizedDescription : @"设置失败"));
                return;
            }
            LGToast(on ? @"已禁言" : @"已解除禁言");
            [self_ reload];
            if (self_.onChanged) { self_.onChanged(); }
        });
    }];
}

- (void)groupOp:(NSString *)path uid:(NSString *)uid {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:path body:@{@"gid": @(self.gid), @"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(STR(json[@"error"]).length ? STR(json[@"error"]) : (error ? error.localizedDescription : @"操作失败"));
                return;
            }
            LGToast(@"已处理");
            [self_ reload];
            if (self_.onChanged) { self_.onChanged(); }
        });
    }];
}

@end
