#import "LGUmbrella.h"

#pragma mark - 聊天列表


@implementation LGMentionsViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"提到我的";
    self.view.backgroundColor = M3Surface();
    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    self.table.dataSource = self; self.table.delegate = self; self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];
    NSMutableArray *rows = [NSMutableArray array];
    LGChatStore *store = [LGChatStore shared];
    for (NSString *key in store.conversations) {
        NSDictionary *conv = store.conversations[key];
        NSString *cname = [store nameForConv:conv];
        for (NSDictionary *m in conv[@"messages"]) {
            NSArray *mns = m[@"mentions"];
            if (![mns isKindOfClass:[NSArray class]]) { continue; }
            BOOL hit = false;
            for (id v in mns) { NSString *sv = STR(v); if ([sv isEqualToString:@"all"] || [sv isEqualToString:@"0"] || [sv isEqualToString:LGMeId()]) { hit = true; } }
            if (!hit) { continue; }
            NSString *text = STR(m[@"content"]);
            if (!text.length) { text = LGPreviewText(m); }
            [rows addObject:@{@"key": key, @"name": cname ?: @"群聊", @"text": text, @"mid": STR(m[@"id"]), @"ts": m[@"ts"] ?: @0}];
        }
    }
    [rows sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) { return [b[@"ts"] compare:a[@"ts"]]; }];
    self.rows = rows;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rows.count; }
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 66; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"mention"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"mention"]; }
    NSDictionary *row = self.rows[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3Primary();
    cell.detailTextLabel.text = STR(row[@"text"]);
    cell.detailTextLabel.numberOfLines = 2;
    cell.detailTextLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = self.rows[indexPath.row];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:STR(row[@"key"])];
    chat.highlightMessageId = STR(row[@"mid"]);
    [self.navigationController pushViewController:chat animated:YES];
}
@end


@implementation LGMessageSearchViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"搜索消息";
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    self.searchField = FIELD(CGRectMake(16, 62, w - 32, 40), @"搜索聊天记录、联系人、群", NO);
    self.searchField.delegate = self;
    self.searchField.returnKeyType = UIReturnKeySearch;
    [self.searchField becomeFirstResponder];
    [self.view addSubview:self.searchField];
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 110, w, self.view.bounds.size.height - 110) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
    [self buildIndex];
}

- (void)buildIndex {
    NSMutableArray *all = [NSMutableArray array];
    LGChatStore *store = [LGChatStore shared];
    for (NSString *key in store.conversations) {
        NSDictionary *conv = store.conversations[key];
        NSString *convName = [store nameForConv:conv];
        for (NSDictionary *m in conv[@"messages"]) {
            NSString *text = STR(m[@"content"]);
            if (!text.length) { text = LGPreviewText(m); }
            if (!text.length) { continue; }
            [all addObject:@{@"convKey": key, @"convName": convName ?: @"聊天", @"text": text,
                             @"mid": STR(m[@"id"]), @"ts": m[@"ts"] ?: @0}];
        }
    }
    self.allResults = all;
    self.results = @[];
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    NSString *next = [textField.text stringByReplacingCharactersInRange:range withString:string];
    NSString *kw = [next stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!kw.length) { self.results = @[]; [self.table reloadData]; return YES; }
    NSMutableArray *matched = [NSMutableArray array];
    for (NSDictionary *row in self.allResults) {
        if ([STR(row[@"text"]) rangeOfString:kw options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [STR(row[@"convName"]) rangeOfString:kw options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [matched addObject:row];
            if (matched.count >= 100) { break; }
        }
    }
    self.results = matched;
    [self.table reloadData];
    return YES;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.results.count; }

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 66; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"search"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"search"]; }
    NSDictionary *row = self.results[indexPath.row];
    cell.textLabel.text = STR(row[@"convName"]);
    cell.textLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3Primary();
    cell.detailTextLabel.text = STR(row[@"text"]);
    cell.detailTextLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3OnSurface();
    cell.detailTextLabel.numberOfLines = 2;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = self.results[indexPath.row];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:STR(row[@"convKey"])];
    chat.highlightMessageId = STR(row[@"mid"]);
    [self.navigationController pushViewController:chat animated:YES];
}

@end


/** 取名字首字的拼音首字母，失败归 # */
NSString *LGPinyinInitial(NSString *name) {
    if (!name.length) { return @"#"; }
    unichar c = [name characterAtIndex:0];
    if (c < 128) {
        char ch = (char)c;
        if (isalpha(ch)) { return [[NSString stringWithFormat:@"%c", (char)toupper(ch)] uppercaseString]; }
        return @"#";
    }
    NSMutableString *m = [[name substringToIndex:1] mutableCopy];
    CFStringTransform((__bridge CFMutableStringRef)m, NULL, kCFStringTransformToLatin, false);
    CFStringTransform((__bridge CFMutableStringRef)m, NULL, kCFStringTransformStripDiacritics, false);
    if (!m.length) { return @"#"; }
    unichar f = [m characterAtIndex:0];
    if (f >= 'a' && f <= 'z') { return [[NSString stringWithFormat:@"%c", (char)(f - 32)] uppercaseString]; }
    if (f >= 'A' && f <= 'Z') { return [[NSString stringWithFormat:@"%c", (char)f] uppercaseString]; }
    return @"#";
}
