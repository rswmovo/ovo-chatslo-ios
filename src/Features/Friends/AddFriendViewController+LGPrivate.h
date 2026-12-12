#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface AddFriendViewController (LGPrivate)
- (BOOL)textFieldShouldReturn:(UITextField *)textField;
- (NSArray *)filtered;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)addTapped:(UIButton *)sender;
- (void)backTapped;
- (void)loadUsers;
- (void)queryChanged;
- (void)sendTapped;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
@end
