#import "LGUmbrella.h"

#pragma mark - AI 问答

CGFloat LGAITextHeight(NSString *text, CGFloat maxW, CGFloat fontSize) {
    if (!text.length) { return 20; }
    CGRect r = [text boundingRectWithSize:CGSizeMake(maxW, 9999)
                                  options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                               attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:fontSize]}
                                  context:nil];
    return ceil(r.size.height);
}


@implementation AIChatViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.items = [NSMutableArray array];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    UIButton *bell = [UIButton buttonWithType:UIButtonTypeSystem];
    bell.frame = CGRectMake(16, 60, 40, 36);
    [bell setImage:[UIImage systemImageNamed:@"bell.fill"] forState:UIControlStateNormal];
    bell.tintColor = M3Primary();
    bell.backgroundColor = M3Container();
    bell.layer.cornerRadius = 18;
    bell.layer.cornerCurve = kCACornerCurveContinuous;
    [bell addTarget:self action:@selector(messagesTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:bell];

    [self.view addSubview:LBL(CGRectMake(66, 58, w - 120, 26), @"lmovol v1", 22, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:LBL(CGRectMake(66, 84, w - 120, 16), @"官方自研模型", 11, UIFontWeightMedium, M3Variant())];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 108, w, h - 108 - 72) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.table];

    self.emptyLabel = LBL(CGRectMake(32, 200, w - 64, 60), @"问点什么吧\n比如：帮我解释一下 HTTP 和 HTTPS 的区别", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.numberOfLines = 0;
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];

    self.inputBar = [[UIView alloc] initWithFrame:CGRectMake(0, h - 72 - self.bottomInset, w, 72)];
    self.inputBar.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.inputBar];

    /* 悬浮胶囊输入条 */
    self.inputShell = [[UIView alloc] initWithFrame:CGRectMake(12, 10, w - 24, 52)];
    self.inputShell.backgroundColor = LGConceptUIEnabled() ? M3High() : [UIColor whiteColor];
    self.inputShell.layer.cornerRadius = 26;
    self.inputShell.layer.cornerCurve = kCACornerCurveContinuous;
    self.inputShell.layer.borderWidth = 1.0 / [UIScreen mainScreen].scale;
    self.inputShell.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.22].CGColor;
    self.inputShell.layer.shadowColor = [UIColor blackColor].CGColor;
    self.inputShell.layer.shadowOpacity = 0.06;
    self.inputShell.layer.shadowRadius = 10;
    self.inputShell.layer.shadowOffset = CGSizeMake(0, 3);
    [self.inputBar addSubview:self.inputShell];

    self.input = FIELD(CGRectMake(18, 6, w - 24 - 68, 40), @"问 AI 任何问题", NO);
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeySend;
    self.input.backgroundColor = M3High();
    self.input.layer.cornerRadius = 21;
    self.input.layer.cornerCurve = kCACornerCurveContinuous;
    self.input.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 15, 1)];
    self.input.leftViewMode = UITextFieldViewModeAlways;
    self.input.borderStyle = UITextBorderStyleNone;
    [self.inputShell addSubview:self.input];

    self.sendButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.sendButton.frame = CGRectMake(w - 24 - 48, 6, 40, 40);
    self.sendButton.backgroundColor = M3Primary();
    self.sendButton.tintColor = [UIColor whiteColor];
    self.sendButton.layer.cornerRadius = 20;
    [self.sendButton setImage:[UIImage systemImageNamed:@"arrow.up"] forState:UIControlStateNormal];
    [self.sendButton addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.inputShell addSubview:self.sendButton];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    /* 没有键盘时，输入条要躲开底部选择栏，别叠在一起 */
    CGFloat resting = h - MAX(self.bottomInset, 0);
    CGFloat bottom = (self.keyboardTop > 0 && self.keyboardTop < h) ? self.keyboardTop : resting;
    self.inputBar.frame = CGRectMake(0, bottom - 72, w, 72);
    self.inputShell.frame = CGRectMake(12, 10, w - 24, 52);
    self.input.frame = CGRectMake(18, 6, w - 24 - 68, 40);
    self.sendButton.frame = CGRectMake(w - 24 - 48, 6, 40, 40);
    self.table.frame = CGRectMake(0, 108, w, MAX(120, bottom - 72 - 108));
    self.emptyLabel.frame = CGRectMake(32, 200, w - 64, 60);
}

- (void)keyboardWillChange:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    self.keyboardTop = MIN([self.view convertRect:frame fromView:nil].origin.y, self.view.bounds.size.height);
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.22 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)keyboardWillHide:(NSNotification *)note {
    self.keyboardTop = 0;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.22 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

- (void)messagesTapped { if (self.onMessages) { self.onMessages(); } }

- (BOOL)textFieldShouldReturn:(UITextField *)textField { [self sendTapped]; return YES; }

- (void)sendTapped {
    if (self.pending) { LGToast(@"AI 正在回答，稍等一下"); return; }
    NSString *q = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!q.length) { return; }
    self.input.text = @"";
    [self.input resignFirstResponder];
    [self.items addObject:@{@"role": @"user", @"text": q}];
    [self.items addObject:@{@"role": @"think", @"text": @"思考中…"}];
    self.pending = YES;
    self.emptyLabel.hidden = YES;
    [self.table reloadData];
    [self scrollToBottom];
    NSInteger thinkIndex = (NSInteger)self.items.count - 1;

    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/ai" body:@{@"content": q, @"web": @YES} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.pending = NO;
        NSString *answer = STR(json[@"content"]);
        if (!answer.length) { answer = STR(json[@"answer"]); }
        if (error) {
            answer = [NSString stringWithFormat:@"请求失败：%@", error.localizedDescription ?: @"网络异常"];
        } else if ([json[@"ok"] isEqual:@NO] && !answer.length) {
            answer = STR(json[@"error"]).length ? STR(json[@"error"]) : @"AI 暂时没有回答";
        } else if (!answer.length) {
            answer = @"AI 没有返回内容，换个问法再试试";
        }
        if (thinkIndex >= 0 && thinkIndex < (NSInteger)self_.items.count) {
            self_.items[thinkIndex] = @{@"role": @"ai", @"text": answer};
        } else {
            [self_.items addObject:@{@"role": @"ai", @"text": answer}];
        }
        [self_.table reloadData];
        [self_ scrollToBottom];
    }];
}

- (void)scrollToBottom {
    NSInteger n = (NSInteger)self.items.count;
    if (n <= 0) { return; }
    [self.table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:n - 1 inSection:0]
                      atScrollPosition:UITableViewScrollPositionBottom animated:YES];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *it = self.items[indexPath.row];
    CGFloat maxW = tableView.bounds.size.width - 110;
    if ([STR(it[@"role"]) isEqualToString:@"think"]) { return 56; }
    CGFloat textH = LGAITextHeight(STR(it[@"text"]), maxW - 28, 15);
    return textH + 38;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"aicell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"aicell"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }

    NSDictionary *it = self.items[indexPath.row];
    NSString *role = STR(it[@"role"]);
    NSString *text = STR(it[@"text"]);
    CGFloat w = tableView.bounds.size.width;
    CGFloat maxW = w - 110;

    if ([role isEqualToString:@"think"]) {
        UIView *bubble = [[UIView alloc] initWithFrame:CGRectMake(16, 6, 132, 40)];
        bubble.backgroundColor = M3Container();
        bubble.layer.cornerRadius = 16;
        bubble.layer.cornerCurve = kCACornerCurveContinuous;
        [cell.contentView addSubview:bubble];
        UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
        spinner.frame = CGRectMake(12, 10, 20, 20);
        spinner.color = M3Variant();
        [spinner startAnimating];
        [bubble addSubview:spinner];
        [bubble addSubview:LBL(CGRectMake(38, 10, 84, 20), text.length ? text : @"思考中…", 13, UIFontWeightMedium, M3Variant())];
        return cell;
    }

    BOOL mine = [role isEqualToString:@"user"];
    CGFloat textW = MAX(40, MIN(maxW - 28, [text boundingRectWithSize:CGSizeMake(maxW - 28, 9999)
                                                              options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                                                           attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15]}
                                                              context:nil].size.width));
    CGFloat bubbleW = textW + 28;
    CGFloat bubbleH = LGAITextHeight(text, maxW - 28, 15) + 24;
    CGFloat x = mine ? (w - 16 - bubbleW) : 16;

    if (!mine) {
        UIView *face = [[UIView alloc] initWithFrame:CGRectMake(16, 9, 26, 26)];
        face.backgroundColor = M3Primary();
        face.layer.cornerRadius = 13;
        [cell.contentView addSubview:face];
        UILabel *mark = LBL(face.bounds, @"AI", 9, UIFontWeightBold, [UIColor whiteColor]);
        mark.textAlignment = NSTextAlignmentCenter;
        [face addSubview:mark];
        x = 50;
    }

    UIView *bubble = [[UIView alloc] initWithFrame:CGRectMake(x, 7, bubbleW, bubbleH)];
    bubble.layer.cornerRadius = 18;
    bubble.layer.cornerCurve = kCACornerCurveContinuous;
    if (mine) {
        bubble.backgroundColor = M3Primary();
        bubble.layer.shadowColor = M3Primary().CGColor;
        bubble.layer.shadowOpacity = 0.18;
        bubble.layer.shadowRadius = 8;
        bubble.layer.shadowOffset = CGSizeMake(0, 3);
    } else {
        bubble.backgroundColor = LGConceptUIEnabled() ? M3Container() : [UIColor whiteColor];
        bubble.layer.borderWidth = 1.0 / [UIScreen mainScreen].scale;
        bubble.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.18].CGColor;
    }
    [cell.contentView addSubview:bubble];

    UILabel *label = LBL(CGRectMake(14, 12, bubbleW - 28, bubbleH - 24), text,
                         15, UIFontWeightRegular, mine ? [UIColor whiteColor] : M3OnSurface());
    label.numberOfLines = 0;
    [bubble addSubview:label];
    return cell;
}

@end
