#import "LGUmbrella.h"

#pragma mark - 新用户资料引导

@implementation OnboardingViewController {
    UIScrollView *_scroll;
    UIView *_card;
    UIView *_avatarShell;
    UIImageView *_avatarView;
    UILabel *_avatarInitial;
    UITextField *_nameField;
    UITextView *_bioView;
    UILabel *_bioPlaceholder;
    UILabel *_errorLabel;
    UIButton *_doneButton;
    NSMutableArray<UIButton *> *_chipButtons;
    NSMutableSet<NSString *> *_selectedInterests;
    CAGradientLayer *_gradient;
    UIView *_orbTop;
    UIView *_orbBottom;
    BOOL _animatedIn;
    BOOL _saving;
    NSString *_avatarURL;
}

- (instancetype)initWithUser:(NSDictionary *)user {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _seedUser = [user copy] ?: @{};
        _selectedInterests = [NSMutableSet set];
        _avatarURL = STR(_seedUser[@"avatar"]);
    }
    return self;
}

- (UIColor *)mintColor {
    return [UIColor colorWithRed:0.45 green:0.91 blue:0.72 alpha:1.0];
}

- (UIColor *)softWhite:(CGFloat)alpha {
    return [UIColor colorWithWhite:1 alpha:alpha];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.035 green:0.070 blue:0.055 alpha:1.0];
    CGFloat w = self.view.bounds.size.width;

    _gradient = [CAGradientLayer layer];
    _gradient.colors = @[(id)[UIColor colorWithRed:0.055 green:0.125 blue:0.098 alpha:1.0].CGColor,
                         (id)[UIColor colorWithRed:0.026 green:0.050 blue:0.041 alpha:1.0].CGColor];
    _gradient.startPoint = CGPointMake(0.15, 0.0);
    _gradient.endPoint = CGPointMake(0.9, 1.0);
    [self.view.layer insertSublayer:_gradient atIndex:0];

    _orbTop = [[UIView alloc] initWithFrame:CGRectMake(w - 110, -40, 240, 240)];
    _orbTop.backgroundColor = [[self mintColor] colorWithAlphaComponent:0.10];
    _orbTop.layer.cornerRadius = 120;
    _orbTop.userInteractionEnabled = NO;
    [self.view addSubview:_orbTop];

    _orbBottom = [[UIView alloc] initWithFrame:CGRectMake(-80, 420, 200, 200)];
    _orbBottom.backgroundColor = [[UIColor colorWithRed:0.36 green:0.63 blue:0.92 alpha:1.0] colorWithAlphaComponent:0.07];
    _orbBottom.layer.cornerRadius = 100;
    _orbBottom.userInteractionEnabled = NO;
    [self.view addSubview:_orbBottom];

    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scroll.alwaysBounceVertical = YES;
    _scroll.showsVerticalScrollIndicator = NO;
    _scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAlways;
    [self.view addSubview:_scroll];

    CGFloat x = 24;
    UILabel *eyebrow = LBL(CGRectMake(x, 54, w - 48, 18), @"OVO CHATSLO", 11, UIFontWeightSemibold,
                           [[self mintColor] colorWithAlphaComponent:0.72]);
    eyebrow.attributedText = [[NSAttributedString alloc] initWithString:@"OVO CHATSLO"
        attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold],
                     NSForegroundColorAttributeName: [[self mintColor] colorWithAlphaComponent:0.72],
                     NSKernAttributeName: @2.4}];
    [_scroll addSubview:eyebrow];

    UILabel *title = LBL(CGRectMake(x, 78, w - 48, 46), @"先认识一下你", 34, UIFontWeightBold, [UIColor whiteColor]);
    [_scroll addSubview:title];

    UILabel *subtitle = LBL(CGRectMake(x, 128, w - 48, 46), @"设置一张个人名片，让新朋友更快认识你", 15, UIFontWeightRegular,
                            [self softWhite:0.56]);
    subtitle.lineBreakMode = NSLineBreakByWordWrapping;
    [_scroll addSubview:subtitle];

    _avatarShell = [[UIView alloc] initWithFrame:CGRectMake((w - 108) / 2, 190, 108, 108)];
    _avatarShell.backgroundColor = [self softWhite:0.045];
    _avatarShell.layer.cornerRadius = 54;
    _avatarShell.layer.cornerCurve = kCACornerCurveContinuous;
    _avatarShell.layer.borderWidth = 1;
    _avatarShell.layer.borderColor = [[self mintColor] colorWithAlphaComponent:0.45].CGColor;
    [_scroll addSubview:_avatarShell];

    _avatarView = [[UIImageView alloc] initWithFrame:CGRectMake(7, 7, 94, 94)];
    _avatarView.contentMode = UIViewContentModeScaleAspectFill;
    _avatarView.clipsToBounds = YES;
    _avatarView.layer.cornerRadius = 47;
    _avatarView.layer.cornerCurve = kCACornerCurveContinuous;
    _avatarView.backgroundColor = [self softWhite:0.09];
    _avatarView.userInteractionEnabled = YES;
    [_avatarShell addSubview:_avatarView];

    _avatarInitial = LBL(_avatarView.bounds, @"", 34, UIFontWeightBold, [self softWhite:0.92]);
    _avatarInitial.textAlignment = NSTextAlignmentCenter;
    [_avatarView addSubview:_avatarInitial];
    NSString *seedName = STR(_seedUser[@"name"]);
    if (seedName.length) { _avatarInitial.text = [seedName substringToIndex:1]; }

    UIButton *camera = [UIButton buttonWithType:UIButtonTypeSystem];
    camera.frame = CGRectMake(76, 76, 34, 34);
    camera.backgroundColor = [self mintColor];
    camera.layer.cornerRadius = 17;
    camera.tintColor = [UIColor colorWithRed:0.035 green:0.07 blue:0.055 alpha:1.0];
    [camera setImage:[UIImage systemImageNamed:@"camera.fill"] forState:UIControlStateNormal];
    camera.imageEdgeInsets = UIEdgeInsetsMake(8, 8, 8, 8);
    [camera addTarget:self action:@selector(pickAvatar) forControlEvents:UIControlEventTouchUpInside];
    [_avatarShell addSubview:camera];

    UITapGestureRecognizer *avatarTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(pickAvatar)];
    [_avatarShell addGestureRecognizer:avatarTap];

    UILabel *hint = LBL(CGRectMake(x, 306, w - 48, 18), @"点头像可以更换", 12, UIFontWeightRegular,
                        [self softWhite:0.38]);
    hint.textAlignment = NSTextAlignmentCenter;
    [_scroll addSubview:hint];

    CGFloat cardW = w - 40;
    _card = [[UIView alloc] initWithFrame:CGRectMake(20, 344, cardW, 512)];
    _card.backgroundColor = [self softWhite:0.062];
    _card.layer.cornerRadius = 28;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    _card.layer.borderWidth = 0.8;
    _card.layer.borderColor = [self softWhite:0.09].CGColor;
    [_scroll addSubview:_card];

    UILabel *cardTitle = LBL(CGRectMake(20, 22, cardW - 40, 22), @"你的名片", 14, UIFontWeightSemibold, [self mintColor]);
    [_card addSubview:cardTitle];

    UILabel *nameLabel = LBL(CGRectMake(20, 58, cardW - 40, 18), @"昵称", 12, UIFontWeightMedium, [self softWhite:0.42]);
    [_card addSubview:nameLabel];

    _nameField = [[UITextField alloc] initWithFrame:CGRectMake(20, 80, cardW - 40, 48)];
    _nameField.backgroundColor = [self softWhite:0.07];
    _nameField.textColor = [UIColor whiteColor];
    _nameField.tintColor = [self mintColor];
    _nameField.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    _nameField.layer.cornerRadius = 14;
    _nameField.layer.cornerCurve = kCACornerCurveContinuous;
    _nameField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 48)];
    _nameField.leftViewMode = UITextFieldViewModeAlways;
    _nameField.returnKeyType = UIReturnKeyNext;
    _nameField.delegate = self;
    _nameField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _nameField.autocorrectionType = UITextAutocorrectionTypeNo;
    _nameField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"给自己取个名字"
        attributes:@{NSForegroundColorAttributeName: [self softWhite:0.30], NSFontAttributeName: [UIFont systemFontOfSize:15]}];
    _nameField.text = seedName;
    [_card addSubview:_nameField];

    UILabel *bioLabel = LBL(CGRectMake(20, 144, cardW - 40, 18), @"介绍", 12, UIFontWeightMedium, [self softWhite:0.42]);
    [_card addSubview:bioLabel];

    _bioView = [[UITextView alloc] initWithFrame:CGRectMake(20, 166, cardW - 40, 92)];
    _bioView.backgroundColor = [self softWhite:0.07];
    _bioView.textColor = [UIColor whiteColor];
    _bioView.tintColor = [self mintColor];
    _bioView.font = [UIFont systemFontOfSize:15];
    _bioView.layer.cornerRadius = 14;
    _bioView.layer.cornerCurve = kCACornerCurveContinuous;
    _bioView.textContainerInset = UIEdgeInsetsMake(12, 10, 12, 10);
    _bioView.delegate = self;
    _bioView.text = STR(_seedUser[@"signature"]);
    [_card addSubview:_bioView];

    _bioPlaceholder = LBL(CGRectMake(16, 11, cardW - 72, 22), @"一句话介绍自己，比如「喜欢在晚上聊天」", 14,
                          UIFontWeightRegular, [self softWhite:0.28]);
    _bioPlaceholder.userInteractionEnabled = NO;
    [_bioView addSubview:_bioPlaceholder];
    _bioPlaceholder.hidden = _bioView.text.length > 0;

    UILabel *interestLabel = LBL(CGRectMake(20, 272, cardW - 40, 18), @"兴趣 · 最多选 3 个", 12, UIFontWeightMedium,
                                 [self softWhite:0.42]);
    [_card addSubview:interestLabel];

    NSArray *interests = @[@"聊天", @"音乐", @"游戏", @"电影", @"旅行", @"摄影", @"运动", @"阅读"];
    _chipButtons = [NSMutableArray array];
    CGFloat chipGap = 8;
    CGFloat chipW = (cardW - 40 - chipGap * 3) / 4.0;
    for (NSInteger i = 0; i < interests.count; i++) {
        NSInteger row = i / 4, col = i % 4;
        UIButton *chip = [UIButton buttonWithType:UIButtonTypeSystem];
        chip.frame = CGRectMake(20 + col * (chipW + chipGap), 296 + row * 44, chipW, 36);
        chip.tag = i;
        chip.layer.cornerRadius = 18;
        chip.layer.cornerCurve = kCACornerCurveContinuous;
        chip.layer.borderWidth = 1;
        chip.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [chip setTitle:interests[i] forState:UIControlStateNormal];
        [chip addTarget:self action:@selector(interestTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self styleChip:chip selected:NO];
        [_card addSubview:chip];
        [_chipButtons addObject:chip];
    }

    _errorLabel = LBL(CGRectMake(20, 388, cardW - 40, 18), @"", 12, UIFontWeightMedium,
                      [UIColor colorWithRed:1 green:0.55 blue:0.52 alpha:1.0]);
    _errorLabel.textAlignment = NSTextAlignmentCenter;
    [_card addSubview:_errorLabel];

    _doneButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _doneButton.frame = CGRectMake(20, 412, cardW - 40, 54);
    _doneButton.backgroundColor = [self mintColor];
    _doneButton.layer.cornerRadius = 27;
    _doneButton.layer.cornerCurve = kCACornerCurveContinuous;
    [_doneButton setTitle:@"完成，开始聊天" forState:UIControlStateNormal];
    [_doneButton setTitleColor:[UIColor colorWithRed:0.035 green:0.07 blue:0.055 alpha:1.0] forState:UIControlStateNormal];
    _doneButton.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [_doneButton addTarget:self action:@selector(finishTapped) forControlEvents:UIControlEventTouchUpInside];
    [_card addSubview:_doneButton];

    UIButton *skip = [UIButton buttonWithType:UIButtonTypeSystem];
    skip.frame = CGRectMake(20, 475, cardW - 40, 22);
    [skip setTitle:@"稍后再说" forState:UIControlStateNormal];
    [skip setTitleColor:[self softWhite:0.42] forState:UIControlStateNormal];
    skip.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    [skip addTarget:self action:@selector(skipTapped) forControlEvents:UIControlEventTouchUpInside];
    [_card addSubview:skip];

    _scroll.contentSize = CGSizeMake(w, 890);
    _card.alpha = 0;
    _card.transform = CGAffineTransformMakeTranslation(0, 22);
    _avatarShell.alpha = 0;
    _avatarShell.transform = CGAffineTransformMakeScale(0.86, 0.86);

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardChanged:)
        name:UIKeyboardWillChangeFrameNotification object:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    _gradient.frame = self.view.bounds;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (_animatedIn) { return; }
    _animatedIn = YES;
    [UIView animateWithDuration:0.62 delay:0 usingSpringWithDamping:0.86 initialSpringVelocity:0.4
                    options:UIViewAnimationOptionCurveEaseOut animations:^{
        _card.alpha = 1;
        _card.transform = CGAffineTransformIdentity;
    } completion:nil];
    [UIView animateWithDuration:0.5 delay:0.06 usingSpringWithDamping:0.72 initialSpringVelocity:0.5
                    options:UIViewAnimationOptionCurveEaseOut animations:^{
        _avatarShell.alpha = 1;
        _avatarShell.transform = CGAffineTransformIdentity;
    } completion:nil];

    CABasicAnimation *floatUp = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
    floatUp.fromValue = @0; floatUp.toValue = @(-16);
    floatUp.duration = 4.2; floatUp.autoreverses = YES; floatUp.repeatCount = HUGE_VALF;
    floatUp.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_orbTop.layer addAnimation:floatUp forKey:@"float"];
    CABasicAnimation *floatDown = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
    floatDown.fromValue = @0; floatDown.toValue = @18;
    floatDown.duration = 5.0; floatDown.autoreverses = YES; floatDown.repeatCount = HUGE_VALF;
    floatDown.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_orbBottom.layer addAnimation:floatDown forKey:@"float"];
}

- (void)styleChip:(UIButton *)chip selected:(BOOL)selected {
    if (selected) {
        chip.backgroundColor = [[self mintColor] colorWithAlphaComponent:0.18];
        chip.layer.borderColor = [[self mintColor] colorWithAlphaComponent:0.75].CGColor;
        [chip setTitleColor:[self mintColor] forState:UIControlStateNormal];
    } else {
        chip.backgroundColor = [self softWhite:0.035];
        chip.layer.borderColor = [self softWhite:0.11].CGColor;
        [chip setTitleColor:[self softWhite:0.62] forState:UIControlStateNormal];
    }
}

- (void)interestTapped:(UIButton *)sender {
    NSString *title = [sender titleForState:UIControlStateNormal] ?: @"";
    if ([_selectedInterests containsObject:title]) {
        [_selectedInterests removeObject:title];
        [self styleChip:sender selected:NO];
        return;
    }
    if (_selectedInterests.count >= 3) {
        LGToast(@"最多选 3 个兴趣");
        return;
    }
    [_selectedInterests addObject:title];
    [self styleChip:sender selected:YES];
    UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
}

- (void)pickAvatar {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.allowsEditing = YES;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerEditedImage] ?: info[UIImagePickerControllerOriginalImage];
    if (!image) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
    _avatarView.image = image;
    _avatarInitial.hidden = YES;
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        LGToast(@"正在上传头像…");
        LGUploadAvatarImage(image, ^(NSString *url) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                if (url.length) {
                    self_->_avatarURL = url;
                    LGToast(@"头像已上传");
                } else {
                    LGToast(@"头像上传失败");
                }
            });
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [_bioView becomeFirstResponder];
    return YES;
}

- (void)textViewDidChange:(UITextView *)textView {
    _bioPlaceholder.hidden = textView.text.length > 0;
    _errorLabel.text = @"";
}

- (void)keyboardChanged:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect converted = [self.view convertRect:frame fromView:nil];
    CGFloat overlap = MAX(0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(converted));
    _scroll.contentInset = UIEdgeInsetsMake(0, 0, overlap, 0);
    _scroll.scrollIndicatorInsets = UIEdgeInsetsMake(0, 0, overlap, 0);
}

- (void)finishTapped {
    if (_saving) { return; }
    NSString *name = [_nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (name.length < 2) {
        _errorLabel.text = @"昵称至少 2 个字";
        [_nameField becomeFirstResponder];
        return;
    }
    _saving = YES;
    _errorLabel.text = @"";
    [_doneButton setTitle:@"正在保存…" forState:UIControlStateNormal];
    _doneButton.enabled = NO;

    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = name;
    body[@"signature"] = [_bioView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] ?: @"";
    if (_avatarURL.length) { body[@"avatar"] = _avatarURL; }

    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/profile" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) {
                self_->_saving = NO;
                self_->_doneButton.enabled = YES;
                [self_->_doneButton setTitle:@"完成，开始聊天" forState:UIControlStateNormal];
                self_->_errorLabel.text = error.localizedDescription ?: @"保存失败，请重试";
                return;
            }
            NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            NSMutableDictionary *merged = [NSMutableDictionary dictionaryWithDictionary:[LGSession user]];
            if (user) { [merged addEntriesFromDictionary:user]; }
            if (!merged[@"name"]) { merged[@"name"] = name; }
            [LGSession saveToken:[LGSession token] user:merged];
            LGCacheMeProfile(merged);
            [[NSNotificationCenter defaultCenter] postNotificationName:LGMeProfileChangedNote object:merged];
            [self_ markOnboarded];
            LGToast(@"资料已保存");
            [self_ closeWithCompleted:YES];
        });
    }];
}

- (void)skipTapped {
    [self.view endEditing:YES];
    [self markOnboarded];
    [self closeWithCompleted:NO];
}

- (void)markOnboarded {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:NO forKey:@"lg.pendingOnboarding"];
    NSString *uid = STR([LGSession user][@"id"]);
    if (uid.length) { [defaults setBool:YES forKey:[NSString stringWithFormat:@"lg.onboarded.%@", uid]]; }
    [defaults synchronize];
}

- (void)closeWithCompleted:(BOOL)completed {
    [self.view endEditing:YES];
    if (self.onFinished) { self.onFinished(completed); }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
