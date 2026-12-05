#import "MemberPickerViewController.h"

@implementation MemberPickerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"邀请好友");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.friends = [LGChatStore shared].people.allValues ?: @[];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.friends.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pickm"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"pickm"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *user = self.friends[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = STR(self.friends[indexPath.row][@"id"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_add" body:@{@"gid": @(self.gid), @"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : @"已邀请");
            [[LGChatStore shared] refreshMeta];
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end
