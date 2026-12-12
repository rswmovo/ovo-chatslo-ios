#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface SpeedTestViewController (LGPrivate)
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)backTapped;
- (void)downloadStep:(NSInteger)step;
- (void)downloadTest;
- (void)finishDownload;
- (void)finishTest;
- (void)pingRound:(NSInteger)round samples:(NSMutableArray *)samples finish:(void (^)(double, double, double))finish;
- (void)runTapped;
- (void)setValue:(NSString *)value at:(NSInteger)index;
- (void)viewDidLoad;
@end
