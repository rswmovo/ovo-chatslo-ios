#import "MomentsViewController.h"

@implementation MomentsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"朋友圈");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.estimatedRowHeight = 120;

    CGFloat w = self.view.bounds.size.width;
    UIView *head = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 78)];
    head.backgroundColor = [UIColor clearColor];
    UIButton *entry = [UIButton buttonWithType:UIButtonTypeCustom];
    entry.frame = CGRectMake(16, 12, w - 32, 58);
    entry.backgroundColor = M3Container();
    entry.layer.cornerRadius = 18;
    entry.layer.cornerCurve = kCACornerCurveContinuous;
    entry.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [entry setTitle:@"  LU 视频 · 我的视频号" forState:UIControlStateNormal];
    [entry setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    entry.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [entry setImage:LGIconImage(@"play.rectangle.fill", 22) forState:UIControlStateNormal];
    entry.tintColor = M3Primary();
    entry.imageEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 10);
    [entry addTarget:self action:@selector(luEntryTapped) forControlEvents:UIControlEventTouchUpInside];
    [head addSubview:entry];
    self.table.tableHeaderView = head;

    [self load];
}

- (void)luEntryTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_ || error) { if (error) { LGToast(error.localizedDescription); } return; }
            NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
            if (account && STR(account[@"name"]).length) {
                VaccHomeViewController *home = [[VaccHomeViewController alloc] initWithUid:[LGMeId() integerValue]];
                [self_.navigationController pushViewController:home animated:YES];
            } else {
                Class cls = NSClassFromString(@"VaccViewController");
                if (!cls) { return; }
                UIViewController *page = [[cls alloc] init];
                page.modalPresentationStyle = UIModalPresentationFullScreen;
                __weak UIViewController *weakPage = page;
                NSString *oldUid = LGMeId();
                void (^done)(void) = ^{
                    [weakPage dismissViewControllerAnimated:YES completion:^{
                        VaccHomeViewController *home = [[VaccHomeViewController alloc] initWithUid:[oldUid integerValue]];
                        [weakSelf.navigationController pushViewController:home animated:YES];
                    }];
                };
                [page setValue:[done copy] forKey:@"onDone"];
                [self_ presentViewController:page animated:YES completion:nil];
            }
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/moments" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.moments = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        [self_.table reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.moments.count ? self.moments.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.moments.count) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"empty"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.text = @"还没有动态";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    }
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"moment"];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSDictionary *moment = self.moments[indexPath.row];

    NSDictionary *author = [moment[@"author"] isKindOfClass:[NSDictionary class]] ? moment[@"author"] : nil;
    NSDictionary *vacc = [moment[@"vacc"] isKindOfClass:[NSDictionary class]] ? moment[@"vacc"] : nil;
    NSString *name = STR(vacc[@"name"]);
    if (!name.length) { name = STR(author[@"name"]); }
    if (!name.length) { name = @"匿名用户"; }

    UIView *card = [[UIView alloc] initWithFrame:CGRectZero];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 18;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.tag = 100;
    [cell.contentView addSubview:card];

    UILabel *title = LBL(CGRectZero, name, 16, UIFontWeightSemibold, M3OnSurface());
    title.tag = 101;
    [card addSubview:title];

    UILabel *time = LBL(CGRectZero, LGTimeText([moment[@"ts"] doubleValue]), 11, UIFontWeightRegular, M3Variant());
    time.tag = 102;
    time.textAlignment = NSTextAlignmentRight;
    [card addSubview:time];

    UILabel *text = LBL(CGRectZero, STR(moment[@"content"]), 14, UIFontWeightRegular, M3OnSurface());
    text.numberOfLines = 0;
    text.tag = 103;
    [card addSubview:text];

    UIImageView *image = [[UIImageView alloc] initWithFrame:CGRectZero];
    image.contentMode = UIViewContentModeScaleAspectFill;
    image.clipsToBounds = YES;
    image.layer.cornerRadius = 12;
    image.tag = 104;
    image.hidden = YES;
    [card addSubview:image];

    UILabel *meta = LBL(CGRectZero, [NSString stringWithFormat:@"%lu 赞 · %lu 评论",
                                    (unsigned long)([moment[@"likes"] isKindOfClass:[NSArray class]] ? [moment[@"likes"] count] : 0),
                                    (unsigned long)([moment[@"comments"] isKindOfClass:[NSArray class]] ? [moment[@"comments"] count] : 0)],
                      12, UIFontWeightMedium, M3Variant());
    meta.tag = 105;
    [card addSubview:meta];

    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    [like setImage:[UIImage systemImageNamed:@"heart"] forState:UIControlStateNormal];
    like.tintColor = M3Primary();
    like.tag = 300 + indexPath.row;
    [like addTarget:self action:@selector(likeTapped:) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:like];

    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.moments.count) { return; }
    NSDictionary *moment = self.moments[indexPath.row];
    CGFloat w = tableView.bounds.size.width;
    CGFloat cardWidth = w - 32;
    UIView *card = [cell.contentView viewWithTag:100];
    card.frame = CGRectMake(16, 8, cardWidth, 0);

    UIView *title = [card viewWithTag:101];
    title.frame = CGRectMake(16, 12, cardWidth - 90, 22);
    UIView *time = [card viewWithTag:102];
    time.frame = CGRectMake(cardWidth - 100, 16, 84, 16);

    UILabel *text = [card viewWithTag:103];
    NSString *content = STR(moment[@"content"]);
    CGFloat textHeight = content.length ? [content boundingRectWithSize:CGSizeMake(cardWidth - 32, CGFLOAT_MAX)
                                                                options:NSStringDrawingUsesLineFragmentOrigin
                                                             attributes:@{NSFontAttributeName: text.font}
                                                                context:nil].size.height : 0;
    text.frame = CGRectMake(16, 40, cardWidth - 32, textHeight);

    UIImageView *image = [card viewWithTag:104];
    NSString *raw = STR(moment[@"image"]);
    if (!raw.length && [moment[@"images"] isKindOfClass:[NSArray class]] && [moment[@"images"] count]) {
        raw = STR(moment[@"images"][0]);
    }
    CGFloat imageHeight = raw.length ? 180 : 0;
    image.frame = CGRectMake(16, 44 + textHeight, cardWidth - 32, imageHeight);
    image.hidden = !raw.length;
    if (raw.length) {
        NSString *url = AbsoluteURL(raw);
        __weak UIImageView *weakImage = image;
        [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { weakImage.image = img; } }];
    }

    CGFloat bottom = 44 + textHeight + imageHeight;
    UILabel *meta = [card viewWithTag:105];
    meta.frame = CGRectMake(16, bottom + 8, cardWidth - 90, 18);
    UIButton *like = nil;
    for (UIView *v in card.subviews) { if ([v isKindOfClass:[UIButton class]]) { like = (UIButton *)v; break; } }
    like.frame = CGRectMake(cardWidth - 52, bottom + 4, 36, 30);

    card.frame = CGRectMake(16, 8, cardWidth, bottom + 36);
}

- (void)likeTapped:(UIButton *)sender {
    NSInteger index = sender.tag - 300;
    if (index < 0 || index >= (NSInteger)self.moments.count) { return; }
    NSDictionary *moment = self.moments[index];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/like" body:@{@"moment_id": STR(moment[@"id"])} completion:^(NSDictionary *json, NSError *error) {
        if (!error) { [weakSelf load]; }
    }];
}

@end
