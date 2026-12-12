#import "LGUmbrella.h"

#pragma mark - 好友备注

NSString *LGRemarkStorageKey(NSInteger uid) {
    return [NSString stringWithFormat:@"ovo_remark_%ld", (long)uid];
}

NSString *LGRemarkGet(NSInteger uid) {
    if (uid <= 0) { return nil; }
    NSString *v = [[NSUserDefaults standardUserDefaults] stringForKey:LGRemarkStorageKey(uid)];
    return v.length ? v : nil;
}

void LGRemarkSet(NSInteger uid, NSString *remark) {
    if (uid <= 0) { return; }
    NSString *v = [remark stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (v.length) {
        [[NSUserDefaults standardUserDefaults] setObject:v forKey:LGRemarkStorageKey(uid)];
    } else {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:LGRemarkStorageKey(uid)];
    }
}
