#import "StickerPanel.h"

@implementation StickerPanel

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Container();
    [self.view addSubview:LBL(CGRectMake(20, 18, 200, 26), @"表情", 18, UIFontWeightBold, M3OnSurface())];
    UIButton *close = BTN(CGRectMake(self.view.bounds.size.width - 78, 16, 58, 32), @"关闭", self, @selector(closeTapped));
    [self.view addSubview:close];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.itemSize = CGSizeMake(70, 70);
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 12;
    layout.sectionInset = UIEdgeInsetsMake(16, 20, 16, 20);
    self.grid = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    self.grid.backgroundColor = [UIColor clearColor];
    self.grid.dataSource = self;
    self.grid.delegate = self;
    [self.grid registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"sticker"];
    [self.view addSubview:self.grid];

    self.stickers = @[];
    [self loadStickers];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.grid.frame = CGRectMake(0, 56, self.view.bounds.size.width, self.view.bounds.size.height - 56 - 20);
}

- (void)loadStickers {
    static NSArray *cachedList = nil;
    static CFAbsoluteTime cachedAt = 0;
    if (cachedList.count && (CFAbsoluteTimeGetCurrent() - cachedAt) < 60) {
        self.stickers = cachedList;
        [self.grid reloadData];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *list = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        if (!list.count && error) {
            [self_ loadFallback];
            return;
        }
        if (!list.count) { [self_ loadFallback]; return; }
        self_.stickers = list;
        cachedList = list;
        cachedAt = CFAbsoluteTimeGetCurrent();
        NSMutableArray *urls = [NSMutableArray array];
        for (NSDictionary *st in list) { if ([st isKindOfClass:[NSDictionary class]]) { NSString *u = AbsoluteURL(st[@"url"]); if (u.length) { [urls addObject:u]; } } }
        [LGMedia prefetch:urls limit:30];
        [self_.grid reloadData];
    }];
}

- (void)loadFallback {
    NSArray *names = @[@"😀", @"😂", @"🥰", @"😎", @"🤔", @"😭", @"👍", @"🎉"];
    NSMutableArray *mocks = [NSMutableArray array];
    for (NSString *name in names) { [mocks addObject:@{@"emoji": name}]; }
    self.stickers = mocks;
    [self.grid reloadData];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.stickers.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"sticker" forIndexPath:indexPath];
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }
    cell.contentView.backgroundColor = M3High();
    cell.contentView.layer.cornerRadius = 14;
    cell.contentView.layer.cornerCurve = kCACornerCurveContinuous;

    NSDictionary *sticker = self.stickers[indexPath.item];
    if (![sticker isKindOfClass:[NSDictionary class]]) { sticker = @{}; }
    NSString *emoji = STR(sticker[@"emoji"]);
    if (emoji.length) {
        UILabel *label = LBL(cell.contentView.bounds, emoji, 34, UIFontWeightRegular, M3OnSurface());
        label.textAlignment = NSTextAlignmentCenter;
        [cell.contentView addSubview:label];
        return cell;
    }
    UIImageView *image = [[UIImageView alloc] initWithFrame:CGRectInset(cell.contentView.bounds, 8, 8)];
    image.contentMode = UIViewContentModeScaleAspectFit;
    [cell.contentView addSubview:image];
    NSString *url = AbsoluteURL(sticker[@"url"]);
    if (url.length) { [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }]; }
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *sticker = self.stickers[indexPath.item];
    if (self.onPick) { self.onPick(sticker); }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
