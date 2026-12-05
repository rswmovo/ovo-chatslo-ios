#import "GroupTodoViewController.h"

@implementation GroupTodoViewController

- (instancetype)initWithGid:(NSInteger)gid {
    self = [super init];
    if (self) { _gid = gid; _todos = @[]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"群待办";
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, self.view.bounds.size.height) style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];
    UIBarButtonItem *add = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addTapped)];
    self.navigationItem.rightBarButtonItem = add;
    [self loadTodos];
}

- (void)loadTodos {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_todo?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!error && [json[@"todos"] isKindOfClass:[NSArray class]]) { weakSelf.todos = json[@"todos"]; }
            [weakSelf.table reloadData];
        });
    }];
}

- (void)addTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新增群待办" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"待办内容"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"添加" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        if (!title.length) { return; }
        [LGAPI post:@"/group_todo" body:@{@"gid": @(weakSelf.gid), @"action": @"add", @"title": title} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.todos.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"todo"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"todo"]; }
    NSDictionary *todo = self.todos[indexPath.row];
    BOOL done = [todo[@"done"] boolValue];
    cell.textLabel.text = STR(todo[@"title"]);
    cell.textLabel.textColor = done ? M3Variant() : M3OnSurface();
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.text = done ? @"已完成" : @"待完成";
    cell.detailTextLabel.textColor = done ? M3Primary() : M3Variant();
    cell.imageView.image = [UIImage systemImageNamed:done ? @"checkmark.circle.fill" : @"circle"];
    cell.imageView.tintColor = done ? M3Primary() : M3Variant();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *todo = self.todos[indexPath.row];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_todo" body:@{@"gid": @(self.gid), @"action": @"toggle", @"id": STR(todo[@"id"])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
    }];
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle != UITableViewCellEditingStyleDelete) { return; }
    NSDictionary *todo = self.todos[indexPath.row];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_todo" body:@{@"gid": @(self.gid), @"action": @"delete", @"id": STR(todo[@"id"])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
    }];
}

@end
