#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ChatSettingsViewController (LGPrivate)
- (BOOL)isGroup;
- (NSInteger)gid;
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView;
- (NSInteger)peerUid;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (instancetype)initWithKey:(NSString *)key;
- (void)askRemarkForPeer:(NSInteger)uid;
- (void)backTapped;
- (void)clearHistory;
- (void)loadSettings;
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)toggleChanged:(UISwitch *)sender;
- (void)viewDidLoad;
@end
