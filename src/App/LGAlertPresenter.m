#import "LGUmbrella.h"

#pragma mark - 自绘弹窗（接管所有系统 UIAlertController）


@implementation LGAlertCatcher
@end

void LGAlertRender(UIViewController *host, UIAlertController *ac) {
    if (!host.view) { return; }
    BOOL sheetStyle = (ac.preferredStyle == UIAlertControllerStyleActionSheet);
    UIView *mask = [[UIView alloc] initWithFrame:host.view.bounds];
    mask.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.35];
    mask.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [host.view addSubview:mask];

    CGFloat cardW = sheetStyle ? host.view.bounds.size.width - 24 : MIN(300, host.view.bounds.size.width - 56);
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cardW, 0)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 24;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;

    CGFloat y = 20;
    NSString *title = ac.title ?: @"";
    NSString *message = ac.message ?: @"";
    if (title.length) {
        UILabel *t = LBL(CGRectMake(20, y, cardW - 40, 24), title, 17, UIFontWeightSemibold, M3OnSurface());
        t.textAlignment = NSTextAlignmentCenter;
        t.numberOfLines = 2;
        CGSize fit = [t sizeThatFits:CGSizeMake(cardW - 40, 200)];
        t.frame = CGRectMake(20, y, cardW - 40, fit.height);
        [card addSubview:t];
        y += fit.height + 8;
    }
    if (message.length) {
        UILabel *m = LBL(CGRectMake(20, y, cardW - 40, 20), message, 13, UIFontWeightRegular, M3Variant());
        m.textAlignment = NSTextAlignmentCenter;
        m.numberOfLines = 4;
        CGSize fit = [m sizeThatFits:CGSizeMake(cardW - 40, 200)];
        m.frame = CGRectMake(20, y, cardW - 40, fit.height);
        [card addSubview:m];
        y += fit.height + 8;
    }

    NSMutableArray *srcFields = [NSMutableArray array];
    NSMutableArray *copyFields = [NSMutableArray array];
    for (UITextField *src in ac.textFields) {
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(16, y, cardW - 32, 44)];
        tf.backgroundColor = M3High();
        tf.layer.cornerRadius = 12;
        tf.layer.cornerCurve = kCACornerCurveContinuous;
        tf.borderStyle = UITextBorderStyleNone;
        tf.textColor = M3OnSurface();
        tf.font = [UIFont systemFontOfSize:14];
        tf.textAlignment = NSTextAlignmentCenter;
        tf.clearButtonMode = UITextFieldViewModeWhileEditing;
        tf.placeholder = src.placeholder;
        tf.text = src.text;
        tf.keyboardType = src.keyboardType;
        tf.secureTextEntry = src.secureTextEntry;
        tf.returnKeyType = UIReturnKeyDone;
        [card addSubview:tf];
        [srcFields addObject:src];
        [copyFields addObject:tf];
        y += 54;
    }
    y += 6;

    /* 输入框映射必须被强引用，否则函数返回后数组释放，回写拿不到值 */
    objc_setAssociatedObject(mask, "lgAlertSrcFields", srcFields, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(mask, "lgAlertCopyFields", copyFields, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    __weak UIView *weakMask = mask;
    for (UIAlertAction *action in ac.actions) {
        UIView *line = [[UIView alloc] initWithFrame:CGRectMake(16, y, cardW - 32, 0.5)];
        line.backgroundColor = [M3Variant() colorWithAlphaComponent:0.16];
        [card addSubview:line];

        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(0, y, cardW, 50);
        btn.backgroundColor = [UIColor clearColor];
        UIColor *color = M3Primary();
        if (action.style == UIAlertActionStyleCancel) { color = M3Variant(); }
        else if (action.style == UIAlertActionStyleDestructive) { color = [UIColor colorWithRed:0.72 green:0.15 blue:0.12 alpha:1.0]; }
        [btn setTitle:action.title forState:UIControlStateNormal];
        [btn setTitleColor:color forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:16 weight:(action.style == UIAlertActionStyleCancel ? UIFontWeightRegular : UIFontWeightMedium)];
        void (^handler)(UIAlertAction *) = nil;
        @try { handler = [action valueForKey:@"handler"]; } @catch (__unused NSException *e) { handler = nil; }
        [btn addAction:[UIAction actionWithHandler:^(__kindof UIAction *a) {
            /* 把自绘输入框的值写回原弹窗对象，原回调读 ac.textFields 时能拿到
               注意：映射存在 mask 上，mask 是 card 的父视图，不能从按钮的 superview 取 */
            UIView *m = weakMask;
            NSArray *srcs = objc_getAssociatedObject(m, "lgAlertSrcFields");
            NSArray *copies = objc_getAssociatedObject(m, "lgAlertCopyFields");
            for (NSInteger i = 0; i < srcs.count && i < copies.count; i++) {
                UITextField *origin = srcs[i];
                UITextField *edit = copies[i];
                [edit resignFirstResponder];
                NSString *value = edit.text;
                origin.text = value ?: @"";
            }
            UIView *mk = weakMask;
            [mk endEditing:YES];
            [mk removeFromSuperview];
            if (handler) { handler(action); }
        }] forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:btn];
        y += 50;
    }
    y += 8;
    card.frame = CGRectMake(0, 0, cardW, y);
    if (sheetStyle) {
        card.center = CGPointMake(host.view.bounds.size.width / 2,
                                  host.view.bounds.size.height - y / 2 - 24 - host.view.safeAreaInsets.bottom);
    } else {
        card.center = CGPointMake(host.view.bounds.size.width / 2, host.view.bounds.size.height / 2);
    }
    card.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    [mask addSubview:card];

    __weak UIView *weakCard = card;
    __weak UIView *weakHostView = host.view;
    id kbObserver = [[NSNotificationCenter defaultCenter] addObserverForName:UIKeyboardWillChangeFrameNotification
                                                                     object:nil queue:[NSOperationQueue mainQueue]
                                                                 usingBlock:^(NSNotification *note) {
        UIView *c = weakCard; UIView *hv = weakHostView;
        if (!c || !hv || !c.superview) { return; }
        CGRect kb = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
        CGFloat overlap = CGRectGetMaxY(hv.bounds) - CGRectGetMinY([hv convertRect:kb fromView:nil]);
        CGFloat need = CGRectGetMaxY(c.frame) - (CGRectGetMaxY(hv.bounds) - MAX(0, overlap)) + 16;
        c.transform = CGAffineTransformMakeTranslation(0, -MAX(0, need));
    }];
    objc_setAssociatedObject(mask, "lgKbObserver", kbObserver, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    card.alpha = 0.0;
    card.transform = CGAffineTransformMakeScale(0.94, 0.94);
    [UIView animateWithDuration:0.18 animations:^{
        card.alpha = 1.0;
        card.transform = CGAffineTransformIdentity;
    }];
    /* 带输入框的弹窗直接拉起键盘，不然点了输入框也不弹 */
    if (copyFields.count) {
        UITextField *first = copyFields.firstObject;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [first becomeFirstResponder];
        });
    }
}

@interface UIViewController (LGAlertSwap)
@end

@implementation UIViewController (LGAlertSwap)

+ (void)load {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Method a = class_getInstanceMethod(self, @selector(presentViewController:animated:completion:));
        Method b = class_getInstanceMethod(self, @selector(lg_presentViewController:animated:completion:));
        method_exchangeImplementations(a, b);
    });
}

- (void)lg_presentViewController:(UIViewController *)vc animated:(BOOL)animated completion:(void (^)(void))completion {
    if ([vc isKindOfClass:[UIAlertController class]]) {
        LGAlertRender(self, (UIAlertController *)vc);
        if (completion) { completion(); }
        return;
    }
    [self lg_presentViewController:vc animated:animated completion:completion];
}

@end
