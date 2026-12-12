#import "LGUmbrella.h"

#pragma mark - 扫码进群


NSArray<NSString *> *LGQRCodeStringsInImage(UIImage *image) {
    NSMutableArray *result = [NSMutableArray array];
    if (!image) { return result; }
    CGImageRef cg = image.CGImage;
    if (!cg) { return result; }
    CIImage *ci = [CIImage imageWithCGImage:cg];
    CIDetector *detector = [CIDetector detectorOfType:CIDetectorTypeQRCode
                                              context:[CIContext contextWithOptions:nil]
                                              options:@{CIDetectorAccuracy: CIDetectorAccuracyHigh}];
    for (CIQRCodeFeature *f in [detector featuresInImage:ci]) {
        if (f.messageString.length) { [result addObject:f.messageString]; }
    }
    return result;
}

@implementation LGGroupScanViewController

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:NO];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    CGFloat w = self.view.bounds.size.width;

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.frame = CGRectMake(16, 54, 84, 36);
    [back setImage:LGIconImage(@"xmark", 15) forState:UIControlStateNormal];
    [back setTitle:@" 关闭" forState:UIControlStateNormal];
    [back setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    back.tintColor = [UIColor whiteColor];
    back.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    back.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.45];
    back.layer.cornerRadius = 18;
    back.layer.cornerCurve = kCACornerCurveContinuous;
    [back addTarget:self action:@selector(closeSelf) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:back];
    back.tag = 7601;

    self.tipLabel = LBL(CGRectMake(30, self.view.bounds.size.height - 168, w - 60, 24),
                        @"对准群二维码，自动进群", 13, UIFontWeightRegular, [UIColor whiteColor]);
    self.tipLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.tipLabel];

    UIButton *album = [UIButton buttonWithType:UIButtonTypeSystem];
    album.frame = CGRectMake((w - 176) / 2, self.view.bounds.size.height - 128, 176, 44);
    [album setImage:LGIconImage(@"photo.on.rectangle", 16) forState:UIControlStateNormal];
    [album setTitle:@"  从相册选择二维码" forState:UIControlStateNormal];
    [album setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    album.tintColor = [UIColor whiteColor];
    album.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    album.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.16];
    album.layer.cornerRadius = 22;
    album.layer.cornerCurve = kCACornerCurveContinuous;
    album.layer.borderWidth = 0.8;
    album.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.35].CGColor;
    [album addTarget:self action:@selector(pickFromAlbum) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:album];

    self.session = [[AVCaptureSession alloc] init];
    AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    if (!device) { self.tipLabel.text = @"没有可用摄像头"; return; }
    NSError *error = nil;
    AVCaptureDeviceInput *input = [AVCaptureDeviceInput deviceInputWithDevice:device error:&error];
    if (error || !input) { self.tipLabel.text = @"摄像头不可用"; return; }
    if ([self.session canAddInput:input]) { [self.session addInput:input]; }
    AVCaptureMetadataOutput *output = [[AVCaptureMetadataOutput alloc] init];
    if ([self.session canAddOutput:output]) {
        [self.session addOutput:output];
        [output setMetadataObjectsDelegate:self queue:dispatch_get_main_queue()];
        [output setMetadataObjectTypes:@[AVMetadataObjectTypeQRCode]];
    }
    self.previewLayer = [AVCaptureVideoPreviewLayer layerWithSession:self.session];
    self.previewLayer.frame = self.view.bounds;
    self.previewLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    [self.view.layer insertSublayer:self.previewLayer atIndex:0];

    [self.session startRunning];
}

- (void)closeSelf {
    [self.session stopRunning];
    UINavigationController *nav = self.navigationController;
    if (nav && nav.viewControllers.count > 1) {
        [nav popViewControllerAnimated:YES];
        return;
    }
    if (nav && nav.presentingViewController) {
        [nav dismissViewControllerAnimated:YES completion:nil];
        return;
    }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)pickFromAlbum {
    if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary]) {
        self.tipLabel.text = @"相册不可用";
        return;
    }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker
didFinishPickingMediaWithInfo:(NSDictionary<NSString *, id> *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!image) { return; }
        NSArray *codes = LGQRCodeStringsInImage(image);
        if (!codes.count) {
            self.handled = NO;
            self.tipLabel.text = @"这张图里没找到二维码";
            return;
        }
        if (self.handled) { return; }
        self.handled = YES;
        self.tipLabel.text = @"已识别，正在进群…";
        [self joinGroupFromCode:codes.firstObject];
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)captureOutput:(AVCaptureOutput *)output didOutputMetadataObjects:(NSArray *)metadataObjects
       fromConnection:(AVCaptureConnection *)connection {
    if (self.handled) { return; }
    for (AVMetadataObject *obj in metadataObjects) {
        if (![obj isKindOfClass:[AVMetadataMachineReadableCodeObject class]]) { continue; }
        NSString *code = ((AVMetadataMachineReadableCodeObject *)obj).stringValue;
        if (!code.length) { continue; }
        self.handled = YES;
        self.tipLabel.text = @"已识别，正在进群…";
        [self joinGroupFromCode:code];
        return;
    }
}

- (void)joinGroupFromCode:(NSString *)code {
    NSString *gid = nil;
    if ([code containsString:@"g="]) {
        NSArray *parts = [code componentsSeparatedByString:@"g="];
        if (parts.count > 1) {
            gid = [[[parts[1] componentsSeparatedByString:@"&"] firstObject]
                   stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        }
    } else if ([code containsString:@"gid="]) {
        NSArray *parts = [code componentsSeparatedByString:@"gid="];
        if (parts.count > 1) {
            gid = [[[parts[1] componentsSeparatedByString:@"&"] firstObject]
                   stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        }
    } else if (code.length && [code rangeOfCharacterFromSet:
                               [[NSCharacterSet decimalDigitCharacterSet] invertedSet]].location == NSNotFound) {
        gid = code;
    }
    if (!gid.length) {
        self.handled = NO;
        self.tipLabel.text = @"这不是群二维码，换个试试";
        return;
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_qr_join?gid=%@", gid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *msg = error.localizedDescription ?: STR(json[@"error"]);
            self_.handled = NO;
            self_.tipLabel.text = msg.length ? msg : @"进群失败";
            return;
        }
        NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
        NSString *gidNow = STR(group[@"gid"] ?: group[@"id"]);
        if (!gidNow.length) { gidNow = gid; }
        BOOL joined = [json[@"joined"] boolValue];
        LGToast(joined ? @"已加入群聊" : @"你已经在群里了");
        [[LGChatStore shared] refreshMeta];
        [self_.session stopRunning];
        Class chatClass = NSClassFromString(@"ChatViewController");
        if (!chatClass) { [self_ closeSelf]; return; }
        UIViewController *chat = [[chatClass alloc] performSelector:NSSelectorFromString(@"initWithKey:")
                                                         withObject:[NSString stringWithFormat:@"g:%@", gidNow]];
        if (!chat) { [self_ closeSelf]; return; }
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:chat];
        [[self_ navigationController] presentViewController:nav animated:YES completion:nil];
    }];
}

@end
