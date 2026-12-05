#import "ChatCell.h"

@implementation ChatCell

- (void)configureAudio:(BOOL)isAudio message:(NSDictionary *)message mine:(BOOL)mine {
    self.audioGradient.hidden = !isAudio;
    self.audioBars.hidden = !isAudio;
    self.audioIcon.hidden = !isAudio;
    self.audioTime.hidden = !isAudio;
    self.textLabel2.hidden = isAudio;
    if (!isAudio) {
        self.bubble.layer.cornerRadius = 16;
        self.bubble.clipsToBounds = NO;
        return;
    }
    self.bubble.layer.cornerRadius = 21;
    self.bubble.clipsToBounds = YES;
    self.bubble.backgroundColor = [UIColor clearColor];
    self.audioGradient.frame = self.bubble.bounds;
    self.audioGradient.cornerRadius = 21;
    
    self.audioGradient.colors = mine
        ? @[(id)[UIColor colorWithRed:0.03 green:0.68 blue:0.58 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.42 green:0.31 blue:0.86 alpha:1.0].CGColor]
        : @[(id)[UIColor colorWithRed:0.26 green:0.43 blue:0.90 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.34 green:0.72 blue:0.62 alpha:1.0].CGColor];
    self.audioIcon.frame = CGRectMake(12, 12, 18, 18);
    self.audioTime.frame = CGRectMake(36, 11, 44, 20);
    NSDictionary *audio = [message[@"audio"] isKindOfClass:[NSDictionary class]] ? message[@"audio"] : @{};
    double duration = [audio[@"duration"] doubleValue];
    if (duration <= 0) { duration = [message[@"vdur"] doubleValue]; }
    self.audioTime.text = duration > 0 ? [NSString stringWithFormat:@"%d″", (int)round(duration)] : @"语音";
    self.audioBars.frame = CGRectMake(82, 10, 26, 22);
    [self.audioBars.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    CGFloat heights[6] = {8, 15, 19, 12, 17, 9};
    for (NSInteger i = 0; i < 6; i++) {
        UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(i * 4, 22 - heights[i], 2.5, heights[i])];
        bar.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85];
        bar.layer.cornerRadius = 1.2;
        [self.audioBars addSubview:bar];
    }
}

- (void)showUploadRing:(double)progress {
    if (!self.ringLayer) {
        CAShapeLayer *ring = [CAShapeLayer layer];
        ring.strokeColor = [UIColor whiteColor].CGColor;
        ring.fillColor = [UIColor colorWithWhite:0 alpha:0.30].CGColor;
        ring.lineWidth = 3;
        [self.bubble.layer addSublayer:ring];
        self.ringLayer = ring;
        UILabel *label = LBL(CGRectZero, @"", 12, UIFontWeightSemibold, [UIColor whiteColor]);
        label.textAlignment = NSTextAlignmentCenter;
        label.tag = 901;
        [self.bubble addSubview:label];
    }
    CGRect bounds = self.bubble.bounds;
    self.ringLayer.frame = bounds;
    CGFloat radius = MIN(bounds.size.width, bounds.size.height) / 2 - 10;
    UIBezierPath *path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(bounds.size.width / 2, bounds.size.height / 2)
                                                        radius:radius startAngle:-M_PI_2
                                                      endAngle:M_PI_2 * 3 clockwise:YES];
    self.ringLayer.path = path.CGPath;
    self.ringLayer.strokeEnd = MAX(0.02, MIN(1.0, progress));
    UILabel *label = [self.bubble viewWithTag:901];
    label.frame = bounds;
    label.text = [NSString stringWithFormat:@"%.0f%%", progress * 100];
    self.ringLayer.hidden = NO;
    label.hidden = NO;
}

- (void)hideUploadRing {
    self.ringLayer.hidden = YES;
    [self.bubble viewWithTag:901].hidden = YES;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (!self) { return nil; }
    self.backgroundColor = [UIColor clearColor];
    self.selectionStyle = UITableViewCellSelectionStyleNone;

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.avatarView.backgroundColor = M3High();
    self.avatarView.layer.cornerRadius = 16;
    self.avatarView.layer.cornerCurve = kCACornerCurveContinuous;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    self.avatarView.userInteractionEnabled = YES;
    UITapGestureRecognizer *patTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(patTapped)];
    patTap.numberOfTapsRequired = 2;
    [self.avatarView addGestureRecognizer:patTap];
    [self.contentView addSubview:self.avatarView];

    self.avatarInitial = LBL(CGRectZero, @"", 14, UIFontWeightSemibold, M3Primary());
    self.avatarInitial.textAlignment = NSTextAlignmentCenter;
    [self.avatarView addSubview:self.avatarInitial];

    self.nameLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, M3Variant());
    [self.contentView addSubview:self.nameLabel];

    self.bubble = [[UIView alloc] initWithFrame:CGRectZero];
    self.bubble.layer.cornerRadius = 16;
    self.bubble.layer.cornerCurve = kCACornerCurveContinuous;
    [self.contentView addSubview:self.bubble];

    self.textLabel2 = LBL(CGRectZero, @"", 15, UIFontWeightRegular, M3OnSurface());
    self.textLabel2.numberOfLines = 0;
    [self.bubble addSubview:self.textLabel2];

    self.audioGradient = [CAGradientLayer layer];
    self.audioGradient.startPoint = CGPointMake(0, 0);
    self.audioGradient.endPoint = CGPointMake(1, 1);
    self.audioGradient.hidden = YES;
    [self.bubble.layer addSublayer:self.audioGradient];

    self.audioBars = [[UIView alloc] initWithFrame:CGRectZero];
    self.audioBars.hidden = YES;
    self.audioBars.backgroundColor = [UIColor clearColor];
    [self.bubble addSubview:self.audioBars];

    self.audioIcon = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.audioIcon.image = [UIImage systemImageNamed:@"waveform"];
    self.audioIcon.tintColor = [UIColor whiteColor];
    self.audioIcon.hidden = YES;
    [self.bubble addSubview:self.audioIcon];

    self.audioTime = LBL(CGRectZero, @"", 13, UIFontWeightSemibold, [UIColor whiteColor]);
    self.audioTime.hidden = YES;
    [self.bubble addSubview:self.audioTime];

    self.mediaView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.mediaView.contentMode = UIViewContentModeScaleAspectFill;
    self.mediaView.clipsToBounds = YES;
    self.mediaView.layer.cornerRadius = 14;
    self.mediaView.layer.cornerCurve = kCACornerCurveContinuous;
    [self.bubble addSubview:self.mediaView];

    self.metaLabel = LBL(CGRectZero, @"", 10.5, UIFontWeightRegular, M3Variant());
    [self.contentView addSubview:self.metaLabel];

    self.recallLabel = LBL(CGRectZero, @"", 11, UIFontWeightRegular, M3Variant());
    self.recallLabel.textAlignment = NSTextAlignmentCenter;
    self.recallLabel.hidden = YES;
    [self.contentView addSubview:self.recallLabel];

    self.reactionLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, M3Variant());
    self.reactionLabel.userInteractionEnabled = YES;
    self.reactionLabel.hidden = YES;
    UITapGestureRecognizer *reactTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(reactTapped)];
    [self.reactionLabel addGestureRecognizer:reactTap];
    [self.contentView addSubview:self.reactionLabel];

    self.quoteView = [[UIView alloc] initWithFrame:CGRectZero];
    self.quoteView.backgroundColor = M3High();
    self.quoteView.layer.cornerRadius = 8;
    self.quoteView.layer.cornerCurve = kCACornerCurveContinuous;
    self.quoteView.hidden = YES;
    self.quoteView.userInteractionEnabled = YES;
    UITapGestureRecognizer *quoteTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(quoteTapped)];
    [self.quoteView addGestureRecognizer:quoteTap];
    [self.contentView addSubview:self.quoteView];

    UIView *accent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 3, 28)];
    accent.backgroundColor = M3Primary();
    accent.layer.cornerRadius = 1.5;
    accent.tag = 8800;
    [self.quoteView addSubview:accent];

    self.quoteLabel = LBL(CGRectMake(10, 4, 0, 24), @"", 11, UIFontWeightRegular, M3Variant());
    self.quoteLabel.tag = 8801;
    [self.quoteView addSubview:self.quoteLabel];

    self.replyBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.replyBar.backgroundColor = [UIColor clearColor];
    self.replyBar.hidden = YES;
    [self.contentView addSubview:self.replyBar];

    NSArray *quick = @[@"❤️", @"😂", @"👍"];
    for (NSUInteger i = 0; i < quick.count; i++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.frame = CGRectMake(i * 32, 2, 28, 28);
        button.tag = 8100 + i;
        button.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightRegular];
        [button setTitle:quick[i] forState:UIControlStateNormal];
        [button addTarget:self action:@selector(imageEmojiTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.replyBar addSubview:button];
    }

    self.replyField = [UIButton buttonWithType:UIButtonTypeSystem];
    self.replyField.frame = CGRectMake(102, 2, 150, 28);
    self.replyField.backgroundColor = M3High();
    self.replyField.layer.cornerRadius = 14;
    self.replyField.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.replyField.contentEdgeInsets = UIEdgeInsetsMake(0, 10, 0, 10);
    [self.replyField setTitle:@"说点什么…" forState:UIControlStateNormal];
    [self.replyField setTitleColor:M3Variant() forState:UIControlStateNormal];
    self.replyField.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    [self.replyField addTarget:self action:@selector(imageReplyTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.replyBar addSubview:self.replyField];

    return self;
}

- (void)imageEmojiTapped:(UIButton *)sender {
    NSInteger index = sender.tag - 8100;
    NSArray *quick = @[@"❤️", @"😂", @"👍"];
    if (index >= 0 && index < (NSInteger)quick.count && self.onImageEmoji) { self.onImageEmoji(quick[index]); }
}

- (void)imageReplyTapped {
    if (self.onImageReply) { self.onImageReply(); }
}

- (void)patTapped {
    if (self.onPat) { self.onPat(); }
}

- (void)quoteTapped {
    if (self.onQuoteTap) { self.onQuoteTap(self.quoteMessageId); }
}

- (void)reactTapped {
    if (self.onReact) { self.onReact(); }
}

@end
