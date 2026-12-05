#import "LGPoller.h"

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
