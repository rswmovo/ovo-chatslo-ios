#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGRequestsViewController (LGPrivate)
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)acceptTapped:(UIButton *)sender;
- (void)backTapped;
- (void)load;
- (void)rejectTapped:(UIButton *)sender;
- (void)respond:(NSString *)path index:(NSInteger)index done:(NSString *)text;
- (void)viewDidLoad;
@end
