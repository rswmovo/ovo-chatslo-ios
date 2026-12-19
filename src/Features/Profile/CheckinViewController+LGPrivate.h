#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface CheckinViewController (LGPrivate)
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)backTapped;
- (void)checkinTapped;
- (void)loadData;
- (void)renderCheckin:(NSDictionary *)checkin;
- (void)viewDidLoad;
- (void)renderRank:(NSArray *)rank;
- (UIView *)podiumColumn:(NSDictionary *)entry place:(NSInteger)place width:(CGFloat)width;
- (UIView *)rankRow:(NSDictionary *)row place:(NSInteger)place width:(CGFloat)width;
@end
