#import "LGUmbrella.h"

#pragma mark - 搜索


@implementation SearchViewController

- (instancetype)initWithMoments:(NSArray *)moments {
    self = [super init];
    if (self) { _all = moments ?: @[]; _filtered = @[]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();

    /* 这一页现在从论坛右上角弹出，左上角按钮退回 */
    UIButton *msgButton = [UIButton buttonWithType:UIButtonTypeSystem];
    msgButton.frame = CGRectMake(16, 60, 40, 36);
    [msgButton setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    msgButton.tintColor = M3Primary();
    msgButton.backgroundColor = M3Container();
    msgButton.layer.cornerRadius = 18;
    msgButton.layer.cornerCurve = kCACornerCurveContinuous;
    [msgButton addTarget:self action:@selector(messagesTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:msgButton];
    [self.view addSubview:LBL(CGRectMake(66, 62, 220, 30), @"搜索视频", 24, UIFontWeightBold, M3OnSurface())];

    self.searchField = FIELD(CGRectZero, @"搜视频、作者或 #标签", NO);
    self.searchField.delegate = self;
    self.searchField.returnKeyType = UIReturnKeySearch;
    self.searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    [self.searchField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:self.searchField];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 92;
    [self.view addSubview:self.table];

    self.emptyLabel = LBL(CGRectZero, @"输入关键词或 #标签开始搜索", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.hidden = self.filtered.count > 0;
    [self.view addSubview:self.emptyLabel];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.searchField.frame = CGRectMake(20, 100, w - 40, 46);
    self.table.frame = CGRectMake(0, 156, w, self.view.bounds.size.height - 156 - 96);
    self.emptyLabel.frame = CGRectMake(20, 220, w - 40, 30);
}

- (void)messagesTapped {
    if (self.onBack) { self.onBack(); return; }
    if (self.onMessages) { self.onMessages(); }
}

- (void)updateMoments:(NSArray *)moments {
    self.all = moments ?: @[];
    [self textChanged];
}

- (void)textChanged {
    NSString *keyword = [self.searchField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([keyword hasPrefix:@"#"]) { keyword = [keyword substringFromIndex:1]; }
    if (!keyword.length) {
        self.filtered = @[];
        self.emptyLabel.text = @"输入关键词或 #标签开始搜索";
    } else {
        NSMutableArray *matches = [NSMutableArray array];
        for (NSDictionary *moment in self.all) {
            if (![moment isKindOfClass:[NSDictionary class]]) { continue; }
            NSDictionary *author = [moment[@"author"] isKindOfClass:[NSDictionary class]] ? moment[@"author"] : nil;
            NSDictionary *vacc = [moment[@"vaccount"] isKindOfClass:[NSDictionary class]] ? moment[@"vaccount"] : nil;
            NSArray *tags = LGTagsFromMoment(moment);
            NSString *haystack = [NSString stringWithFormat:@"%@ %@ %@ %@ %@",
                                  STR(moment[@"content"]), STR(vacc[@"name"]),
                                  STR(author[@"name"]), STR(moment[@"user_name"]),
                                  [tags componentsJoinedByString:@" "]];
            if ([haystack rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound) {
                [matches addObject:moment];
            }
        }
        self.filtered = matches;
        self.emptyLabel.text = [NSString stringWithFormat:@"没有找到“%@”相关视频", keyword];
    }
    self.emptyLabel.hidden = self.filtered.count > 0;
    [self.table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.filtered.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"search"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"search"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }
    NSDictionary *moment = self.filtered[indexPath.row];
    if (![moment isKindOfClass:[NSDictionary class]]) { moment = @{}; }

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 5, self.view.bounds.size.width - 32, 82)];
    card.backgroundColor = M3High();
    card.layer.cornerRadius = 18;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    NSDictionary *video = [moment[@"video"] isKindOfClass:[NSDictionary class]] ? moment[@"video"] : nil;
    NSString *thumb = AbsoluteURL(video[@"thumb"] ?: moment[@"image"]);
    UIImageView *cover = [[UIImageView alloc] initWithFrame:CGRectMake(12, 11, 60, 60)];
    cover.backgroundColor = M3Container();
    cover.layer.cornerRadius = 12;
    cover.layer.cornerCurve = kCACornerCurveContinuous;
    cover.clipsToBounds = YES;
    cover.contentMode = UIViewContentModeScaleAspectFill;
    [card addSubview:cover];
    if (thumb.length) { [LGMedia imageFor:thumb completion:^(UIImage *img) { cover.image = img; }]; }

    NSDictionary *author = [moment[@"author"] isKindOfClass:[NSDictionary class]] ? moment[@"author"] : nil;
    NSDictionary *vacc = [moment[@"vaccount"] isKindOfClass:[NSDictionary class]] ? moment[@"vaccount"] : nil;
    NSString *name = STR(vacc[@"name"]);
    if (!name.length) { name = STR(author[@"name"]); }
    if (!name.length) { name = STR(moment[@"user_name"]); }
    if (!name.length) { name = @"匿名用户"; }
    [card addSubview:LBL(CGRectMake(82, 12, card.bounds.size.width - 96, 20), name, 14, UIFontWeightSemibold, M3Primary())];
    UILabel *text = LBL(CGRectMake(82, 34, card.bounds.size.width - 96, 38), STR(moment[@"content"]),
                        12, UIFontWeightRegular, M3OnSurface());
    text.numberOfLines = 2;
    [card addSubview:text];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *moment = self.filtered[indexPath.row];
    CommentViewController *sheet = [[CommentViewController alloc] initWithMoment:moment];
    sheet.modalPresentationStyle = UIModalPresentationOverFullScreen;
    sheet.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    [self presentViewController:sheet animated:YES completion:nil];
}

@end
