#import "StickerPackViewController.h"

@implementation StickerPackViewController

- (instancetype)initWithPack:(NSDictionary *)pack {
    self = [super init];
    if (self) { _pack = [pack copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, STR(self.pack[@"name"]).length ? STR(self.pack[@"name"]) : @"表情包");
    CGFloat w = self.view.bounds.size.width;
    self.info = LBL(CGRectMake(16, 100, w - 32, 40),
                    [NSString stringWithFormat:@"作者 %@ · 下载 %@", STR(self.pack[@"authorName"]), STR(self.pack[@"downloads"])],
                    12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.info];
    self.grid = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 140, w, self.view.bounds.size.height - 210)];
    [self.view addSubview:self.grid];
    [self.view addSubview:FILLED(CGRectMake(16, self.view.bounds.size.height - 64, w - 32, 48), @"下载并添加", self, @selector(downloadTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)downloadTapped {
    NSString *sid = STR(self.pack[@"id"] ?: self.pack[@"sid"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/sticker_download" body:@{@"sid": sid} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            NSArray *urls = [json[@"urls"] isKindOfClass:[NSArray class]] ? json[@"urls"] : @[];
            [self_ renderURLs:urls];
            LGToast([NSString stringWithFormat:@"已添加 %lu 张表情", (unsigned long)urls.count]);
        });
    }];
}

- (void)renderURLs:(NSArray *)urls {
    [LGMedia prefetch:urls limit:30];
    for (UIView *sub in self.grid.subviews) { [sub removeFromSuperview]; }
    CGFloat size = (self.view.bounds.size.width - 64) / 3;
    for (NSUInteger i = 0; i < urls.count; i++) {
        UIImageView *image = [[UIImageView alloc] initWithFrame:CGRectMake(16 + (i % 3) * (size + 8), 8 + (i / 3) * (size + 8), size, size)];
        image.backgroundColor = M3High();
        image.layer.cornerRadius = 14;
        image.layer.cornerCurve = kCACornerCurveContinuous;
        image.clipsToBounds = YES;
        image.contentMode = UIViewContentModeScaleAspectFill;
        [self.grid addSubview:image];
        NSString *url = AbsoluteURL(urls[i]);
        [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }];
    }
    self.grid.contentSize = CGSizeMake(self.view.bounds.size.width, 8 + ((urls.count + 2) / 3) * (size + 8));
}

@end
