#import "LGMentionsViewController.h"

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
