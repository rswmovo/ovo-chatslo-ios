#import "LGCommentCell.h"

@implementation LGCommentCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        self.threadLine = [[UIView alloc] initWithFrame:CGRectZero];
        self.threadLine.backgroundColor = [M3Primary() colorWithAlphaComponent:0.28];
        self.threadLine.layer.cornerRadius = 1;
        [self.contentView addSubview:self.threadLine];

        self.avatarView = [[UIView alloc] initWithFrame:CGRectZero];
        self.avatarView.clipsToBounds = YES;
        [self.contentView addSubview:self.avatarView];
        self.avatarLabel = LBL(CGRectZero, @"", 14, UIFontWeightSemibold, [UIColor whiteColor]);
        self.avatarLabel.textAlignment = NSTextAlignmentCenter;
        [self.avatarView addSubview:self.avatarLabel];
        self.avatarImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
        self.avatarImageView.contentMode = UIViewContentModeScaleAspectFill;
        self.avatarImageView.clipsToBounds = YES;
        self.avatarImageView.hidden = YES;
        [self.avatarView addSubview:self.avatarImageView];

        self.nameLabel = LBL(CGRectZero, @"", 12, UIFontWeightSemibold, M3Primary());
        self.nameLabel.numberOfLines = 1;
        [self.contentView addSubview:self.nameLabel];

        self.contentLabel = LBL(CGRectZero, @"", 14, UIFontWeightRegular, M3OnSurface());
        self.contentLabel.numberOfLines = 0;
        [self.contentView addSubview:self.contentLabel];

        self.stickerView = [[UIImageView alloc] initWithFrame:CGRectZero];
        self.stickerView.contentMode = UIViewContentModeScaleAspectFit;
        [self.contentView addSubview:self.stickerView];

        self.likeButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.likeButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        self.likeButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
        [self.likeButton addTarget:self action:@selector(likeTapped) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.likeButton];

        self.pinButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.pinButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        self.pinButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
        [self.pinButton setTitleColor:M3Primary() forState:UIControlStateNormal];
        [self.pinButton addTarget:self action:@selector(pinTapped) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.pinButton];

        self.replyButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.replyButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        self.replyButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
        [self.replyButton setTitle:@"回复" forState:UIControlStateNormal];
        [self.replyButton setTitleColor:M3Primary() forState:UIControlStateNormal];
        [self.replyButton addTarget:self action:@selector(replyTapped) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.replyButton];

        self.repliesButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.repliesButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        self.repliesButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        [self.repliesButton setTitleColor:M3Primary() forState:UIControlStateNormal];
        [self.repliesButton addTarget:self action:@selector(repliesTapped) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.repliesButton];
    }
    return self;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.onLike = nil; self.onReply = nil; self.onToggleReplies = nil;
    self.showUpBadge = NO;
    self.stickerView.image = nil; self.stickerURLString = nil;
    self.avatarImageView.image = nil; self.avatarImageView.hidden = YES; self.avatarURLString = nil;
}

- (void)pinTapped { if (self.onPin) { self.onPin(); } }
- (void)likeTapped { if (self.onLike) { self.onLike(); } }
- (void)replyTapped { if (self.onReply) { self.onReply(); } }
- (void)repliesTapped { if (self.onToggleReplies) { self.onToggleReplies(); } }

- (void)configureWithComment:(NSDictionary *)comment reply:(BOOL)isReply expanded:(BOOL)expanded
                   replyCount:(NSInteger)replyCount width:(CGFloat)width {
    NSString *name = STR(comment[@"user_name"]);
    if (!name.length) {
        NSDictionary *author = [comment[@"author"] isKindOfClass:[NSDictionary class]] ? comment[@"author"] : nil;
        name = STR(author[@"name"]);
    }
    if (!name.length) { name = @"用户"; }
    NSString *replyName = STR(comment[@"reply_name"]);

    CGFloat textX = isReply ? 82 : 62;
    CGFloat avatarX = isReply ? 46 : 18;
    CGFloat avatarSize = isReply ? 28 : 36;
    CGFloat avail = MAX(96, width - textX - 76);
    CGFloat top = isReply ? 6 : 8;

    self.avatarView.hidden = NO;
    self.avatarView.frame = CGRectMake(avatarX, top + 2, avatarSize, avatarSize);
    self.avatarView.layer.cornerRadius = avatarSize / 2.0;
    self.avatarView.backgroundColor = LGCommentAvatarColor(STR(comment[@"user_id"]) ?: name);
    self.avatarLabel.frame = self.avatarView.bounds;
    self.avatarLabel.font = [UIFont systemFontOfSize:(isReply ? 12 : 14) weight:UIFontWeightBold];
    self.avatarLabel.text = name.length ? [name substringToIndex:1] : @"?";
    self.avatarLabel.hidden = NO;
    self.avatarImageView.frame = self.avatarView.bounds;
    self.avatarImageView.hidden = YES;
    self.avatarImageView.image = nil;

    NSString *avatarURL = AbsoluteURL(STR(comment[@"author"][@"avatar"]));
    NSString *uid = STR(comment[@"user_id"]);
    if (!avatarURL.length && uid.length) {
        avatarURL = LGCommentAvatarURL(uid);
    }
    self.avatarURLString = avatarURL;
    if (avatarURL.length) {
        __weak typeof(self) weakSelf = self;
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) {
            typeof(self) self_ = weakSelf;
            if (!self_ || ![self_.avatarURLString isEqualToString:avatarURL]) { return; }
            if (img) {
                self_.avatarImageView.image = img;
                self_.avatarImageView.hidden = NO;
                self_.avatarLabel.hidden = YES;
            } else {
                self_.avatarImageView.hidden = YES;
                self_.avatarLabel.hidden = NO;
            }
        }];
    }

    NSMutableAttributedString *head = [[NSMutableAttributedString alloc] initWithString:name attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: M3Primary()
    }];
    if ([comment[@"pinned"] boolValue]) {
        NSAttributedString *pin = [[NSAttributedString alloc] initWithString:@"置顶  " attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:10 weight:UIFontWeightBold],
            NSForegroundColorAttributeName: M3Primary()
        }];
        [head insertAttributedString:pin atIndex:0];
    }
    if (self.showUpBadge) {
        NSAttributedString *up = [[NSAttributedString alloc] initWithString:@" UP " attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:9 weight:UIFontWeightHeavy],
            NSForegroundColorAttributeName: [UIColor whiteColor],
            NSBackgroundColorAttributeName: [UIColor colorWithRed:0.94 green:0.19 blue:0.24 alpha:1.0]
        }];
        [head appendAttributedString:up];
    }
    if (replyName.length) {
        NSString *prefix = [NSString stringWithFormat:@" 回复 %@", replyName];
        [head appendAttributedString:[[NSAttributedString alloc] initWithString:prefix attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightMedium],
            NSForegroundColorAttributeName: M3Variant()
        }]];
    }
    NSString *timeText = LGTimeText([comment[@"ts"] doubleValue]);
    if (timeText.length) {
        [head appendAttributedString:[[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"  ·  %@", timeText] attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:10 weight:UIFontWeightRegular],
            NSForegroundColorAttributeName: [M3Variant() colorWithAlphaComponent:0.8]
        }]];
    }
    self.nameLabel.attributedText = head;
    self.nameLabel.frame = CGRectMake(textX, top, width - textX - 74, 18);

    UILabel *pinBadge = [self.contentView viewWithTag:7600];
    if (pinBadge) { pinBadge.hidden = YES; }

    NSString *content = STR(comment[@"content"]);
    CGFloat contentH = 0;
    if (content.length) {
        contentH = ceil([content boundingRectWithSize:CGSizeMake(avail, CGFLOAT_MAX)
                                               options:NSStringDrawingUsesLineFragmentOrigin
                                            attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:14]}
                                               context:nil].size.height);
    }
    self.contentLabel.hidden = !content.length;
    self.contentLabel.text = content;
    self.contentLabel.frame = CGRectMake(textX, top + 20, avail, contentH);

    NSString *stickerURL = AbsoluteURL(STR(comment[@"sticker_url"]));
    self.stickerView.hidden = !stickerURL.length;
    self.stickerURLString = stickerURL;
    self.stickerView.image = nil;
    if (stickerURL.length) {
        CGFloat stickerY = top + 20 + contentH + (contentH > 0 ? 6 : 0);
        self.stickerView.frame = CGRectMake(textX, stickerY, 64, 64);
        __weak typeof(self) weakSelf = self;
        [LGMedia imageFor:stickerURL completion:^(UIImage *img) {
            typeof(self) self_ = weakSelf;
            if (self_ && [self_.stickerURLString isEqualToString:stickerURL]) { self_.stickerView.image = img; }
        }];
    }

    NSArray *likes = [comment[@"likes"] isKindOfClass:[NSArray class]] ? comment[@"likes"] : @[];
    NSInteger count = comment[@"like_count"] ? [comment[@"like_count"] integerValue] : (NSInteger)likes.count;
    if (count < 0) { count = 0; }
    NSString *me = LGMeId();
    BOOL liked = NO;
    for (id who in likes) { if ([STR(who) isEqualToString:me]) { liked = YES; break; } }
    UIImage *heart = [UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")];
    [self.likeButton setImage:heart forState:UIControlStateNormal];
    [self.likeButton setTitle:[NSString stringWithFormat:@" %ld", (long)count] forState:UIControlStateNormal];
    [self.likeButton setTitleColor:(liked ? [UIColor colorWithRed:0.94 green:0.24 blue:0.42 alpha:1] : M3Variant()) forState:UIControlStateNormal];
    self.likeButton.tintColor = liked ? [UIColor colorWithRed:0.94 green:0.24 blue:0.42 alpha:1] : M3Variant();
    self.likeButton.frame = CGRectMake(width - 68, top - 2, 54, 24);

    self.replyButton.hidden = NO;
    self.replyButton.frame = CGRectMake(width - 58, top + 22, 44, 20);

    BOOL pinnedNow = [comment[@"pinned"] boolValue];
    self.pinButton.hidden = !self.isOwner;
    [self.pinButton setTitle:(pinnedNow ? @"取消置顶" : @"置顶") forState:UIControlStateNormal];
    self.pinButton.frame = CGRectMake(width - 138, top + 22, 76, 20);

    BOOL showToggle = (!isReply && replyCount > 0);
    self.repliesButton.hidden = !showToggle;
    NSString *toggleTitle = expanded ? @"收起回复  ⌃" : [NSString stringWithFormat:@"共 %ld 条回复  ⌄", (long)replyCount];
    [self.repliesButton setTitle:toggleTitle forState:UIControlStateNormal];
    CGFloat bottom = top + 20 + contentH;
    if (stickerURL.length) { bottom = top + 20 + contentH + (contentH > 0 ? 6 : 0) + 64; }
    bottom = MAX(bottom, top + 20);
    self.repliesButton.frame = CGRectMake(textX, bottom + 4, avail, 22);

    CGFloat total = bottom + (showToggle ? 28 : 0) + 8;
    self.threadLine.hidden = !isReply;
    self.threadLine.frame = CGRectMake(37, 4, 2, MAX(24, total - 8));
}

+ (CGFloat)heightForComment:(NSDictionary *)comment reply:(BOOL)isReply replyCount:(NSInteger)replyCount width:(CGFloat)width {
    CGFloat textX = isReply ? 82 : 62;
    CGFloat avail = MAX(96, width - textX - 76);
    CGFloat top = isReply ? 6 : 8;
    NSString *content = STR(comment[@"content"]);
    CGFloat contentH = 0;
    if (content.length) {
        contentH = ceil([content boundingRectWithSize:CGSizeMake(avail, CGFLOAT_MAX)
                                               options:NSStringDrawingUsesLineFragmentOrigin
                                            attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:14]}
                                               context:nil].size.height);
    }
    CGFloat bottom = top + 20 + contentH;
    if (STR(comment[@"sticker_url"]).length) { bottom = top + 20 + contentH + (contentH > 0 ? 6 : 0) + 64; }
    BOOL showToggle = (!isReply && replyCount > 0);
    CGFloat total = bottom + (showToggle ? 28 : 0) + 8;
    return MAX(isReply ? 58 : 66, total);
}

@end
