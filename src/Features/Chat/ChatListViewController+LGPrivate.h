#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ChatListViewController (LGPrivate)
- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string;
- (BOOL)textFieldShouldClear:(UITextField *)textField;
- (BOOL)textFieldShouldReturn:(UITextField *)textField;
- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section;
- (NSArray *)filteredContacts;
- (NSArray *)filteredConversations;
- (NSArray<NSString *> *)sectionIndexTitlesForTableView:(UITableView *)tableView;
- (NSDictionary *)contactAtIndexPath:(NSIndexPath *)indexPath;
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (NSInteger)tableView:(UITableView *)tableView sectionForSectionIndexTitle:(NSString *)title atIndex:(NSInteger)index;
- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section;
- (void)acceptTapped:(UIButton *)sender;
- (void)addFriendTapped;
- (void)askRemarkFor:(NSInteger)uid origin:(NSString *)origin;
- (void)dealloc;
- (void)legacy_addFriendTapped;
- (void)legacy_newGroupTapped;
- (void)newGroupTapped;
- (void)openMessageSearch;
- (void)plusTapped;
- (void)rebuildContactGroups;
- (void)rejectTapped:(UIButton *)sender;
- (void)reloadAll;
- (void)reloadLists;
- (void)rowLongPressed:(UILongPressGestureRecognizer *)g;
- (void)scheduleReloadLists;
- (void)segmentChanged;
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)titleLongPressed:(UILongPressGestureRecognizer *)g;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
- (void)viewWillAppear:(BOOL)animated;
@end
