#import "LGUmbrella.h"

#pragma mark - 我的资料

@implementation ProfileEditViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"我的资料");
    CGFloat w = self.view.bounds.size.width;
    NSDictionary *user = [LGSession user];
    self.nameField = FIELD(CGRectMake(16, 110, w - 32, 44), @"昵称", NO);
    self.nameField.text = STR(user[@"name"]);
    [self.view addSubview:self.nameField];
    self.signField = FIELD(CGRectMake(16, 166, w - 32, 44), @"签名", NO);
    [self.view addSubview:self.signField];
    self.avatarField = FIELD(CGRectMake(0, 0, 1, 1), @"", NO);
    self.avatarField.hidden = YES;
    [self.view addSubview:self.avatarField];

    self.avatarPreview = [[UIImageView alloc] initWithFrame:CGRectMake(24, 216, 64, 64)];
    self.avatarPreview.backgroundColor = M3High();
    self.avatarPreview.layer.cornerRadius = 32;
    self.avatarPreview.clipsToBounds = YES;
    self.avatarPreview.contentMode = UIViewContentModeScaleAspectFill;
    self.avatarPreview.userInteractionEnabled = YES;
    [self.avatarPreview addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(pickAvatar)]];
    [self.view addSubview:self.avatarPreview];
    self.avatarHintLabel = LBL(CGRectMake(100, 242, w - 220, 20), @"点头像更换", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.avatarHintLabel];
    UIButton *pick = BTN(CGRectMake(w - 108, 234, 92, 40), @"换头像", self, @selector(pickAvatar));
    pick.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:pick];
    [self.view addSubview:FILLED(CGRectMake(16, 286, w - 32, 48), @"保存", self, @selector(saveTapped))];
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", LGMeId()] completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.signField.text = STR(row[@"signature"]);
            self.avatarField.text = STR(row[@"avatar"]);
            NSString *av = AbsoluteURL(STR(row[@"avatar"]));
            if (av.length) {
                __weak UIImageView *weakPreview = self.avatarPreview;
                [LGMedia imageFor:av completion:^(UIImage *image) { if (image) { weakPreview.image = image; } }];
            }
            if (!self.nameField.text.length) { self.nameField.text = STR(row[@"name"]); }
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)pickAvatar {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.avatarPreview.image = image;
        self_.avatarHintLabel.text = @"上传中 0%";
        LGUploadImageProgress(image, ^(double progress) {
            dispatch_async(dispatch_get_main_queue(), ^{ self_.avatarHintLabel.text = [NSString stringWithFormat:@"上传中 %d%%", (int)(progress * 100)]; });
        }, ^(NSString *url) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!url.length) {
                    self_.avatarHintLabel.text = @"上传失败，点头像重试";
                    LGToast(@"头像上传失败");
                    return;
                }
                self_.avatarField.text = url;
                self_.avatarHintLabel.text = @"头像已上传，点保存生效";
                LGToast(@"头像上传成功，记得点保存");
            });
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = self.nameField.text ?: @"";
    body[@"signature"] = self.signField.text ?: @"";
    if (self.avatarField.text.length) { body[@"avatar"] = self.avatarField.text; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/profile" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            if (user) {
                [LGSession saveToken:[LGSession token] user:user];
                LGCacheMeProfile(user);
                /* 本地也改掉，返回我的页立刻能看到新签名，不用等再拉一次 */
                NSMutableDictionary *me = [[LGChatStore shared].people[STR(LGMeId())] mutableCopy] ?: [NSMutableDictionary dictionary];
                for (NSString *key in @[@"name", @"avatar", @"signature"]) {
                    if (STR(user[key]).length) { me[key] = user[key]; }
                }
                me[@"id"] = LGMeId() ?: @0;
                [LGChatStore shared].people[STR(LGMeId())] = me;
                [[LGChatStore shared] save];
                [[NSNotificationCenter defaultCenter] postNotificationName:LGMeProfileChangedNote object:user];
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
            }
            LGToast(@"已保存");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end
