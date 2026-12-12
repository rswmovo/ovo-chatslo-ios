#import "LGUmbrella.h"

#pragma mark - 吉伊卡哇皮肤

BOOL LGKawaiiOn(void) {
    id flag = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"LGKawaiiUI"];
    if ([flag isKindOfClass:[NSNumber class]]) { return [flag boolValue]; }
    if ([flag isKindOfClass:[NSString class]]) { return [flag boolValue]; }
    return NO;
}

UIImage *LGKawaiiImage(NSString *name) {
    if (!name.length) { return nil; }
    UIImage *image = [UIImage imageNamed:name];
    if (!image) {
        NSString *base = [name stringByDeletingPathExtension];
        NSString *ext = name.pathExtension.length ? name.pathExtension : @"png";
        NSString *path = [[NSBundle mainBundle] pathForResource:base ofType:ext];
        if (path) { image = [UIImage imageWithContentsOfFile:path]; }
    }
    if (!image) { return nil; }
    /* 贴纸是彩色的，别让 tintColor 把它染成单色 */
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

UIColor *LGKawaiiColor(NSInteger index) {
    switch (index) {
        case 0: return [UIColor colorWithRed:1.00 green:0.992 blue:0.969 alpha:1];   /* 奶油底 */
        case 1: return [UIColor colorWithRed:1.00 green:0.969 blue:0.949 alpha:1];   /* 卡片 */
        case 2: return [UIColor colorWithRed:1.00 green:0.937 blue:0.906 alpha:1];   /* 高一层 */
        case 3: return [UIColor colorWithRed:0.961 green:0.545 blue:0.659 alpha:1];  /* 草莓粉主色 */
        case 4: return [UIColor colorWithRed:1.00 green:0.851 blue:0.894 alpha:1];   /* 浅粉容器 */
        case 5: return [UIColor colorWithRed:0.290 green:0.231 blue:0.212 alpha:1];  /* 暖棕字 */
        case 6: return [UIColor colorWithRed:0.627 green:0.553 blue:0.525 alpha:1];  /* 次要字 */
        case 7: return [UIColor colorWithRed:1.00 green:0.788 blue:0.847 alpha:1];   /* 我的气泡 */
        case 8: return [UIColor colorWithRed:0.957 green:0.941 blue:0.918 alpha:1];  /* 对方气泡 */
        case 9: return [UIColor colorWithRed:0.659 green:0.784 blue:0.910 alpha:1];  /* 小八蓝 */
        case 10: return [UIColor colorWithRed:1.00 green:0.914 blue:0.690 alpha:1];  /* 乌萨奇黄 */
        default: return [UIColor colorWithRed:1.00 green:0.992 blue:0.969 alpha:1];
    }
}
