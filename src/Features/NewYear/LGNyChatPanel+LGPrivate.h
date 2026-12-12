#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGNyChatPanel (LGPrivate)
- (BOOL)textFieldShouldReturn:(UITextField *)textField;
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (instancetype)initWithFrame:(CGRect)frame;
- (void)collapseTapped;
- (void)nyDraftChanged;
- (void)pullFromServer;
- (void)reloadFromStore;
- (void)sendTapped;
@end
