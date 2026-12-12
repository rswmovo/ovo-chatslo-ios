#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ChangePasswordViewController (LGPrivate)
- (UITextField *)fieldWithTitle:(NSString *)title placeholder:(NSString *)placeholder top:(CGFloat)top width:(CGFloat)cardW card:(UIView *)card;
- (void)backTapped;
- (void)eyeTapped:(UIButton *)sender;
- (void)lgEndEditing;
- (void)saveTapped;
- (void)textChanged;
- (void)viewDidLoad;
@end
