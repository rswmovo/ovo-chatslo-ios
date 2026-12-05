#import "GroupPollViewController.h"

@implementation GroupPollViewController

- (instancetype)initWithGid:(NSInteger)gid { self = [super init]; if (self) { _gid = gid; _polls = @[]; } return self; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"群投票";
    self.view.backgroundColor = M3Surface();
    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self; self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(createTapped)];
    [self loadPolls];
}

- (void)loadPolls {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_poll?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!error && [json[@"polls"] isKindOfClass:[NSArray class]]) weakSelf.polls = json[@"polls"];
            [weakSelf.table reloadData];
        });
    }];
}

- (void)createTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发起群投票" message:@"第一行主题，第二行选项用逗号分隔" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"投票主题"; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"选项1,选项2,选项3"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"创建" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        NSString *raw = alert.textFields.lastObject.text ?: @"";
        NSArray *opts = [raw componentsSeparatedByString:@","];
        if (!title.length || opts.count < 2) { LGToast(@"标题和至少两个选项都要填"); return; }
        [LGAPI post:@"/group_poll" body:@{@"gid": @(weakSelf.gid), @"action": @"create", @"title": title, @"options": opts} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadPolls]; });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.polls.count; }
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 86; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"poll"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"poll"]; }
    NSDictionary *poll = self.polls[indexPath.row];
    cell.textLabel.text = STR(poll[@"title"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSMutableArray *parts = [NSMutableArray array];
    for (NSDictionary *o in poll[@"options"]) {
        NSInteger count = [o[@"votes"] isKindOfClass:[NSArray class]] ? [o[@"votes"] count] : 0;
        [parts addObject:[NSString stringWithFormat:@"%@ %ld票", STR(o[@"text"]), (long)count]];
    }
    cell.detailTextLabel.text = [parts componentsJoinedByString:@"  ·  "];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    cell.detailTextLabel.numberOfLines = 2;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *poll = self.polls[indexPath.row];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:STR(poll[@"title"]) message:@"选择一项投票" preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (NSDictionary *opt in poll[@"options"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:STR(opt[@"text"]) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [LGAPI post:@"/group_poll" body:@{@"gid": @(weakSelf.gid), @"action": @"vote", @"id": STR(poll[@"id"]), @"options": @[STR(opt[@"id"])]} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadPolls]; });
            }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

@end
