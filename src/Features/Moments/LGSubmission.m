#import "LGUmbrella.h"

#pragma mark - 投稿

@implementation BuddyFormViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    LGAddHeader(self, self, @"投稿");

    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 96, w, h - 96 - 96)];
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.alwaysBounceVertical = YES;
    self.scroll.contentInset = UIEdgeInsetsMake(0, 0, 24, 0);
    [self.view addSubview:self.scroll];

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 14, w - 32, 104)];
    hero.backgroundColor = M3Container();
    hero.layer.cornerRadius = 24;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [self.scroll addSubview:hero];

    UIView *icon = [[UIView alloc] initWithFrame:CGRectMake(18, 20, 48, 48)];
    icon.backgroundColor = M3PrimaryContainer();
    icon.layer.cornerRadius = 16;
    icon.layer.cornerCurve = kCACornerCurveContinuous;
    [hero addSubview:icon];
    UILabel *iconLabel = LBL(CGRectMake(0, 0, 48, 48), @"搭", 24, UIFontWeightBold, M3Primary());
    iconLabel.textAlignment = NSTextAlignmentCenter;
    [icon addSubview:iconLabel];
    [hero addSubview:LBL(CGRectMake(82, 22, w - 130, 26), @"找搭子，写投稿", 20, UIFontWeightBold, M3OnSurface())];
    UILabel *sub = LBL(CGRectMake(82, 50, w - 130, 34), @"一句宣言 + 几个标签\n让同频的人先看到你", 12, UIFontWeightRegular, M3Variant());
    sub.numberOfLines = 2;
    [hero addSubview:sub];

    UIView *card1 = [[UIView alloc] initWithFrame:CGRectMake(16, 136, w - 32, 146)];
    card1.backgroundColor = M3Container();
    card1.layer.cornerRadius = 24;
    card1.layer.cornerCurve = kCACornerCurveContinuous;
    [self.scroll addSubview:card1];
    [card1 addSubview:LBL(CGRectMake(18, 18, w - 70, 22), @"搭子宣言", 15, UIFontWeightSemibold, M3OnSurface())];
    self.taglineCount = LBL(CGRectMake(w - 94, 18, 60, 20), @"0 / 60", 11, UIFontWeightMedium, M3Variant());
    self.taglineCount.textAlignment = NSTextAlignmentRight;
    [card1 addSubview:self.taglineCount];
    self.taglineField = FIELD(CGRectMake(16, 48, w - 64, 52), @"例如：周末一起去爬山", NO);
    self.taglineField.layer.cornerRadius = 16;
    self.taglineField.layer.borderWidth = 0;
    self.taglineField.backgroundColor = M3High();
    [card1 addSubview:self.taglineField];
    [card1 addSubview:LBL(CGRectMake(18, 112, w - 70, 18), @"必填，尽量写清楚时间和想做的事", 11, UIFontWeightRegular, M3Variant())];
    [self.taglineField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];

    UIView *card2 = [[UIView alloc] initWithFrame:CGRectMake(16, 300, w - 32, 152)];
    card2.backgroundColor = M3Container();
    card2.layer.cornerRadius = 24;
    card2.layer.cornerCurve = kCACornerCurveContinuous;
    [self.scroll addSubview:card2];
    [card2 addSubview:LBL(CGRectMake(18, 18, w - 70, 22), @"兴趣标签", 15, UIFontWeightSemibold, M3OnSurface())];
    [card2 addSubview:LBL(CGRectMake(18, 42, w - 70, 18), @"用逗号分隔，最多 6 个", 11, UIFontWeightRegular, M3Variant())];
    self.tagsField = FIELD(CGRectMake(16, 68, w - 64, 48), @"爬山，摄影，咖啡", NO);
    self.tagsField.layer.cornerRadius = 16;
    self.tagsField.layer.borderWidth = 0;
    self.tagsField.backgroundColor = M3High();
    [card2 addSubview:self.tagsField];
    self.tagPreview = LBL(CGRectMake(18, 124, w - 70, 20), @"", 11, UIFontWeightMedium, M3Primary());
    [card2 addSubview:self.tagPreview];
    [self.tagsField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];

    self.hint = LBL(CGRectMake(18, 466, w - 36, 40), @"", 12, UIFontWeightRegular, M3Variant());
    self.hint.numberOfLines = 2;
    [self.scroll addSubview:self.hint];
    self.scroll.contentSize = CGSizeMake(w, 526);

    self.submitButton = FILLED(CGRectMake(16, h - 86, w - 32, 52), @"发布投稿", self, @selector(submitTapped));
    [self.view addSubview:self.submitButton];
    self.keeper = [LGKeyboardKeeper keep:self.submitButton gap:12];
    [self loadMine];
    [self textChanged];
}

- (void)textChanged {
    NSString *tagline = self.taglineField.text ?: @"";
    NSUInteger count = tagline.length;
    self.taglineCount.text = [NSString stringWithFormat:@"%lu / 60", (unsigned long)count];
    self.taglineCount.textColor = count > 60 ? [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1] : M3Variant();
    NSMutableArray *tags = [NSMutableArray array];
    for (NSString *raw in [self.tagsField.text componentsSeparatedByString:@","]) {
        NSString *tag = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (tag.length && tags.count < 6) { [tags addObject:[NSString stringWithFormat:@"#%@", tag]]; }
    }
    self.tagPreview.text = tags.count ? [tags componentsJoinedByString:@"  "] : @"";
}

- (void)loadMine {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/buddy_mine" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *buddy = [json[@"buddy"] isKindOfClass:[NSDictionary class]] ? json[@"buddy"] : nil;
        if (!buddy) { return; }
        self_.taglineField.text = STR(buddy[@"tagline"]);
        NSMutableArray *tags = [NSMutableArray array];
        if ([buddy[@"tags"] isKindOfClass:[NSArray class]]) {
            for (id tag in buddy[@"tags"]) { if (STR(tag).length) { [tags addObject:STR(tag)]; } }
        }
        self_.tagsField.text = [tags componentsJoinedByString:@","];
        self_.hint.text = @"已有投稿，提交会覆盖";
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)submitTapped {
    NSString *tagline = [self.taglineField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!tagline.length) { self.hint.text = @"先写一句搭子宣言"; return; }
    if (tagline.length > 60) { self.hint.text = @"搭子宣言最多 60 字"; return; }
    NSMutableArray *tags = [NSMutableArray array];
    for (NSString *raw in [self.tagsField.text componentsSeparatedByString:@","]) {
        NSString *tag = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (tag.length) { [tags addObject:tag]; }
    }
    self.hint.text = @"正在提交…";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/buddy_upload" body:@{@"tagline": tagline, @"tags": tags}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.hint.text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"提交失败");
            return;
        }
        LGToast(@"投稿已提交");
        if (self_.onDone) { self_.onDone(); }
        [self_.navigationController popViewControllerAnimated:YES];
    }];
}

@end

@implementation BuddyViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"搭子投稿");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 200));
    self.table.rowHeight = 74;

    self.submitButton = FILLED(CGRectMake(16, self.view.bounds.size.height - 92, w - 32, 46), @"写一条投稿", self, @selector(formTapped));
    [self.view addSubview:self.submitButton];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/buddy_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.items = [json[@"buddies"] isKindOfClass:[NSArray class]] ? json[@"buddies"] : @[];
        [self_.table reloadData];
    }];
}

- (void)formTapped {
    BuddyFormViewController *page = [[BuddyFormViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^{ [weakSelf load]; };
    [self.navigationController pushViewController:page animated:YES];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count ? self.items.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.items.count) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"empty"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.text = @"还没有人投稿";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    }
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"buddy"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"buddy"];
    }
    cell.backgroundColor = M3Container();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSDictionary *row = self.items[indexPath.row];
    NSString *name = STR(row[@"name"]);
    NSString *tagline = STR(row[@"tagline"]);
    cell.textLabel.text = tagline.length ? tagline : (name.length ? name : @"未命名投稿");
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3OnSurface();

    NSMutableArray *tags = [NSMutableArray array];
    if ([row[@"tags"] isKindOfClass:[NSArray class]]) {
        for (id tag in row[@"tags"]) { if (STR(tag).length) { [tags addObject:STR(tag)]; } }
    }
    NSMutableString *detail = [NSMutableString string];
    if (name.length) { [detail appendFormat:@"%@  ", name]; }
    if (tags.count) { [detail appendFormat:@"#%@", [tags componentsJoinedByString:@" #"]]; }
    if ([row[@"online"] boolValue]) { [detail appendString:@"  ● 在线"]; }
    cell.detailTextLabel.text = detail.length ? detail : @"";
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    return cell;
}

@end
