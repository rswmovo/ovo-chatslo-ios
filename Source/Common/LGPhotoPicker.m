#import "LGPhotoPicker.h"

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
