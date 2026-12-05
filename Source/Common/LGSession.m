#import "LGSession.h"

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
