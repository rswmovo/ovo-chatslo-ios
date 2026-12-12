#import "LGUmbrella.h"

#pragma mark - 消息

NSString *LGNotifBody(NSDictionary *item) {
    if (![item isKindOfClass:[NSDictionary class]]) { return @""; }
    for (NSString *key in @[@"text", @"summary", @"content", @"body", @"title", @"message"]) {
        NSString *v = STR(item[key]);
        if (v.length) { return v; }
    }
    return @"";
}

NSString *LGNotifTime(NSDictionary *item) {
    if (![item isKindOfClass:[NSDictionary class]]) { return @""; }
    for (NSString *key in @[@"ts", @"time", @"created_at"]) {
        id raw = item[key];
        if ([raw respondsToSelector:@selector(integerValue)] && [raw integerValue] > 0) {
            return LGForumTimeText(raw);
        }
    }
    return @"";
}
