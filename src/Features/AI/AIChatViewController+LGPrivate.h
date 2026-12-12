#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface AIChatViewController (LGPrivate)
- (BOOL)textFieldShouldReturn:(UITextField *)textField;
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)dealloc;
- (void)keyboardWillChange:(NSNotification *)note;
- (void)keyboardWillHide:(NSNotification *)note;
- (void)messagesTapped;
- (void)scrollToBottom;
- (void)sendTapped;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
@end
