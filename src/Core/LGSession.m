#import "LGUmbrella.h"

#pragma mark - 会话


@implementation LGSession

+ (NSString *)token {
    return [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.token"] ?: @"";
}

+ (NSDictionary *)user {
    NSData *data = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.user"];
    return data ? ([NSJSONSerialization JSONObjectWithData:data options:0 error:nil] ?: @{}) : @{};
}

+ (void)saveToken:(NSString *)token user:(NSDictionary *)user {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *oldUid = STR([self user][@"id"]);
    NSString *newUid = STR(user[@"id"]);
    if (newUid.length && oldUid.length && ![newUid isEqualToString:oldUid]) { LGChatResetAll(); }
    [defaults setObject:token forKey:@"lg.token"];
    if (user) {
        NSData *data = [NSJSONSerialization dataWithJSONObject:user options:0 error:nil];
        [defaults setObject:data forKey:@"lg.user"];
    }
    [defaults synchronize];
}

+ (void)clear {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults removeObjectForKey:@"lg.token"];
    [defaults removeObjectForKey:@"lg.user"];
    [defaults synchronize];
}

@end

/* 多账号：本地保存多份登录态，切换时把选中那份写回 lg.token / lg.user */

@implementation LGAccountStore

+ (NSArray *)accounts {
    NSData *data = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.accounts"];
    id list = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    return [list isKindOfClass:[NSArray class]] ? list : @[];
}

+ (void)write:(NSArray *)list {
    NSData *data = [NSJSONSerialization dataWithJSONObject:list options:0 error:nil];
    [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"lg.accounts"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

+ (void)rememberCurrent {
    NSString *token = [LGSession token];
    if (!token.length) { return; }
    NSDictionary *user = [LGSession user];
    NSMutableArray *list = [[self accounts] mutableCopy];
    NSMutableDictionary *entry = @{@"token": token,
                                   @"uid": STR(user[@"id"]) ?: @"",
                                   @"name": STR(user[@"name"]) ?: @"未命名",
                                   @"avatar": STR(user[@"avatar"]) ?: @""}.mutableCopy;
    BOOL hit = NO;
    for (NSUInteger i = 0; i < list.count; i++) {
        if (![STR(list[i][@"token"]) isEqualToString:token]) { continue; }
        /* 老记录缺字段时用最新的补上 */
        [list[i] enumerateKeysAndObjectsUsingBlock:^(id k, id v, BOOL *stop) {
            if ([(NSString *)v length]) { entry[k] = v; }
        }];
        list[i] = entry; hit = YES; break;
    }
    if (!hit) { [list insertObject:entry atIndex:0]; }
    [self write:list];
}

+ (void)activateToken:(NSString *)token {
    if (!token.length) { return; }
    for (NSDictionary *acc in [self accounts]) {
        if (![STR(acc[@"token"]) isEqualToString:token]) { continue; }
        NSDictionary *user = @{@"id": STR(acc[@"uid"]) ?: @"", @"name": STR(acc[@"name"]) ?: @"", @"avatar": STR(acc[@"avatar"]) ?: @""};
        [LGSession saveToken:token user:user];
        return;
    }
}

+ (void)removeToken:(NSString *)token {
    NSMutableArray *list = [[self accounts] mutableCopy];
    NSMutableArray *keep = [NSMutableArray array];
    for (NSDictionary *acc in list) {
        if (![STR(acc[@"token"]) isEqualToString:token]) { [keep addObject:acc]; }
    }
    [self write:keep];
}

@end
