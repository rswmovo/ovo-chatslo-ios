#import "LGUmbrella.h"

#pragma mark - 聊天页单元


@implementation LGPhotoPicker

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    LGAddHeader(self, self, @"选择照片");
    UILabel *count = LBL(CGRectMake(16, 96, w - 32, 22), @"正在读取相册…", 12, UIFontWeightRegular, M3Variant());
    count.tag = 7200;
    [self.view addSubview:count];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    CGFloat side = (w - 5) / 4.0;
    layout.itemSize = CGSizeMake(side, side);
    layout.minimumInteritemSpacing = 1;
    layout.minimumLineSpacing = 1;
    layout.sectionInset = UIEdgeInsetsZero;
    self.grid = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 124, w, self.view.bounds.size.height - 124)
                                     collectionViewLayout:layout];
    self.grid.backgroundColor = M3Surface();
    self.grid.dataSource = self;
    self.grid.delegate = self;
    [self.grid registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"photo"];
    [self.view addSubview:self.grid];

    self.manager = [[PHCachingImageManager alloc] init];
    self.assets = @[];
    [self loadAssets];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadAssets {
    PHAuthorizationStatus status = [PHPhotoLibrary authorizationStatus];
    if (status == PHAuthorizationStatusAuthorized || status == PHAuthorizationStatusLimited) {
        [self fetchAssets];
        return;
    }
    if (status == PHAuthorizationStatusNotDetermined) {
        __weak typeof(self) weakSelf = self;
        [PHPhotoLibrary requestAuthorization:^(PHAuthorizationStatus newStatus) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!weakSelf) { return; }
                if (newStatus == PHAuthorizationStatusAuthorized || newStatus == PHAuthorizationStatusLimited) {
                    [weakSelf fetchAssets];
                } else {
                    [(UILabel *)[weakSelf.view viewWithTag:7200] setText:@"没有相册权限，请到设置里允许访问"];
                }
            });
        }];
        return;
    }
    [(UILabel *)[self.view viewWithTag:7200] setText:@"没有相册权限，请到设置里允许访问"];
}

- (void)fetchAssets {
    PHFetchOptions *options = [[PHFetchOptions alloc] init];
    options.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]];
    PHFetchResult *result = [PHAsset fetchAssetsWithOptions:options];
    NSMutableArray *list = [NSMutableArray array];
    [result enumerateObjectsUsingBlock:^(PHAsset *asset, NSUInteger idx, BOOL *stop) {
        if (asset.mediaType == PHAssetMediaTypeImage || asset.mediaType == PHAssetMediaTypeVideo) {
            [list addObject:asset];
        }
    }];
    self.assets = list;
    [(UILabel *)[self.view viewWithTag:7200] setText:[NSString stringWithFormat:@"共 %lu 项 · 照片与视频点一下即可发送", (unsigned long)list.count]];
    [self.grid reloadData];
    __weak typeof(self) weakSelf = self;
    CGSize thumb = CGSizeMake((self.view.bounds.size.width / 4.0) * 2, (self.view.bounds.size.width / 4.0) * 2);
    [self.manager startCachingImagesForAssets:list targetSize:thumb contentMode:PHImageContentModeAspectFill options:nil];
    (void)weakSelf;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.assets.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"photo" forIndexPath:indexPath];
    UIImageView *image = [cell.contentView viewWithTag:7300];
    if (!image) {
        image = [[UIImageView alloc] initWithFrame:cell.contentView.bounds];
        image.tag = 7300;
        image.contentMode = UIViewContentModeScaleAspectFill;
        image.clipsToBounds = YES;
        image.backgroundColor = M3High();
        image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [cell.contentView addSubview:image];
    }
    image.image = nil;
    UILabel *badge = [cell.contentView viewWithTag:7400];
    if (!badge) {
        badge = LBL(CGRectZero, @"", 11, UIFontWeightSemibold, [UIColor whiteColor]);
        badge.tag = 7400;
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.62];
        badge.layer.cornerRadius = 9;
        badge.clipsToBounds = YES;
        [cell.contentView addSubview:badge];
    }
    PHAsset *asset = self.assets[indexPath.item];
    BOOL isVideo = (asset.mediaType == PHAssetMediaTypeVideo);
    badge.hidden = !isVideo;
    if (isVideo) {
        NSInteger total = (NSInteger)round(asset.duration);
        badge.text = [NSString stringWithFormat:@"%@ %ld:%02ld", @"▶", (long)(total / 60), (long)(total % 60)];
        badge.frame = CGRectMake(cell.contentView.bounds.size.width - 48, cell.contentView.bounds.size.height - 20, 44, 18);
    }
    CGFloat side = (collectionView.bounds.size.width - 5) / 4.0;
    CGSize target = CGSizeMake(side * 2.5, side * 2.5);
    __weak UIImageView *weakImage = image;
    [self.manager requestImageForAsset:asset targetSize:target contentMode:PHImageContentModeAspectFill
                                options:nil resultHandler:^(UIImage *result, NSDictionary *info) {
        if (result) { weakImage.image = result; }
    }];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    PHAsset *asset = self.assets[indexPath.item];
    if (self.lastAssetId.length && [self.lastAssetId isEqualToString:asset.localIdentifier]) { return; }
    self.lastAssetId = asset.localIdentifier;

    __weak typeof(self) weakSelf = self;
    if (asset.mediaType == PHAssetMediaTypeVideo) {
        PHVideoRequestOptions *options = [[PHVideoRequestOptions alloc] init];
        options.networkAccessAllowed = YES;
        options.version = PHVideoRequestOptionsVersionCurrent;
        __block BOOL videoDelivered = NO;
        [[PHImageManager defaultManager] requestAVAssetForVideo:asset options:options
                                                  resultHandler:^(AVAsset *avAsset, AVAudioMix *audioMix, NSDictionary *info) {
            if (videoDelivered) { return; }
            videoDelivered = YES;
            NSURL *url = [avAsset isKindOfClass:[AVURLAsset class]] ? ((AVURLAsset *)avAsset).URL : nil;
            if (!url) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"这个视频需要先在相册里下载到本机"); }); return; }
            NSData *data = [NSData dataWithContentsOfURL:url];
            if (!data.length) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"读取视频失败"); }); return; }
            NSString *ext = url.pathExtension.length ? url.pathExtension : @"mov";
            NSString *mime = [ext.lowercaseString isEqualToString:@"mp4"] ? @"video/mp4" : @"video/quicktime";
            CGSize posterTarget = CGSizeMake(480, 480);
            PHImageRequestOptions *posterOptions = [[PHImageRequestOptions alloc] init];
            posterOptions.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
            posterOptions.resizeMode = PHImageRequestOptionsResizeModeFast;
            posterOptions.networkAccessAllowed = YES;
            __block BOOL posterDelivered = NO;
            [[PHImageManager defaultManager] requestImageForAsset:asset targetSize:posterTarget
                                                      contentMode:PHImageContentModeAspectFill options:posterOptions
                                                    resultHandler:^(UIImage *result, NSDictionary *info) {
                if ([info[PHImageResultIsDegradedKey] boolValue]) { return; }
                if (posterDelivered) { return; }
                posterDelivered = YES;
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (!self_) { return; }
                    NSMutableDictionary *media = [NSMutableDictionary dictionary];
                    media[@"kind"] = @"video";
                    media[@"data"] = data;
                    media[@"ext"] = ext;
                    media[@"mime"] = mime;
                    media[@"duration"] = @(round(asset.duration));
                    if (result) { media[@"poster"] = result; }
                    if (self_.onPickMedia) { self_.onPickMedia(media); }
                    [self_ dismissViewControllerAnimated:YES completion:nil];
                });
            }];
        }];
        return;
    }
    CGSize target = CGSizeMake(1440, 1440);
    PHImageRequestOptions *imageOptions = [[PHImageRequestOptions alloc] init];
    imageOptions.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
    imageOptions.resizeMode = PHImageRequestOptionsResizeModeExact;
    imageOptions.networkAccessAllowed = YES;
    __block BOOL delivered = NO;
    [[PHImageManager defaultManager] requestImageForAsset:asset targetSize:target
                                              contentMode:PHImageContentModeAspectFit
                                                  options:imageOptions
                                            resultHandler:^(UIImage *result, NSDictionary *info) {
        if (!result) { return; }
        if ([info[PHImageResultIsDegradedKey] boolValue]) { return; }
        if (delivered) { return; }
        delivered = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSMutableDictionary *media = [NSMutableDictionary dictionary];
            media[@"kind"] = @"image";
            media[@"image"] = result;
            if (self_.onPickMedia) { self_.onPickMedia(media); }
            [self_ dismissViewControllerAnimated:YES completion:nil];
        });
    }];
}

@end


@implementation LGPhotoBrowser

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scroll.delegate = self;
    self.scroll.minimumZoomScale = 1.0;
    self.scroll.maximumZoomScale = 4.0;
    self.scroll.showsHorizontalScrollIndicator = NO;
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.backgroundColor = [UIColor blackColor];
    [self.view addSubview:self.scroll];

    self.imageView = [[UIImageView alloc] initWithFrame:self.scroll.bounds];
    self.imageView.contentMode = UIViewContentModeScaleAspectFit;
    self.imageView.userInteractionEnabled = YES;
    [self.scroll addSubview:self.imageView];
    self.scroll.contentSize = self.scroll.bounds.size;

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(12, 50, 40, 40);
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = [UIColor whiteColor];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    UIButton *save = [UIButton buttonWithType:UIButtonTypeSystem];
    save.frame = CGRectMake(self.view.bounds.size.width - 52, 50, 40, 40);
    [save setImage:[UIImage systemImageNamed:@"square.and.arrow.down"] forState:UIControlStateNormal];
    save.tintColor = [UIColor whiteColor];
    [save addTarget:self action:@selector(saveTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:save];

    UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    spinner.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
    spinner.color = [UIColor whiteColor];
    spinner.tag = 7100;
    [spinner startAnimating];
    [self.view addSubview:spinner];

    if (self.localPath.length) {
        UIImage *local = [UIImage imageWithContentsOfFile:self.localPath];
        if (local) { [self presentImage:local]; return; }
    }
    __weak typeof(self) weakSelf = self;
    if (self.url.length) {
        [LGMedia imageFor:self.url completion:^(UIImage *image) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (image) { [weakSelf presentImage:image]; return; }
                /* 服务端过期时回的是 JSON，不是图片，再确认一次 */
                NSString *addr = self.url;
                NSURL *checkURL = [NSURL URLWithString:addr];
                if (!checkURL) { LGToast(@"图片加载失败"); return; }
                __weak typeof(self) selfWeak = self;
                [[[NSURLSession sharedSession] dataTaskWithURL:checkURL completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                    BOOL gone = NO;
                    if (data.length && data.length < 4096) {
                        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
                        if ([obj isKindOfClass:[NSDictionary class]] && [obj[@"gone"] boolValue]) { gone = YES; }
                    }
                    dispatch_async(dispatch_get_main_queue(), ^{
                        typeof(self) host = selfWeak;
                        if (!gone) { LGToast(@"图片加载失败"); return; }
                        if (!host) { return; }
                        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"图片已过期"
                                                                                      message:@"这张图在服务器上的保留期已过，无法再查看"
                                                                               preferredStyle:UIAlertControllerStyleAlert];
                        [alert addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                            [host dismissViewControllerAnimated:YES completion:nil];
                        }]];
                        [host presentViewController:alert animated:YES completion:nil];
                    });
                }] resume];
            });
        }];
    }
}

- (void)presentImage:(UIImage *)image {
    [[self.view viewWithTag:7100] removeFromSuperview];
    self.imageView.image = image;
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = width * image.size.height / MAX(image.size.width, 1);
    self.imageView.frame = CGRectMake(0, 0, width, height);
    if (height < self.view.bounds.size.height) {
        self.imageView.center = CGPointMake(width / 2, self.view.bounds.size.height / 2);
    }
    self.scroll.contentSize = self.imageView.bounds.size;
}

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView { return self.imageView; }

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)saveTapped {
    if (!self.imageView.image) { return; }
    UIImageWriteToSavedPhotosAlbum(self.imageView.image, nil, nil, nil);
    LGToast(@"已保存到相册");
}

@end




@implementation LGFileExportHelper
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    gFileExportHelper = nil;
    LGToast(@"已保存到文件");
}
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    gFileExportHelper = nil;
}
@end
@implementation ChatCell

- (void)avatarTapped:(UITapGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateEnded && self.onAvatarTap) { self.onAvatarTap(); }
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if ([gestureRecognizer isKindOfClass:[UIPanGestureRecognizer class]]) {
        CGPoint v = [(UIPanGestureRecognizer *)gestureRecognizer velocityInView:self];
        return v.x < 0 && fabs(v.x) > fabs(v.y) * 1.35;
    }
    return YES;
}

/* 左滑露出「引用」，松手超过 42pt 触发，和旧聊一致 */
- (void)panQuote:(UIPanGestureRecognizer *)pan {
    CGFloat dx = [pan translationInView:self].x;
    if (pan.state == UIGestureRecognizerStateChanged) {
        CGFloat offset = MAX(-82, MIN(0, dx));
        self.contentView.transform = CGAffineTransformMakeTranslation(offset, 0);
        BOOL armed = offset < -42;
        [self showQuoteHint:armed visible:offset < -4];
    } else if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        CGPoint velocity = [pan velocityInView:self];
        CGFloat predicted = [pan translationInView:self].x + velocity.x * 0.15;
        CGFloat offsetNow = self.contentView.transform.tx;
        BOOL armed = offsetNow < -42 || predicted < -62;
        [self showQuoteHint:armed visible:NO];
        [UIView animateWithDuration:0.26 delay:0 usingSpringWithDamping:0.82 initialSpringVelocity:0 options:0 animations:^{
            self.contentView.transform = CGAffineTransformIdentity;
        } completion:nil];
        if (armed && pan.state == UIGestureRecognizerStateEnded) {
            UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
            [feedback impactOccurred];
            if (self.onSwipeQuote) { self.onSwipeQuote(); }
        }
    }
}

- (void)showQuoteHint:(BOOL)armed visible:(BOOL)visible {
    UIView *hint = [self viewWithTag:9830];
    if (!hint) {
        hint = [[UIView alloc] initWithFrame:CGRectMake(self.bounds.size.width - 90, 0, 76, self.bounds.size.height)];
        hint.tag = 9830;
        hint.userInteractionEnabled = NO;
        UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(6, 0, 20, 20)];
        icon.image = [UIImage systemImageNamed:@"text.quote"];
        icon.tintColor = M3Primary();
        icon.tag = 9831;
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [hint addSubview:icon];
        UILabel *label = LBL(CGRectMake(30, 0, 46, 20), @"引用", 10.5, UIFontWeightSemibold, M3Primary());
        label.tag = 9832;
        [hint addSubview:label];
        [self addSubview:hint];
    }
    UIImageView *icon = [hint viewWithTag:9831];
    UILabel *label = [hint viewWithTag:9832];
    CGFloat cy = self.bounds.size.height / 2 - 10;
    icon.frame = CGRectMake(6, cy, 20, 20);
    label.frame = CGRectMake(30, cy, 46, 20);
    label.text = armed ? @"松手引用" : @"引用";
    hint.alpha = visible ? 1 : 0;
    [self bringSubviewToFront:hint];
}

- (void)setAudioPlaying:(BOOL)playing {
    _audioPlaying = playing;
    if (!self.audioBars.subviews.count) { return; }
    NSArray *bars = self.audioBars.subviews;
    if (!playing) {
        for (UIView *bar in bars) {
            [bar.layer removeAllAnimations];
            bar.transform = CGAffineTransformIdentity;
        }
        return;
    }
    /* 播放时每根竖条各自上下跳，看得出来在播 */
    for (NSInteger i = 0; i < (NSInteger)bars.count; i++) {
        UIView *bar = bars[i];
        [bar.layer removeAllAnimations];
        bar.transform = CGAffineTransformIdentity;
        bar.layer.anchorPoint = CGPointMake(0.5, 0.5);
        CABasicAnimation *anim = [CABasicAnimation animationWithKeyPath:@"transform.scale.y"];
        anim.fromValue = @(0.45);
        anim.toValue = @(1.5);
        anim.duration = 0.34 + 0.06 * (i % 3);
        anim.autoreverses = YES;
        anim.repeatCount = HUGE_VALF;
        anim.beginTime = CACurrentMediaTime() + 0.07 * i;
        anim.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [bar.layer addAnimation:anim forKey:@"lg.audio.playing"];
    }
}

- (void)configureAudio:(BOOL)isAudio message:(NSDictionary *)message mine:(BOOL)mine {
    self.audioGradient.hidden = !isAudio;
    self.audioBars.hidden = !isAudio;
    self.audioIcon.hidden = !isAudio;
    self.audioTime.hidden = !isAudio;
    self.textLabel2.hidden = isAudio;
    if (!isAudio) {
        self.bubble.layer.cornerRadius = 16;
        self.bubble.clipsToBounds = NO;
        return;
    }
    self.bubble.layer.cornerRadius = 21;
    self.bubble.clipsToBounds = YES;
    self.bubble.backgroundColor = [UIColor clearColor];
    self.audioGradient.frame = self.bubble.bounds;
    self.audioGradient.cornerRadius = 21;
    /* 简约风：和文字气泡同色，不再用彩色渐变 */
    UIColor *flat = mine ? M3BubbleMine() : M3BubbleOther();
    self.audioGradient.colors = @[(id)flat.CGColor, (id)flat.CGColor];
    self.audioIcon.frame = CGRectMake(12, 12, 18, 18);
    self.audioTime.frame = CGRectMake(36, 11, 44, 20);
    NSDictionary *audio = [message[@"audio"] isKindOfClass:[NSDictionary class]] ? message[@"audio"] : @{};
    double duration = [audio[@"duration"] doubleValue];
    if (duration <= 0) { duration = [message[@"vdur"] doubleValue]; }
    self.audioTime.text = duration > 0 ? [NSString stringWithFormat:@"%d″", (int)round(duration)] : @"语音";
    self.audioBars.frame = CGRectMake(82, 10, 26, 22);
    [self.audioBars.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    CGFloat heights[6] = {8, 15, 19, 12, 17, 9};
    UIColor *barColor = mine ? M3BubbleMineInk() : M3BubbleOtherInk();
    for (NSInteger i = 0; i < 6; i++) {
        UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(i * 4, 22 - heights[i], 2.5, heights[i])];
        bar.backgroundColor = [barColor colorWithAlphaComponent:0.85];
        bar.layer.cornerRadius = 1.2;
        [self.audioBars addSubview:bar];
    }
    if (_audioPlaying) { self.audioPlaying = YES; }
}

- (void)showUploadRing:(double)progress {
    if (!self.ringLayer) {
        CAShapeLayer *ring = [CAShapeLayer layer];
        ring.strokeColor = [UIColor whiteColor].CGColor;
        ring.fillColor = [UIColor colorWithWhite:0 alpha:0.30].CGColor;
        ring.lineWidth = 3;
        [self.bubble.layer addSublayer:ring];
        self.ringLayer = ring;
        UILabel *label = LBL(CGRectZero, @"", 12, UIFontWeightSemibold, [UIColor whiteColor]);
        label.textAlignment = NSTextAlignmentCenter;
        label.tag = 901;
        [self.bubble addSubview:label];
    }
    CGRect bounds = self.bubble.bounds;
    self.ringLayer.frame = bounds;
    CGFloat radius = MIN(bounds.size.width, bounds.size.height) / 2 - 10;
    UIBezierPath *path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(bounds.size.width / 2, bounds.size.height / 2)
                                                        radius:radius startAngle:-M_PI_2
                                                      endAngle:M_PI_2 * 3 clockwise:YES];
    self.ringLayer.path = path.CGPath;
    self.ringLayer.strokeEnd = MAX(0.02, MIN(1.0, progress));
    UILabel *label = [self.bubble viewWithTag:901];
    label.frame = bounds;
    label.text = [NSString stringWithFormat:@"%.0f%%", progress * 100];
    self.ringLayer.hidden = NO;
    label.hidden = NO;
}

- (void)hideUploadRing {
    self.ringLayer.hidden = YES;
    [self.bubble viewWithTag:901].hidden = YES;
}

- (void)fileHit:(id)sender {
    if (self.fileExpired) { [ChatCell presentGoneAlert]; return; }
    NSString *u = AbsoluteURL(STR(self.filePayload[@"url"]));
    if (!u.length) { return; }
    if (self.fileDownloading) { return; }
    self.fileDownloading = YES;
    UIView *box = [self.contentView viewWithTag:8870];
    UIView *ring = [box viewWithTag:8877];
    UIImageView *arrow = (UIImageView *)[box viewWithTag:8874];
    ring.hidden = NO;
    arrow.hidden = YES;
    CAShapeLayer *arc = (CAShapeLayer *)ring.layer.sublayers.firstObject;
    arc.strokeEnd = 0.75;
    CABasicAnimation *spin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    spin.fromValue = @0;
    spin.toValue = @(M_PI * 2);
    spin.duration = 0.9;
    spin.repeatCount = HUGE_VALF;
    [ring.layer addAnimation:spin forKey:@"spin"];

    NSURL *url = [NSURL URLWithString:u];
    __weak ChatCell *weakSelf = self;
    NSURLSessionDownloadTask *task = [[NSURLSession sharedSession] downloadTaskWithURL:url
                                                                     completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            ChatCell *cell_ = weakSelf;
            if (!cell_) { return; }
            cell_.fileDownloading = NO;
            [ring.layer removeAnimationForKey:@"spin"];
            ring.hidden = YES;
            arrow.hidden = NO;
            arc.strokeEnd = 0.05;
            if (error || !location) { LGToast(@"文件下载失败"); return; }
            NSString *name = STR(cell_.filePayload[@"name"]);
            if (!name.length) { name = @"file"; }
            NSString *dest = [NSTemporaryDirectory() stringByAppendingPathComponent:name];
            [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
            NSError *moveError = nil;
            [[NSFileManager defaultManager] moveItemAtURL:location toURL:[NSURL fileURLWithPath:dest] error:&moveError];
            if (moveError) { LGToast(@"文件保存失败"); return; }
            /* 服务端过期时会回一段 JSON：{"ok":false,"error":"文件已过期","gone":true} */
            NSFileHandle *fh = [NSFileHandle fileHandleForReadingAtPath:dest];
            NSData *head = [fh readDataOfLength:512];
            [fh closeFile];
            NSString *headText = [[NSString alloc] initWithData:head encoding:NSUTF8StringEncoding];
            if (headText.length && [headText containsString:@"\"gone\":true"]) {
                [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
                cell_.fileExpired = YES;
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFileGone" object:nil
                                                                  userInfo:@{@"url": STR(cell_.filePayload[@"url"]) ?: @""}];
                [ChatCell presentGoneAlert];
                return;
            }
            [ChatCell presentFileOptions:[NSURL fileURLWithPath:dest]];
        });
    }];
    [task resume];
}

+ (void)presentGoneAlert {
    UIViewController *host = UIApplication.sharedApplication.keyWindow.rootViewController;
    while (host.presentedViewController) { host = host.presentedViewController; }
    if (!host) { return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"文件已过期"
                                                                  message:@"这个文件在服务器上的保留期已过，无法再次下载"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [host presentViewController:alert animated:YES completion:nil];
}

+ (void)presentFileOptions:(NSURL *)fileURL {
    UIViewController *host = UIApplication.sharedApplication.keyWindow.rootViewController;
    while (host.presentedViewController) { host = host.presentedViewController; }
    if (!host) { return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:fileURL.lastPathComponent
                                                                  message:@"文件已下载"
                                                           preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"保存到文件" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        LGFileExportHelper *helper = [[LGFileExportHelper alloc] init];
        gFileExportHelper = helper;
        UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForExportingURLs:@[fileURL] asCopy:YES];
        picker.delegate = helper;
        [host presentViewController:picker animated:YES completion:nil];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"用其他程序打开" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[fileURL] applicationActivities:nil];
        share.popoverPresentationController.sourceView = host.view;
        [host presentViewController:share animated:YES completion:nil];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [host presentViewController:sheet animated:YES completion:nil];
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.filePayload = nil;
    self.fileDownloading = NO;
    self.contentView.transform = CGAffineTransformIdentity;
    UIView *hint = [self viewWithTag:9830];
    hint.alpha = 0;
    self.onSwipeQuote = nil;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (!self) { return nil; }
    /* 左滑引用：私聊、群聊都要能用，手势挂在 cell 自身 */
    UIPanGestureRecognizer *quotePan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panQuote:)];
    quotePan.delegate = self;
    quotePan.maximumNumberOfTouches = 1;
    [self addGestureRecognizer:quotePan];
    self.backgroundColor = [UIColor clearColor];
    self.selectionStyle = UITableViewCellSelectionStyleNone;

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.avatarView.backgroundColor = M3High();
    self.avatarView.layer.cornerRadius = 16;
    self.avatarView.layer.cornerCurve = kCACornerCurveContinuous;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    self.avatarView.userInteractionEnabled = YES;
    UITapGestureRecognizer *patTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(patTapped)];
    patTap.numberOfTapsRequired = 2;
    [self.avatarView addGestureRecognizer:patTap];
    [self.contentView addSubview:self.avatarView];

    self.avatarInitial = LBL(CGRectZero, @"", 14, UIFontWeightSemibold, M3Primary());
    self.avatarInitial.textAlignment = NSTextAlignmentCenter;
    [self.avatarView addSubview:self.avatarInitial];

    self.nameLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, M3Variant());
    [self.contentView addSubview:self.nameLabel];

    self.roleBadge = LBL(CGRectZero, @"群主", 9, UIFontWeightSemibold, [UIColor whiteColor]);
    self.roleBadge.textAlignment = NSTextAlignmentCenter;
    self.roleBadge.backgroundColor = M3Primary();
    self.roleBadge.layer.cornerRadius = 7;
    self.roleBadge.layer.cornerCurve = kCACornerCurveContinuous;
    self.roleBadge.clipsToBounds = YES;
    self.roleBadge.hidden = YES;
    [self.contentView addSubview:self.roleBadge];

    self.roleBadge2 = LBL(CGRectZero, @"群主", 9, UIFontWeightSemibold, [UIColor whiteColor]);
    self.roleBadge2.textAlignment = NSTextAlignmentCenter;
    self.roleBadge2.backgroundColor = M3Primary();
    self.roleBadge2.layer.cornerRadius = 7;
    self.roleBadge2.layer.cornerCurve = kCACornerCurveContinuous;
    self.roleBadge2.clipsToBounds = YES;
    self.roleBadge2.hidden = YES;
    [self.contentView addSubview:self.roleBadge2];

    self.bubble = [[UIView alloc] initWithFrame:CGRectZero];
    self.bubble.layer.cornerRadius = 16;
    self.bubble.layer.cornerCurve = kCACornerCurveContinuous;
    [self.contentView addSubview:self.bubble];

    self.textLabel2 = LBL(CGRectZero, @"", 15, UIFontWeightRegular, M3OnSurface());
    self.textLabel2.numberOfLines = 0;
    [self.bubble addSubview:self.textLabel2];

    self.audioGradient = [CAGradientLayer layer];
    self.audioGradient.startPoint = CGPointMake(0, 0);
    self.audioGradient.endPoint = CGPointMake(1, 1);
    self.audioGradient.hidden = YES;
    [self.bubble.layer addSublayer:self.audioGradient];

    self.audioBars = [[UIView alloc] initWithFrame:CGRectZero];
    self.audioBars.hidden = YES;
    self.audioBars.backgroundColor = [UIColor clearColor];
    [self.bubble addSubview:self.audioBars];

    self.cardAvatar = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.cardAvatar.hidden = YES;
    self.cardAvatar.contentMode = UIViewContentModeScaleAspectFill;
    self.cardAvatar.clipsToBounds = YES;
    self.cardAvatar.backgroundColor = M3PrimaryContainer();
    [self.bubble addSubview:self.cardAvatar];

    self.cardInitial = LBL(CGRectZero, @"", 15, UIFontWeightSemibold, M3Primary());
    self.cardInitial.textAlignment = NSTextAlignmentCenter;
    self.cardInitial.hidden = YES;
    [self.bubble addSubview:self.cardInitial];

    self.audioIcon = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.audioIcon.image = [UIImage systemImageNamed:@"waveform"];
    self.audioIcon.tintColor = [UIColor whiteColor];
    self.audioIcon.hidden = YES;
    [self.bubble addSubview:self.audioIcon];

    self.audioTime = LBL(CGRectZero, @"", 13, UIFontWeightSemibold, [UIColor whiteColor]);
    self.audioTime.hidden = YES;
    [self.bubble addSubview:self.audioTime];

    self.mediaView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.mediaView.contentMode = UIViewContentModeScaleAspectFill;
    self.mediaView.clipsToBounds = YES;
    self.mediaView.layer.cornerRadius = 14;
    self.mediaView.layer.cornerCurve = kCACornerCurveContinuous;
    [self.bubble addSubview:self.mediaView];

    self.metaLabel = LBL(CGRectZero, @"", 10.5, UIFontWeightRegular, M3Variant());
    self.metaLabel.userInteractionEnabled = YES;
    [self.metaLabel addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(metaTapped)]];
    [self.contentView addSubview:self.metaLabel];
    self.readBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.readBar.hidden = YES;
    self.readBar.userInteractionEnabled = YES;
    /* 点已读人头像同样打开"谁读了/谁没读" */
    [self.readBar addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(readBarTapped)]];
    [self.contentView addSubview:self.readBar];

    self.recallLabel = LBL(CGRectZero, @"", 11, UIFontWeightRegular, M3Variant());
    self.recallLabel.textAlignment = NSTextAlignmentCenter;
    self.recallLabel.hidden = YES;
    [self.contentView addSubview:self.recallLabel];

    self.reactionLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, M3Variant());
    self.reactionLabel.userInteractionEnabled = YES;
    self.reactionLabel.hidden = YES;
    UITapGestureRecognizer *reactTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(reactTapped)];
    [self.reactionLabel addGestureRecognizer:reactTap];
    [self.contentView addSubview:self.reactionLabel];

    self.quoteView = [[UIView alloc] initWithFrame:CGRectZero];
    self.quoteView.backgroundColor = M3High();
    self.quoteView.layer.cornerRadius = 8;
    self.quoteView.layer.cornerCurve = kCACornerCurveContinuous;
    self.quoteView.hidden = YES;
    self.quoteView.userInteractionEnabled = YES;
    UITapGestureRecognizer *quoteTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(quoteTapped)];
    [self.quoteView addGestureRecognizer:quoteTap];
    [self.contentView addSubview:self.quoteView];

    UIView *accent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 3, 28)];
    accent.backgroundColor = M3Primary();
    accent.layer.cornerRadius = 1.5;
    accent.tag = 8800;
    [self.quoteView addSubview:accent];

    self.quoteLabel = LBL(CGRectMake(10, 4, 0, 24), @"", 11, UIFontWeightRegular, M3Variant());
    self.quoteLabel.tag = 8801;
    [self.quoteView addSubview:self.quoteLabel];

    self.replyBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.replyBar.backgroundColor = [UIColor clearColor];
    self.replyBar.hidden = YES;
    [self.contentView addSubview:self.replyBar];

    NSArray *quick = @[@"❤️", @"😂", @"👍"];
    for (NSUInteger i = 0; i < quick.count; i++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.frame = CGRectMake(i * 32, 2, 28, 28);
        button.tag = 8100 + i;
        button.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightRegular];
        [button setTitle:quick[i] forState:UIControlStateNormal];
        [button addTarget:self action:@selector(imageEmojiTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.replyBar addSubview:button];
    }

    self.replyField = [UIButton buttonWithType:UIButtonTypeSystem];
    self.replyField.frame = CGRectMake(102, 2, 150, 28);
    self.replyField.backgroundColor = M3High();
    self.replyField.layer.cornerRadius = 14;
    self.replyField.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.replyField.contentEdgeInsets = UIEdgeInsetsMake(0, 10, 0, 10);
    [self.replyField setTitle:@"说点什么…" forState:UIControlStateNormal];
    [self.replyField setTitleColor:M3Variant() forState:UIControlStateNormal];
    self.replyField.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    [self.replyField addTarget:self action:@selector(imageReplyTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.replyBar addSubview:self.replyField];

    return self;
}

- (void)imageEmojiTapped:(UIButton *)sender {
    NSInteger index = sender.tag - 8100;
    NSArray *quick = @[@"❤️", @"😂", @"👍"];
    if (index >= 0 && index < (NSInteger)quick.count && self.onImageEmoji) { self.onImageEmoji(quick[index]); }
}

- (void)imageReplyTapped {
    if (self.onImageReply) { self.onImageReply(); }
}

- (void)patTapped {
    if (self.onPat) { self.onPat(); }
}

- (void)metaTapped {
    if (self.onReadTap) { self.onReadTap(); }
}

- (void)readBarTapped {
    if (self.onReadTap) { self.onReadTap(); }
}

- (void)quoteTapped {
    if (self.onQuoteTap) { self.onQuoteTap(self.quoteMessageId); }
}

- (void)reactTapped {
    if (self.onReact) { self.onReact(); }
}

@end
