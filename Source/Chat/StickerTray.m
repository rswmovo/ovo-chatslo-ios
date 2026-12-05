#import "StickerTray.h"

@implementation StickerTray

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = M3Container();
        self.layer.cornerRadius = 20;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
        layout.itemSize = CGSizeMake(42, 42);
        layout.minimumInteritemSpacing = 6;
        layout.minimumLineSpacing = 6;
        layout.sectionInset = UIEdgeInsetsMake(8, 10, 8, 10);
        layout.scrollDirection = UICollectionViewScrollDirectionVertical;
        self.grid = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
        self.grid.backgroundColor = [UIColor clearColor];
        self.grid.dataSource = self;
        self.grid.delegate = self;
        self.grid.showsVerticalScrollIndicator = NO;
        [self.grid registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"tray"];
        [self addSubview:self.grid];
        NSMutableArray *presets = [NSMutableArray array];
        [presets addObject:@{@"dice": @YES, @"badge": @"动态", @"preset": @YES}];
        for (NSString *emoji in LGPresetEmojis()) {
            [presets addObject:@{@"emoji": emoji, @"preset": @YES}];
        }
        self.stickers = presets;
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.grid.frame = self.bounds;
}

- (void)reload {
    static NSArray *cached = nil;
    static CFAbsoluteTime cachedAt = 0;
    if (cached.count && (CFAbsoluteTimeGetCurrent() - cachedAt) < 120) {
        self.stickers = cached;
        [self.grid reloadData];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *list = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        if (!list.count && !error) {
            NSArray *packs = [json[@"packs"] isKindOfClass:[NSArray class]] ? json[@"packs"] : @[];
            NSMutableArray *flat = [NSMutableArray array];
            for (NSDictionary *pack in packs) {
                NSArray *items = [pack[@"stickers"] isKindOfClass:[NSArray class]] ? pack[@"stickers"] : @[];
                [flat addObjectsFromArray:items];
            }
            list = flat;
        }
        NSMutableArray *merged = [NSMutableArray array];
        [merged addObject:@{@"dice": @YES, @"badge": @"动态", @"preset": @YES}];
        for (NSDictionary *item in list) {
            NSString *emoji = STR(item[@"emoji"]);
            if (emoji.length && [LGPresetEmojis() containsObject:emoji]) { continue; }
            [merged addObject:item];
        }
        for (NSString *emoji in LGPresetEmojis()) {
            [merged addObject:@{@"emoji": emoji, @"preset": @YES}];
        }
        list = merged;
        cached = list; cachedAt = CFAbsoluteTimeGetCurrent();
        dispatch_async(dispatch_get_main_queue(), ^{
            self_.stickers = list;
            [self_.grid reloadData];
        });
    }];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.stickers.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"tray" forIndexPath:indexPath];
    UIImageView *image = [cell.contentView viewWithTag:1000];
    UILabel *emojiLabel = [cell.contentView viewWithTag:1001];
    UILabel *badge = [cell.contentView viewWithTag:1002];
    if (!image) {
        cell.contentView.backgroundColor = M3High();
        cell.contentView.layer.cornerRadius = 10;
        cell.contentView.clipsToBounds = YES;
        image = [[UIImageView alloc] initWithFrame:CGRectZero];
        image.tag = 1000;
        image.contentMode = UIViewContentModeScaleAspectFill;
        image.clipsToBounds = YES;
        [cell.contentView addSubview:image];
        emojiLabel = LBL(CGRectZero, @"", 24, UIFontWeightRegular, M3OnSurface());
        emojiLabel.tag = 1001;
        emojiLabel.textAlignment = NSTextAlignmentCenter;
        [cell.contentView addSubview:emojiLabel];
        badge = LBL(CGRectZero, @"", 8, UIFontWeightSemibold, [UIColor whiteColor]);
        badge.tag = 1002;
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [UIColor colorWithRed:1.0 green:0.36 blue:0.20 alpha:1.0];
        badge.layer.cornerRadius = 5;
        badge.layer.masksToBounds = YES;
        [cell.contentView addSubview:badge];
    }
    NSDictionary *sticker = self.stickers[indexPath.item];
    badge.hidden = YES;
    image.frame = CGRectMake(3, 3, 36, 36);
    emojiLabel.frame = CGRectMake(0, 5, 42, 32);
    if ([sticker[@"dice"] boolValue]) {
        image.hidden = YES;
        image.image = nil;
        emojiLabel.hidden = NO;
        emojiLabel.text = @"🎲";
        badge.hidden = NO;
        badge.text = STR(sticker[@"badge"]);
        badge.frame = CGRectMake(22, 1, 22, 11);
        return cell;
    }
    NSString *emoji = STR(sticker[@"emoji"]);
    if (emoji.length) {
        image.hidden = YES;
        image.image = nil;
        emojiLabel.hidden = NO;
        emojiLabel.text = emoji;
    } else {
        emojiLabel.hidden = YES;
        image.hidden = NO;
        NSString *url = AbsoluteURL(sticker[@"url"]);
        image.image = nil;
        if (url.length) {
            [LGMedia imageFor:url completion:^(UIImage *img) {
                if (img) {
                    UICollectionViewCell *liveCell = [collectionView cellForItemAtIndexPath:indexPath];
                    if (liveCell) { ((UIImageView *)[liveCell.contentView viewWithTag:1000]).image = img; }
                }
            }];
        }
    }
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *sticker = self.stickers[indexPath.item];
    if ([sticker[@"dice"] boolValue]) { if (self.onDice) { self.onDice(); } return; }
    if (self.onPick) { self.onPick(sticker); }
}

@end
