#import "LGUmbrella.h"

#pragma mark - 表情面板


NSArray *LGPresetEmojis(void) {
    static NSArray *list = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        list = @[@"🤩",@"😋",@"😙",@"😢",@"🥰",@"😍",@"🥹",@"🙂",@"🧐",@"😀",@"😮",@"🙃",@"⚡️",@"😐",@"😬",@"🔞",
@"😗",@"🙄",@"😅",@"🧊",@"🤮",@"😚",@"🖕",@"😴",@"🤔",@"😎",@"😭",@"😤",@"🥳",@"😇",@"🤯",@"😱",
@"🤗",@"😏",@"😒",@"😞",@"😔",@"😟",@"😕",@"🙁",@"😣",@"😖",@"😫",@"😩",@"🥺",@"🤤",@"😪",@"😵",
@"🤐",@"🥴",@"😵‍💫",@"🤢",@"🤧",@"😷",@"🤒",@"🤕",@"😈",@"👿",@"💀",@"☠️",@"👻",@"👽",@"🤖",@"💩",
@"😺",@"😸",@"😹",@"😻",@"😼",@"😽",@"🙀",@"😿",@"😾",@"🙈",@"🙉",@"🙊",@"🐵",@"🐶",@"🐱",@"🐭",
@"🐹",@"🐰",@"🦊",@"🐻",@"🐼",@"🐨",@"🐯",@"🦁",@"🐮",@"🐷",@"🐸",@"🐔",@"🐧",@"🐦",@"🐤",@"🦆",
@"🦅",@"🦉",@"🦄",@"🐝",@"🐛",@"🦋",@"🐌",@"🐞",@"🐢",@"🐍",@"🐙",@"🦑",@"🦐",@"🦀",@"🐠",@"🐟",
@"🐬",@"🐳",@"🐋",@"🦈",@"🐊",@"🐘",@"🦒",@"🦓",@"🐎",@"🐄",@"🐑",@"🐐",@"🐕",@"🐈",@"🐇",@"🦔",
@"🍎",@"🍐",@"🍊",@"🍋",@"🍌",@"🍉",@"🍇",@"🍓",@"🫐",@"🍒",@"🍑",@"🥭",@"🍍",@"🥥",@"🥝",@"🍅",
@"🥑",@"🥦",@"🥕",@"🌽",@"🌶️",@"🥒",@"🍄",@"🥜",@"🍞",@"🥐",@"🥖",@"🧀",@"🥚",@"🍳",@"🥞",@"🍔",
@"🍟",@"🍕",@"🌭",@"🍿",@"🧂",@"🥓",@"🍗",@"🍖",@"🍤",@"🍣",@"🍱",@"🍜",@"🍲",@"🍛",@"🍚",@"🍙",
@"🍥",@"🥟",@"🍢",@"🍡",@"🍧",@"🍨",@"🍦",@"🥧",@"🍰",@"🎂",@"🍮",@"🍭",@"🍬",@"🍫",@"🍩",@"🍪",
@"☕",@"🍵",@"🧃",@"🥤",@"🍶",@"🍺",@"🍻",@"🥂",@"🍷",@"🍸",@"🍹",@"🧉",@"🍾",@"⚽",@"🏀",@"🏈",
@"⚾",@"🎾",@"🏐",@"🏉",@"🎱",@"🏓",@"🏸",@"🥊",@"🥋",@"⛳",@"🏹",@"🎣",@"🎽",@"🎿",@"🛷",@"🥌",
@"🎯",@"🎮",@"🕹️",@"🎲",@"🎰",@"🎳",@"🧩",@"🎨",@"🎬",@"🎤",@"🎧",@"🎼",@"🎹",@"🥁",@"🎷",@"🎺",
@"💡",@"🔔",@"📱",@"💻",@"⌨️",@"🖥️",@"🖨️",@"📷",@"📸",@"🎥",@"📺",@"📻",@"⏰",@"⌚",@"🔋",@"🔌",@"🌀"
        ];
    });
    return list;
}

double LGVoiceRate(void) {
    double rate = [[NSUserDefaults standardUserDefaults] doubleForKey:@"lg.voiceRate"];
    return rate >= 1.0 ? rate : 1.0;
}


@implementation LGPlayer

+ (instancetype)shared {
    static LGPlayer *instance = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[LGPlayer alloc] init]; });
    return instance;
}

- (void)stop {
    [self.player stop];
    self.player = nil;
    self.currentKey = nil;
}

- (void)playFile:(NSString *)path {
    [self playFile:path key:nil];
}

- (void)playFile:(NSString *)path key:(NSString *)key {
    if (!path.length) { return; }
    [self stop];
    self.currentKey = key.length ? key : path;
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback error:nil];
    [session setActive:YES error:nil];
    AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithContentsOfURL:[NSURL fileURLWithPath:path] error:nil];
    if (!player) { return; }
    self.player = player;
    player.enableRate = YES;
    player.rate = LGVoiceRate();
    [player play];
}

- (void)playURL:(NSString *)url {
    [self playURL:url key:nil];
}

- (void)playURL:(NSString *)url key:(NSString *)key {
    if (!url.length) { return; }
    [self stop];
    self.currentKey = key;
    /* URL 带中文/空格时 URLWithString 会返回 nil，直接交给 dataTaskWithURL 会整个崩掉，必须先兜住 */
    NSString *shareURL = LGShareURL(url);
    NSURL *target = [NSURL URLWithString:shareURL];
    if (!target) {
        NSString *escaped = [shareURL stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLFragmentAllowedCharacterSet]];
        target = escaped.length ? [NSURL URLWithString:escaped] : nil;
    }
    if (!target) { return; }
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback error:nil];
    [session setActive:YES error:nil];
    __weak typeof(self) weakSelf = self;
    [[[NSURLSession sharedSession] dataTaskWithURL:target
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (!data.length) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                /* 下载期间被撤回或切到别的语音，就不再播 */
                if (key.length && ![key isEqualToString:weakSelf.currentKey]) { return; }
                AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:data error:nil];
                if (!player) { return; }
                weakSelf.player = player;
                player.enableRate = YES;
                player.rate = LGVoiceRate();
                [player play];
            });
        }] resume];
}

@end


@implementation LGRecorder

+ (instancetype)shared {
    static LGRecorder *recorder = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ recorder = [[LGRecorder alloc] init]; });
    return recorder;
}

- (BOOL)start {
    [self cancel];
    AVAudioSession *session = [AVAudioSession sharedInstance];
    NSError *error = nil;
    [session setCategory:AVAudioSessionCategoryPlayAndRecord
              withOptions:AVAudioSessionCategoryOptionDefaultToSpeaker error:&error];
    [session setActive:YES error:&error];
    if (error) { LGToast(@"麦克风不可用"); return NO; }
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"lg_voice.m4a"];
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    NSDictionary *settings = @{
        AVFormatIDKey: @(kAudioFormatMPEG4AAC),
        AVSampleRateKey: @22050,
        AVNumberOfChannelsKey: @1,
        AVEncoderAudioQualityKey: @(AVAudioQualityMedium)
    };
    AVAudioRecorder *recorder = [[AVAudioRecorder alloc] initWithURL:[NSURL fileURLWithPath:path]
                                                             settings:settings error:&error];
    if (error || ![recorder record]) { LGToast(@"录音启动失败"); return NO; }
    self.recorder = recorder;
    self.path = path;
    self.startAt = CFAbsoluteTimeGetCurrent();
    self.recording = YES;
    return YES;
}

- (double)currentSeconds {
    if (!self.recording) { return 0; }
    return CFAbsoluteTimeGetCurrent() - self.startAt;
}

- (NSData *)stopWithDuration:(double *)duration {
    if (!self.recording) { return nil; }
    double seconds = [self currentSeconds];
    [self.recorder stop];
    self.recording = NO;
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setActive:NO withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:nil];
    NSData *data = [NSData dataWithContentsOfFile:self.path];
    if (duration) { *duration = seconds; }
    return data;
}

- (void)cancel {
    if (self.recorder && self.recording) { [self.recorder stop]; }
    self.recording = NO;
    if (self.path.length) { [[NSFileManager defaultManager] removeItemAtPath:self.path error:nil]; }
    self.recorder = nil;
}

@end


@implementation StickerTray

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = M3Container();
        self.layer.cornerRadius = 20;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
        layout.itemSize = CGSizeMake(42, 42);
        layout.minimumInteritemSpacing = 6;
        layout.minimumLineSpacing = 6;
        layout.sectionInset = UIEdgeInsetsMake(8, 10, 8, 10);
        layout.scrollDirection = UICollectionViewScrollDirectionVertical;
        self.grid = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
        self.grid.backgroundColor = [UIColor clearColor];
        self.grid.dataSource = self;
        self.grid.delegate = self;
        self.grid.showsVerticalScrollIndicator = NO;
        [self.grid registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"tray"];
        [self addSubview:self.grid];
        NSMutableArray *presets = [NSMutableArray array];
        [presets addObject:@{@"dice": @YES, @"badge": @"动态", @"preset": @YES}];
        for (NSString *emoji in LGPresetEmojis()) {
            [presets addObject:@{@"emoji": emoji, @"preset": @YES}];
        }
        self.stickers = presets;
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.grid.frame = self.bounds;
}

- (void)reload {
    static NSArray *cached = nil;
    static CFAbsoluteTime cachedAt = 0;
    if (cached.count && (CFAbsoluteTimeGetCurrent() - cachedAt) < 120) {
        self.stickers = cached;
        [self.grid reloadData];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *list = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        if (!list.count && !error) {
            NSArray *packs = [json[@"packs"] isKindOfClass:[NSArray class]] ? json[@"packs"] : @[];
            NSMutableArray *flat = [NSMutableArray array];
            for (NSDictionary *pack in packs) {
                NSArray *items = [pack[@"stickers"] isKindOfClass:[NSArray class]] ? pack[@"stickers"] : @[];
                [flat addObjectsFromArray:items];
            }
            list = flat;
        }
        NSMutableArray *merged = [NSMutableArray array];
        [merged addObject:@{@"dice": @YES, @"badge": @"动态", @"preset": @YES}];
        for (NSDictionary *item in list) {
            NSString *emoji = STR(item[@"emoji"]);
            if (emoji.length && [LGPresetEmojis() containsObject:emoji]) { continue; }
            [merged addObject:item];
        }
        for (NSString *emoji in LGPresetEmojis()) {
            [merged addObject:@{@"emoji": emoji, @"preset": @YES}];
        }
        list = merged;
        cached = list; cachedAt = CFAbsoluteTimeGetCurrent();
        dispatch_async(dispatch_get_main_queue(), ^{
            self_.stickers = list;
            [self_.grid reloadData];
        });
    }];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.stickers.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"tray" forIndexPath:indexPath];
    UIImageView *image = [cell.contentView viewWithTag:1000];
    UILabel *emojiLabel = [cell.contentView viewWithTag:1001];
    UILabel *badge = [cell.contentView viewWithTag:1002];
    if (!image) {
        cell.contentView.backgroundColor = M3High();
        cell.contentView.layer.cornerRadius = 10;
        cell.contentView.clipsToBounds = YES;
        image = [[UIImageView alloc] initWithFrame:CGRectZero];
        image.tag = 1000;
        image.contentMode = UIViewContentModeScaleAspectFill;
        image.clipsToBounds = YES;
        [cell.contentView addSubview:image];
        emojiLabel = LBL(CGRectZero, @"", 24, UIFontWeightRegular, M3OnSurface());
        emojiLabel.tag = 1001;
        emojiLabel.textAlignment = NSTextAlignmentCenter;
        [cell.contentView addSubview:emojiLabel];
        badge = LBL(CGRectZero, @"", 8, UIFontWeightSemibold, [UIColor whiteColor]);
        badge.tag = 1002;
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [UIColor colorWithRed:1.0 green:0.36 blue:0.20 alpha:1.0];
        badge.layer.cornerRadius = 5;
        badge.layer.masksToBounds = YES;
        [cell.contentView addSubview:badge];
    }
    NSDictionary *sticker = self.stickers[indexPath.item];
    badge.hidden = YES;
    image.frame = CGRectMake(3, 3, 36, 36);
    emojiLabel.frame = CGRectMake(0, 5, 42, 32);
    if ([sticker[@"dice"] boolValue]) {
        image.hidden = YES;
        image.image = nil;
        emojiLabel.hidden = NO;
        emojiLabel.text = @"🎲";
        badge.hidden = NO;
        badge.text = STR(sticker[@"badge"]);
        badge.frame = CGRectMake(22, 1, 22, 11);
        return cell;
    }
    NSString *emoji = STR(sticker[@"emoji"]);
    if (emoji.length) {
        image.hidden = YES;
        image.image = nil;
        emojiLabel.hidden = NO;
        emojiLabel.text = emoji;
    } else {
        emojiLabel.hidden = YES;
        image.hidden = NO;
        NSString *url = AbsoluteURL(sticker[@"url"]);
        image.image = nil;
        if (url.length) {
            [LGMedia imageFor:url completion:^(UIImage *img) {
                if (img) {
                    UICollectionViewCell *liveCell = [collectionView cellForItemAtIndexPath:indexPath];
                    if (liveCell) { ((UIImageView *)[liveCell.contentView viewWithTag:1000]).image = img; }
                }
            }];
        }
    }
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *sticker = self.stickers[indexPath.item];
    if ([sticker[@"dice"] boolValue]) { if (self.onDice) { self.onDice(); } return; }
    if (self.onPick) { self.onPick(sticker); }
}

@end

@implementation StickerPanel

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Container();
    [self.view addSubview:LBL(CGRectMake(20, 18, 200, 26), @"表情", 18, UIFontWeightBold, M3OnSurface())];
    UIButton *close = BTN(CGRectMake(self.view.bounds.size.width - 78, 16, 58, 32), @"关闭", self, @selector(closeTapped));
    [self.view addSubview:close];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.itemSize = CGSizeMake(70, 70);
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 12;
    layout.sectionInset = UIEdgeInsetsMake(16, 20, 16, 20);
    self.grid = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    self.grid.backgroundColor = [UIColor clearColor];
    self.grid.dataSource = self;
    self.grid.delegate = self;
    [self.grid registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"sticker"];
    [self.view addSubview:self.grid];

    self.stickers = @[];
    [self loadStickers];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.grid.frame = CGRectMake(0, 56, self.view.bounds.size.width, self.view.bounds.size.height - 56 - 20);
}

- (void)loadStickers {
    static NSArray *cachedList = nil;
    static CFAbsoluteTime cachedAt = 0;
    if (cachedList.count && (CFAbsoluteTimeGetCurrent() - cachedAt) < 60) {
        self.stickers = cachedList;
        [self.grid reloadData];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *list = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        if (!list.count && error) {
            [self_ loadFallback];
            return;
        }
        if (!list.count) { [self_ loadFallback]; return; }
        self_.stickers = list;
        cachedList = list;
        cachedAt = CFAbsoluteTimeGetCurrent();
        NSMutableArray *urls = [NSMutableArray array];
        for (NSDictionary *st in list) { if ([st isKindOfClass:[NSDictionary class]]) { NSString *u = AbsoluteURL(st[@"url"]); if (u.length) { [urls addObject:u]; } } }
        [LGMedia prefetch:urls limit:30];
        [self_.grid reloadData];
    }];
}

- (void)loadFallback {
    NSArray *names = @[@"😀", @"😂", @"🥰", @"😎", @"🤔", @"😭", @"👍", @"🎉"];
    NSMutableArray *mocks = [NSMutableArray array];
    for (NSString *name in names) { [mocks addObject:@{@"emoji": name}]; }
    self.stickers = mocks;
    [self.grid reloadData];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.stickers.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"sticker" forIndexPath:indexPath];
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }
    cell.contentView.backgroundColor = M3High();
    cell.contentView.layer.cornerRadius = 14;
    cell.contentView.layer.cornerCurve = kCACornerCurveContinuous;

    NSDictionary *sticker = self.stickers[indexPath.item];
    if (![sticker isKindOfClass:[NSDictionary class]]) { sticker = @{}; }
    NSString *emoji = STR(sticker[@"emoji"]);
    if (emoji.length) {
        UILabel *label = LBL(cell.contentView.bounds, emoji, 34, UIFontWeightRegular, M3OnSurface());
        label.textAlignment = NSTextAlignmentCenter;
        [cell.contentView addSubview:label];
        return cell;
    }
    UIImageView *image = [[UIImageView alloc] initWithFrame:CGRectInset(cell.contentView.bounds, 8, 8)];
    image.contentMode = UIViewContentModeScaleAspectFit;
    [cell.contentView addSubview:image];
    NSString *url = AbsoluteURL(sticker[@"url"]);
    if (url.length) { [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }]; }
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *sticker = self.stickers[indexPath.item];
    if (self.onPick) { self.onPick(sticker); }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
