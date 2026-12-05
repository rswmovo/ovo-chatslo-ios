#import "ForumComposeViewController.h"

@implementation ForumComposeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.imageURLs = [NSMutableArray array];
    self.imageViews = [NSMutableArray array];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    [self.view addSubview:LBL(CGRectMake(24, 62, w - 140, 30), @"发帖", 26, UIFontWeightBold, M3OnSurface())];
    UIButton *close = BTN(CGRectMake(w - 76, 60, 56, 32), @"取消", self, @selector(closeTapped));
    close.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:close];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 100, w, h - 100 - 92)];
    scroll.backgroundColor = [UIColor clearColor];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.contentSize = CGSizeMake(w, 430);
    [self.view addSubview:scroll];
    self.scroll = scroll;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 8, w - 32, 220)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:card];
    self.textView = [[UITextView alloc] initWithFrame:CGRectMake(12, 12, w - 56, 156)];
    self.textView.backgroundColor = [UIColor clearColor];
    self.textView.textColor = M3OnSurface();
    self.textView.font = [UIFont systemFontOfSize:15];
    self.textView.delegate = self;
    [card addSubview:self.textView];
    self.placeholder = LBL(CGRectMake(17, 19, w - 70, 20), @"聊点什么…（最多 2000 字，不能发视频）", 14, UIFontWeightRegular, M3Variant());
    [card addSubview:self.placeholder];
    self.countLabel = LBL(CGRectMake(w - 116, 178, 84, 16), @"0 / 2000", 11, UIFontWeightMedium, M3Variant());
    self.countLabel.textAlignment = NSTextAlignmentRight;
    [card addSubview:self.countLabel];

    self.tagField = FIELD(CGRectMake(16, 242, w - 32, 44), @"标签，用空格分开，如：日常 提问", NO);
    [scroll addSubview:self.tagField];
    [scroll addSubview:LBL(CGRectMake(20, 294, w - 40, 16), @"帖子只能带图片，最多 2 张", 11, UIFontWeightRegular, M3Variant())];

    self.addImageButton = BTN(CGRectMake(16, 318, 108, 76), @"+ 加图片", self, @selector(addImageTapped));
    self.addImageButton.backgroundColor = M3High();
    self.addImageButton.layer.cornerRadius = 14;
    self.addImageButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.addImageButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    [scroll addSubview:self.addImageButton];

    self.publishButton = FILLED(CGRectMake(16, h - 80, w - 32, 52), @"发布帖子", self, @selector(publishTapped));
    [self.view addSubview:self.publishButton];

    
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tap.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tap];
    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    bar.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
                  [[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(dismissKeyboard)]];
    [bar sizeToFit];
    self.textView.inputAccessoryView = bar;
    self.tagField.inputAccessoryView = bar;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)dismissKeyboard { [self.view endEditing:YES]; }

- (void)keyboardWillChange:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect inView = [self.view convertRect:frame fromView:nil];
    CGFloat top = MIN(inView.origin.y, h);
    self.publishButton.frame = CGRectMake(16, top - 12 - 52, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 100, w, MAX(140, CGRectGetMinY(self.publishButton.frame) - 10 - 100));
}

- (void)keyboardWillHide:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.publishButton.frame = CGRectMake(16, h - 80, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 100, w, h - 100 - 92);
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)textViewDidChange:(UITextView *)textView {
    self.placeholder.hidden = textView.text.length > 0;
    NSUInteger count = textView.text.length;
    self.countLabel.text = [NSString stringWithFormat:@"%lu / 2000", (unsigned long)count];
    self.countLabel.textColor = count > 2000 ? [UIColor colorWithRed:0.86 green:0.2 blue:0.28 alpha:1] : M3Variant();
}

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)addImageTapped {
    if (self.imageURLs.count >= 2) { LGToast(@"最多只能带 2 张图"); return; }
    if (self.uploading) { LGToast(@"图片还在上传"); return; }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey,id> *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!image) { return; }
    self.uploading = YES;
    [self.addImageButton setTitle:@"上传中…" forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    LGUploadImage(image, ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.uploading = NO;
        [self_.addImageButton setTitle:@"+ 加图片" forState:UIControlStateNormal];
        if (!url.length) { LGToast(@"图片上传失败"); return; }
        [self_.imageURLs addObject:url];
        [self_ refreshImageViews];
    });
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)refreshImageViews {
    for (UIView *v in self.imageViews) { [v removeFromSuperview]; }
    [self.imageViews removeAllObjects];
    CGFloat w = self.view.bounds.size.width;
    CGFloat x = 136;
    for (NSInteger i = 0; i < (NSInteger)self.imageURLs.count; i++) {
        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(x, 318, 76, 76)];
        iv.backgroundColor = M3High();
        iv.contentMode = UIViewContentModeScaleAspectFill;
        iv.clipsToBounds = YES;
        iv.layer.cornerRadius = 14;
        iv.layer.cornerCurve = kCACornerCurveContinuous;
        NSString *url = AbsoluteURL(self.imageURLs[i]);
        [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { iv.image = img; } }];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(removeImage:)];
        iv.userInteractionEnabled = YES;
        iv.tag = 9000 + i;
        [iv addGestureRecognizer:tap];
        [self.scroll addSubview:iv];
        [self.imageViews addObject:iv];
        x += 86;
    }
    if (self.imageURLs.count >= 2) {
        self.addImageButton.hidden = YES;
    } else {
        self.addImageButton.hidden = NO;
    }
    (void)w;
}

- (void)removeImage:(UITapGestureRecognizer *)tap {
    NSInteger index = tap.view.tag - 9000;
    if (index >= 0 && index < (NSInteger)self.imageURLs.count) {
        [self.imageURLs removeObjectAtIndex:index];
        [self refreshImageViews];
    }
}

- (void)publishTapped {
    NSString *text = [self.textView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { LGToast(@"写点内容再发"); return; }
    if (text.length > 2000) { LGToast(@"超过 2000 字，删一点"); return; }
    if (self.uploading) { LGToast(@"图片还在上传"); return; }
    NSMutableArray *tags = [NSMutableArray array];
    NSString *tagText = self.tagField.text ?: @"";
    for (NSString *raw in [tagText componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" ,，#"]]) {
        NSString *t = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length) { [tags addObject:t]; }
        if (tags.count >= 5) { break; }
    }
    self.publishButton.enabled = NO;
    [self.publishButton setTitle:@"发布中…" forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    NSDictionary *body = @{@"text": text, @"tags": tags, @"images": [self.imageURLs copy]};
    [LGAPI post:@"/forum_post" body:body completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.publishButton.enabled = YES;
        [self_.publishButton setTitle:@"发布帖子" forState:UIControlStateNormal];
        if (error || [json[@"ok"] isEqual:@NO]) {
            LGToast(error.localizedDescription ?: STR(json[@"error"]));
            return;
        }
        LGToast(@"已发布");
        if (self_.onPublished) { self_.onPublished(); }
        [self_ dismissViewControllerAnimated:YES completion:nil];
    }];
}

@end
