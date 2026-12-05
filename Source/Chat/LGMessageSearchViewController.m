#import "LGMessageSearchViewController.h"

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
