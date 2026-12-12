#import "LGUmbrella.h"

#pragma mark - 视频标签页


@implementation LGVideoTagViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIButton *back = BTN(CGRectMake(10, 52, 40, 36), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    back.tintColor = M3Primary();
    [self.view addSubview:back];
    UILabel *title = LBL(CGRectMake(54, 54, w - 70, 30), @"标签", 18, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 102, w - 32, 104)];
    hero.backgroundColor = M3Container();
    hero.layer.cornerRadius = 18;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:hero];
    UILabel *tagLabel = LBL(CGRectMake(18, 14, w - 68, 30), [NSString stringWithFormat:@"#%@", self.tag ?: @""], 24, UIFontWeightBold,
                            [UIColor colorWithRed:0.16 green:0.48 blue:0.94 alpha:1]);
    [hero addSubview:tagLabel];
    self.likeStat = LBL(CGRectMake(18, 58, (w - 70) / 3, 18), @"0 人点赞", 11, UIFontWeightMedium, M3Variant());
    self.viewStat = LBL(CGRectMake(18 + (w - 70) / 3, 58, (w - 70) / 3, 18), @"0 人浏览", 11, UIFontWeightMedium, M3Variant());
    self.videoStat = LBL(CGRectMake(18 + (w - 70) / 3 * 2, 58, (w - 70) / 3, 18), @"0 条视频", 11, UIFontWeightMedium, M3Variant());
    [hero addSubview:self.likeStat];
    [hero addSubview:self.viewStat];
    [hero addSubview:self.videoStat];
    self.status = LBL(CGRectMake(20, 212, w - 40, 24), @"正在加载…", 13, UIFontWeightRegular, M3Variant());
    self.status.textAlignment = NSTextAlignmentCenter;
    self.status.userInteractionEnabled = YES;
    [self.status addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(statusTapped)]];
    [self.view addSubview:self.status];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 240, w, self.view.bounds.size.height - 240)
                                                 style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 94;
    [self.view addSubview:self.table];
    [self load];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.status.frame = CGRectMake(20, 212, w - 40, 24);
    self.table.frame = CGRectMake(0, 240, w, MAX(0, h - 240));
}

- (void)backTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)statusTapped {
    [self load];
}

- (void)load {
    NSString *tag = self.tag ?: @"";
    NSString *encoded = [tag stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    self.status.text = @"正在加载…";
    __weak typeof(self) weakSelf = self;
    [LGAPI getRetry:[NSString stringWithFormat:@"/tag_info?tag=%@", encoded] tries:3 completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                self_.table.hidden = YES;
                self_.status.text = error ? @"加载失败，点此重试" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"标签加载失败，点此重试");
                return;
            }
            self_.moments = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
            self_.likeStat.text = [NSString stringWithFormat:@"%@ 人点赞", json[@"likes"] ?: @0];
            self_.viewStat.text = [NSString stringWithFormat:@"%@ 人浏览", json[@"views"] ?: @0];
            self_.videoStat.text = [NSString stringWithFormat:@"%@ 条视频", json[@"video_count"] ?: @0];
            self_.table.hidden = self_.moments.count == 0;
            self_.status.text = self_.moments.count ? @"" : @"这个标签还没有视频，点此重试";
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.moments.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"tag-video"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"tag-video"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
    NSDictionary *m = self.moments[indexPath.row];
    NSDictionary *video = [m[@"video"] isKindOfClass:[NSDictionary class]] ? m[@"video"]
                        : ([m[@"video"] isKindOfClass:[NSString class]] ? @{@"url": m[@"video"]} : nil);
    UIImageView *thumb = [[UIImageView alloc] initWithFrame:CGRectMake(16, 10, 72, 72)];
    thumb.backgroundColor = M3High();
    thumb.layer.cornerRadius = 12;
    thumb.clipsToBounds = YES;
    thumb.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:thumb];
    NSString *url = AbsoluteURL(video[@"thumb"] ?: m[@"image"]);
    if (url.length) { [LGMedia imageFor:url completion:^(UIImage *img) { thumb.image = img; }]; }
    UIImageView *play = [[UIImageView alloc] initWithFrame:CGRectMake(34, 28, 36, 36)];
    play.image = [UIImage systemImageNamed:@"play.circle.fill"];
    play.tintColor = [UIColor colorWithWhite:1 alpha:0.9];
    [thumb addSubview:play];

    NSDictionary *author = [m[@"author"] isKindOfClass:[NSDictionary class]] ? m[@"author"] : nil;
    NSString *name = STR(m[@"vaccount"][@"name"]);
    if (!name.length) { name = STR(author[@"name"]); }
    if (!name.length) { name = @"视频号"; }
    [cell.contentView addSubview:LBL(CGRectMake(100, 12, self.view.bounds.size.width - 116, 18), name, 13, UIFontWeightSemibold, M3OnSurface())];
    NSString *caption = LGContentWithoutTags(STR(m[@"content"]));
    UILabel *text = LBL(CGRectMake(100, 34, self.view.bounds.size.width - 116, 34), caption, 12, UIFontWeightRegular, M3Variant());
    text.numberOfLines = 2;
    [cell.contentView addSubview:text];
    NSInteger likes = [m[@"likes"] isKindOfClass:[NSArray class]] ? [m[@"likes"] count] : 0;
    NSInteger views = [m[@"view_count"] integerValue];
    [cell.contentView addSubview:LBL(CGRectMake(100, 68, self.view.bounds.size.width - 116, 16),
                                     [NSString stringWithFormat:@"%ld 赞 · %ld 浏览", (long)likes, (long)views],
                                     10, UIFontWeightMedium, M3Variant())];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *m = self.moments[indexPath.row];
    NSDictionary *video = [m[@"video"] isKindOfClass:[NSDictionary class]] ? m[@"video"]
                        : ([m[@"video"] isKindOfClass:[NSString class]] ? @{@"url": m[@"video"]} : nil);
    if (!STR(video[@"url"]).length) { LGToast(@"这条标签视频没有地址"); return; }
    Class cls = NSClassFromString(@"MomentPlayerViewController");
    if (!cls) { return; }
    UIViewController *player = [[cls alloc] init];
    [player setValue:AbsoluteURL(video[@"url"]) forKey:@"videoURLString"];
    [player setValue:m forKey:@"moment"];
    [player setValue:@"" forKey:@"vaccName"];
    [player setValue:^{ } forKey:@"onChanged"];
    player.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:player animated:YES completion:nil];
}

@end
