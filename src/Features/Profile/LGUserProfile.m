#import "LGUmbrella.h"

#pragma mark - 用户资料页

UIImage *LGBlurImage(UIImage *image, CGFloat radius) {
    if (!image) { return nil; }
    CIImage *input = [CIImage imageWithCGImage:image.CGImage];
    if (!input) { return image; }
    CIFilter *filter = [CIFilter filterWithName:@"CIGaussianBlur"];
    [filter setValue:input forKey:kCIInputImageKey];
    [filter setValue:@(radius) forKey:kCIInputRadiusKey];
    CIImage *output = filter.outputImage;
    if (!output) { return image; }
    static CIContext *ctx = nil;
    if (!ctx) { ctx = [CIContext contextWithOptions:nil]; }
    CGRect extent = CGRectInset(output.extent, radius, radius);
    CGImageRef cg = [ctx createCGImage:output fromRect:extent];
    if (!cg) { return image; }
    UIImage *result = [UIImage imageWithCGImage:cg scale:image.scale orientation:image.imageOrientation];
    CGImageRelease(cg);
    return result;
}

/* 资料页封面：头像模糊铺底 + 主色叠加 + 底部渐隐 */
UIView *LGProfileCover(CGFloat width, CGFloat height) {
    UIView *cover = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, height)];
    cover.clipsToBounds = YES;
    UIImageView *photo = [[UIImageView alloc] initWithFrame:CGRectMake(-20, -20, width + 40, height + 40)];
    photo.contentMode = UIViewContentModeScaleAspectFill;
    photo.clipsToBounds = YES;
    photo.tag = 881;
    photo.backgroundColor = M3PrimaryContainer();
    [cover addSubview:photo];
    UIView *tint = [[UIView alloc] initWithFrame:cover.bounds];
    tint.backgroundColor = [M3Primary() colorWithAlphaComponent:0.40];
    [cover addSubview:tint];
    UIView *fade = [[UIView alloc] initWithFrame:CGRectMake(0, height - 110, width, 110)];
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = fade.bounds;
    g.colors = @[(id)[M3Surface() colorWithAlphaComponent:0].CGColor,
                 (id)[M3Surface() colorWithAlphaComponent:0.7].CGColor,
                 (id)M3Surface().CGColor];
    g.locations = @[@0, @0.6, @1];
    [fade.layer addSublayer:g];
    [cover addSubview:fade];
    return cover;
}

@implementation UserProfileViewController

- (instancetype)initWithUser:(NSDictionary *)user {
    self = [super init];
    if (self) { _user = [user copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIButton *back = BTN(CGRectMake(8, 50, 44, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [self.view addSubview:back];

    UIView *cover = LGProfileCover(w, 232);
    cover.tag = 880;
    [self.view addSubview:cover];
    [self.view bringSubviewToFront:back];
    /* 封面后加会盖住返回键，这里把返回键提到最上层 */
    [self.view bringSubviewToFront:back];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake((w - 92) / 2, 172, 92, 92)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 46;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.layer.borderWidth = 3;
    avatar.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.94].CGColor;
    avatar.tag = 870;
    [self.view addSubview:avatar];

    UILabel *initial = LBL(avatar.bounds, @"", 30, UIFontWeightBold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 871;
    [avatar addSubview:initial];

    self.nameLabel = LBL(CGRectMake(24, 274, w - 48, 30), @"", 22, UIFontWeightBold, M3OnSurface());
    self.nameLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.nameLabel];

    self.signLabel = LBL(CGRectMake(24, 306, w - 48, 40), @"", 13, UIFontWeightRegular, M3Variant());
    self.signLabel.textAlignment = NSTextAlignmentCenter;
    self.signLabel.numberOfLines = 2;
    [self.view addSubview:self.signLabel];

    self.idLabel = LBL(CGRectMake(24, 348, w - 48, 18), @"", 11.5, UIFontWeightRegular, M3Variant());
    self.idLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.idLabel];

    /* 积分：自己的显示真实值，别人的服务端不公开，显示占位 */
    UILabel *points = LBL(CGRectMake(24, 368, w - 48, 30), @"", 13, UIFontWeightSemibold, M3OnSurface());
    points.textAlignment = NSTextAlignmentCenter;
    points.tag = 872;
    [self.view addSubview:points];

    UIButton *msgBtn = FILLED(CGRectMake(24, 404, w - 48, 48), @"发消息", self, @selector(messageTapped));
    msgBtn.tag = 873;
    [self.view addSubview:msgBtn];
    UIButton *addBtn = BTN(CGRectMake(24, 464, (w - 60) / 2, 44), @"添加好友", self, @selector(addTapped));
    addBtn.tag = 874;
    [self.view addSubview:addBtn];
    UIButton *blockBtn = BTN(CGRectMake(36 + (w - 60) / 2, 464, (w - 60) / 2, 44), @"拉黑", self, @selector(blockTapped));
    blockBtn.tag = 875;
    [self.view addSubview:blockBtn];
    UIButton *delBtn = BTN(CGRectMake(24, 516, w - 48, 44), @"删除好友", self, @selector(deleteTapped));
    delBtn.tag = 876;
    [self.view addSubview:delBtn];

    /* 只清本机的聊天记录，不动好友关系 */
    UIButton *clearBtn = BTN(CGRectMake(24, 568, w - 48, 40), @"清除聊天记录", self, @selector(clearChatTapped));
    clearBtn.tag = 877;
    clearBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [clearBtn setTitleColor:M3Variant() forState:UIControlStateNormal];
    [self.view addSubview:clearBtn];

    /* 已经是好友就别再摆加好友，好友操作只在好友关系下出现 */
    __weak typeof(self) weakStateSelf = self;
    NSInteger profileUid = [STR(self.user[@"id"]) integerValue];
    LGResolveFriendState(profileUid, ^(BOOL isFriend) {
        typeof(self) self_ = weakStateSelf;
        if (!self_) { return; }
        BOOL isMe = (profileUid == [LGMeId() integerValue]);
        [self_.view viewWithTag:873].hidden = !isFriend;
        [self_.view viewWithTag:874].hidden = isFriend || isMe;
        [self_.view viewWithTag:875].hidden = !isFriend;
        [self_.view viewWithTag:876].hidden = !isFriend;
        [self_.view viewWithTag:877].hidden = !isFriend;
        if (!isFriend) {
            [self_.view viewWithTag:874].frame = CGRectMake(24, 380, self_.view.bounds.size.width - 48, 48);
        }
    });

    [self applyUser:self.user];
    [self reloadProfile];
    [self loadPoints];
}

- (void)loadPoints {
    __weak typeof(self) weakSelf = self;
    UILabel *points = (UILabel *)[self.view viewWithTag:872];
    NSString *uid = STR(self.user[@"id"]);
    if ([uid isEqualToString:LGMeId()]) {
        [LGAPI get:@"/coin_my" completion:^(NSDictionary *json, NSError *error) {
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            UILabel *label = (UILabel *)[self_.view viewWithTag:872];
            label.text = [NSString stringWithFormat:@"积分 %ld", (long)[json[@"coins"] integerValue]];
        }];
    } else {
        /* 别人积分服务端不公开，这行干脆不显示 */
        points.hidden = YES;
    }
}

- (void)applyUser:(NSDictionary *)user {
    NSString *uid = STR(user[@"id"]);
    NSString *real = STR(user[@"name"]);
    NSString *remark = uid.length ? LGRemarkGet([uid integerValue]) : nil;
    NSString *name = remark.length ? remark : real;
    if (!name.length) { name = uid.length ? [NSString stringWithFormat:@"用户 %@", uid] : @"用户"; }
    self.nameLabel.text = name;
    /* 有备注时，下面签名行前面补一行真名，方便辨认 */
    NSString *sign = STR(user[@"signature"]);
    if (remark.length && real.length && ![remark isEqualToString:real]) {
        self.signLabel.text = sign.length ? [NSString stringWithFormat:@"%@ · %@", real, sign] : real;
    } else {
        self.signLabel.text = sign.length ? sign : @"这个人很安静";
    }
    self.idLabel.text = [NSString stringWithFormat:@"UID %@", uid];
    UIImageView *avatar = (UIImageView *)[self.view viewWithTag:870];
    UILabel *initial = (UILabel *)[self.view viewWithTag:871];
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *url = AbsoluteURL(LGMediaURLField(user[@"avatar"]));
    if (url.length) {
        NSInteger wantUid = [uid integerValue];
        [LGMedia imageFor:url completion:^(UIImage *image) {
            if (!image) { return; }
            if ([STR(self.user[@"id"]) integerValue] != wantUid && [STR(self.user[@"id"]) integerValue] != 0) { return; }
            avatar.image = image;
            initial.text = @"";
            UIImageView *coverPhoto = (UIImageView *)[self.view viewWithTag:881];
            if (coverPhoto) { coverPhoto.image = LGBlurImage(image, 26); }
        }];
    }
}

- (void)reloadProfile {
    NSString *uid = STR(self.user[@"id"]);
    if (!uid.length) { return; }
    /* 先用本地缓存里已有的资料先渲染一次，避免一开始就是「未命名 + ?」 */
    NSDictionary *cached = [LGChatStore shared].people[uid];
    if (cached) {
        NSMutableDictionary *merged = [cached mutableCopy];
        merged[@"id"] = @([uid integerValue]);
        self.user = merged;
        [self applyUser:merged];
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (row && STR(row[@"name"]).length) {
            NSMutableDictionary *merged = [row mutableCopy];
            merged[@"id"] = @([uid integerValue]);
            self_.user = merged;
            [self_ applyUser:merged];
            [LGChatStore shared].people[uid] = merged;
            return;
        }
        [self_ fallbackLoadProfile:uid];
    }];
}

- (void)fallbackLoadProfile:(NSString *)uid {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/users" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *users = [json[@"users"] isKindOfClass:[NSArray class]] ? json[@"users"] : @[];
        for (NSDictionary *row in users) {
            if (![STR(row[@"id"]) isEqualToString:uid]) { continue; }
            NSMutableDictionary *merged = [row mutableCopy];
            merged[@"id"] = @([uid integerValue]);
            self_.user = merged;
            [self_ applyUser:merged];
            [LGChatStore shared].people[uid] = merged;
            return;
        }
        [self_ fallbackLoadFriend:uid];
    }];
}

- (void)fallbackLoadFriend:(NSString *)uid {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *friends = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        for (NSDictionary *row in friends) {
            if (![STR(row[@"id"]) isEqualToString:uid]) { continue; }
            NSMutableDictionary *merged = [row mutableCopy];
            merged[@"id"] = @([uid integerValue]);
            self_.user = merged;
            [self_ applyUser:merged];
            [LGChatStore shared].people[uid] = merged;
            return;
        }
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)messageTapped {
    NSString *key = [NSString stringWithFormat:@"u:%@", STR(self.user[@"id"])];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:key];
    [self.navigationController pushViewController:chat animated:YES];
}

/** 两级确认：先说清影响范围，再确认一次才删 */
- (void)clearChatTapped {
    __weak typeof(self) weakSelf = self;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"清除聊天记录"
                                                                  message:@"只清空本机和这个好友的聊天记录，对方那边不受影响，服务器也不删。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"继续" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [weakSelf clearChatAgain];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)clearChatAgain {
    NSString *key = [NSString stringWithFormat:@"u:%@", STR(self.user[@"id"])];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"再确认一次"
                                                                  message:@"清除后本机看不到和他的历史消息；再进会话会从服务器重新拉一份。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"清除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [[LGChatStore shared] clearMessagesForKey:key];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        LGToast(@"聊天记录已清除");
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)addTapped {
    NSString *uid = STR(self.user[@"id"]);
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": @"你好"} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送"));
        });
    }];
}

- (void)blockTapped {
    NSString *uid = STR(self.user[@"id"]);
    [LGAPI post:@"/block" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已加入黑名单"); });
    }];
}

- (void)deleteTapped {
    NSString *uid = STR(self.user[@"id"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_delete" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            LGToast(@"已删除好友");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

void LGAddHeader(id target, UIViewController *vc, NSString *title) {
    CGFloat w = vc.view.bounds.size.width;
    CGFloat size = LGIsM3() ? 22 : 24;
    [vc.view addSubview:LBL(CGRectMake(56, LGIsM3() ? 52 : 54, w - 76, 34), LGT(title), size, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(8, 48, 40, 34), @"‹", target, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [vc.view addSubview:back];
}

UITableView *LGAddTable(UIViewController *vc, id source, CGRect frame) {
    UITableView *table = [[UITableView alloc] initWithFrame:frame style:UITableViewStylePlain];
    table.backgroundColor = [UIColor clearColor];
    table.separatorStyle = UITableViewCellSeparatorStyleNone;
    if (LGIsM3()) {
        table.backgroundColor = M3Surface();
        table.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
        table.separatorColor = M3High();
        table.separatorInset = UIEdgeInsetsMake(0, 18, 0, 18);
    }
    table.rowHeight = 64;
    table.dataSource = source;
    table.delegate = source;
    [vc.view addSubview:table];
    return table;
}

@interface LGUploadHUD ()
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *percentLabel;
@property (nonatomic, strong) UILabel *detailLabel;
@property (nonatomic, strong) UIView *track;
@property (nonatomic, strong) UIView *fill;
@property (nonatomic, assign) NSUInteger totalBytes;
@property (nonatomic, assign) CFAbsoluteTime startTime;
@property (nonatomic, assign) double lastProgress;
@property (nonatomic, assign) BOOL finished;
@end

@implementation LGUploadHUD

+ (instancetype)showInView:(UIView *)view totalBytes:(NSUInteger)total {
    if (!view) { return nil; }
    LGUploadHUD *hud = [[LGUploadHUD alloc] initWithFrame:view.bounds];
    hud.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    hud.totalBytes = total;
    hud.startTime = CFAbsoluteTimeGetCurrent();
    [view addSubview:hud];
    return hud;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.18];
        CGFloat w = MIN(300, frame.size.width - 44);
        self.card = [[UIView alloc] initWithFrame:CGRectMake((frame.size.width - w) / 2, frame.size.height / 2 - 82, w, 164)];
        self.card.backgroundColor = M3Container();
        self.card.layer.cornerRadius = 20;
        self.card.layer.cornerCurve = kCACornerCurveContinuous;
        self.card.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
        [self addSubview:self.card];
        self.titleLabel = LBL(CGRectMake(18, 16, w - 36, 24), @"上传视频", 15, UIFontWeightSemibold, M3OnSurface());
        [self.card addSubview:self.titleLabel];
        self.percentLabel = LBL(CGRectMake(18, 42, w - 36, 34), @"0%", 26, UIFontWeightBold, M3Primary());
        [self.card addSubview:self.percentLabel];
        self.track = [[UIView alloc] initWithFrame:CGRectMake(18, 88, w - 36, 6)];
        self.track.backgroundColor = M3High();
        self.track.layer.cornerRadius = 3;
        self.track.clipsToBounds = YES;
        [self.card addSubview:self.track];
        self.fill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, 6)];
        self.fill.backgroundColor = M3Primary();
        self.fill.layer.cornerRadius = 3;
        [self.track addSubview:self.fill];
        self.detailLabel = LBL(CGRectMake(18, 104, w - 36, 34), @"0 MB / 0 MB", 11, UIFontWeightRegular, M3Variant());
        self.detailLabel.numberOfLines = 2;
        [self.card addSubview:self.detailLabel];
    }
    return self;
}

- (void)updateProgress:(double)progress {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.finished) { return; }
        double p = MAX(0, MIN(1, progress));
        self.lastProgress = p;
        CGFloat w = self.track.bounds.size.width;
        self.fill.frame = CGRectMake(0, 0, w * p, 6);
        self.percentLabel.text = [NSString stringWithFormat:@"%.0f%%", p * 100];
        unsigned long long sent = (unsigned long long)(self.totalBytes * p);
        double elapsed = CFAbsoluteTimeGetCurrent() - self.startTime;
        double speed = (elapsed > 0.35) ? (sent / elapsed) : 0;
        NSString *eta = @"计算中";
        if (speed > 1 && p < 0.99) {
            double remain = (self.totalBytes - sent) / speed;
            if (remain < 1) { eta = @"即将完成"; }
            else if (remain < 60) { eta = [NSString stringWithFormat:@"约 %.0f 秒", remain]; }
            else { eta = [NSString stringWithFormat:@"约 %.0f 分", remain / 60]; }
        } else if (p >= 0.99) {
            eta = @"正在处理";
        }
        NSString *size = [NSString stringWithFormat:@"%.1f MB / %.1f MB", sent / 1048576.0, self.totalBytes / 1048576.0];
        self.detailLabel.text = [NSString stringWithFormat:@"%@ · 剩余 %@", size, eta];
    });
}

- (void)finishSuccess:(BOOL)success message:(NSString *)message {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.finished) { return; }
        self.finished = YES;
        self.titleLabel.text = success ? @"上传完成" : @"上传失败";
        self.percentLabel.text = success ? @"100%" : [NSString stringWithFormat:@"%.0f%%", self.lastProgress * 100];
        self.detailLabel.text = message.length ? message : (success ? @"视频已上传" : @"请检查网络后重试");
        if (success) {
            self.fill.frame = CGRectMake(0, 0, self.track.bounds.size.width, 6);
        } else {
            self.fill.backgroundColor = [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1];
        }
        [UIView animateWithDuration:1.2 delay:0.6 options:UIViewAnimationOptionCurveEaseIn animations:^{
            self.alpha = 0;
        } completion:^(BOOL finished) {
            [self removeFromSuperview];
        }];
    });
}

@end

unsigned long long LGFileBytes(NSString *path) {
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    return attrs ? [attrs[NSFileSize] unsignedLongLongValue] : 0;
}

void LGExportVideoToSize(NSURL *url, NSString *preset, void (^done)(NSData *data, NSString *error)) {
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
    AVAssetExportSession *exporter = [AVAssetExportSession exportSessionWithAsset:asset presetName:preset];
    if (!exporter) { if (done) { done(nil, @"视频压缩器不可用"); } return; }
    NSString *outPath = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"lg_upload_%@.mp4", [[NSUUID UUID] UUIDString]]];
    [[NSFileManager defaultManager] removeItemAtPath:outPath error:nil];
    exporter.outputURL = [NSURL fileURLWithPath:outPath];
    exporter.outputFileType = AVFileTypeMPEG4;
    exporter.shouldOptimizeForNetworkUse = YES;
    [exporter exportAsynchronouslyWithCompletionHandler:^{
        NSData *data = nil;
        NSString *error = nil;
        if (exporter.status == AVAssetExportSessionStatusCompleted && LGFileBytes(outPath) > 0) {
            data = [NSData dataWithContentsOfFile:outPath];
        } else {
            error = exporter.error.localizedDescription ?: @"视频压缩失败";
        }
        [[NSFileManager defaultManager] removeItemAtPath:outPath error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (done) { done(data, error); }
        });
    }];
}

void LGNormalizeVideoForUpload(NSURL *url, void (^done)(NSData *data, NSString *error)) {
    if (!url) { if (done) { done(nil, @"视频读取失败"); } return; }
    NSNumber *size = nil;
    [url getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
    unsigned long long bytes = size.unsignedLongLongValue;
    if (!bytes) { bytes = LGFileBytes(url.path); }
    if (bytes <= 95ULL * 1024 * 1024) {
        NSData *data = [NSData dataWithContentsOfURL:url];
        if (done) { done(data, data.length ? nil : @"视频读取失败"); }
        return;
    }
    LGExportVideoToSize(url, AVAssetExportPresetMediumQuality, ^(NSData *medium, NSString *mediumError) {
        if (medium.length && medium.length <= 100ULL * 1024 * 1024) {
            if (done) { done(medium, nil); }
            return;
        }
        LGExportVideoToSize(url, AVAssetExportPresetLowQuality, ^(NSData *low, NSString *lowError) {
            if (low.length && low.length <= 100ULL * 1024 * 1024) {
                if (done) { done(low, nil); }
            } else {
                if (done) { done(nil, @"视频压缩后仍超过 100MB，请选择更短的视频"); }
            }
        });
    });
}

NSString *LGUploadLastError(void) { return gLastUploadError ?: @""; }

static NSString *LGUploadResultURL(id json);

void LGUploadFileProgress(NSData *data, NSString *filename, NSString *mime,
                                 void (^progress)(double value), void (^done)(NSString *url)) {
    if (!data.length) { if (done) { done(@""); } return; }
    NSData *body = data;
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL([kAPIBase stringByAppendingString:@"/upload"])]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 600;
    [request setValue:(mime.length ? mime : @"application/octet-stream") forHTTPHeaderField:@"Content-Type"];
    [request setValue:filename forHTTPHeaderField:@"X-File-Name"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://a9dff57310a1c009a.app.workbuddy.host/" forHTTPHeaderField:@"Referer"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    NSString *lgCookie = LGCookieHeader(); if (lgCookie.length) { [request setValue:lgCookie forHTTPHeaderField:@"Cookie"]; }

    NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
    config.timeoutIntervalForRequest = 600;
    config.timeoutIntervalForResource = 600;
    config.waitsForConnectivity = YES;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    NSURLSessionUploadTask *task = [session uploadTaskWithRequest:request fromData:body
        completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
            id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
            NSString *url = LGUploadResultURL(json);
            if (url.length && ![url hasPrefix:@"http"]) { url = AbsoluteURL(url); }
            NSHTTPURLResponse *http = [response isKindOfClass:[NSHTTPURLResponse class]] ? (NSHTTPURLResponse *)response : nil;
            NSString *errorText = @"";
            if (!url.length) {
                if ([json isKindOfClass:[NSDictionary class]] && STR(json[@"error"]).length) { errorText = STR(json[@"error"]); }
                else if (http && http.statusCode > 0) { errorText = [NSString stringWithFormat:@"服务器 HTTP %ld，视频处理失败", (long)http.statusCode]; }
                else if (error) { errorText = error.localizedDescription; }
                else { errorText = @"服务器没有返回视频地址"; }
            }
            gLastUploadError = errorText;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (done) { done(url); }
            });
            [session finishTasksAndInvalidate];
        }];
    __block NSTimer *timer = nil;
    if (progress) {
        __block double last = -1;
        timer = [NSTimer scheduledTimerWithTimeInterval:0.15 repeats:YES block:^(NSTimer *t) {
            double value = body.length ? (double)task.countOfBytesSent / (double)body.length : 0;
            if (value > 1.0) { value = 1.0; }
            if (value != last) { last = value; progress(value); }
        }];
    }
    (void)timer;
    [task resume];
}

void LGUploadFile(NSData *data, NSString *filename, NSString *mime, void (^done)(NSString *url)) {
    if (!data.length) { return; }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL([kAPIBase stringByAppendingString:@"/upload"])]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 600;
    [request setValue:(mime.length ? mime : @"application/octet-stream") forHTTPHeaderField:@"Content-Type"];
    [request setValue:filename forHTTPHeaderField:@"X-File-Name"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://a9dff57310a1c009a.app.workbuddy.host/" forHTTPHeaderField:@"Referer"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    NSString *lgCookie = LGCookieHeader(); if (lgCookie.length) { [request setValue:lgCookie forHTTPHeaderField:@"Cookie"]; }
    request.HTTPBody = data;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
            id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
            NSString *url = LGUploadResultURL(json);
            if (url.length && ![url hasPrefix:@"http"]) { url = AbsoluteURL(url); }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!url.length) {
                    LGToast(error ? error.localizedDescription : @"上传失败，换一张图再试");
                    if (done) { done(nil); }
                    return;
                }
                if (done) { done(url); }
            });
        }];
    [task resume];
}

UIImage *LGDownscaleImage(UIImage *image, CGFloat maxSide) {
    if (!image || maxSide <= 0) { return image; }
    CGFloat w = image.size.width, h = image.size.height;
    if (MAX(w, h) <= maxSide) { return image; }
    CGFloat scale = maxSide / MAX(w, h);
    CGSize size = CGSizeMake(floor(w * scale), floor(h * scale));
    UIGraphicsBeginImageContextWithOptions(size, NO, 1.0);
    [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
    UIImage *out = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return out ?: image;
}

/* 上传接口字段不统一：url / path / file / data.url 都认 */
static NSString *LGUploadResultURL(id json) {
    if (![json isKindOfClass:[NSDictionary class]]) { return @""; }
    NSDictionary *dict = json;
    NSArray *keys = @[@"url", @"path", @"file", @"src", @"link"];
    for (NSString *key in keys) {
        id value = dict[key];
        if ([value isKindOfClass:[NSString class]] && [(NSString *)value length]) { return value; }
    }
    id data = dict[@"data"];
    if ([data isKindOfClass:[NSString class]] && [(NSString *)data length]) { return data; }
    if ([data isKindOfClass:[NSDictionary class]]) {
        for (NSString *key in keys) {
            id value = ((NSDictionary *)data)[key];
            if ([value isKindOfClass:[NSString class]] && [(NSString *)value length]) { return value; }
        }
    }
    id result = dict[@"result"];
    if ([result isKindOfClass:[NSDictionary class]]) {
        for (NSString *key in keys) {
            id value = ((NSDictionary *)result)[key];
            if ([value isKindOfClass:[NSString class]] && [(NSString *)value length]) { return value; }
        }
    }
    return @"";
}

void LGUploadAvatarImage(UIImage *image, void (^done)(NSString *url)) {
    LGUploadImage(LGDownscaleImage(image, 512), done);
}

NSMutableDictionary *LGForumReplyCache(void) {
    if (!gForumReplyCache) { gForumReplyCache = [NSMutableDictionary dictionary]; }
    return gForumReplyCache;
}
void LGForumReplyCacheReset(void) {
    [gForumReplyCache removeAllObjects];
}

void LGSetFollowOverride(NSInteger uid, BOOL following) {
    if (uid <= 0) { return; }
    if (!gFollowOverride) { gFollowOverride = [NSMutableDictionary dictionary]; }
    gFollowOverride[[NSString stringWithFormat:@"%ld", (long)uid]] = @(following);
}
NSNumber *LGFollowOverride(NSInteger uid) {
    if (uid <= 0 || !gFollowOverride) { return nil; }
    return gFollowOverride[[NSString stringWithFormat:@"%ld", (long)uid]];
}

void LGUploadImage(UIImage *image, void (^done)(NSString *url)) {
    if (!image) { return; }
    NSData *data = UIImageJPEGRepresentation(LGDownscaleImage(image, 1600), 0.78);
    LGUploadFile(data, @"photo.jpg", @"image/jpeg", done);
    return;
    NSString *boundary = @"----LGBoundaryLuma";
    NSMutableData *body = [NSMutableData data];
    [body appendData:[[NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"file\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [body appendData:data];
    [body appendData:[[NSString stringWithFormat:@"\r\n--%@--\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL([kAPIBase stringByAppendingString:@"/upload"])]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 30;
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:[kOrigin stringByAppendingString:@"/"] forHTTPHeaderField:@"Referer"];
    [request setValue:@"application/json, text/plain, */*" forHTTPHeaderField:@"Accept"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    NSString *lgCookie = LGCookieHeader(); if (lgCookie.length) { [request setValue:lgCookie forHTTPHeaderField:@"Cookie"]; }
    request.HTTPBody = body;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
            id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
            NSString *url = LGUploadResultURL(json);
            if (url.length && ![url hasPrefix:@"http"]) { url = AbsoluteURL(url); }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!url.length) {
                    LGToast(error ? error.localizedDescription : @"上传失败，换一张图再试");
                    if (done) { done(nil); }
                    return;
                }
                if (done) { done(url); }
            });
        }];
    [task resume];
}

#pragma mark - 带进度的图片上传


@implementation LGUploadDelegate

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
   didSendBodyData:(int64_t)bytesSent totalBytesSent:(int64_t)totalBytesSent
totalBytesExpectedToSend:(int64_t)totalBytesExpectedToSend {
    if (totalBytesExpectedToSend > 0 && self.progress) {
        self.progress(MIN(1.0, (double)totalBytesSent / (double)totalBytesExpectedToSend));
    }
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
didCompleteWithError:(NSError *)error {
    if (!error && self.done) { self.done(nil, nil); }
}

@end

void LGUploadImageProgress(UIImage *image, void (^progress)(double), void (^done)(NSString *url)) {
    if (!image) { return; }
    NSData *data = UIImageJPEGRepresentation(LGDownscaleImage(image, 1600), 0.85);
    /* 服务端走的是裸二进制 + X-File-Name，multipart 会被拒；和视频共用同一条通道 */
    LGUploadFileProgress(data, @"photo.jpg", @"image/jpeg", progress, done);
    return;
    NSString *boundary = @"----LGBoundaryLuma";
    NSMutableData *body = [NSMutableData data];
    [body appendData:[[NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"file\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [body appendData:data];
    [body appendData:[[NSString stringWithFormat:@"\r\n--%@--\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LGShareURL([kAPIBase stringByAppendingString:@"/upload"])]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 60;
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:[kOrigin stringByAppendingString:@"/"] forHTTPHeaderField:@"Referer"];
    [request setValue:@"application/json, text/plain, */*" forHTTPHeaderField:@"Accept"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    NSString *lgCookie = LGCookieHeader(); if (lgCookie.length) { [request setValue:lgCookie forHTTPHeaderField:@"Cookie"]; }
    request.HTTPBody = body;

    LGUploadDelegate *delegate = [[LGUploadDelegate alloc] init];
    delegate.progress = progress;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:[NSURLSessionConfiguration defaultSessionConfiguration]
                                                         delegate:delegate delegateQueue:[NSOperationQueue mainQueue]];
    NSURLSessionUploadTask *task = [session uploadTaskWithRequest:request fromData:body
                                                completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
        id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
        NSString *url = LGUploadResultURL(json);
        if (url.length && ![url hasPrefix:@"http"]) { url = AbsoluteURL(url); }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!url.length) {
                LGToast(error ? error.localizedDescription : @"上传失败");
                if (done) { done(@""); }
                return;
            }
            if (done) { done(url); }
        });
        [session finishTasksAndInvalidate];
    }];
    [task resume];
}
