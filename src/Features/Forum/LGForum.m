#import "LGUmbrella.h"

#pragma mark - 论坛

CGFloat LGForumTextH(NSString *text, CGFloat width, UIFont *font, NSInteger maxLines) {
    if (!text.length || width <= 0) { return 0; }
    CGRect r = [text boundingRectWithSize:CGSizeMake(width, CGFLOAT_MAX)
                                  options:(NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading)
                               attributes:@{NSFontAttributeName: font} context:nil];
    CGFloat h = ceil(r.size.height);
    if (maxLines > 0) {
        CGFloat cap = ceil(font.lineHeight * maxLines);
        if (h > cap) { h = cap; }
    }
    return h;
}

NSString *LGForumTimeText(id raw) {
    NSInteger ts = [raw respondsToSelector:@selector(integerValue)] ? [raw integerValue] : 0;
    if (ts <= 0) { return @""; }
    NSTimeInterval delta = [[NSDate date] timeIntervalSince1970] - (NSTimeInterval)ts;
    if (delta < 60) { return @"刚刚"; }
    if (delta < 3600) { return [NSString stringWithFormat:@"%ld 分钟前", (long)(delta / 60)]; }
    if (delta < 86400) { return [NSString stringWithFormat:@"%ld 小时前", (long)(delta / 3600)]; }
    if (delta < 86400 * 7) { return [NSString stringWithFormat:@"%ld 天前", (long)(delta / 86400)]; }
    static NSDateFormatter *fmt = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ fmt = [[NSDateFormatter alloc] init]; fmt.dateFormat = @"MM-dd HH:mm"; });
    return [fmt stringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)ts]];
}


/* 论坛帖子的视频地址：兼容字符串和对象 */
NSString *LGForumVideoURL(NSDictionary *post) {
    id raw = post[@"video"];
    if ([raw isKindOfClass:[NSDictionary class]]) { raw = ((NSDictionary *)raw)[@"url"]; }
    NSString *url = AbsoluteURL(STR(raw));
    return url.length ? url : @"";
}

NSString *LGForumTagsText(NSDictionary *post) {
    NSArray *tags = [post[@"tags"] isKindOfClass:[NSArray class]] ? post[@"tags"] : @[];
    if (!tags.count) { return @""; }
    NSMutableArray *parts = [NSMutableArray array];
    for (id t in tags) {
        NSString *tag = STR(t);
        if (tag.length) { [parts addObject:[@"#" stringByAppendingString:tag]]; }
    }
    return [parts componentsJoinedByString:@"  "];
}
