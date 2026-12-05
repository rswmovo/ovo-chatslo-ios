#import "StickerStoreViewController.h"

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
