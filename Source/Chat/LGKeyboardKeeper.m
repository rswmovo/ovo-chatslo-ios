#import "LGKeyboardKeeper.h"

@implementation LGKeyboardKeeper

+ (instancetype)keep:(UIView *)target gap:(CGFloat)gap {
    LGKeyboardKeeper *keeper = [[LGKeyboardKeeper alloc] init];
    keeper.target = target;
    keeper.gap = gap;
    [[NSNotificationCenter defaultCenter] addObserver:keeper selector:@selector(keyboard:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:keeper selector:@selector(keyboard:)
                                                 name:UIKeyboardWillHideNotification object:nil];
    return keeper;
}

- (void)keyboard:(NSNotification *)note {
    UIView *target = self.target;
    if (!target) { return; }
    UIWindow *window = target.window;
    if (!window) { return; }
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat keyboardTop = [note.name isEqualToString:UIKeyboardWillHideNotification]
        ? window.bounds.size.height
        : [window convertRect:frame fromWindow:nil].origin.y;
    CGFloat height = target.bounds.size.height;
    CGFloat y = keyboardTop - height - self.gap;
    if (y < 0) { y = 0; }
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{
        CGRect rect = target.frame;
        rect.origin.y = y;
        target.frame = rect;
    }];
}

@end
