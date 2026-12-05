#import "LGChatStore.h"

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
            if (!gid.length) { continue; }
            self_.groups[gid] = group;
            NSString *key = [NSString stringWithFormat:@"g:%@", gid];
            NSMutableDictionary *conv = [self_ convForKey:key create:YES];
            if (!STR(conv[@"lastText"]).length) { conv[@"lastText"] = @"群聊已创建，还没有消息"; }
        }
        [self_ save];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
    [LGAPI get:@"/friend_reqs" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        self_.requests = [json[@"requests"] isKindOfClass:[NSArray class]] ? json[@"requests"] : @[];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
}


static NSString *LGCommentAvatarURL(NSString *uid) {
    if (!uid.length) { return @""; }
    NSDictionary *person = [[LGChatStore shared].people objectForKey:uid];
    return AbsoluteURL(STR(person[@"avatar"]));
}

static void LGChatResetAll(void) { [[LGChatStore shared] resetAll]; }

@end
