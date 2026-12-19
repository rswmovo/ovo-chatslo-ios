#import "LGUmbrella.h"
#import "LGWigetBridge.h"

static NSString *const kOVOWidgetGroup = @"group.com.ovo.chatslo";
static NSString *const kOVOWidgetKey = @"ovo.widget.snapshot";

@implementation LGWigetBridge

+ (NSUserDefaults *)groupDefaults {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kOVOWidgetGroup];
    return defaults;
}

+ (void)start {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [[NSNotificationCenter defaultCenter] addObserverForName:@"LGChatDidChange"
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *note) {
            [LGWigetBridge refresh];
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *note) {
            [LGWigetBridge refresh];
        }];
    });
    [self refresh];
}

+ (NSString *)previewOf:(NSDictionary *)m {
    if (![m isKindOfClass:[NSDictionary class]]) { return @""; }
    NSString *text = STR(m[@"content"]);
    if (text.length) { return text; }
    NSString *type = STR(m[@"type"]);
    if ([type isEqualToString:@"image"]) { return @"[图片]"; }
    if ([type isEqualToString:@"audio"]) { return @"[语音]"; }
    if ([type isEqualToString:@"video"]) { return @"[视频]"; }
    if ([type isEqualToString:@"file"]) { return @"[文件]"; }
    if ([m[@"recalled"] boolValue]) { return @"[消息已撤回]"; }
    return @"";
}

+ (NSInteger)likeCount:(id)likes {
    if ([likes isKindOfClass:[NSArray class]]) { return (NSInteger)[likes count]; }
    if ([likes isKindOfClass:[NSNumber class]]) { return [likes integerValue]; }
    return 0;
}

+ (void)refresh {
    NSUserDefaults *defaults = [self groupDefaults];
    if (!defaults) { return; }

    LGChatStore *store = [LGChatStore shared];
    NSInteger unread = [store totalUnread];

    NSString *chatName = @"";
    NSString *chatPreview = @"";
    NSArray *sorted = [store sortedConversations];
    if (sorted.count) {
        NSDictionary *conv = sorted.firstObject;
        chatName = [store nameForConv:conv] ?: @"";
        NSArray *msgs = [conv[@"messages"] isKindOfClass:[NSArray class]] ? conv[@"messages"] : @[];
        NSDictionary *last = msgs.lastObject;
        chatPreview = [self previewOf:last];
    }

    void (^writeBlock)(NSArray *, NSDictionary *) = ^(NSArray *posts, NSDictionary *hot) {
        NSMutableDictionary *payload = [NSMutableDictionary dictionary];
        payload[@"unread"] = @(unread);
        payload[@"latestChatName"] = chatName ?: @"";
        payload[@"latestChatPreview"] = chatPreview ?: @"";
        payload[@"posts"] = posts ?: @[];
        payload[@"hot"] = hot ?: @{};
        payload[@"updatedAt"] = @([[NSDate date] timeIntervalSince1970]);
        NSData *data = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
        if (!data) { return; }
        NSString *json = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (!json.length) { return; }
        NSUserDefaults *d = [self groupDefaults];
        [d setObject:json forKey:kOVOWidgetKey];
        [d synchronize];
    };

    if (![[LGSession token] length]) { writeBlock(@[], @{}); return; }

    [LGAPI get:@"/forum_posts?page=1&size=24" completion:^(NSDictionary *json, NSError *error) {
        if (!json) { return; }
        NSArray *raw = [json[@"posts"] isKindOfClass:[NSArray class]] ? json[@"posts"] : @[];
        NSMutableArray *rows = [NSMutableArray array];
        for (NSDictionary *p in raw) {
            if (![p isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *title = STR(p[@"title"]);
            if (!title.length) {
                NSString *content = STR(p[@"content"]);
                title = content.length > 18 ? [[content substringToIndex:18] stringByAppendingString:@"…"] : content;
            }
            if (!title.length) { continue; }
            [rows addObject:@{@"title": title,
                              @"likes": @([self likeCount:p[@"likes"]]),
                              @"ts": p[@"ts"] ?: @0}];
        }
        NSArray *recent = [rows sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            return [b[@"ts"] compare:a[@"ts"]];
        }];
        NSArray *hotSorted = [rows sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            return [b[@"likes"] compare:a[@"likes"]];
        }];
        NSMutableArray *top = [NSMutableArray array];
        for (NSDictionary *r in recent) {
            if (top.count >= 3) { break; }
            [top addObject:@{@"title": r[@"title"], @"likes": r[@"likes"]}];
        }
        NSDictionary *hot = nil;
        if (hotSorted.count) {
            NSDictionary *h = hotSorted.firstObject;
            if ([h[@"likes"] integerValue] > 0) { hot = @{@"title": h[@"title"], @"likes": h[@"likes"]}; }
        }
        writeBlock(top, hot);
    }];
}

@end
