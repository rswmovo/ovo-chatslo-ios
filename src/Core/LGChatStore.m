#import "LGUmbrella.h"

/* 文件级辅助函数（原在类体内） */
dispatch_queue_t LGSaveQueue(void) {
    static dispatch_queue_t queue = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("ovo.chat.save", DISPATCH_QUEUE_SERIAL);
        dispatch_set_target_queue(queue, dispatch_get_global_queue(QOS_CLASS_UTILITY, 0));
    });
    return queue;
}

NSString *LGCommentAvatarURL(NSString *uid) {
    if (!uid.length) { return @""; }
    NSDictionary *person = [[LGChatStore shared].people objectForKey:uid];
    return AbsoluteURL(STR(person[@"avatar"]));
}

void LGChatResetAll(void) { [[LGChatStore shared] resetAll]; }

#pragma mark - 聊天数据

NSString *LGMeId(void) {
    return STR([LGSession user][@"id"]);
}

NSString *LGConvKeyForMessage(NSDictionary *m) {
    NSInteger gid = [m[@"gid"] integerValue];
    if (gid > 0) { return [NSString stringWithFormat:@"g:%ld", (long)gid]; }
    NSInteger from = [m[@"from"] integerValue];
    NSInteger to = [m[@"to"] integerValue];
    NSInteger me = [LGMeId() integerValue];
    NSInteger peer = (from == me) ? to : from;
    return [NSString stringWithFormat:@"u:%ld", (long)peer];
}

NSString *LGPreviewText(NSDictionary *m) {
    if ([m[@"recalled"] boolValue]) { return @"[消息已撤回]"; }
    NSString *type = STR(m[@"type"]);
    if ([type isEqualToString:@"image"]) { return @"[图片]"; }
    if ([type isEqualToString:@"video"]) { return @"[视频]"; }
    if ([type isEqualToString:@"audio"]) {
        NSDictionary *audio = [m[@"audio"] isKindOfClass:[NSDictionary class]] ? m[@"audio"] : nil;
        double duration = [audio[@"duration"] doubleValue];
        return duration > 0 ? [NSString stringWithFormat:@"[语音] %d″", (int)round(duration)] : @"[语音]";
    }
    if ([type isEqualToString:@"sticker"]) { return @"[表情]"; }
    if ([type isEqualToString:@"card"]) {
        NSDictionary *card = [m[@"card"] isKindOfClass:[NSDictionary class]] ? m[@"card"] : nil;
        NSString *name = STR(card[@"name"]);
        return name.length ? [NSString stringWithFormat:@"[名片] %@", name] : @"[名片]";
    }
    if ([type isEqualToString:@"video_share"]) { return @"[视频分享]"; }
    NSString *content = STR(m[@"content"]);
    return content.length ? content : @"[消息]";
}

NSString *LGTimeText(NSTimeInterval ts) {
    if (ts <= 0) { return @""; }
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:ts];
    NSCalendar *cal = [NSCalendar currentCalendar];
    NSDateFormatter *fmt = [[NSDateFormatter alloc] init];
    if ([cal isDateInToday:date]) {
        fmt.dateFormat = @"HH:mm";
    } else if ([cal isDateInYesterday:date]) {
        return @"昨天";
    } else {
        NSDateComponents *gap = [cal components:NSCalendarUnitDay
                                      fromDate:[cal startOfDayForDate:date]
                                        toDate:[cal startOfDayForDate:[NSDate date]]
                                       options:0];
        NSInteger days = gap.day;
        if (days < 7) {
            NSArray *week = @[@"周日", @"周一", @"周二", @"周三", @"周四", @"周五", @"周六"];
            return week[([cal component:NSCalendarUnitWeekday fromDate:date] - 1) % 7];
        }
        fmt.dateFormat = @"MM-dd";
    }
    return [fmt stringFromDate:date];
}

/* 新消息本地通知：带「回复」输入框 */
void LGNotifyIncoming(NSString *convKey, NSString *title, NSString *body) {
    if (!convKey.length) { return; }
    UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
    content.title = title.length ? title : @"新消息";
    content.body = body ?: @"";
    content.sound = [UNNotificationSound defaultSound];
    content.categoryIdentifier = @"OVO_MSG";
    content.userInfo = @{@"convKey": convKey};
    UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:0.8 repeats:NO];
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:convKey content:content trigger:trigger];
    [[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:request withCompletionHandler:nil];
}


/* 引用索引：服务端会把引用正文剥掉，只留 id，所以本地按 id 记一份，重进也能补回来 */

NSMutableDictionary *LGQuoteIndexTable(void) {
    if (LGQuoteIndexCache) { return LGQuoteIndexCache; }
    NSDictionary *saved = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"lg.quote.idx"];
    LGQuoteIndexCache = saved ? [saved mutableCopy] : [NSMutableDictionary dictionary];
    return LGQuoteIndexCache;
}

void LGQuoteIndexRemember(NSDictionary *msg) {
    if (![msg isKindOfClass:[NSDictionary class]]) { return; }
    NSString *mid = STR(msg[@"id"]);
    if (!mid.length || [mid hasPrefix:@"more"]) { return; }
    NSString *text = LGPreviewText(msg);
    NSString *name = STR(msg[@"from_name"]);
    if (!name.length) {
        NSString *from = STR(msg[@"from"]);
        if (from.length) { name = STR([LGChatStore shared].people[from][@"name"]); }
        if (!name.length && [from isEqualToString:STR(LGMeId())]) { name = @"我"; }
    }
    if (!text.length) { return; }
    NSMutableDictionary *table = LGQuoteIndexTable();
    NSDictionary *old = [table[mid] isKindOfClass:[NSDictionary class]] ? table[mid] : nil;
    if (old && [STR(old[@"text"]) isEqualToString:text] && [STR(old[@"name"]) isEqualToString:(name ?: @"")]) { return; }
    table[mid] = @{@"name": name ?: @"", @"text": text};
    if (table.count > 800) {
        NSArray *keys = [table allKeys];
        for (NSUInteger i = 0; i + 600 < keys.count; i++) { [table removeObjectForKey:keys[i]]; }
    }
    /* 别在滚动/重载时同步写几百条，攒一下后台写 */
    static BOOL scheduled = NO;
    if (scheduled) { return; }
    scheduled = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        scheduled = NO;
        NSDictionary *snapshot = [LGQuoteIndexTable() copy];
        [[NSUserDefaults standardUserDefaults] setObject:snapshot forKey:@"lg.quote.idx"];
    });
}

NSDictionary *LGQuoteIndexLookup(NSString *mid) {
    if (!mid.length) { return nil; }
    id hit = LGQuoteIndexTable()[mid];
    return [hit isKindOfClass:[NSDictionary class]] ? hit : nil;
}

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
    /* 先恢复好友与群资料：头像、名字、简介不用等接口 */
    NSData *meta = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.chat.meta"];
    if (meta.length) {
        id box = [NSJSONSerialization JSONObjectWithData:meta options:0 error:nil];
        if ([box isKindOfClass:[NSDictionary class]]) {
            NSDictionary *people = [box[@"people"] isKindOfClass:[NSDictionary class]] ? box[@"people"] : nil;
            if (people) { [self.people addEntriesFromDictionary:people]; }
            NSDictionary *groups = [box[@"groups"] isKindOfClass:[NSDictionary class]] ? box[@"groups"] : nil;
            if (groups) { [self.groups addEntriesFromDictionary:groups]; }
        }
    }
    NSData *data = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.chat.convs"];
    if (!data) { return; }
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![json isKindOfClass:[NSDictionary class]]) { return; }
    for (NSString *key in json) {
        NSDictionary *raw = json[key];
        if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
        NSMutableDictionary *conv = [raw mutableCopy];
        NSArray *messages = [raw[@"messages"] isKindOfClass:[NSArray class]] ? raw[@"messages"] : @[];
        NSMutableArray *fixed = [NSMutableArray array];
        for (NSDictionary *message in messages) {
            NSMutableDictionary *copy = [message mutableCopy];
            double age = [[NSDate date] timeIntervalSince1970] - [copy[@"ts"] doubleValue];
            if ([copy[@"pending"] boolValue] && age > 90) {
                copy[@"pending"] = @NO;
                if ([copy[@"uploading"] boolValue]) {
                    copy[@"uploading"] = @NO;
                    copy[@"failed"] = @YES;
                    copy[@"metatext"] = @"发送超时";
                }
            }
            [fixed addObject:copy];
        }
        conv[@"messages"] = fixed;
        self.conversations[key] = conv;
    }
}

- (void)resetAll {
    [self.conversations removeAllObjects];
    [self.people removeAllObjects];
    [self.groups removeAllObjects];
    self.requests = @[];
    self.activeKey = nil;
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.chat.convs"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

/* 写盘一律丢到后台串行队列：群消息一多，主线程序列化几十万字符会直接卡住 */

- (void)save {
    if (self.savePending) { return; }
    self.savePending = YES;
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
    NSDictionary *metaSnapshot = @{@"people": [self.people copy] ?: @{}, @"groups": [self.groups copy] ?: @{}};
    __weak typeof(self) weakSelf = self;
    dispatch_async(LGSaveQueue(), ^{
        NSData *data = [NSJSONSerialization dataWithJSONObject:snapshot options:0 error:nil];
        if (data.length) { [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"lg.chat.convs"]; }
        NSData *metaData = [NSJSONSerialization dataWithJSONObject:metaSnapshot options:0 error:nil];
        if (metaData.length) { [[NSUserDefaults standardUserDefaults] setObject:metaData forKey:@"lg.chat.meta"]; }
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (self_) { self_.savePending = NO; }
        });
    });
}

- (void)clearMessagesForKey:(NSString *)key {
    NSMutableDictionary *conv = self.conversations[key];
    if (!conv) { return; }
    /* 从 JSON 反序列化回来的 messages 可能不是可变数组，直接 removeAllObjects 会炸 */
    id rawMessages = conv[@"messages"];
    if ([rawMessages isKindOfClass:[NSMutableArray class]]) {
        [(NSMutableArray *)rawMessages removeAllObjects];
    } else {
        conv[@"messages"] = [NSMutableArray array];
    }
    conv[@"lastText"] = @"";
    conv[@"lastTs"] = @0;
    conv[@"unread"] = @0;
    conv[@"draft"] = @"";
    [self save];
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
    /* 同一媒体的重复回显（不同 id）直接丢弃 */
    NSString *echoType = STR(message[@"type"]);
    if ([echoType isEqualToString:@"image"] || [echoType isEqualToString:@"video"] ||
        [echoType isEqualToString:@"sticker"]) {
        NSString *echoMedia = [echoType isEqualToString:@"image"] ? LGMediaURLField(message[@"image"])
                            : ([echoType isEqualToString:@"video"] ? LGMediaURLField(message[@"video"])
                            : LGMediaURLField(message[@"sticker_url"]));
        if (echoMedia.length) {
            for (NSDictionary *exists in messages) {
                NSString *existType = STR(exists[@"type"]);
                if (![existType isEqualToString:echoType]) { continue; }
                NSString *existMedia = [existType isEqualToString:@"image"] ? LGMediaURLField(exists[@"image"])
                                     : ([existType isEqualToString:@"video"] ? LGMediaURLField(exists[@"video"])
                                     : LGMediaURLField(exists[@"sticker_url"]));
                if (existMedia.length && [existMedia isEqualToString:echoMedia]) { return NO; }
            }
        }
    }
    /* 自己发出的消息回显：把本地还在「发送中」的那条原地替换，避免两个气泡 */
    if ([message[@"from"] integerValue] == [LGMeId() integerValue]) {
        NSMutableArray *list = conv[@"messages"];
        for (NSUInteger i = 0; i < list.count; i++) {
            NSDictionary *exists = list[i];
            if (![exists[@"pending"] boolValue] && ![exists[@"uploading"] boolValue]) { continue; }
            if (![STR(exists[@"type"]) isEqualToString:STR(message[@"type"])]) { continue; }
            if (![STR(exists[@"content"]) isEqualToString:STR(message[@"content"])]) { continue; }
            NSMutableDictionary *merged = [message mutableCopy];
            merged[@"pending"] = @NO;
            merged[@"failed"] = @NO;
            merged[@"uploading"] = @NO;
            /* 服务器回显如果丢了引用正文，用本地那份补上 */
            NSDictionary *serverQuote = LGQuoteDict(merged[@"quote"]);
            NSDictionary *localQuote = LGQuoteDict(exists[@"quote"]);
            if (localQuote && (!serverQuote || !STR(serverQuote[@"text"]).length)) {
                merged[@"quote"] = localQuote;
            }
            list[i] = merged;
            conv[@"lastTs"] = @([message[@"ts"] doubleValue] ?: [[NSDate date] timeIntervalSince1970]);
            conv[@"lastText"] = LGPreviewText(merged);
            [self save];
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
            return YES;
        }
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
        NSString *who = STR(copy[@"from_name"]);
        if (!who.length && [key hasPrefix:@"u:"]) {
            NSDictionary *person = self.people[[key substringFromIndex:2]];
            who = STR(person[@"name"]);
        }
        if (!who.length) { who = [key hasPrefix:@"g:"] ? @"群消息" : @"新消息"; }
        LGNotifyIncoming(key, who, LGPreviewText(copy));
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

- (void)applyMessageEvent:(NSDictionary *)event {
    NSString *type = STR(event[@"type"]);
    NSString *mid = STR(event[@"id"]);
    if (!mid.length) { return; }
    BOOL changed = NO;
    for (NSString *key in self.conversations) {
        NSMutableDictionary *conv = self.conversations[key];
        NSMutableArray *list = conv[@"messages"];
        for (NSMutableDictionary *m in list) {
            if (![STR(m[@"id"]) isEqualToString:mid]) { continue; }
            if ([type isEqualToString:@"read"]) {
                if ([event[@"by"] integerValue] != [LGMeId() integerValue]) { m[@"read"] = @YES; }
                if (event[@"count"]) { m[@"read_count"] = event[@"count"]; }
            } else if ([type isEqualToString:@"edit"]) {
                if (event[@"content"]) { m[@"content"] = event[@"content"]; }
                m[@"edited"] = @YES;
            } else if ([type isEqualToString:@"recall"]) {
                m[@"recalled"] = @YES;
            } else if ([type isEqualToString:@"reaction"]) {
                NSMutableArray *rs = [m[@"reactions"] isKindOfClass:[NSArray class]] ? [m[@"reactions"] mutableCopy] : [NSMutableArray array];
                [rs addObject:@{@"from": event[@"from"] ?: @0, @"emoji": event[@"emoji"] ?: @""}];
                m[@"reactions"] = rs;
            }
            changed = YES;
            break;
        }
        if (changed) { break; }
    }
    if (!changed) { return; }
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
    /* 114514 是跨年专用群，只在跨年页半屏里出现，不进普通聊天列表 */
    for (NSInteger i = (NSInteger)list.count - 1; i >= 0; i--) {
        NSString *key = STR(list[i][@"key"]);
        if ([key isEqualToString:@"g:114514"]) { [list removeObjectAtIndex:i]; }
    }
    [list sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        BOOL pa = [a[@"pinned"] boolValue], pb = [b[@"pinned"] boolValue];
        if (pa != pb) { return pa ? NSOrderedAscending : NSOrderedDescending; }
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
        NSString *gid = STR(conv[@"gid"]);
        NSString *avatar = AbsoluteURL(STR(self.groups[gid][@"avatar"]));
        if (!avatar.length) {
            NSDictionary *cached = LGGroupCached([gid integerValue]);
            avatar = AbsoluteURL(STR(cached[@"avatar"]));
        }
        return avatar;
    }
    NSString *peer = STR(conv[@"peer"]);
    return AbsoluteURL(self.people[peer][@"avatar"]);
}

- (void)refreshMeta {
    /* 同一时间只跑一轮；两轮之间至少隔 3 秒，避免自己触发自己 */
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (self.metaRefreshing) { return; }
    if (now - self.metaLastAt < 3.0) { return; }
    self.metaRefreshing = YES;
    self.metaLastAt = now;
    __block NSInteger pending = 4;
    __weak typeof(self) weakSelf = self;
    void (^done)(void) = ^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        pending -= 1;
        if (pending <= 0) { self_.metaRefreshing = NO; }
    };
    void (^notifyIfChanged)(NSString *, NSString *) = ^(NSString *channel, NSString *stamp) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!self_.metaStamps) { self_.metaStamps = [NSMutableDictionary dictionary]; }
        NSString *old = self_.metaStamps[channel];
        if (!old) { self_.metaStamps[channel] = stamp ?: @""; return; }
        if (![old isEqualToString:stamp ?: @""]) {
            self_.metaStamps[channel] = stamp ?: @"";
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        }
    };
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!error) {
            NSArray *friends = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
            NSMutableString *stamp = [NSMutableString string];
            for (NSDictionary *user in friends) {
                NSString *uid = STR(user[@"id"]);
                if (!uid.length) { continue; }
                self_.people[uid] = user;
                [stamp appendFormat:@"%@,%@,%@,%@;", uid, STR(user[@"name"]), STR(user[@"avatar"]), STR(user[@"online"])];
            }
            notifyIfChanged(@"friends", stamp);
        }
        done();
    }];
    [LGAPI get:@"/users" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!error) {
            NSArray *users = [json[@"users"] isKindOfClass:[NSArray class]] ? json[@"users"] : @[];
            for (NSDictionary *user in users) {
                NSString *uid = STR(user[@"id"]);
                if (uid.length) { self_.people[uid] = user; }
            }
        }
        done();
    }];
    [LGAPI get:@"/group_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *groups = [json[@"groups"] isKindOfClass:[NSArray class]] ? json[@"groups"] : @[];
        NSMutableString *stamp = [NSMutableString string];
        for (NSDictionary *group in groups) {
            NSString *gid = STR(group[@"gid"] ?: group[@"id"]);
            if (!gid.length) { continue; }
            self_.groups[gid] = group;
            [stamp appendFormat:@"%@,%@;", gid, STR(group[@"name"])];
            NSString *key = [NSString stringWithFormat:@"g:%@", gid];
            NSMutableDictionary *conv = [self_ convForKey:key create:YES];
            if (!STR(conv[@"lastText"]).length) { conv[@"lastText"] = @"群聊已创建，还没有消息"; }
        }
        [self_ save];
        notifyIfChanged(@"groups", stamp);
        done();
    }];
    [LGAPI get:@"/friend_reqs" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!error) {
            NSArray *list = [json[@"requests"] isKindOfClass:[NSArray class]] ? json[@"requests"] : @[];
            NSMutableString *stamp = [NSMutableString string];
            for (NSDictionary *req in list) {
                [stamp appendFormat:@"%@;", STR(req[@"id"])];
            }
            self_.requests = list;
            notifyIfChanged(@"requests", stamp);
        }
        done();
    }];
}




@end
