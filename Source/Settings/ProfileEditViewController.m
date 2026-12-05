#import "ProfileEditViewController.h"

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
    self.avatarField = FIELD(CGRectMake(16, 222, w - 132, 44), @"未选择头像（点右侧选头像）", NO);
    self.avatarField.enabled = NO;
    [self.view addSubview:self.avatarField];
    UIButton *pick = BTN(CGRectMake(w - 108, 222, 92, 44), @"选头像", self, @selector(pickAvatar));
    pick.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:pick];
    [self.view addSubview:FILLED(CGRectMake(16, 286, w - 32, 48), @"保存", self, @selector(saveTapped))];
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", LGMeId()] completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.signField.text = STR(row[@"signature"]);
            self.avatarField.text = STR(row[@"avatar"]);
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
        LGUploadImage(image, ^(NSString *url) { weakSelf.avatarField.text = url; LGToast(@"头像已上传"); });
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
            if (user) { [LGSession saveToken:[LGSession token] user:user]; }
            LGToast(@"已保存");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end
