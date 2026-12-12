#pragma mark - 聊天数据

static NSString *LGMeId(void) {
    return STR([LGSession user][@"id"]);
}

static NSString *LGConvKeyForMessage(NSDictionary *m) {
    NSInteger gid = [m[@"gid"] integerValue];
    if (gid > 0) { return [NSString stringWithFormat:@"g:%ld", (long)gid]; }
    NSInteger from = [m[@"from"] integerValue];
    NSInteger to = [m[@"to"] integerValue];
    NSInteger me = [LGMeId() integerValue];
    NSInteger peer = (from == me) ? to : from;
    return [NSString stringWithFormat:@"u:%ld", (long)peer];
}

static NSString *LGPreviewText(NSDictionary *m) {
    if ([m[@"recalled"] boolValue]) { return @"[消息已撤回]"; }
    NSString *type = STR(m[@"type"]);
    if ([type isEqualToString:@"image"]) { return @"[图片]"; }
    if ([type isEqualToString:@"video"]) { return @"[视频]"; }
    if ([type isEqualToString:@"audio"]) { return @"[语音]"; }
    if ([type isEqualToString:@"sticker"]) { return @"[表情]"; }
    if ([type isEqualToString:@"video_share"]) { return @"[视频分享]"; }
    NSString *content = STR(m[@"content"]);
    return content.length ? content : @"[消息]";
}

static NSString *LGTimeText(NSTimeInterval ts) {
    if (ts <= 0) { return @""; }
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:ts];
    NSCalendar *cal = [NSCalendar currentCalendar];
    NSDateFormatter *fmt = [[NSDateFormatter alloc] init];
    if ([cal isDateInToday:date]) {
        fmt.dateFormat = @"HH:mm";
    } else if ([cal isDateInYesterday:date]) {
        return @"昨天";
    } else {
        fmt.dateFormat = @"MM-dd";
    }
    return [fmt stringFromDate:date];
}

@interface LGChatStore : NSObject
@property (nonatomic, strong) NSMutableDictionary *conversations;
@property (nonatomic, strong) NSMutableDictionary *people;
@property (nonatomic, strong) NSMutableDictionary *groups;
@property (nonatomic, strong) NSArray *requests;
@property (nonatomic, copy) NSString *activeKey;
@property (nonatomic, assign) BOOL polling;
+ (instancetype)shared;
- (void)load;
- (void)save;
- (NSMutableDictionary *)convForKey:(NSString *)key create:(BOOL)create;
- (BOOL)ingest:(NSDictionary *)message;
- (void)markRead:(NSString *)key;
- (NSInteger)totalUnread;
- (NSInteger)unreadFor:(NSString *)key;
- (void)refreshMeta;
- (NSArray *)sortedConversations;
- (NSString *)nameForConv:(NSDictionary *)conv;
- (NSString *)avatarForConv:(NSDictionary *)conv;
@end

@implementation LGChatStore

+ (instancetype)shared {
    static LGChatStore *store = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ store = [[LGChatStore alloc] init]; [store load]; });
    return store;
}

- (instancetype)init {
    self = [super init];
    if (!self) { return nil; }
    _conversations = [NSMutableDictionary dictionary];
    _people = [NSMutableDictionary dictionary];
    _groups = [NSMutableDictionary dictionary];
    _requests = @[];
    return self;
}

- (void)load {
    NSData *data = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.chat.convs"];
    if (!data) { return; }
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![json isKindOfClass:[NSDictionary class]]) { return; }
    for (NSString *key in json) {
        NSDictionary *raw = json[key];
        if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
        NSMutableDictionary *conv = [raw mutableCopy];
        NSArray *messages = [raw[@"messages"] isKindOfClass:[NSArray class]] ? raw[@"messages"] : @[];
        conv[@"messages"] = [messages mutableCopy];
        self.conversations[key] = conv;
    }
}

- (void)save {
    NSMutableDictionary *snapshot = [NSMutableDictionary dictionary];
    for (NSString *key in self.conversations) {
        NSDictionary *conv = self.conversations[key];
        snapshot[key] = @{
            @"key": key,
            @"type": STR(conv[@"type"]),
            @"peer": conv[@"peer"] ?: @0,
            @"gid": conv[@"gid"] ?: @0,
            @"unread": conv[@"unread"] ?: @0,
            @"lastTs": conv[@"lastTs"] ?: @0,
            @"lastText": STR(conv[@"lastText"]),
            @"messages": conv[@"messages"] ?: @[]
        };
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:snapshot options:0 error:nil];
    [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"lg.chat.convs"];
}

- (NSMutableDictionary *)convForKey:(NSString *)key create:(BOOL)create {
    NSMutableDictionary *conv = self.conversations[key];
    if (conv || !create) { return conv; }
    NSInteger gid = 0, peer = 0;
    NSString *type = [key hasPrefix:@"g:"] ? @"g" : @"u";
    if ([type isEqualToString:@"g"]) { gid = [[key substringFromIndex:2] integerValue]; }
    else { peer = [[key substringFromIndex:2] integerValue]; }
    conv = [@{
        @"key": key,
        @"type": type,
        @"peer": @(peer),
        @"gid": @(gid),
        @"messages": [NSMutableArray array],
        @"unread": @0,
        @"lastTs": @0,
        @"lastText": @""
    } mutableCopy];
    self.conversations[key] = conv;
    return conv;
}

- (BOOL)ingest:(NSDictionary *)message {
    if (![message isKindOfClass:[NSDictionary class]] || !STR(message[@"id"]).length) { return NO; }
    NSString *key = LGConvKeyForMessage(message);
    NSMutableDictionary *conv = [self convForKey:key create:YES];
    NSString *mid = STR(message[@"id"]);
    NSArray *messages = conv[@"messages"];
    for (NSDictionary *exists in messages) {
        if ([STR(exists[@"id"]) isEqualToString:mid]) { return NO; }
    }
    NSMutableDictionary *copy = [message mutableCopy];
    copy[@"pending"] = @NO;
    [(NSMutableArray *)conv[@"messages"] addObject:copy];
    conv[@"lastTs"] = @([message[@"ts"] doubleValue] ?: [[NSDate date] timeIntervalSince1970]);
    conv[@"lastText"] = LGPreviewText(copy);
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    BOOL isSelfReceipt = [message[@"self"] boolValue];
    if (!mine && !isSelfReceipt && (!self.activeKey || ![self.activeKey isEqualToString:key])) {
        conv[@"unread"] = @([conv[@"unread"] integerValue] + 1);
    }
    [self save];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    return YES;
}

- (void)markRead:(NSString *)key {
    NSMutableDictionary *conv = self.conversations[key];
    if (!conv) { return; }
    if ([conv[@"unread"] integerValue] == 0) { return; }
    conv[@"unread"] = @0;
    [self save];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
}

- (NSInteger)totalUnread {
    NSInteger total = 0;
    for (NSString *key in self.conversations) {
        total += [self.conversations[key][@"unread"] integerValue];
    }
    return total;
}

- (NSInteger)unreadFor:(NSString *)key {
    return [self.conversations[key][@"unread"] integerValue];
}

- (NSArray *)sortedConversations {
    NSMutableArray *list = [[self.conversations allValues] mutableCopy];
    [list sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        double ta = [a[@"lastTs"] doubleValue], tb = [b[@"lastTs"] doubleValue];
        if (ta == tb) { return NSOrderedSame; }
        return ta > tb ? NSOrderedAscending : NSOrderedDescending;
    }];
    return list;
}

- (NSString *)nameForConv:(NSDictionary *)conv {
    NSString *type = STR(conv[@"type"]);
    if ([type isEqualToString:@"g"]) {
        NSDictionary *group = self.groups[STR(conv[@"gid"])];
        NSString *name = STR(group[@"name"]);
        return name.length ? name : [NSString stringWithFormat:@"群聊 %@", STR(conv[@"gid"])];
    }
    NSString *peer = STR(conv[@"peer"]);
    if ([peer isEqualToString:@"0"]) { return @"官方"; }
    NSDictionary *user = self.people[peer];
    NSString *name = STR(user[@"name"]);
    if (name.length) { return name; }
    for (NSDictionary *candidate in self.people.allValues) {
        if ([STR(candidate[@"id"]) isEqualToString:peer]) {
            name = STR(candidate[@"name"]);
            if (name.length) { return name; }
        }
    }
    return [NSString stringWithFormat:@"用户 %@", peer];
}

- (NSString *)avatarForConv:(NSDictionary *)conv {
    NSString *type = STR(conv[@"type"]);
    if ([type isEqualToString:@"g"]) {
        return AbsoluteURL(self.groups[STR(conv[@"gid"])][@"avatar"]);
    }
    NSString *peer = STR(conv[@"peer"]);
    return AbsoluteURL(self.people[peer][@"avatar"]);
}

- (void)refreshMeta {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *friends = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        for (NSDictionary *user in friends) {
            NSString *uid = STR(user[@"id"]);
            if (uid.length) { self_.people[uid] = user; }
        }
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
    [LGAPI get:@"/users" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *users = [json[@"users"] isKindOfClass:[NSArray class]] ? json[@"users"] : @[];
        for (NSDictionary *user in users) {
            NSString *uid = STR(user[@"id"]);
            if (uid.length) { self_.people[uid] = user; }
        }
    }];
    [LGAPI get:@"/group_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *groups = [json[@"groups"] isKindOfClass:[NSArray class]] ? json[@"groups"] : @[];
        for (NSDictionary *group in groups) {
            NSString *gid = STR(group[@"gid"] ?: group[@"id"]);
            if (gid.length) { self_.groups[gid] = group; }
        }
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
    [LGAPI get:@"/friend_reqs" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        self_.requests = [json[@"requests"] isKindOfClass:[NSArray class]] ? json[@"requests"] : @[];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
}

@end

#pragma mark - 消息通道

@interface LGPoller : NSObject
@property (nonatomic, assign) NSInteger cursor;
@property (nonatomic, assign) BOOL running;
+ (instancetype)shared;
- (void)start;
- (void)stop;
@end

@implementation LGPoller

+ (instancetype)shared {
    static LGPoller *poller = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ poller = [[LGPoller alloc] init]; });
    return poller;
}

- (void)start {
    if (self.running) { return; }
    self.running = YES;
    self.cursor = 0;
    [self tick];
}

- (void)stop {
    self.running = NO;
    self.cursor = 0;
}

- (void)tick {
    if (!self.running || ![LGSession token].length) { return; }
    NSString *path = [NSString stringWithFormat:@"/stream?mode=poll&fast=1&cursor=%ld", (long)self.cursor];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || !self_.running) { return; }
        if (error || ![json isKindOfClass:[NSDictionary class]]) {
            if ([error.localizedDescription rangeOfString:@"401"].location != NSNotFound) { [self_ stop]; return; }
            [self_ performSelector:@selector(tick) withObject:nil afterDelay:2.5];
            return;
        }
        id okValue = json[@"ok"];
        if (okValue && [okValue isKindOfClass:[NSNumber class]] && ![okValue boolValue]) { [self_ stop]; return; }
        NSInteger next = [json[@"cursor"] integerValue];
        if (next > 0) { self_.cursor = next; }
        NSArray *events = [json[@"events"] isKindOfClass:[NSArray class]] ? json[@"events"] : @[];
        NSMutableArray *acks = [NSMutableArray array];
        NSMutableSet *refreshes = [NSMutableSet set];
        for (id raw in events) {
            if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
            NSDictionary *event = raw;
            NSString *type = STR(event[@"type"]);
            if ([type isEqualToString:@"message"]) {
                NSDictionary *message = event[@"message"];
                if ([[LGChatStore shared] ingest:message]) {
                    NSString *mid = STR(message[@"id"]);
                    if (mid.length && ![mid hasPrefix:@"local-"]) { [acks addObject:mid]; }
                }
            } else if ([type isEqualToString:@"refresh"]) {
                NSString *what = STR(event[@"what"]);
                if (what.length) { [refreshes addObject:what]; }
            } else if ([type isEqualToString:@"snapshot"]) {
                [refreshes addObject:@"moments"];
            }
        }
        if (acks.count) {
            [LGAPI post:@"/ack" body:@{@"ids": acks} completion:^(NSDictionary *json, NSError *error) { }];
        }
        for (NSString *what in refreshes) {
            if ([what isEqualToString:@"friends"] || [what isEqualToString:@"friendReqs"] ||
                [what isEqualToString:@"groups"] || [what isEqualToString:@"conversations"]) {
                [[LGChatStore shared] refreshMeta];
            }
        }
        double delay = events.count ? 0.12 : 1.2;
        [self_ performSelector:@selector(tick) withObject:nil afterDelay:delay];
    }];
}

@end

#pragma mark - 聊天列表

@interface ChatListViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UISegmentedControl *segment;
@property (nonatomic, copy) void (^onUnread)(NSInteger unread);
@property (nonatomic, strong) NSArray *convList;
@property (nonatomic, strong) NSArray *contactList;
@property (nonatomic, strong) NSArray *pendingList;
@property (nonatomic, copy) NSString *keyword;
- (void)reloadAll;
@end

@implementation ChatListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    [self.view addSubview:LBL(CGRectMake(24, 58, 200, 32), @"聊天", 26, UIFontWeightBold, M3OnSurface())];

    UIButton *addFriend = BTN(CGRectMake(w - 96, 58, 38, 34), @"", self, @selector(addFriendTapped));
    [addFriend setImage:[UIImage systemImageNamed:@"person.badge.plus"] forState:UIControlStateNormal];
    addFriend.tintColor = M3Primary();
    [self.view addSubview:addFriend];

    UIButton *newGroup = BTN(CGRectMake(w - 54, 58, 38, 34), @"", self, @selector(newGroupTapped));
    [newGroup setImage:[UIImage systemImageNamed:@"person.3.fill"] forState:UIControlStateNormal];
    newGroup.tintColor = M3Primary();
    [self.view addSubview:newGroup];

    self.searchField = FIELD(CGRectMake(20, 100, w - 40, 42), @"搜索会话或联系人", NO);
    self.searchField.delegate = self;
    self.searchField.returnKeyType = UIReturnKeyDone;
    [self.view addSubview:self.searchField];

    self.segment = [[UISegmentedControl alloc] initWithItems:@[@"会话", @"联系人"]];
    self.segment.frame = CGRectMake(20, 154, w - 40, 34);
    self.segment.selectedSegmentIndex = 0;
    self.segment.tintColor = M3Primary();
    [self.segment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.segment];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 72;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.view addSubview:self.table];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadAll)
                                                 name:@"LGChatDidChange" object:nil];
    [self reloadAll];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 198, w, self.view.bounds.size.height - 198 - 110);
    self.searchField.frame = CGRectMake(20, 100, w - 40, 42);
    self.segment.frame = CGRectMake(20, 154, w - 40, 34);
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadAll];
}

- (void)reloadAll {
    LGChatStore *store = [LGChatStore shared];
    [store refreshMeta];
    self.convList = [store sortedConversations];
    NSMutableArray *contacts = [store.people.allValues mutableCopy];
    [contacts sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [STR(a[@"name"]) localizedCompare:STR(b[@"name"])];
    }];
    self.contactList = contacts;
    self.pendingList = store.requests ?: @[];
    [self.table reloadData];
    if (self.onUnread) { self.onUnread([store totalUnread]); }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)segmentChanged {
    [self.table reloadData];
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    NSString *next = [textField.text stringByReplacingCharactersInRange:range withString:string];
    self.keyword = [next stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self.table reloadData];
    return YES;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

- (BOOL)textFieldShouldClear:(UITextField *)textField {
    self.keyword = @"";
    [self.table reloadData];
    return YES;
}

- (NSArray *)filteredConversations {
    NSString *keyword = self.keyword.length ? self.keyword : nil;
    if (!keyword) { return self.convList; }
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *conv in self.convList) {
        NSString *name = [[LGChatStore shared] nameForConv:conv];
        NSString *preview = STR(conv[@"lastText"]);
        if ([name rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [preview rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [list addObject:conv];
        }
    }
    return list;
}

- (NSArray *)filteredContacts {
    NSString *keyword = self.keyword.length ? self.keyword : nil;
    if (!keyword) { return self.contactList; }
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *user in self.contactList) {
        NSString *name = STR(user[@"name"]);
        NSString *uid = STR(user[@"id"]);
        if ([name rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [uid rangeOfString:keyword].location != NSNotFound) {
            [list addObject:user];
        }
    }
    return list;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (self.segment.selectedSegmentIndex == 0) { return 1; }
    return self.pendingList.count ? 2 : 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex == 0) { return [self filteredConversations].count; }
    if (self.pendingList.count && section == 0) { return self.pendingList.count; }
    return [self filteredContacts].count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex == 1 && self.pendingList.count && section == 0) { return 34; }
    return 0.1;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex == 1 && self.pendingList.count && section == 0) {
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 34)];
        [header addSubview:LBL(CGRectMake(24, 6, 200, 22), @"新的朋友", 12, UIFontWeightSemibold, M3Variant())];
        return header;
    }
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"chatrow"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"chatrow"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        UIView *selected = [[UIView alloc] initWithFrame:CGRectZero];
        selected.backgroundColor = M3High();
        cell.selectedBackgroundView = selected;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(20, 12, 44, 44)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 12;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    UILabel *initial = LBL(avatar.bounds, @"", 18, UIFontWeightSemibold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:initial];

    CGFloat w = self.view.bounds.size.width;

    if (self.segment.selectedSegmentIndex == 1 && self.pendingList.count && indexPath.section == 0) {
        NSDictionary *request = self.pendingList[indexPath.row];
        NSDictionary *user = [request[@"user"] isKindOfClass:[NSDictionary class]] ? request[@"user"] : @{};
        NSString *name = STR(user[@"name"]);
        initial.text = name.length ? [name substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(user[@"avatar"]);
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        UILabel *nameLabel = LBL(CGRectMake(76, 15, w - 200, 22), name.length ? name : @"新朋友", 15, UIFontWeightSemibold, M3OnSurface());
        [cell.contentView addSubview:nameLabel];
        UILabel *msgLabel = LBL(CGRectMake(76, 37, w - 200, 20), STR(request[@"msg"]).length ? STR(request[@"msg"]) : @"请求添加你为好友", 12, UIFontWeightRegular, M3Variant());
        [cell.contentView addSubview:msgLabel];

        UIButton *accept = FILLED(CGRectMake(w - 108, 19, 44, 32), @"接受", self, @selector(acceptTapped:));
        accept.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        accept.backgroundColor = M3PrimaryContainer();
        [cell.contentView addSubview:accept];
        UIButton *reject = BTN(CGRectMake(w - 58, 19, 44, 32), @"拒绝", self, @selector(rejectTapped:));
        [cell.contentView addSubview:reject];
        accept.tag = indexPath.row;
        reject.tag = indexPath.row;
        return cell;
    }

    BOOL contactsMode = (self.segment.selectedSegmentIndex == 1);
    NSDictionary *item = contactsMode ? [self filteredContacts][indexPath.row] : [self filteredConversations][indexPath.row];
    if (contactsMode) {
        NSString *name = STR(item[@"name"]);
        initial.text = name.length ? [name substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(item[@"avatar"]);
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        [cell.contentView addSubview:LBL(CGRectMake(76, 17, w - 100, 22), name, 15, UIFontWeightSemibold, M3OnSurface())];
        [cell.contentView addSubview:LBL(CGRectMake(76, 39, w - 100, 20),
                                         [NSString stringWithFormat:@"UID %@", STR(item[@"id"])], 12, UIFontWeightRegular, M3Variant())];
        return cell;
    }

    LGChatStore *store = [LGChatStore shared];
    NSString *name = [store nameForConv:item];
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *avatarURL = [store avatarForConv:item];
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (image) { avatar.image = image; initial.text = @""; }
        }];
    }
    NSString *type = STR(item[@"type"]);
    if ([type isEqualToString:@"g"]) {
        initial.text = @"群";
        initial.textColor = M3Primary();
    }
    [cell.contentView addSubview:LBL(CGRectMake(76, 16, w - 150, 22), name, 15, UIFontWeightSemibold, M3OnSurface())];
    [cell.contentView addSubview:LBL(CGRectMake(76, 38, w - 150, 20), STR(item[@"lastText"]), 12, UIFontWeightRegular, M3Variant())];

    NSString *time = LGTimeText([item[@"lastTs"] doubleValue]);
    UILabel *timeLabel = LBL(CGRectMake(w - 74, 16, 58, 18), time, 11, UIFontWeightRegular, M3Variant());
    timeLabel.textAlignment = NSTextAlignmentRight;
    [cell.contentView addSubview:timeLabel];

    NSInteger unread = [item[@"unread"] integerValue];
    if (unread > 0) {
        UILabel *badge = LBL(CGRectMake(w - 44, 38, 22, 22), unread > 99 ? @"99+" : [NSString stringWithFormat:@"%ld", (long)unread],
                             11, UIFontWeightSemibold, [UIColor whiteColor]);
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.4 alpha:1.0];
        badge.layer.cornerRadius = 11;
        badge.clipsToBounds = YES;
        if (unread > 9) { badge.frame = CGRectMake(w - 52, 38, 30, 22); }
        [cell.contentView addSubview:badge];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.segment.selectedSegmentIndex == 1 && self.pendingList.count && indexPath.section == 0) { return; }
    if (self.segment.selectedSegmentIndex == 1) {
        NSDictionary *user = [self filteredContacts][indexPath.row];
        ChatViewController *chat = [[ChatViewController alloc] initWithKey:[NSString stringWithFormat:@"u:%@", STR(user[@"id"])]];
        [self.navigationController pushViewController:chat animated:YES];
        return;
    }
    NSDictionary *conv = [self filteredConversations][indexPath.row];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:STR(conv[@"key"])];
    [self.navigationController pushViewController:chat animated:YES];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.segment.selectedSegmentIndex != 0) { return nil; }
    NSDictionary *conv = [self filteredConversations][indexPath.row];
    NSString *key = STR(conv[@"key"]);
    UIContextualAction *action = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive
                                                                         title:@"删除会话"
                                                                       handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        [[LGChatStore shared].conversations removeObjectForKey:key];
        [[LGChatStore shared] save];
        [self reloadAll];
        done(YES);
    }];
    return [UISwipeActionsConfiguration configurationWithActions:@[action]];
}

- (void)acceptTapped:(UIButton *)sender {
    NSDictionary *request = self.pendingList[sender.tag];
    NSString *from = STR(request[@"from"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_accept" body:@{@"from": @([from integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf reloadAll]; });
    }];
}

- (void)rejectTapped:(UIButton *)sender {
    NSDictionary *request = self.pendingList[sender.tag];
    NSString *from = STR(request[@"from"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_reject" body:@{@"from": @([from integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf reloadAll]; });
    }];
}

- (void)addFriendTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"添加好友"
                                                                  message:@"输入对方的 UID"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"例如 42"; field.keyboardType = UIKeyboardTypeNumberPad; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"验证消息（可留空）"; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *uid = alert.textFields.firstObject.text;
        NSString *msg = alert.textFields.lastObject.text ?: @"";
        if (!uid.length) { return; }
        [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": msg} completion:^(NSDictionary *json, NSError *error) {
            NSString *text = error ? @"网络错误" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送");
            UIAlertController *tip = [UIAlertController alertControllerWithTitle:nil message:text preferredStyle:UIAlertControllerStyleAlert];
            [tip addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            [weakSelf presentViewController:tip animated:YES completion:nil];
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)newGroupTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新建群聊" message:@"给群取个名字" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"群名称"; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"下一步" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *name = alert.textFields.firstObject.text ?: @"群聊";
        PickFriendsViewController *pick = [[PickFriendsViewController alloc] init];
        pick.groupName = name;
        pick.modalPresentationStyle = UIModalPresentationPageSheet;
        [weakSelf presentViewController:pick animated:YES completion:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

#pragma mark - 选好友建群

@interface PickFriendsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *groupName;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableSet *selected;
@end

@implementation PickFriendsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.selected = [NSMutableSet set];
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(24, 22, w - 140, 28), @"选择群成员", 22, UIFontWeightBold, M3OnSurface())];
    UIButton *done = FILLED(CGRectMake(w - 96, 20, 76, 34), @"创建", self, @selector(createTapped));
    done.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:done];
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 62, w, self.view.bounds.size.height - 100) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 60;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [LGChatStore shared].people.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pick"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"pick"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSDictionary *user = [LGChatStore shared].people.allValues[indexPath.row];
    NSString *name = STR(user[@"name"]);
    NSString *uid = STR(user[@"id"]);
    cell.textLabel.text = [NSString stringWithFormat:@"%@  ·  UID %@", name.length ? name : @"未命名", uid];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.imageView.image = nil;
    cell.accessoryType = [self.selected containsObject:uid] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    cell.tintColor = M3Primary();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *user = [LGChatStore shared].people.allValues[indexPath.row];
    NSString *uid = STR(user[@"id"]);
    if ([self.selected containsObject:uid]) { [self.selected removeObject:uid]; }
    else { [self.selected addObject:uid]; }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)createTapped {
    if (!self.selected.count) { return; }
    NSMutableArray *members = [NSMutableArray array];
    for (NSString *uid in self.selected) { [members addObject:@([uid integerValue])]; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_create" body:@{@"name": self.groupName ?: @"群聊", @"members": members}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            [[LGChatStore shared] refreshMeta];
            [self_ dismissViewControllerAnimated:YES completion:^{
                NSString *gid = STR(json[@"gid"] ?: json[@"id"]);
                if (gid.length) {
                    [[LGChatStore shared] convForKey:[NSString stringWithFormat:@"g:%@", gid] create:YES];
                    [[LGChatStore shared] save];
                    NSNotification *note = [NSNotification notificationWithName:@"LGChatOpenGroup" object:gid];
                    [[NSNotificationCenter defaultCenter] postNotification:note];
                }
            }];
        });
    }];
}

@end

#pragma mark - 聊天页单元

@interface ChatCell : UITableViewCell
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *textLabel2;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UIImageView *mediaView;
@property (nonatomic, strong) UILabel *avatarInitial;
@property (nonatomic, strong) UILabel *recallLabel;
@end

@implementation ChatCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (!self) { return nil; }
    self.backgroundColor = [UIColor clearColor];
    self.selectionStyle = UITableViewCellSelectionStyleNone;

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.avatarView.backgroundColor = M3High();
    self.avatarView.layer.cornerRadius = 16;
    self.avatarView.layer.cornerCurve = kCACornerCurveContinuous;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    [self.contentView addSubview:self.avatarView];

    self.avatarInitial = LBL(CGRectZero, @"", 14, UIFontWeightSemibold, M3Primary());
    self.avatarInitial.textAlignment = NSTextAlignmentCenter;
    [self.avatarView addSubview:self.avatarInitial];

    self.nameLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, M3Variant());
    [self.contentView addSubview:self.nameLabel];

    self.bubble = [[UIView alloc] initWithFrame:CGRectZero];
    self.bubble.layer.cornerRadius = 16;
    self.bubble.layer.cornerCurve = kCACornerCurveContinuous;
    [self.contentView addSubview:self.bubble];

    self.textLabel2 = LBL(CGRectZero, @"", 15, UIFontWeightRegular, M3OnSurface());
    self.textLabel2.numberOfLines = 0;
    [self.bubble addSubview:self.textLabel2];

    self.mediaView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.mediaView.contentMode = UIViewContentModeScaleAspectFill;
    self.mediaView.clipsToBounds = YES;
    self.mediaView.layer.cornerRadius = 14;
    self.mediaView.layer.cornerCurve = kCACornerCurveContinuous;
    [self.bubble addSubview:self.mediaView];

    self.metaLabel = LBL(CGRectZero, @"", 10.5, UIFontWeightRegular, M3Variant());
    [self.contentView addSubview:self.metaLabel];

    self.recallLabel = LBL(CGRectZero, @"", 11, UIFontWeightRegular, M3Variant());
    self.recallLabel.textAlignment = NSTextAlignmentCenter;
    self.recallLabel.hidden = YES;
    [self.contentView addSubview:self.recallLabel];
    return self;
}

@end

#pragma mark - 聊天页

@interface ChatViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, copy) NSString *convKey;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIButton *stickerButton;
@property (nonatomic, strong) NSArray *messages;
- (instancetype)initWithKey:(NSString *)key;
@end

@implementation ChatViewController

- (instancetype)initWithKey:(NSString *)key {
    self = [super init];
    if (self) { _convKey = [key copy]; }
    return self;
}

- (NSMutableDictionary *)conv {
    return [[LGChatStore shared] convForKey:self.convKey create:YES];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 100)];
    [self.view addSubview:header];

    UIButton *back = BTN(CGRectMake(10, 52, 40, 40), @"", self, @selector(backTapped));
    [back setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    back.tintColor = M3Primary();
    [header addSubview:back];

    NSDictionary *conv = [self conv];
    NSString *title = [[LGChatStore shared] nameForConv:conv];
    UILabel *nameLabel = LBL(CGRectMake(54, 54, w - 130, 24), title, 17, UIFontWeightSemibold, M3OnSurface());
    [header addSubview:nameLabel];
    NSString *subtitle = @"";
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) {
        NSDictionary *group = [LGChatStore shared].groups[STR(conv[@"gid"])];
        subtitle = [NSString stringWithFormat:@"%@ 人群聊", STR(group[@"member_count"] ?: group[@"members"])];
    }
    self.title = title;
    [header addSubview:LBL(CGRectMake(54, 78, w - 130, 18), subtitle, 11, UIFontWeightRegular, M3Variant())];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.table];

    UIView *composer = [[UIView alloc] initWithFrame:CGRectZero];
    composer.tag = 900;
    composer.backgroundColor = M3Container();
    composer.layer.cornerRadius = 24;
    composer.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:composer];

    self.stickerButton = BTN(CGRectMake(6, 6, 36, 36), @"", self, @selector(stickerTapped));
    [self.stickerButton setImage:[UIImage systemImageNamed:@"face.smiling.fill"] forState:UIControlStateNormal];
    self.stickerButton.tintColor = M3Primary();
    [composer addSubview:self.stickerButton];

    self.input = FIELD(CGRectMake(46, 6, w - 46 - 76, 36), @"发消息…", NO);
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeySend;
    self.input.backgroundColor = [UIColor clearColor];
    [composer addSubview:self.input];

    self.sendButton = FILLED(CGRectMake(w - 72, 6, 60, 36), @"发送", self, @selector(sendTapped));
    self.sendButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [composer addSubview:self.sendButton];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(storeChanged)
                                                 name:@"LGChatDidChange" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
    [self reloadMessages];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [LGChatStore shared].activeKey = self.convKey;
    [[LGChatStore shared] markRead:self.convKey];
    [self reloadMessages];
    [self scrollToBottomAnimated:NO];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if ([[LGChatStore shared].activeKey isEqualToString:self.convKey]) {
        [LGChatStore shared].activeKey = nil;
    }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat bottom = self.view.safeAreaInsets.bottom;
    UIView *composer = [self.view viewWithTag:900];
    composer.frame = CGRectMake(12, h - 60 - bottom, w - 24, 48);
    self.stickerButton.frame = CGRectMake(6, 6, 36, 36);
    self.input.frame = CGRectMake(46, 6, w - 24 - 46 - 72, 36);
    self.sendButton.frame = CGRectMake(w - 24 - 66, 6, 60, 36);
    self.table.frame = CGRectMake(0, 100, w, h - 100 - 68 - bottom);
}

- (void)keyboardWillChange:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat overlap = MAX(0, self.view.bounds.size.height - CGRectGetMinY(frame));
    UIView *composer = [self.view viewWithTag:900];
    composer.transform = CGAffineTransformMakeTranslation(0, -overlap + self.view.safeAreaInsets.bottom);
    self.table.transform = CGAffineTransformMakeTranslation(0, -overlap + self.view.safeAreaInsets.bottom);
}

- (void)keyboardWillHide:(NSNotification *)note {
    UIView *composer = [self.view viewWithTag:900];
    composer.transform = CGAffineTransformIdentity;
    self.table.transform = CGAffineTransformIdentity;
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)reloadMessages {
    NSMutableDictionary *conv = [self conv];
    self.messages = conv[@"messages"] ?: @[];
    [self.table reloadData];
}

- (void)storeChanged {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self reloadMessages];
        if ([LGChatStore shared].activeKey.length) { [[LGChatStore shared] markRead:self.convKey]; }
        [self scrollToBottomAnimated:YES];
    });
}

- (void)scrollToBottomAnimated:(BOOL)animated {
    if (!self.messages.count) { return; }
    NSIndexPath *last = [NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0];
    [self.table scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:animated];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    return YES;
}

- (void)sendTapped {
    NSString *text = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { return; }
    self.input.text = @"";
    [self sendContent:text type:@"text" extra:@{}];
}

- (void)stickerTapped {
    StickerPanel *panel = [[StickerPanel alloc] init];
    panel.modalPresentationStyle = UIModalPresentationPageSheet;
    __weak typeof(self) weakSelf = self;
    panel.onPick = ^(NSDictionary *sticker) {
        [weakSelf dismissViewControllerAnimated:YES completion:^{
            NSString *sid = STR(sticker[@"sid"] ?: sticker[@"id"]);
            NSString *url = STR(sticker[@"url"]);
            NSMutableDictionary *extra = [NSMutableDictionary dictionary];
            if (sid.length) { extra[@"sticker_sid"] = sid; }
            if (url.length) { extra[@"sticker_url"] = url; }
            [weakSelf sendContent:@"" type:@"sticker" extra:extra];
        }];
    };
    [self presentViewController:panel animated:YES completion:nil];
}

- (void)sendContent:(NSString *)content type:(NSString *)type extra:(NSDictionary *)extra {
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = type;
    body[@"content"] = content ?: @"";
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    [body addEntriesFromDictionary:extra];

    NSMutableDictionary *local = [body mutableCopy];
    local[@"id"] = [NSString stringWithFormat:@"local-%@", [[NSUUID UUID] UUIDString]];
    local[@"from"] = @([LGMeId() integerValue]);
    local[@"to"] = conv[@"peer"] ?: @0;
    local[@"gid"] = conv[@"gid"] ?: @0;
    local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
    local[@"pending"] = @YES;
    [(NSMutableArray *)conv[@"messages"] addObject:local];
    conv[@"lastTs"] = local[@"ts"];
    conv[@"lastText"] = LGPreviewText(local);
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];

    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSMutableDictionary *conv2 = [self_ conv];
            NSString *localId = local[@"id"];
            for (NSMutableDictionary *message in conv2[@"messages"]) {
                if (![STR(message[@"id"]) isEqualToString:localId]) { continue; }
                if (error || [json[@"ok"] isEqual:@NO]) {
                    message[@"pending"] = @NO;
                    message[@"failed"] = @YES;
                    NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                    message[@"metatext"] = reason.length ? reason : @"发送失败";
                } else {
                    message[@"pending"] = @NO;
                    NSString *sid = STR(json[@"id"]);
                    if (sid.length) { message[@"id"] = sid; }
                }
                break;
            }
            [[LGChatStore shared] save];
            [self_ reloadMessages];
            [self_ scrollToBottomAnimated:YES];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.messages.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *message = self.messages[indexPath.row];
    return [ChatViewController heightForMessage:message width:tableView.bounds.size.width group:[self isGroup]];
}

+ (CGFloat)heightForMessage:(NSDictionary *)message width:(CGFloat)width group:(BOOL)group {
    NSString *type = STR(message[@"type"]);
    CGFloat top = group ? 30 : 22;
    if ([message[@"recalled"] boolValue]) { return 34; }
    if ([type isEqualToString:@"sticker"]) { return 118; }
    if ([type isEqualToString:@"image"]) { return 168; }
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }
    CGFloat maxWidth = width * 0.68;
    CGRect rect = [text boundingRectWithSize:CGSizeMake(maxWidth - 26, CGFLOAT_MAX)
                                     options:NSStringDrawingUsesLineFragmentOrigin
                                  attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]}
                                     context:nil];
    return MAX(46, top + ceil(rect.size.height) + 20 + 14);
}

- (BOOL)isGroup {
    return [STR([self conv][@"type"]) isEqualToString:@"g"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    ChatCell *cell = [tableView dequeueReusableCellWithIdentifier:@"msg"];
    if (!cell) { cell = [[ChatCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"msg"]; }
    NSDictionary *message = self.messages[indexPath.row];
    NSString *type = STR(message[@"type"]);
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    BOOL grouped = [self isGroup];
    CGFloat width = tableView.bounds.size.width;
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }

    cell.bubble.hidden = NO;
    cell.textLabel2.hidden = NO;
    cell.mediaView.hidden = YES;
    cell.mediaView.image = nil;
    cell.avatarView.hidden = mine;
    cell.nameLabel.hidden = !(grouped && !mine);
    cell.metaLabel.text = LGTimeText([message[@"ts"] doubleValue]);

    cell.recallLabel.hidden = YES;
    if ([message[@"recalled"] boolValue]) {
        cell.bubble.hidden = YES;
        cell.textLabel2.hidden = YES;
        cell.mediaView.hidden = YES;
        cell.nameLabel.hidden = YES;
        cell.avatarView.hidden = YES;
        cell.metaLabel.text = @"";
        cell.recallLabel.hidden = NO;
        cell.recallLabel.text = mine ? @"你撤回了一条消息" : @"对方撤回了一条消息";
        cell.recallLabel.frame = CGRectMake(0, 8, width, 20);
        return cell;
    }

    CGFloat quoteX = grouped && !mine ? 56 : 16;
    if (!mine) {
        cell.avatarView.frame = CGRectMake(16, 24, 32, 32);
        cell.avatarView.hidden = NO;
        NSDictionary *peer = [LGChatStore shared].people[STR(message[@"from"])];
        NSString *peerName = STR(peer[@"name"]);
        cell.avatarInitial.text = peerName.length ? [peerName substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(peer[@"avatar"]);
        cell.avatarView.image = nil;
        if (avatarURL.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { weakCell.avatarView.image = image; weakCell.avatarInitial.text = @""; }
            }];
        }
        cell.nameLabel.frame = CGRectMake(quoteX, 8, width - 80, 16);
        cell.nameLabel.text = peerName.length ? peerName : @"";
    }

    CGFloat bubbleWidth = 0, bubbleHeight = 0;
    if ([type isEqualToString:@"sticker"]) {
        bubbleWidth = 96; bubbleHeight = 96;
    } else if ([type isEqualToString:@"image"]) {
        bubbleWidth = 150; bubbleHeight = 128;
    } else {
        CGFloat maxWidth = width * 0.68;
        CGRect rect = [text boundingRectWithSize:CGSizeMake(maxWidth - 26, CGFLOAT_MAX)
                                         options:NSStringDrawingUsesLineFragmentOrigin
                                      attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]}
                                         context:nil];
        bubbleWidth = MIN(maxWidth, MAX(44, ceil(rect.size.width) + 26));
        bubbleHeight = ceil(rect.size.height) + 20;
    }

    CGFloat top = cell.nameLabel.hidden ? 22 : 26;
    CGFloat x = mine ? (width - 16 - bubbleWidth) : (grouped ? 56 : 56);
    cell.bubble.frame = CGRectMake(x, top, bubbleWidth, bubbleHeight);
    cell.bubble.backgroundColor = mine ? M3PrimaryContainer() : M3High();

    if ([type isEqualToString:@"sticker"] || [type isEqualToString:@"image"]) {
        cell.textLabel2.hidden = YES;
        cell.mediaView.hidden = NO;
        cell.mediaView.frame = CGRectMake(2, 2, bubbleWidth - 4, bubbleHeight - 4);
        NSString *raw = [type isEqualToString:@"sticker"] ? STR(message[@"sticker_url"]) : STR(message[@"image"]);
        NSString *url = AbsoluteURL(raw);
        if (url.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:url completion:^(UIImage *image) {
                if (image) { weakCell.mediaView.image = image; }
            }];
        }
    } else {
        cell.textLabel2.hidden = NO;
        cell.textLabel2.text = text;
        cell.textLabel2.frame = CGRectMake(13, 10, bubbleWidth - 26, bubbleHeight - 20);
    }

    NSString *meta = LGTimeText([message[@"ts"] doubleValue]);
    if ([STR(message[@"pinned_local"]) isEqualToString:@"1"]) { meta = @"刚刚"; }
    if ([message[@"pending"] boolValue]) { meta = @"发送中…"; }
    if ([message[@"failed"] boolValue]) { meta = STR(message[@"metatext"]).length ? STR(message[@"metatext"]) : @"发送失败"; }
    CGFloat metaWidth = 150;
    cell.metaLabel.text = meta;
    cell.metaLabel.textAlignment = mine ? NSTextAlignmentRight : NSTextAlignmentLeft;
    cell.metaLabel.frame = CGRectMake(mine ? (width - 16 - metaWidth) : x, top + bubbleHeight + 3, metaWidth, 12);
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *message = self.messages[indexPath.row];
    if ([STR(message[@"type"]) isEqualToString:@"image"] || [STR(message[@"type"]) isEqualToString:@"sticker"]) {
        NSString *url = AbsoluteURL([STR(message[@"type"]) isEqualToString:@"image"] ? STR(message[@"image"]) : STR(message[@"sticker_url"]));
        if (!url.length) { return; }
        UIViewController *viewer = [[UIViewController alloc] init];
        viewer.view.backgroundColor = [UIColor blackColor];
        UIImageView *image = [[UIImageView alloc] initWithFrame:viewer.view.bounds];
        image.contentMode = UIViewContentModeScaleAspectFit;
        image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [viewer.view addSubview:image];
        [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissViewer)];
        [viewer.view addGestureRecognizer:tap];
        viewer.modalPresentationStyle = UIModalPresentationFullScreen;
        [self presentViewController:viewer animated:YES completion:nil];
    }
}

- (void)dismissViewer {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

