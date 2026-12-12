#import "LGUmbrella.h"

#pragma mark - 液态玻璃诊断

@implementation GlassDiagnoseViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"液态玻璃诊断");
    CGFloat w = self.view.bounds.size.width;
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(12, 104, w - 24, self.view.bounds.size.height - 180)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont systemFontOfSize:11];
    text.editable = NO;
    text.layer.cornerRadius = 14;
    [self.view addSubview:text];
    text.text = [self buildReport];

    UIButton *copy = FILLED(CGRectMake(12, self.view.bounds.size.height - 66, (w - 36) / 2, 44), @"复制报告", self, @selector(copyTapped));
    [self.view addSubview:copy];
    UIButton *retry = BTN(CGRectMake(24 + (w - 36) / 2, self.view.bounds.size.height - 66, (w - 36) / 2, 44), @"重新扫描", self, @selector(rescan));
    retry.tag = 9601;
    [self.view addSubview:retry];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)rescan {
    UITextView *text = (UITextView *)[self.view.subviews firstObject];
    for (UIView *v in self.view.subviews) { if ([v isKindOfClass:[UITextView class]]) { text = (UITextView *)v; } }
    text.text = [self buildReport];
}

- (void)copyTapped {
    NSString *report = [self buildReport];
    [UIPasteboard generalPasteboard].string = report;
    LGToast(@"诊断报告已复制，发给开发者即可");
}

- (NSString *)buildReport {
    NSMutableString *out = [NSMutableString string];
    [out appendFormat:@"系统版本：%@\n", [[NSProcessInfo processInfo] operatingSystemVersionString]];
    [out appendFormat:@"探测结果：%@\n\n", LGGlassStatusText()];

    int count = objc_getClassList(NULL, 0);
    if (count <= 0) { [out appendString:@"无法枚举类\n"]; return out; }
    Class *classes = (__unsafe_unretained Class *)malloc(sizeof(Class) * count);
    if (!classes) { return out; }
    count = objc_getClassList(classes, count);
    NSMutableArray *hits = [NSMutableArray array];
    for (int i = 0; i < count; i++) {
        NSString *name = NSStringFromClass(classes[i]);
        if ([name rangeOfString:@"Glass" options:NSCaseInsensitiveSearch].location == NSNotFound &&
            [name rangeOfString:@"Liquid" options:NSCaseInsensitiveSearch].location == NSNotFound) { continue; }
        NSMutableString *line = [NSMutableString stringWithFormat:@"• %@", name];
        Class cls = classes[i];
        if ([cls respondsToSelector:NSSelectorFromString(@"effect")]) { [line appendString:@" [+effect]"]; }
        if ([cls respondsToSelector:NSSelectorFromString(@"effectWithStyle:")]) { [line appendString:@" [+effectWithStyle:]"]; }
        if ([NSStringFromClass(cls) rangeOfString:@"UIVisualEffect"].location != NSNotFound ||
            [cls isSubclassOfClass:[UIVisualEffect class]]) {
            @try {
                id obj = [[cls alloc] init];
                if (obj) { [line appendString:@" =可实例化"]; }
            } @catch (__unused NSException *e) { [line appendString:@" =init异常"]; }
        }
        [hits addObject:line];
    }
    free(classes);
    [out appendFormat:@"相关类共 %lu 个：\n", (unsigned long)hits.count];
    if (!hits.count) { [out appendString:@"（一个都没枚举到，说明系统里没有 Glass 相关类）\n"]; }
    for (NSString *line in hits) { [out appendFormat:@"%@\n", line]; }
    [out appendString:@"\n提示：把这段报告复制发给开发者，就能确定该用哪个类。"];
    return out;
}

@end

void LGRefreshSeedFromAvatar(void) {
    if (!LGDynamicColor()) { return; }
    id sessionClass = NSClassFromString(@"LGSession");
    NSDictionary *user = (NSDictionary *)[sessionClass performSelector:@selector(user)];
    NSString *avatar = AbsoluteURL([user[@"avatar"] description]);
    if (!avatar.length) { return; }
    NSURL *url = [NSURL URLWithString:avatar];
    if (!url) { return; }
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.timeoutInterval = 10;
    [req setValue:@"https://a9dff57310a1c009a.app.workbuddy.host/" forHTTPHeaderField:@"Referer"];
    [[[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (!data.length) { return; }
            UIImage *img = [UIImage imageWithData:data];
            if (!img) { return; }
            CGImageRef cg = img.CGImage;
            if (!cg) { return; }
            size_t w = 8, h = 8;
            unsigned char *pixels = calloc(w * h * 4, 1);
            CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
            CGContextRef ctx = CGBitmapContextCreate(pixels, w, h, 8, w * 4, space,
                                                     kCGImageAlphaPremultipliedLast);
            CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), cg);
            double rr = 0, gg = 0, bb = 0, count = 0;
            for (size_t i = 0; i < w * h; i++) {
                unsigned char a = pixels[i * 4 + 3];
                if (a < 200) { continue; }
                rr += pixels[i * 4]; gg += pixels[i * 4 + 1]; bb += pixels[i * 4 + 2]; count++;
            }
            CGContextRelease(ctx); CGColorSpaceRelease(space); free(pixels);
            if (count < 1) { return; }
            rr /= count; gg /= count; bb /= count;
            NSString *hex = [NSString stringWithFormat:@"#%02X%02X%02X",
                             (int)rr, (int)gg, (int)bb];
            dispatch_async(dispatch_get_main_queue(), ^{
                [[NSUserDefaults standardUserDefaults] setObject:hex forKey:@"lg.seed"];
                [[NSUserDefaults standardUserDefaults] synchronize];
                LGRequestReload();
            });
        }] resume];
}


void LGRequestReload(void) {
    UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
    if (!window) { return; }
    window.semanticContentAttribute = [LGLanguage() isEqualToString:@"ar"]
        ? UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
    NSString *rootName = [LGSession token].length ? @"MainTabController" : @"AccountViewController";
    Class rootClass = NSClassFromString(rootName);
    UIViewController *root = rootClass ? [[rootClass alloc] init] : nil;
    if (!root) { return; }
    window.rootViewController = root;
    [UIView transitionWithView:window duration:0.28 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [window makeKeyAndVisible]; } completion:nil];
}
