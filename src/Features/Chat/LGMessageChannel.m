#import "LGUmbrella.h"

#pragma mark - 消息通道


void LGSeedPreviewData(void) {
    LGChatStore *store = [LGChatStore shared];
    store.people[@"0"] = @{@"id": @"0", @"name": @"预览好友", @"online": @YES, @"signature": @"这是游客模式的预览会话"};
    NSMutableDictionary *conv = [store convForKey:kLGPreviewKey create:YES];
    conv[@"type"] = @"u";
    conv[@"peer"] = @0;
    NSMutableArray *messages = conv[@"messages"];
    if (![messages isKindOfClass:[NSMutableArray class]]) {
        messages = [NSMutableArray array];
        conv[@"messages"] = messages;
    }
    if (!messages.count) {
        double base = [[NSDate date] timeIntervalSince1970] - 3600;
        NSArray *samples = @[
            @{@"mine": @NO, @"text": @"嗨，我是预览好友 👋"},
            @{@"mine": @NO, @"text": @"这个会话只在游客模式下出现，用来预览聊天界面。"},
            @{@"mine": @YES, @"text": @"看起来气泡、时间、头像都正常。"},
            @{@"mine": @NO, @"text": @"登录账号后就能发真实消息了。"}
        ];
        for (NSDictionary *sample in samples) {
            [messages addObject:[@{
                @"id": [NSString stringWithFormat:@"preview-%lu", (unsigned long)messages.count],
                @"type": @"text",
                @"content": sample[@"text"],
                @"ts": @(base + messages.count * 120),
                @"mine": sample[@"mine"],
                @"from": sample[@"mine"] ? @"me" : @"0"
            } mutableCopy]];
        }
        conv[@"lastText"] = STR([messages.lastObject objectForKey:@"content"]);
        conv[@"lastTs"] = [messages.lastObject objectForKey:@"ts"];
    }

    NSString *groupKey = @"g:0";
    store.groups[@"0"] = @{@"id": @"0", @"name": @"预览群聊", @"owner": @"0",
                           @"members": @[@{@"id": @"0", @"name": @"预览好友"}, @{@"id": @"me", @"name": @"我"}],
                           @"notice": @"这是游客模式下的预览群聊"};
    NSMutableDictionary *groupConv = [store convForKey:groupKey create:YES];
    groupConv[@"type"] = @"g";
    groupConv[@"gid"] = @0;
    NSMutableArray *gm = groupConv[@"messages"];
    if (![gm isKindOfClass:[NSMutableArray class]]) { gm = [NSMutableArray array]; groupConv[@"messages"] = gm; }
    if (!gm.count) {
        double gbase = [[NSDate date] timeIntervalSince1970] - 1800;
        NSArray *groupSamples = @[
            @{@"from": @"0", @"name": @"预览好友", @"text": @"欢迎来到预览群聊 👋"},
            @{@"from": @"me", @"name": @"我", @"text": @"群聊的 @、接龙、群待办都在这里预览。"},
            @{@"from": @"0", @"name": @"预览好友", @"text": @"这条是假消息，不会发到服务器。"},
            @{@"from": @"0", @"name": @"预览好友", @"text": @"🎲", @"type": @"dice", @"dice": @5}
        ];
        for (NSDictionary *sample in groupSamples) {
            NSMutableDictionary *m = [@{
                @"id": [NSString stringWithFormat:@"preview-group-%lu", (unsigned long)gm.count],
                @"type": sample[@"type"] ?: @"text",
                @"content": sample[@"text"],
                @"ts": @(gbase + gm.count * 90),
                @"from_name": sample[@"name"],
                @"from": [sample[@"from"] isEqualToString:@"me"] ? @"me" : @"0"
            } mutableCopy];
            if (sample[@"dice"]) { m[@"dice"] = sample[@"dice"]; }
            [gm addObject:m];
        }
        groupConv[@"lastText"] = STR([gm.lastObject objectForKey:@"content"]);
        groupConv[@"lastTs"] = [gm.lastObject objectForKey:@"ts"];
    }
    [store save];
}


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
            } else if ([type isEqualToString:@"call"]) {
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGCallSignal" object:event];
            } else if ([type isEqualToString:@"read"] || [type isEqualToString:@"reaction"] ||
                       [type isEqualToString:@"edit"] || [type isEqualToString:@"recall"]) {
                [[LGChatStore shared] applyMessageEvent:event];
            } else if ([type isEqualToString:@"typing"]) {
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatTyping" object:event];
            } else if ([type isEqualToString:@"mention"]) {
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatMention" object:event];
            } else if ([type isEqualToString:@"pat"]) {
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatPat" object:event];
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
