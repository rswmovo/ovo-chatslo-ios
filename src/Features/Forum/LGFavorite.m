#import "LGUmbrella.h"

#pragma mark - 帖子收藏（本地）

NSMutableArray *LGForumFavList(void) {
    NSArray *arr = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.forum.fav"];
    return arr ? [arr mutableCopy] : [NSMutableArray array];
}

/* NSUserDefaults 只能存 plist 类型：网络返回里的 NSNull / 异常对象必须先洗掉，否则写入直接抛异常闪退 */
id LGPlistSafe(id obj) {
    if (!obj || [obj isKindOfClass:[NSNull class]]) { return nil; }
    if ([obj isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *out = [NSMutableDictionary dictionary];
        for (id key in (NSDictionary *)obj) {
            if (![key isKindOfClass:[NSString class]]) { continue; }
            id value = LGPlistSafe(((NSDictionary *)obj)[key]);
            if (value) { out[key] = value; }
        }
        return out;
    }
    if ([obj isKindOfClass:[NSArray class]]) {
        NSMutableArray *out = [NSMutableArray array];
        for (id item in (NSArray *)obj) {
            id value = LGPlistSafe(item);
            if (value) { [out addObject:value]; }
        }
        return out;
    }
    if ([obj isKindOfClass:[NSString class]] || [obj isKindOfClass:[NSNumber class]] ||
        [obj isKindOfClass:[NSData class]] || [obj isKindOfClass:[NSDate class]]) {
        return obj;
    }
    return [obj description];
}

void LGForumFavSave(NSArray *list) {
    id safe = LGPlistSafe(list ?: @[]);
    if (!safe) { return; }
    @try {
        [[NSUserDefaults standardUserDefaults] setObject:safe forKey:@"lg.forum.fav"];
    } @catch (NSException *e) {
        /* 兜底：写不进去也不能让 App 死 */
        NSLog(@"forum fav save failed: %@", e.reason);
    }
}

BOOL LGForumFavHas(NSInteger pid) {
    for (NSDictionary *p in LGForumFavList()) {
        if ([p[@"id"] integerValue] == pid) { return YES; }
    }
    return NO;
}

/* 返回收藏后的状态 */
BOOL LGForumFavToggle(NSDictionary *post) {
    NSInteger pid = [post[@"id"] integerValue];
    if (pid <= 0) { return NO; }
    NSMutableArray *list = LGForumFavList();
    NSMutableArray *next = [NSMutableArray array];
    BOOL removed = NO;
    for (NSDictionary *p in list) {
        if ([p[@"id"] integerValue] == pid) { removed = YES; continue; }
        [next addObject:p];
    }
    if (!removed) { [next addObject:post]; }
    LGForumFavSave(next);
    return !removed;
}


@implementation LGForumCell

+ (CGFloat)cardWidth:(CGFloat)width { return width - 32; }

+ (CGFloat)heightForPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded {
    CGFloat cardW = width - 32;
    CGFloat inner = cardW - 28;
    UIFont *bodyFont = [UIFont systemFontOfSize:14];
    CGFloat full = LGForumTextH(STR(post[@"text"]), inner, bodyFont, 0);
    CGFloat bodyH = expanded ? full : MIN(full, ceil(bodyFont.lineHeight * 6));
    CGFloat y = 58 + bodyH;
    if (full > bodyH + 1) { y += 24; }              /* 展开按钮 */
    if (LGForumTagsText(post).length) { y += 24; }
    NSArray *images = [post[@"images"] isKindOfClass:[NSArray class]] ? post[@"images"] : @[];
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        y += ih + 8;
    }
    if (LGForumVideoURL(post).length) { y += inner * 0.56 + 8; }
    y += 38;                                        /* 点赞 / 评论 */
    return y + 12;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (!self) { return nil; }
    self.backgroundColor = [UIColor clearColor];
    self.contentView.backgroundColor = [UIColor clearColor];
    self.selectionStyle = UITableViewCellSelectionStyleNone;

    self.card = [[UIView alloc] initWithFrame:CGRectZero];
    self.card.backgroundColor = M3Container();
    self.card.layer.cornerRadius = 20;
    self.card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.contentView addSubview:self.card];

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.avatarView.backgroundColor = M3PrimaryContainer();
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    self.avatarView.clipsToBounds = YES;
    [self.card addSubview:self.avatarView];
    self.avatarLetter = LBL(CGRectZero, @"", 15, UIFontWeightSemibold, M3Primary());
    self.avatarLetter.textAlignment = NSTextAlignmentCenter;
    [self.avatarView addSubview:self.avatarLetter];

    self.nameLabel = LBL(CGRectZero, @"", 14, UIFontWeightSemibold, M3OnSurface());
    self.nameLabel.numberOfLines = 1;
    [self.card addSubview:self.nameLabel];
    self.timeLabel = LBL(CGRectZero, @"", 11, UIFontWeightRegular, M3Variant());
    self.timeLabel.numberOfLines = 1;
    [self.card addSubview:self.timeLabel];

    self.bodyLabel = LBL(CGRectZero, @"", 14, UIFontWeightRegular, M3OnSurface());
    self.bodyLabel.numberOfLines = 0;
    [self.card addSubview:self.bodyLabel];

    self.expandButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.expandButton setTitle:@"展开全文" forState:UIControlStateNormal];
    self.expandButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.expandButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    self.expandButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [self.card addSubview:self.expandButton];

    self.tagLabel = LBL(CGRectZero, @"", 12, UIFontWeightMedium, M3Primary());
    self.tagLabel.numberOfLines = 1;
    [self.card addSubview:self.tagLabel];

    self.image1 = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.image2 = [[UIImageView alloc] initWithFrame:CGRectZero];
    for (UIImageView *iv in @[self.image1, self.image2]) {
        iv.backgroundColor = M3High();
        iv.contentMode = UIViewContentModeScaleAspectFill;
        iv.clipsToBounds = YES;
        iv.layer.cornerRadius = 12;
        iv.layer.cornerCurve = kCACornerCurveContinuous;
        iv.hidden = YES;
        [self.card addSubview:iv];
    }

    self.videoBox = [[UIView alloc] initWithFrame:CGRectZero];
    self.videoBox.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1];
    self.videoBox.layer.cornerRadius = 12;
    self.videoBox.layer.cornerCurve = kCACornerCurveContinuous;
    self.videoBox.clipsToBounds = YES;
    self.videoBox.hidden = YES;
    [self.card addSubview:self.videoBox];
    self.videoLabel = nil;

    self.likeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.likeButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    self.likeButton.tintColor = M3Variant();
    [self.card addSubview:self.likeButton];
    self.coinButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.coinButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    self.coinButton.tintColor = M3Variant();
    self.coinButton.hidden = YES;
    [self.card addSubview:self.coinButton];
    self.replyButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.replyButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    self.replyButton.tintColor = M3Variant();
    [self.replyButton setTitleColor:M3Variant() forState:UIControlStateNormal];
    [self.card addSubview:self.replyButton];

    self.favButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.favButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [self.card addSubview:self.favButton];
    return self;
}

- (void)applyPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded target:(id)target {
    CGFloat cardW = width - 32;
    CGFloat inner = cardW - 28;
    self.card.frame = CGRectMake(16, 6, cardW, MAX(96, [LGForumCell heightForPost:post width:width expanded:expanded] - 12));

    self.avatarView.frame = CGRectMake(14, 14, 36, 36);
    self.avatarView.layer.cornerRadius = 18;
    self.avatarLetter.frame = self.avatarView.bounds;
    NSString *name = STR(post[@"name"]);
    self.avatarLetter.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *avatar = AbsoluteURL(post[@"avatar"]);
    self.avatarView.image = nil;
    if (avatar.length) {
        UIImageView *iv = self.avatarView;
        [LGMedia imageFor:avatar completion:^(UIImage *img) {
            if (!img) { return; }
            iv.image = img;
            for (UIView *sv in iv.subviews) { if ([sv isKindOfClass:[UILabel class]]) { sv.hidden = YES; } }
        }];
    }

    self.nameLabel.frame = CGRectMake(58, 15, inner - 44, 18);
    self.nameLabel.text = name.length ? name : @"用户";
    self.timeLabel.frame = CGRectMake(58, 34, inner - 44, 14);
    self.timeLabel.text = LGForumTimeText(post[@"ts"]);

    /* 点头像或名字进帖子主页 */
    NSInteger authorUid = [post[@"uid"] integerValue];
    for (UIView *hit in @[self.avatarView, self.nameLabel]) {
        for (UIGestureRecognizer *old in [hit.gestureRecognizers copy]) { [hit removeGestureRecognizer:old]; }
        hit.userInteractionEnabled = YES;
        hit.tag = authorUid;
        [hit addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:target action:@selector(forumAuthorTapped:)]];
    }

    UIFont *bodyFont = [UIFont systemFontOfSize:14];
    CGFloat full = LGForumTextH(STR(post[@"text"]), inner, bodyFont, 0);
    CGFloat bodyH = expanded ? full : MIN(full, ceil(bodyFont.lineHeight * 6));
    self.bodyLabel.frame = CGRectMake(14, 58, inner, bodyH);
    self.bodyLabel.text = STR(post[@"text"]);
    CGFloat y = 58 + bodyH;
    BOOL clipped = full > bodyH + 1;
    self.expandButton.hidden = !clipped;
    self.expandButton.frame = CGRectMake(14, y + 2, 88, 20);
    [self.expandButton setTitle:(expanded ? @"收起" : @"展开全文") forState:UIControlStateNormal];
    self.expandButton.tag = [post[@"id"] integerValue];
    [self.expandButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
    [self.expandButton addTarget:target action:@selector(forumExpandTapped:) forControlEvents:UIControlEventTouchUpInside];
    if (clipped) { y += 24; }

    NSString *tagsText = LGForumTagsText(post);
    self.tagLabel.hidden = tagsText.length == 0;
    self.tagLabel.frame = CGRectMake(14, y + 4, inner, 18);
    self.tagLabel.text = tagsText;
    if (tagsText.length) { y += 24; }

    NSArray *images = [post[@"images"] isKindOfClass:[NSArray class]] ? post[@"images"] : @[];
    self.image1.hidden = YES; self.image2.hidden = YES;
    self.image1.image = nil; self.image2.image = nil;
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        NSInteger i = 0;
        for (id raw in images) {
            if (i > 1) { break; }
            UIImageView *iv = (i == 0) ? self.image1 : self.image2;
            iv.hidden = NO;
            iv.frame = CGRectMake(14 + i * (iw + 8), y + 6, iw, ih);
            NSString *url = AbsoluteURL(raw);
            if (url.length) { [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { iv.image = img; } }]; }
            i++;
        }
        y += ih + 8;
    }

    NSString *vurl = LGForumVideoURL(post);
    self.videoBox.hidden = vurl.length == 0;
    for (UIView *sub in self.videoBox.subviews) { [sub removeFromSuperview]; }
    if (vurl.length) {
        CGFloat vh = inner * 0.56;
        self.videoBox.frame = CGRectMake(14, y + 6, inner, vh);
        UIView *box = self.videoBox;
        UIImageView *cover = [[UIImageView alloc] initWithFrame:box.bounds];
        cover.tag = 9101;
        cover.contentMode = UIViewContentModeScaleAspectFill;
        cover.clipsToBounds = YES;
        [box addSubview:cover];
        id vraw = post[@"video"];
        NSString *poster = ([vraw isKindOfClass:[NSDictionary class]]) ? AbsoluteURL(STR(((NSDictionary *)vraw)[@"poster"])) : @"";
        UIImage *cached = [LGVideoPoster cachedPosterForURL:vurl];
        if (cached) {
            cover.image = cached;
        } else if (poster.length) {
            [LGMedia imageFor:poster completion:^(UIImage *img) {
                UIImageView *iv = (UIImageView *)[box viewWithTag:9101];
                if (img && iv) { iv.image = img; }
            }];
        } else {
            [LGVideoPoster posterForURL:vurl completion:^(UIImage *img) {
                UIImageView *iv = (UIImageView *)[box viewWithTag:9101];
                if (img && iv) { iv.image = img; }
            }];
        }
        y += vh + 8;
    }

    BOOL liked = [post[@"liked"] boolValue];
    NSInteger likeCount = [post[@"likeCount"] integerValue];
    self.likeButton.frame = CGRectMake(8, y + 4, 56, 30);
    [self.likeButton setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    [self.likeButton setTitle:[NSString stringWithFormat:@" %ld", (long)likeCount] forState:UIControlStateNormal];
    [self.likeButton setTitleColor:(liked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    self.likeButton.tintColor = liked ? M3Primary() : M3Variant();
    self.likeButton.tag = [post[@"id"] integerValue];
    [self.likeButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
    [self.likeButton addTarget:target action:@selector(forumLikeTapped:) forControlEvents:UIControlEventTouchUpInside];

    NSInteger coinCount = [post[@"coinCount"] integerValue];
    BOOL tipped = [post[@"myCoins"] integerValue] > 0;
    UIColor *gold = [UIColor colorWithRed:0.92 green:0.66 blue:0.20 alpha:1];
    self.coinButton.hidden = NO;
    self.coinButton.frame = CGRectMake(66, y + 4, 64, 30);
    [self.coinButton setImage:[UIImage systemImageNamed:(tipped ? @"bitcoinsign.circle.fill" : @"bitcoinsign.circle")] forState:UIControlStateNormal];
    [self.coinButton setTitle:[NSString stringWithFormat:@" %ld", (long)coinCount] forState:UIControlStateNormal];
    [self.coinButton setTitleColor:(tipped ? gold : M3Variant()) forState:UIControlStateNormal];
    self.coinButton.tintColor = tipped ? gold : M3Variant();
    self.coinButton.backgroundColor = [gold colorWithAlphaComponent:(tipped ? 0.22 : 0.12)];
    self.coinButton.layer.cornerRadius = 15;
    self.coinButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.coinButton.contentEdgeInsets = UIEdgeInsetsMake(0, 8, 0, 8);
    self.coinButton.tag = [post[@"id"] integerValue];
    [self.coinButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
    [self.coinButton addTarget:target action:@selector(forumCoinTapped:) forControlEvents:UIControlEventTouchUpInside];

    NSInteger replyCount = [post[@"replyCount"] integerValue];
    self.replyButton.frame = CGRectMake(128, y + 4, 58, 30);
    [self.replyButton setImage:[UIImage systemImageNamed:@"bubble.left"] forState:UIControlStateNormal];
    [self.replyButton setTitle:[NSString stringWithFormat:@" %ld", (long)replyCount] forState:UIControlStateNormal];
    self.replyButton.tag = [post[@"id"] integerValue];
    [self.replyButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
    [self.replyButton addTarget:target action:@selector(forumReplyTapped:) forControlEvents:UIControlEventTouchUpInside];

    BOOL faved = LGForumFavHas([post[@"id"] integerValue]);
    self.favButton.frame = CGRectMake(inner - 70, y + 4, 70, 30);
    [self.favButton setImage:[UIImage systemImageNamed:(faved ? @"bookmark.fill" : @"bookmark")] forState:UIControlStateNormal];
    [self.favButton setTitle:(faved ? @" 已收藏" : @" 收藏") forState:UIControlStateNormal];
    [self.favButton setTitleColor:(faved ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    self.favButton.tintColor = faved ? M3Primary() : M3Variant();
    self.favButton.tag = [post[@"id"] integerValue];
    [self.favButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
    [self.favButton addTarget:target action:@selector(forumFavTapped:) forControlEvents:UIControlEventTouchUpInside];
}

@end
