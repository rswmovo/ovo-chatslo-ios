#import "LGUmbrella.h"

#pragma mark - 表情商店

@implementation StickerStoreViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"表情商店");
    CGFloat w = self.view.bounds.size.width;
    self.segment = [[UISegmentedControl alloc] initWithItems:@[@"表情包", @"我的"]];
    self.segment.frame = CGRectMake(16, 100, 170, 32);
    self.segment.selectedSegmentIndex = 0;
    [self.segment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.segment];
    UIButton *upload = BTN(CGRectMake(w - 110, 100, 94, 32), @"上传表情", self, @selector(uploadTapped));
    upload.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:upload];
    self.table = LGAddTable(self, self, CGRectMake(0, 144, w, self.view.bounds.size.height - 144));
    [self loadPacks];
    [self loadMine];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)segmentChanged { [self.table reloadData]; }

- (void)loadPacks {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_pack_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        self_.packs = [json[@"packs"] isKindOfClass:[NSArray class]] ? json[@"packs"] : @[];
        NSMutableArray *covers = [NSMutableArray array];
        for (NSDictionary *pack in self_.packs) { if ([pack isKindOfClass:[NSDictionary class]]) { NSString *u = AbsoluteURL(pack[@"cover"] ?: pack[@"url"]); if (u.length) { [covers addObject:u]; } } }
        [LGMedia prefetch:covers limit:16];
        [self_.table reloadData];
    }];
}

- (void)loadMine {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_mine" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *packs = [json[@"packs"] isKindOfClass:[NSArray class]] ? json[@"packs"] : @[];
        NSArray *stickers = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        self_.mine = packs.count ? packs : stickers;
        [self_.table reloadData];
    }];
}

- (NSArray *)current {
    return self.segment.selectedSegmentIndex == 0 ? (self.packs ?: @[]) : (self.mine ?: @[]);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return [self current].count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pack"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"pack"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *item = [self current][indexPath.row];
    NSString *name = STR(item[@"name"]);
    cell.textLabel.text = name.length ? name : STR(item[@"sid"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · 下载 %@ · %@ 张",
                                 STR(item[@"authorName"] ?: item[@"author"]), STR(item[@"downloads"]), STR(item[@"count"] ?: item[@"total"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    {
        NSString *url = AbsoluteURL(item[@"cover"] ?: item[@"url"]);
        if (url.length) {
            [LGMedia imageFor:url completion:^(UIImage *image) {
                if (image) { cell.imageView.image = image; [cell setNeedsLayout]; }
            }];
        }
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *item = [self current][indexPath.row];
    if (self.segment.selectedSegmentIndex == 0) {
        StickerPackViewController *page = [[StickerPackViewController alloc] initWithPack:item];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    NSString *sid = STR(item[@"sid"] ?: item[@"id"]);
    NSString *url = AbsoluteURL(item[@"url"]);
    if (sid.length && url.length) { LGStickerURLForSid(sid); gStickerURLs[sid] = url; LGToast(@"已加入可用表情"); }
}

- (void)uploadTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"上传表情" message:@"输入表情名，确定后从相册选图上传" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"表情名"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"去选图" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *name = alert.textFields.firstObject.text.length ? alert.textFields.firstObject.text : @"我的表情";
        weakSelf.pendingStickerName = name;
        UIImagePickerController *picker = [[UIImagePickerController alloc] init];
        picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        picker.delegate = self;
        [weakSelf presentViewController:picker animated:YES completion:nil];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        NSString *name = weakSelf.pendingStickerName.length ? weakSelf.pendingStickerName : @"我的表情";
        LGUploadImage(image, ^(NSString *url) {
            [LGAPI post:@"/sticker_upload" body:@{@"name": name, @"type": @"image", @"url": url} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    LGToast(error ? error.localizedDescription : @"已提交，等待审核");
                    [weakSelf loadMine];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - 表情包详情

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
