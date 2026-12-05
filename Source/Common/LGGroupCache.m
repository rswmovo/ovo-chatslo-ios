#import "LGGroupCache.h"

static NSMutableDictionary *LGGroupCacheMap(void) {
    static NSMutableDictionary *map = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ map = [NSMutableDictionary dictionary]; });
    return map;
}

static NSMutableSet *LGGroupLoadingSet(void) {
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
