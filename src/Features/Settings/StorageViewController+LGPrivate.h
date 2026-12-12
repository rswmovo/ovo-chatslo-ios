#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface StorageViewController (LGPrivate)
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)applyRows;
- (void)backTapped;
- (void)clearCacheTapped;
- (void)clearChatTapped;
- (void)refreshSizes;
- (void)viewDidLoad;
@end
