#import "LGChatBackground.h"

static NSString *const kLGChatBgPrefs = @"LGChatBackgroundPaths";
static NSString *const kLGChatBgAll = @"all";
static NSMutableDictionary *LGChatBgCache = nil;

@implementation LGChatBackground

+ (NSString *)keyForConversation:(NSString *)convKey {
    NSString *k = [convKey length] ? convKey : @"default";
    NSMutableString *safe = [NSMutableString string];
    for (NSUInteger i = 0; i < k.length; i++) {
        unichar c = [k characterAtIndex:i];
        if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '-') {
            [safe appendFormat:@"%C", c];
        } else {
            [safe appendString:@"_"];
        }
    }
    return safe;
}

+ (NSMutableDictionary *)map {
    NSDictionary *d = [[NSUserDefaults standardUserDefaults] dictionaryForKey:kLGChatBgPrefs];
    return d ? [d mutableCopy] : [NSMutableDictionary dictionary];
}

+ (void)setMap:(NSDictionary *)map {
    [[NSUserDefaults standardUserDefaults] setObject:map forKey:kLGChatBgPrefs];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

+ (NSString *)dir {
    NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSString *d = [doc stringByAppendingPathComponent:@"chatbg"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:d]) {
        [[NSFileManager defaultManager] createDirectoryAtPath:d withIntermediateDirectories:YES attributes:nil error:nil];
    }
    return d;
}

+ (NSString *)existingPathFor:(NSString *)key {
    NSDictionary *map = [self map];
    NSString *own = map[key];
    if ([own isKindOfClass:[NSString class]] && [[NSFileManager defaultManager] fileExistsAtPath:own]) return own;
    NSString *all = map[kLGChatBgAll];
    if ([all isKindOfClass:[NSString class]] && [[NSFileManager defaultManager] fileExistsAtPath:all]) return all;
    return nil;
}

+ (BOOL)hasForConversation:(NSString *)convKey {
    return [self existingPathFor:[self keyForConversation:convKey]] != nil;
}

+ (BOOL)saveImage:(UIImage *)image forConversation:(NSString *)convKey {
    if (!image) return NO;
    NSString *key = [self keyForConversation:convKey];
    /* 限宽 1440，避免相册原图把内存顶爆 */
    CGFloat maxW = 1440;
    UIImage *use = image;
    if (image.size.width > maxW) {
        CGFloat scale = maxW / image.size.width;
        CGSize size = CGSizeMake(maxW, MAX(1, image.size.height * scale));
        UIGraphicsBeginImageContextWithOptions(size, YES, 1);
        [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
        use = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    }
    NSData *data = UIImageJPEGRepresentation(use, 0.9);
    if (!data) return NO;
    NSString *path = [[self dir] stringByAppendingPathComponent:[key stringByAppendingString:@".jpg"]];
    if (![data writeToFile:path atomically:YES]) return NO;
    NSMutableDictionary *map = [self map];
    map[key] = path;
    [self setMap:map];
    [LGChatBgCache removeAllObjects];
    return YES;
}

+ (BOOL)saveImageAsAll:(UIImage *)image {
    if (!image) return NO;
    CGFloat maxW = 1440;
    UIImage *use = image;
    if (image.size.width > maxW) {
        CGFloat scale = maxW / image.size.width;
        CGSize size = CGSizeMake(maxW, MAX(1, image.size.height * scale));
        UIGraphicsBeginImageContextWithOptions(size, YES, 1);
        [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
        use = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    }
    NSData *data = UIImageJPEGRepresentation(use, 0.9);
    if (!data) return NO;
    NSString *path = [[self dir] stringByAppendingPathComponent:@"all.jpg"];
    if (![data writeToFile:path atomically:YES]) return NO;
    NSMutableDictionary *m = [self map];
    m[kLGChatBgAll] = path;
    [self setMap:m];
    [LGChatBgCache removeAllObjects];
    return YES;
}

+ (BOOL)saveAsAllForConversation:(NSString *)convKey {
    NSString *key = [self keyForConversation:convKey];
    NSDictionary *map = [self map];
    NSString *own = map[key];
    if (![own isKindOfClass:[NSString class]] || ![[NSFileManager defaultManager] fileExistsAtPath:own]) return NO;
    NSData *data = [NSData dataWithContentsOfFile:own];
    if (!data) return NO;
    NSString *path = [[self dir] stringByAppendingPathComponent:@"all.jpg"];
    if (![data writeToFile:path atomically:YES]) return NO;
    NSMutableDictionary *m = [map mutableCopy];
    m[kLGChatBgAll] = path;
    [self setMap:m];
    [LGChatBgCache removeAllObjects];
    return YES;
}

+ (void)clearForConversation:(NSString *)convKey {
    NSString *key = [self keyForConversation:convKey];
    NSMutableDictionary *map = [self map];
    NSString *own = map[key];
    [map removeObjectForKey:key];
    if ([own isKindOfClass:[NSString class]]) {
        [[NSFileManager defaultManager] removeItemAtPath:own error:nil];
    }
    [self setMap:map];
    [LGChatBgCache removeAllObjects];
}

+ (void)clearAll {
    NSDictionary *map = [self map];
    for (NSString *p in map.allValues) {
        if ([p isKindOfClass:[NSString class]]) [[NSFileManager defaultManager] removeItemAtPath:p error:nil];
    }
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:kLGChatBgPrefs];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [LGChatBgCache removeAllObjects];
}

+ (UIImage *)frostedImageForConversation:(NSString *)convKey dark:(BOOL)dark {
    NSString *path = [self existingPathFor:[self keyForConversation:convKey]];
    if (!path) return nil;
    NSString *ck = [NSString stringWithFormat:@"%@|%d", path, dark ? 1 : 0];
    if (!LGChatBgCache) LGChatBgCache = [NSMutableDictionary dictionary];
    UIImage *hit = LGChatBgCache[ck];
    if (hit) return hit;
    UIImage *out = [self buildFrosted:path dark:dark];
    if (out) LGChatBgCache[ck] = out;
    return out;
}

+ (UIImage *)buildFrosted:(NSString *)path dark:(BOOL)dark {
    @autoreleasepool {
        UIImage *src = [UIImage imageWithContentsOfFile:path];
        if (!src) return nil;

        /* 1) 缩到 160 宽：模糊要在这个小尺寸上做，才糊得匀又不卡 */
        CGFloat sw = 160;
        CGFloat sh = MAX(80, 160.0 * src.size.height / MAX(1.0, src.size.width));
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(sw, sh), YES, 1);
        [src drawInRect:CGRectMake(0, 0, sw, sh)];
        UIImage *small = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        if (!small) return nil;

        /* 2) 高斯模糊：三次叠加半径，得到很重的磨砂底 */
        UIImage *blurred = small;
        if (@available(iOS 9.0, *)) {
            CIImage *ci = [CIImage imageWithCGImage:small.CGImage];
            CGFloat radius = 6.0;
            for (NSInteger i = 0; i < 3; i++) {
                CIFilter *f = [CIFilter filterWithName:@"CIGaussianBlur"];
                [f setValue:ci forKey:kCIInputImageKey];
                [f setValue:@(radius) forKey:kCIInputRadiusKey];
                ci = f.outputImage;
            }
            CIContext *ctx = [CIContext contextWithOptions:@{kCIContextUseSoftwareRenderer: @NO}];
            CGRect crop = CGRectMake(0, 0, small.size.width, small.size.height);
            CGImageRef cg = [ctx createCGImage:ci fromRect:crop];
            if (cg) {
                blurred = [UIImage imageWithCGImage:cg scale:1 orientation:UIImageOrientationUp];
                CGImageRelease(cg);
            }
        }
        if (!blurred) blurred = small;

        /* 3) 放大到 720 宽铺开，压一层薄雾 + 细噪点 */
        CGFloat dw = 720;
        CGFloat dh = MAX(320, 720.0 * sh / MAX(1.0, sw));
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(dw, dh), YES, 1);
        [blurred drawInRect:CGRectMake(0, 0, dw, dh)];

        UIColor *mist = dark ? [UIColor colorWithWhite:0.0 alpha:0.25] : [UIColor colorWithWhite:1.0 alpha:0.20];
        [mist setFill];
        UIRectFill(CGRectMake(0, 0, dw, dh));

        UIImage *noise = [self noiseTile];
        if (noise) {
            CGContextRef c = UIGraphicsGetCurrentContext();
            if (c) {
                CGContextSetAlpha(c, dark ? 0.05 : 0.07);
                for (CGFloat y = 0; y < dh; y += 32) {
                    for (CGFloat x = 0; x < dw; x += 32) {
                        [noise drawInRect:CGRectMake(x, y, 32, 32)];
                    }
                }
                CGContextSetAlpha(c, 1.0);
            }
        }

        UIImage *out = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        return out;
    }
}

+ (UIImage *)noiseTile {
    static UIImage *tile = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        CGFloat n = 32;
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(n, n), NO, 1);
        unsigned int seed = 20261219u;
        for (NSInteger i = 0; i < 320; i++) {
            seed = seed * 1103515245u + 12345u;
            CGFloat x = (CGFloat)((seed >> 16) % 32);
            seed = seed * 1103515245u + 12345u;
            CGFloat y = (CGFloat)((seed >> 16) % 32);
            CGFloat a = 0.06 + (CGFloat)((seed >> 8) % 16) / 100.0;
            [[UIColor colorWithWhite:1.0 alpha:a] setFill];
            UIRectFill(CGRectMake(x, y, 1, 1));
        }
        for (NSInteger i = 0; i < 200; i++) {
            seed = seed * 1103515245u + 12345u;
            CGFloat x = (CGFloat)((seed >> 16) % 32);
            seed = seed * 1103515245u + 12345u;
            CGFloat y = (CGFloat)((seed >> 16) % 32);
            CGFloat a = 0.05 + (CGFloat)((seed >> 8) % 12) / 100.0;
            [[UIColor colorWithWhite:0.0 alpha:a] setFill];
            UIRectFill(CGRectMake(x, y, 1, 1));
        }
        tile = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    });
    return tile;
}

@end
