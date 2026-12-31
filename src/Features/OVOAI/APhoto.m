#import "ACore.h"
#import <Photos/Photos.h>

#pragma mark - 相册选择器

@interface APhotoCell : UICollectionViewCell
@property (nonatomic, strong) UIImageView *iv;
@property (nonatomic, strong) UIView *ring;
@property (nonatomic, strong) UILabel *num;
@end

@implementation APhotoCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _iv = [UIImageView new];
        _iv.contentMode = UIViewContentModeScaleAspectFill;
        _iv.clipsToBounds = YES;
        _iv.backgroundColor = ASurfaceHigh();
        ARound(_iv, 8);
        [self.contentView addSubview:_iv];

        _ring = [UIView new];
        _ring.backgroundColor = [UIColor clearColor];
        _ring.layer.borderWidth = 2.5;
        _ring.layer.borderColor = APrimary().CGColor;
        ARound(_ring, 10);
        _ring.hidden = YES;
        [self.contentView addSubview:_ring];

        _num = ALabel(CGRectZero, @"", 10, UIFontWeightBold, AOnPrimary());
        _num.textAlignment = NSTextAlignmentCenter;
        _num.backgroundColor = APrimary();
        _num.hidden = YES;
        [self.contentView addSubview:_num];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _iv.frame = self.contentView.bounds;
    _ring.frame = self.contentView.bounds;
    _num.frame = CGRectMake(self.contentView.bounds.size.width - 26, 6, 20, 20);
    ARound(_num, 10);
}

@end

@interface APhotoPicker : UIViewController <UICollectionViewDelegate, UICollectionViewDataSource>
@property (nonatomic, copy) void (^onPick)(UIImage *img);
@property (nonatomic, copy) void (^onCancel)(void);
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) PHFetchResult *assets;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *selected;
@property (nonatomic, strong) UIButton *sendBtn;
@property (nonatomic, strong) UIView *denyView;
@property (nonatomic, strong) UILabel *hint;
@end

@implementation APhotoPicker

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ASurface();
    _selected = [NSMutableArray array];

    UIView *bar = [UIView new];
    bar.backgroundColor = ASurfaceTop();
    bar.tag = 1;
    [self.view addSubview:bar];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = AText();
    close.tag = 2;
    [close addTarget:self action:@selector(cancel) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:close];

    UILabel *t = ALabel(CGRectZero, @"选择照片", 16, UIFontWeightBold, AText());
    t.textAlignment = NSTextAlignmentCenter;
    t.tag = 3;
    [bar addSubview:t];

    _hint = ALabel(CGRectZero, @"往下滑可以看更多", 11, UIFontWeightRegular, ASub());
    _hint.textAlignment = NSTextAlignmentCenter;
    _hint.tag = 4;
    [bar addSubview:_hint];

    UICollectionViewFlowLayout *fl = [UICollectionViewFlowLayout new];
    CGFloat gap = 3;
    CGFloat w = (self.view.bounds.size.width - gap * 5) / 4.0;
    fl.itemSize = CGSizeMake(w, w);
    fl.minimumInteritemSpacing = gap;
    fl.minimumLineSpacing = gap;
    fl.sectionInset = UIEdgeInsetsMake(gap, gap, gap, gap);

    _grid = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:fl];
    _grid.backgroundColor = [UIColor clearColor];
    _grid.delegate = self;
    _grid.dataSource = self;
    _grid.tag = 5;
    [_grid registerClass:[APhotoCell class] forCellWithReuseIdentifier:@"ph"];
    [self.view addSubview:_grid];

    UIView *foot = [UIView new];
    foot.backgroundColor = ASurfaceTop();
    foot.tag = 6;
    [self.view addSubview:foot];

    _sendBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_sendBtn setTitle:@"发送" forState:UIControlStateNormal];
    _sendBtn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [_sendBtn setTitleColor:AOnPrimary() forState:UIControlStateNormal];
    _sendBtn.backgroundColor = APrimary();
    ARound(_sendBtn, 20);
    _sendBtn.tag = 7;
    _sendBtn.alpha = 0.4;
    _sendBtn.enabled = NO;
    [_sendBtn addTarget:self action:@selector(send) forControlEvents:UIControlEventTouchUpInside];
    [foot addSubview:_sendBtn];

    [self checkPermission];
}

- (void)checkPermission {
    PHAuthorizationStatus st = [PHPhotoLibrary authorizationStatusForAccessLevel:PHAccessLevelReadWrite];
    if (st == PHAuthorizationStatusAuthorized || st == PHAuthorizationStatusLimited) { [self loadAssets]; return; }
    if (st == PHAuthorizationStatusDenied || st == PHAuthorizationStatusRestricted) { [self showDeny]; return; }
    __weak APhotoPicker *ws = self;
    [PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelReadWrite
                                               handler:^(PHAuthorizationStatus s) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (s == PHAuthorizationStatusAuthorized || s == PHAuthorizationStatusLimited) [ws loadAssets];
            else [ws showDeny];
        });
    }];
}

- (void)showDeny {
    if (_denyView) return;
    _denyView = [UIView new];
    _denyView.backgroundColor = ASurface();
    _denyView.tag = 8;
    [self.view addSubview:_denyView];

    UILabel *a = ALabel(CGRectZero, @"没有相册权限", 17, UIFontWeightBold, AText());
    a.textAlignment = NSTextAlignmentCenter;
    a.tag = 81;
    [_denyView addSubview:a];

    UILabel *b = ALabel(CGRectZero, @"去系统设置里把「照片」权限打开，就能在这里选图", 12,
                        UIFontWeightRegular, ASub());
    b.numberOfLines = 0;
    b.textAlignment = NSTextAlignmentCenter;
    b.tag = 82;
    [_denyView addSubview:b];

    UIButton *go = [UIButton buttonWithType:UIButtonTypeCustom];
    [go setTitle:@"去设置" forState:UIControlStateNormal];
    go.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [go setTitleColor:AOnPrimary() forState:UIControlStateNormal];
    go.backgroundColor = APrimary();
    ARound(go, 18);
    go.tag = 83;
    [go addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
    [_denyView addSubview:go];

    [self.view setNeedsLayout];
}

- (void)openSettings {
    NSURL *u = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
    if (u) [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
}

- (void)loadAssets {
    PHFetchOptions *o = [PHFetchOptions new];
    o.sortDescriptors = @[ [NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO] ];
    o.fetchLimit = 400;
    _assets = [PHAsset fetchAssetsWithMediaType:PHAssetMediaTypeImage options:o];
    _hint.text = [NSString stringWithFormat:@"共 %ld 张 · 往下滑可以看更多", (long)_assets.count];
    [_grid reloadData];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;
    CGFloat barH = safe.top + 50;
    [self.view viewWithTag:1].frame = CGRectMake(0, 0, w, barH);
    [self.view viewWithTag:2].frame = CGRectMake(8, safe.top + 7, 36, 36);
    [self.view viewWithTag:3].frame = CGRectMake(50, safe.top + 8, w - 100, 20);
    [self.view viewWithTag:4].frame = CGRectMake(50, safe.top + 28, w - 100, 14);

    CGFloat footH = safe.bottom + 58;
    [self.view viewWithTag:6].frame = CGRectMake(0, h - footH, w, footH);
    _sendBtn.frame = CGRectMake(w - 14 - 96, 10, 96, 40);

    _grid.frame = CGRectMake(0, barH, w, h - barH - footH);
    _denyView.frame = CGRectMake(0, barH, w, h - barH);
    [_denyView viewWithTag:81].frame = CGRectMake(20, 80, w - 40, 24);
    [_denyView viewWithTag:82].frame = CGRectMake(30, 112, w - 60, 40);
    [_denyView viewWithTag:83].frame = CGRectMake((w - 140) / 2, 168, 140, 40);
}

- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)s {
    return (NSInteger)_assets.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    APhotoCell *c = [cv dequeueReusableCellWithReuseIdentifier:@"ph" forIndexPath:ip];
    PHAsset *a = _assets[(NSUInteger)ip.item];
    c.iv.image = nil;
    c.iv.backgroundColor = ASurfaceHigh();
    CGSize tgt = CGSizeMake(220, 220);
    [[PHImageManager defaultManager] requestImageForAsset:a
                                               targetSize:tgt
                                              contentMode:PHImageContentModeAspectFill
                                                  options:nil
                                            resultHandler:^(UIImage *img, NSDictionary *info) {
        if (img) c.iv.image = img;
    }];
    NSInteger idx = [_selected indexOfObject:@(ip.item)];
    c.ring.hidden = (idx == NSNotFound);
    c.num.hidden = (idx == NSNotFound);
    c.num.text = idx == NSNotFound ? @"" : [NSString stringWithFormat:@"%ld", (long)(idx + 1)];
    return c;
}

- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)ip {
    if ([_selected containsObject:@(ip.item)]) [_selected removeObject:@(ip.item)];
    else {
        if (_selected.count >= 4) { AToast(@"一次最多选 4 张"); return; }
        [_selected addObject:@(ip.item)];
    }
    [cv reloadItemsAtIndexPaths:@[ ip ]];
    _sendBtn.enabled = _selected.count > 0;
    _sendBtn.alpha = _selected.count > 0 ? 1 : 0.4;
    [_sendBtn setTitle:_selected.count ? [NSString stringWithFormat:@"发送 %ld", (long)_selected.count] : @"发送"
             forState:UIControlStateNormal];
}

- (void)cancel {
    if (_onCancel) _onCancel();
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)send {
    if (!_selected.count) return;
    PHAsset *a = _assets[(NSUInteger)_selected.firstObject.integerValue];
    PHImageRequestOptions *o = [PHImageRequestOptions new];
    o.networkAccessAllowed = YES;
    o.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
    __weak APhotoPicker *ws = self;
    [[PHImageManager defaultManager] requestImageForAsset:a
                                               targetSize:CGSizeMake(1400, 1400)
                                              contentMode:PHImageContentModeAspectFit
                                                  options:o
                                            resultHandler:^(UIImage *img, NSDictionary *info) {
        if (!img) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (ws.onPick) ws.onPick(img);
            [ws dismissViewControllerAnimated:YES completion:nil];
        });
    }];
}

@end

@implementation APhotoSheet
+ (void)presentFrom:(UIViewController *)host pick:(void (^)(UIImage *))pick cancel:(void (^)(void))cancel {
    if (!host) return;
    APhotoPicker *p = [APhotoPicker new];
    p.onPick = pick;
    p.onCancel = cancel;
    p.modalPresentationStyle = UIModalPresentationFullScreen;
    [host presentViewController:p animated:YES completion:nil];
}
@end
