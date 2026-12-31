#import "ACore.h"
#import "LGExterns.h"
#import "Core/LGSession.h"
#import <QuartzCore/QuartzCore.h>
#import "ADrawer.h"
#import <AudioToolbox/AudioToolbox.h>

static void ATap(void) {
    if ([[AStore shared] flag:@"ui.haptic"]) {
        UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [g impactOccurred];
    }
}

#pragma mark - 提示

static UILabel *GToast = nil;

void AToast(NSString *msg) {
    if (!msg.length) return;
    UIWindow *w = UIApplication.sharedApplication.keyWindow;
    if (GToast) { [GToast removeFromSuperview]; GToast = nil; }
    CGSize sz = [msg boundingRectWithSize:CGSizeMake(w.bounds.size.width - 90, 200)
                                  options:NSStringDrawingUsesLineFragmentOrigin
                               attributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:13] }
                                  context:nil].size;
    UILabel *l = ALabel(CGRectMake(0, 0, sz.width + 32, sz.height + 22), msg, 13, UIFontWeightMedium, AText());
    l.numberOfLines = 0;
    l.textAlignment = NSTextAlignmentCenter;
    l.backgroundColor = [ASurfaceHigh() colorWithAlphaComponent:0.98];
    ARound(l, 14);
    l.center = CGPointMake(w.bounds.size.width / 2, w.bounds.size.height - 150);
    l.alpha = 0;
    l.layer.shadowColor = [UIColor blackColor].CGColor;
    l.layer.shadowOpacity = 0.3;
    l.layer.shadowRadius = 10;
    [w addSubview:l];
    GToast = l;
    [UIView animateWithDuration:0.2 animations:^{ l.alpha = 1; } completion:^(BOOL f) {
        [UIView animateWithDuration:0.35 delay:1.4 options:0 animations:^{ l.alpha = 0; } completion:^(BOOL f2) {
            [l removeFromSuperview];
            if (GToast == l) GToast = nil;
        }];
    }];
}

static BOOL AResultOK(NSString *r) {
    if (!r.length) return NO;
    NSString *head = r.length > 90 ? [r substringToIndex:90] : r;
    NSArray *bad = @[ @"失败", @"没给", @"网址不对", @"超时", @"拒绝", @"关掉了", @"还不会",
                      @"没装", @"找不到", @"还没有", @"不支持", @"脚本报错", @"没存下来" ];
    for (NSString *w in bad) if ([head rangeOfString:w].length) return NO;
    NSRange hr = [head rangeOfString:@"HTTP "];
    if (hr.location != NSNotFound) {
        NSString *tail = [head substringFromIndex:hr.location + 5];
        NSInteger code = tail.integerValue;
        if (code >= 400 || code == 0) return NO;
    }
    return YES;
}

static BOOL AStepOK(NSString *line) { return [line hasPrefix:@"ok|"]; }
static BOOL AStepFail(NSString *line) { return [line hasPrefix:@"fail|"]; }
static NSString *AStepBody(NSString *line) {
    if ([line hasPrefix:@"ok|"] || [line hasPrefix:@"fail|"]) return [line substringFromIndex:3];
    return line;
}

static NSMutableDictionary *GImgSize = nil;

static CGSize AImgSize(NSString *path) {
    if (!GImgSize) GImgSize = [NSMutableDictionary dictionary];
    NSValue *v = GImgSize[path ?: @""];
    if (v) return v.CGSizeValue;
    UIImage *img = [UIImage imageWithContentsOfFile:path];
    CGSize sz = img.size.width > 0 ? img.size : CGSizeMake(160, 120);
    GImgSize[path ?: @""] = [NSValue valueWithCGSize:sz];
    return sz;
}

static CGSize AImgDisplay(NSString *path, CGFloat maxW) {
    CGSize s = AImgSize(path);
    if (s.width < 1 || s.height < 1) s = CGSizeMake(160, 120);
    CGFloat w = MIN(MAX(120, maxW), 220);
    CGFloat h = w * s.height / s.width;
    if (h > 280) { h = 280; w = h * s.width / s.height; }
    return CGSizeMake(floor(w), floor(h));
}

#pragma mark - 文本属性

static NSDictionary *AAttrs(CGFloat size, UIColor *color, CGFloat lineMul) {
    NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
    p.lineSpacing = MAX(0, size * (lineMul - 1.0) * 1.35);
    p.paragraphSpacing = size * 0.3;
    return @{ NSFontAttributeName: [UIFont systemFontOfSize:size],
              NSForegroundColorAttributeName: color,
              NSParagraphStyleAttributeName: p };
}

static CGFloat ATextHeight(NSString *text, CGFloat width, CGFloat size, CGFloat lineMul) {
    if (!text.length) return 0;
    CGRect r = [text boundingRectWithSize:CGSizeMake(width, CGFLOAT_MAX)
                                  options:NSStringDrawingUsesLineFragmentOrigin
                               attributes:AAttrs(size, AText(), lineMul) context:nil];
    return ceil(r.size.height);
}


#pragma mark - 代码块渲染

static UIFont *ACodeFont(CGFloat fs) {
    CGFloat sz = MIN(12.5, MAX(10, fs - 1.6));
    UIFont *f = [UIFont fontWithName:@"Menlo" size:sz];
    if (!f) f = [UIFont monospacedSystemFontOfSize:sz weight:UIFontWeightRegular];
    return f;
}

static NSMutableParagraphStyle *ACodePara(void) {
    NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
    p.lineSpacing = 2.5;
    p.paragraphSpacing = 0;
    p.firstLineHeadIndent = 9;
    p.headIndent = 9;
    p.tailIndent = -7;
    return p;
}

/* 把 ``` 围起来的段渲染成等宽字 + 深色底的代码块，并加一行「▍代码 · cpp」标记 */
static NSAttributedString *ARichText(NSString *text, CGFloat fs, UIColor *color, CGFloat lm) {
    NSString *t = text ?: @"";
    if (![t containsString:@"```"])
        return [[NSAttributedString alloc] initWithString:t attributes:AAttrs(fs, color, lm)];

    NSMutableAttributedString *out = [NSMutableAttributedString new];
    NSArray<NSString *> *lines = [t componentsSeparatedByString:@"\n"];
    BOOL inCode = NO, anyCode = NO;
    UIColor *codeBG = [ASurface() colorWithAlphaComponent:0.85];
    for (NSUInteger i = 0; i < lines.count; i++) {
        NSString *ln = lines[i];
        NSString *trim = [ln stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if ([trim hasPrefix:@"```"]) {
            if (!inCode) {
                inCode = YES; anyCode = YES;
                NSString *lang = [[trim substringFromIndex:3]
                    stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                NSString *head = lang.length
                    ? [NSString stringWithFormat:@"代码 · %@\n", lang]
                    : @"代码\n";
                [out appendAttributedString:[[NSAttributedString alloc] initWithString:head
                    attributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:MAX(9, fs - 5) weight:UIFontWeightSemibold],
                                  NSForegroundColorAttributeName: ASub() }]];
            } else {
                inCode = NO;
            }
            continue;
        }
        if (inCode) {
            NSString *body = [ln stringByAppendingString:@"\n"];
            [out appendAttributedString:[[NSAttributedString alloc] initWithString:body
                attributes:@{ NSFontAttributeName: ACodeFont(fs),
                              NSForegroundColorAttributeName: color,
                              NSParagraphStyleAttributeName: ACodePara(),
                              NSBackgroundColorAttributeName: codeBG }]];
        } else {
            NSString *body = [ln stringByAppendingString:i + 1 < lines.count ? @"\n" : @""];
            [out appendAttributedString:[[NSAttributedString alloc] initWithString:body
                attributes:AAttrs(fs, color, lm)]];
        }
    }
    if (inCode && anyCode) {   /* 流式中还没等到收尾的那三个反引号，补一行提示 */
        [out appendAttributedString:[[NSAttributedString alloc] initWithString:@"…\n"
            attributes:@{ NSFontAttributeName: ACodeFont(fs), NSForegroundColorAttributeName: ASub(),
                          NSParagraphStyleAttributeName: ACodePara(),
                          NSBackgroundColorAttributeName: codeBG }]];
    }
    return out;
}

static CGFloat ARichHeight(NSAttributedString *a, CGFloat width) {
    if (!a.length) return 0;
    CGRect r = [a boundingRectWithSize:CGSizeMake(MAX(30, width), CGFLOAT_MAX)
                               options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                               context:nil];
    return ceil(r.size.height);
}


#pragma mark - 工具参数 JSON 修补

/* 模型发来的 arguments 经常被流式切片切坏，或者字符串里带了真正的换行/引号。
   这里把它修成能解析的 JSON，而不是一有脏字就判“参数非法”。 */
static NSString *ARepairJSON(NSString *s) {
    if (!s.length) return @"{}";
    NSMutableString *out = [NSMutableString stringWithCapacity:s.length + 32];
    BOOL inStr = NO, esc = NO;
    NSMutableArray *stack = [NSMutableArray array];
    for (NSUInteger i = 0; i < s.length; i++) {
        unichar c = [s characterAtIndex:i];
        if (inStr) {
            if (esc) { [out appendFormat:@"%C", c]; esc = NO; continue; }
            if (c == '\\') { [out appendString:@"\\"]; esc = YES; continue; }
            if (c == '"') { [out appendString:@"\""]; inStr = NO; continue; }
            if (c == '\n') { [out appendString:@"\\n"]; continue; }
            if (c == '\r') { [out appendString:@"\\r"]; continue; }
            if (c == '\t') { [out appendString:@"\\t"]; continue; }
            if (c < 0x20) { [out appendFormat:@"\\u%04x", (unsigned)c]; continue; }
            [out appendFormat:@"%C", c];
            continue;
        }
        if (c == '"') { inStr = YES; [out appendString:@"\""]; continue; }
        if (c == '{') { [stack addObject:@"}"]; [out appendString:@"{"]; continue; }
        if (c == '[') { [stack addObject:@"]"]; [out appendString:@"["]; continue; }
        if (c == '}' || c == ']') {
            if (stack.count) [stack removeLastObject];
            [out appendFormat:@"%C", c];
            continue;
        }
        [out appendFormat:@"%C", c];
    }
    if (inStr) [out appendString:@"\""];
    NSUInteger guard = 0;
    while (stack.count && guard++ < 32) {
        [out appendString:[stack lastObject]];
        [stack removeLastObject];
    }
    /* 去掉 ,}  ,] 这种悬空逗号 */
    for (int k = 0; k < 4; k++) {
        [out replaceOccurrencesOfString:@",}" withString:@"}" options:0 range:NSMakeRange(0, out.length)];
        [out replaceOccurrencesOfString:@",]" withString:@"]" options:0 range:NSMakeRange(0, out.length)];
    }
    return out;
}

static id AParseArgs(NSString *jas, NSString **used) {
    if (!jas.length) { if (used) *used = @"{}"; return @{}; }
    NSData *d = [jas dataUsingEncoding:NSUTF8StringEncoding];
    id o = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
    if ([o isKindOfClass:[NSDictionary class]]) { if (used) *used = jas; return o; }
    NSString *fx = ARepairJSON(jas);
    o = [NSJSONSerialization JSONObjectWithData:[fx dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
    if ([o isKindOfClass:[NSDictionary class]]) { if (used) *used = fx; return o; }
    if (used) *used = @"{}";
    return nil;
}

#pragma mark - 气泡单元

@interface ABubbleCell : UITableViewCell
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *body;
@property (nonatomic, strong) UIView *reasonBox;
@property (nonatomic, strong) UILabel *reason;
@property (nonatomic, strong) UILabel *reasonHeader;
@property (nonatomic, strong) UILabel *meta;
@property (nonatomic, strong) UILabel *steps;
@property (nonatomic, strong) UIView *stepsBox;
@property (nonatomic, strong) UIView *fileBox;
@property (nonatomic, strong) UILabel *fileLbl;
@property (nonatomic, strong) UIImageView *fileIcon;
@property (nonatomic, strong) UIImageView *photo;
@property (nonatomic, strong) UIImageView *avatar;
@property (nonatomic, copy) void (^onAvatarLongPress)(void);
@property (nonatomic, copy) void (^onLongPress)(void);
@property (nonatomic, copy) void (^onReasonTap)(void);
@property (nonatomic, copy) void (^onStepsTap)(void);
@end

@implementation ABubbleCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _bubble = [UIView new];
        [self.contentView addSubview:_bubble];

        _body = [UILabel new];
        _body.numberOfLines = 0;
        _body.backgroundColor = [UIColor clearColor];
        [_bubble addSubview:_body];

        _reasonBox = [UIView new];
        _reasonBox.backgroundColor = [UIColor colorWithWhite:1 alpha:0.05];
        ARound(_reasonBox, 10);
        _reasonBox.hidden = YES;
        [_bubble addSubview:_reasonBox];

        _reason = [UILabel new];
        _reason.numberOfLines = 0;
        _reason.backgroundColor = [UIColor clearColor];
        [_reasonBox addSubview:_reason];

        _steps = [UILabel new];
        _steps.numberOfLines = 0;
        _steps.backgroundColor = [UIColor clearColor];
        _steps.hidden = YES;
        [_bubble addSubview:_steps];

        _stepsBox = [UIView new];
        _stepsBox.hidden = YES;
        _stepsBox.userInteractionEnabled = YES;
        UITapGestureRecognizer *stap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(stepsTapped)];
        [_stepsBox addGestureRecognizer:stap];
        [_bubble addSubview:_stepsBox];

        _fileBox = [UIView new];
        _fileBox.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
        ARound(_fileBox, 10);
        _fileBox.hidden = YES;
        [_bubble addSubview:_fileBox];

        _fileIcon = [UIImageView new];
        _fileIcon.image = [UIImage systemImageNamed:@"doc.text.fill"];
        _fileIcon.contentMode = UIViewContentModeScaleAspectFit;
        [_fileBox addSubview:_fileIcon];

        _fileLbl = [UILabel new];
        _fileLbl.numberOfLines = 1;
        _fileLbl.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
        [_fileBox addSubview:_fileLbl];

        _photo = [UIImageView new];
        _photo.contentMode = UIViewContentModeScaleAspectFill;
        _photo.clipsToBounds = YES;
        _photo.hidden = YES;
        [_bubble addSubview:_photo];

        _meta = [UILabel new];
        _meta.font = [UIFont systemFontOfSize:10];
        _meta.textColor = ASub();
        [self.contentView addSubview:_meta];

        _avatar = [UIImageView new];
        _avatar.contentMode = UIViewContentModeCenter;
        _avatar.backgroundColor = ASurfaceHigh();
        _avatar.tintColor = ASub();
        ARound(_avatar, 15);
        [self.contentView addSubview:_avatar];

        UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self
                                                                                        action:@selector(lp:)];
        [_bubble addGestureRecognizer:lp];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(rt:)];
        [_reasonBox addGestureRecognizer:tap];
    }
    return self;
}

- (void)avlp:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan && _onAvatarLongPress) _onAvatarLongPress();
}

- (void)lp:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan && _onLongPress) _onLongPress();
}

- (void)rt:(UITapGestureRecognizer *)g {
    if (_onReasonTap) _onReasonTap();
}

- (void)stepsTapped {
    if (self.onStepsTap) self.onStepsTap();
}


@end

#pragma mark - 圆角小胶囊

/* Agent 默认全开：没设过就算开 */
static BOOL AFlagOn(NSString *k) {
    id v = [[AStore shared] get:k];
    return v ? [v boolValue] : YES;
}

@interface AChip : UIView
@property (nonatomic, strong) UIImageView *icon;
@property (nonatomic, strong) UILabel *label;
@property (nonatomic, copy) void (^onTap)(void);
@property (nonatomic, copy) void (^onLongPress)(void);
@end

@implementation AChip

- (instancetype)initWithIcon:(NSString *)icon title:(NSString *)title {
    self = [super initWithFrame:CGRectMake(0, 0, 10, 34)];
    self.backgroundColor = ASurfaceHigh();
    ARound(self, 17);

    _icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:icon]];
    _icon.contentMode = UIViewContentModeScaleAspectFit;
    _icon.tintColor = ASub();
    _icon.userInteractionEnabled = NO;
    [self addSubview:_icon];

    _label = ALabel(CGRectZero, title, 12, UIFontWeightMedium, ASub());
    _label.userInteractionEnabled = NO;
    [self addSubview:_label];

    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped)]];
    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self
                                                                                     action:@selector(longPressed:)];
    lp.minimumPressDuration = 0.35;
    [self addGestureRecognizer:lp];
    return self;
}

- (void)tapped { if (_onTap) _onTap(); }

- (void)longPressed:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan && _onLongPress) _onLongPress();
}

- (CGFloat)fitWidth {
    CGSize s = [_label.text sizeWithAttributes:@{ NSFontAttributeName: _label.font }];
    return 10 + 15 + 6 + ceil(s.width) + 12;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat h = self.bounds.size.height;
    _icon.frame = CGRectMake(10, (h - 15) / 2, 15, 15);
    _label.frame = CGRectMake(31, 0, self.bounds.size.width - 39, h);
}

@end

#pragma mark - 聊天页

@interface AChatController () <UITableViewDelegate, UITableViewDataSource, UITextViewDelegate, UIDocumentPickerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate> {
    NSInteger _errRetry;     /* 工具轮接口报错后续跑次数 */
    NSInteger _nudge;        /* 模型想提前收尾时催它继续的次数 */
    NSString *_lastVis;      /* 本轮已显示过的模型文字 */
    NSString *_appendBase;   /* 新一轮开始前气泡里已有的文字 */
}
@property (nonatomic, strong) UIView *top;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UILabel *subLbl;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIView *quickRow;
@property (nonatomic, strong) AChip *thinkChip;
@property (nonatomic, strong) AChip *webChip;
@property (nonatomic, strong) AChip *agentChip;
@property (nonatomic, strong) UIView *bar;
@property (nonatomic, strong) UITextView *input;
@property (nonatomic, strong) UILabel *placeholder;
@property (nonatomic, strong) UIButton *sendBtn;
@property (nonatomic, strong) UIView *emptyView;
@property (nonatomic, strong) AChatClient *client;
@property (nonatomic, strong) NSMutableSet *expanded;
@property (nonatomic, assign) BOOL streaming;
@property (nonatomic, strong) NSTimer *tick;
@property (nonatomic, assign) CFTimeInterval t0;
@property (nonatomic, assign) CGFloat kbHeight;
@property (nonatomic, assign) CGFloat lastW;
@property (nonatomic, strong) NSMutableSet *collapsed;
@property (nonatomic, strong) NSMutableArray *pendingFetch;
@property (nonatomic, assign) NSInteger agentRound;
@property (nonatomic, copy) NSString *fetchPrompt;
@property (nonatomic, strong) UIButton *plusBtn;
@property (nonatomic, strong) UIView *attachBar;
@property (nonatomic, strong) UIImageView *attachImg;
@property (nonatomic, copy) NSString *pendingImage;
@property (nonatomic, copy) NSString *pendingFile;
@property (nonatomic, copy) NSString *pendingFileName;
@property (nonatomic, strong) UIView *menuRow;
@property (nonatomic, assign) BOOL menuOpen;
@property (nonatomic, strong) NSTimer *watch;
@property (nonatomic, assign) NSInteger stallRetries;
@property (nonatomic, assign) BOOL fallbackTried;
@property (nonatomic, strong) NSMutableArray *toolHistory;
@property (nonatomic, assign) NSInteger toolRounds;
@property (nonatomic, assign) BOOL keepAlive;
@property (nonatomic, copy) NSString *execNote;
@end

@implementation AChatController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ASurface();
    _expanded = [NSMutableSet set];
    _collapsed = [NSMutableSet set];
    _pendingFetch = [NSMutableArray array];
    _client = [AChatClient new];

    _top = [UIView new];
    _top.backgroundColor = ASurface();
    [self.view addSubview:_top];

    UIButton *menu = [UIButton buttonWithType:UIButtonTypeCustom];
    [menu setImage:[UIImage systemImageNamed:@"line.3.horizontal"] forState:UIControlStateNormal];
    menu.tintColor = AText();
    menu.tag = 101;
    [menu addTarget:self action:@selector(topLeftTapped) forControlEvents:UIControlEventTouchUpInside];
    [_top addSubview:menu];

    UIButton *hist = [UIButton buttonWithType:UIButtonTypeCustom];
    [hist setImage:[UIImage systemImageNamed:@"clock.arrow.circlepath"] forState:UIControlStateNormal];
    hist.tintColor = AText();
    hist.tag = 103;
    [hist addTarget:self action:@selector(openDrawer) forControlEvents:UIControlEventTouchUpInside];
    [_top addSubview:hist];

    _titleLbl = ALabel(CGRectZero, @"OVO AI", 17, UIFontWeightSemibold, AText());
    [_top addSubview:_titleLbl];

    _subLbl = ALabel(CGRectZero, @"", 11, UIFontWeightRegular, ASub());
    [_top addSubview:_subLbl];

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.delegate = self;
    _table.dataSource = self;
    _table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    _table.contentInset = UIEdgeInsetsMake(8, 0, 12, 0);
    [self.view addSubview:_table];

    _quickRow = [UIView new];
    [self.view addSubview:_quickRow];

    __weak AChatController *wchip = self;
    _thinkChip = [[AChip alloc] initWithIcon:@"brain.head.profile" title:@"深度思考"];
    _thinkChip.onTap = ^{ [wchip thinkTapped]; };
    _thinkChip.onLongPress = ^{ [wchip thinkLong]; };
    [_quickRow addSubview:_thinkChip];

    _webChip = [[AChip alloc] initWithIcon:@"globe" title:@"联网搜索"];
    _webChip.onTap = ^{ [wchip webTapped]; };
    [_quickRow addSubview:_webChip];

    _agentChip = [[AChip alloc] initWithIcon:@"wand.and.stars" title:@"Agent"];
    _agentChip.onTap = ^{ [wchip agentTapped]; };
    _agentChip.onLongPress = ^{ [wchip agentLong]; };
    [_quickRow addSubview:_agentChip];

    _plusBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_plusBtn setImage:[UIImage systemImageNamed:@"plus"] forState:UIControlStateNormal];
    _plusBtn.tintColor = AText();
    _plusBtn.backgroundColor = ASurfaceHigh();
    ARound(_plusBtn, 17);
    [_plusBtn addTarget:self action:@selector(plusTapped) forControlEvents:UIControlEventTouchUpInside];
    [_bar addSubview:_plusBtn];

    _attachBar = [UIView new];
    _attachBar.hidden = YES;
    [self.view addSubview:_attachBar];

    _attachImg = [UIImageView new];
    _attachImg.contentMode = UIViewContentModeScaleAspectFill;
    _attachImg.clipsToBounds = YES;
    ARound(_attachImg, 12);
    [_attachBar addSubview:_attachImg];

    UIButton *rm = [UIButton buttonWithType:UIButtonTypeCustom];
    [rm setImage:[UIImage systemImageNamed:@"xmark.circle.fill"] forState:UIControlStateNormal];
    rm.tintColor = ASub();
    rm.backgroundColor = ASurfaceHigh();
    rm.tag = 501;
    ARound(rm, 11);
    [rm addTarget:self action:@selector(clearAttach) forControlEvents:UIControlEventTouchUpInside];
    [_attachBar addSubview:rm];

    UILabel *tip = ALabel(CGRectZero, @"可以再打几个字一起发", 11, UIFontWeightRegular, ASub());
    tip.tag = 502;
    [_attachBar addSubview:tip];

    _menuRow = [UIView new];
    _menuRow.hidden = YES;
    [self.view addSubview:_menuRow];
    NSArray *mtitles = @[ @"图片", @"文件" ];
    NSArray *micons = @[ @"photo", @"doc" ];
    for (NSInteger i = 0; i < 2; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        [b setTitle:mtitles[i] forState:UIControlStateNormal];
        [b setImage:[UIImage systemImageNamed:micons[i]] forState:UIControlStateNormal];
        b.tintColor = AText();
        b.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        b.backgroundColor = ASurfaceHigh();
        b.tag = 601 + i;
        b.contentEdgeInsets = UIEdgeInsetsMake(6, 14, 6, 16);
        b.imageEdgeInsets = UIEdgeInsetsMake(0, -4, 0, 4);
        ARound(b, 17);
        [b addTarget:self action:@selector(menuTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_menuRow addSubview:b];
    }

    _bar = [UIView new];
    _bar.backgroundColor = ASurfaceHigh();
    ARound(_bar, 22);
    [self.view addSubview:_bar];
    [_bar addSubview:_plusBtn];

    _input = [UITextView new];
    _input.backgroundColor = [UIColor clearColor];
    _input.textColor = AText();
    _input.tintColor = APrimary();
    _input.delegate = self;
    _input.textContainerInset = UIEdgeInsetsMake(9, 4, 9, 4);
    _input.font = [UIFont systemFontOfSize:15];
    _input.scrollEnabled = NO;
    [_bar addSubview:_input];

    _placeholder = ALabel(CGRectZero, @"发消息给 OVO AI…", 14, UIFontWeightRegular,
                          [ASub() colorWithAlphaComponent:0.8]);
    [_bar addSubview:_placeholder];

    _sendBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_sendBtn setImage:[UIImage systemImageNamed:@"arrow.up"] forState:UIControlStateNormal];
    _sendBtn.tintColor = AOnPrimary();
    _sendBtn.backgroundColor = APrimary();
    ARound(_sendBtn, 19);
    [_sendBtn addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    [_bar addSubview:_sendBtn];

    _emptyView = [self buildEmpty];
    [_table addSubview:_emptyView];

    [self refreshChips];
    [self refreshTitle];
    [self refreshBackdrop];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKb)];
    tap.cancelsTouchesInView = NO;
    [_table addGestureRecognizer:tap];

    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(kbChange:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [nc addObserver:self selector:@selector(kbChange:) name:UIKeyboardWillShowNotification object:nil];
    [nc addObserver:self selector:@selector(kbHide:) name:UIKeyboardWillHideNotification object:nil];
}

- (UIView *)buildEmpty {
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 160)];
    UIImage *aiFace = [UIImage imageNamed:@"ai-avatar"];
    UIImageView *ic = [[UIImageView alloc] initWithImage:aiFace ?: [UIImage systemImageNamed:@"sparkles"]];
    ic.tintColor = [APrimary() colorWithAlphaComponent:0.7];
    ic.contentMode = aiFace ? UIViewContentModeScaleAspectFit : UIViewContentModeScaleAspectFit;
    ic.frame = CGRectMake(0, 0, 44, 44);
    ic.center = CGPointMake(150, 34);
    [v addSubview:ic];
    NSString *nm = [[AStore shared] str:@"persona.name"];
    UILabel *a = ALabel(CGRectMake(0, 66, 300, 26), nm.length ? nm : @"OVO AI", 20, UIFontWeightBold, AText());
    a.textAlignment = NSTextAlignmentCenter;
    a.tag = 301;
    [v addSubview:a];
    UILabel *b = ALabel(CGRectMake(0, 96, 300, 40), @"先点左上角进设置填好接口，再在这里随便聊两句", 12,
                        UIFontWeightRegular, ASub());
    b.numberOfLines = 0;
    b.textAlignment = NSTextAlignmentCenter;
    [v addSubview:b];
    return v;
}

#pragma mark 布局

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIEdgeInsets safe = UIEdgeInsetsZero;
    if (@available(iOS 11.0, *)) safe = self.view.safeAreaInsets;

    CGFloat topH = safe.top + 52;
    _top.frame = CGRectMake(0, 0, w, topH);
    UIButton *menu = [_top viewWithTag:101];
    menu.frame = CGRectMake(8, safe.top + 7, 38, 38);
    if (self.embedded) {
        [menu setImage:[UIImage systemImageNamed:@"chevron.backward"] forState:UIControlStateNormal];
        menu.imageEdgeInsets = UIEdgeInsetsMake(0, -6, 0, 6);
    }
    UIButton *hist = [_top viewWithTag:103];
    hist.frame = CGRectMake(w - 46, safe.top + 7, 38, 38);
    _titleLbl.frame = CGRectMake(52, safe.top + 8, w - 120, 22);
    _subLbl.frame = CGRectMake(52, safe.top + 29, w - 120, 14);

    CGFloat emptyW = _emptyView.bounds.size.width;
    _emptyView.frame = CGRectMake((w - emptyW) / 2, topH + 30, emptyW, _emptyView.bounds.size.height);

    CGFloat textW = w - 24 - 58 - 40;
    CGFloat textH = 40;
    if (textW > 20) {
        CGSize fit = [_input sizeThatFits:CGSizeMake(textW, CGFLOAT_MAX)];
        textH = MIN(116, MAX(40, ceil(fit.height)));
    }
    CGFloat barH = textH + 8;
    CGFloat bottomInset = _kbHeight > 0 ? _kbHeight : safe.bottom;
    CGFloat barBottom = h - bottomInset - 8;
    _bar.frame = CGRectMake(12, barBottom - barH, w - 24, barH);
    _plusBtn.frame = CGRectMake(6, (barH - 30) / 2, 30, 30);
    _input.frame = CGRectMake(42, 4, textW, textH);
    _placeholder.frame = CGRectMake(48, (barH - 20) / 2, w - 130, 20);
    _sendBtn.frame = CGRectMake(w - 24 - 44, (barH - 38) / 2, 38, 38);
    _input.scrollEnabled = textH >= 116;

    CGFloat quickH = 34;
    _quickRow.frame = CGRectMake(12, _bar.frame.origin.y - 6 - quickH, w - 24, quickH);
    _quickRow.hidden = _menuOpen;
    _menuRow.hidden = !_menuOpen;
    _menuRow.frame = _quickRow.frame;
    UIButton *mi0 = [_menuRow viewWithTag:601];
    UIButton *mi1 = [_menuRow viewWithTag:602];
    CGRect f0 = mi0.frame, f1 = mi1.frame;
    f0.origin = CGPointMake(0, 0); f0.size = CGSizeMake(92, quickH);
    f1.origin = CGPointMake(100, 0); f1.size = CGSizeMake(92, quickH);
    mi0.frame = f0; mi1.frame = f1;
    CGFloat attachH = 62;
    if (!_attachBar.hidden) {
        _attachBar.frame = CGRectMake(12, _quickRow.frame.origin.y - 6 - attachH, w - 24, attachH);
        _attachImg.frame = CGRectMake(0, 0, attachH, attachH);
        [_attachBar viewWithTag:501].frame = CGRectMake(attachH - 18, -3, 22, 22);
        UIView *tipV = [_attachBar viewWithTag:502];
        tipV.frame = CGRectMake(attachH + 8, 20, w - 24 - attachH - 16, 16);
    }
    CGFloat rowW = w - 24;
    CGFloat w1 = [_thinkChip fitWidth];
    CGFloat w2 = [_webChip fitWidth];
    CGFloat w3 = [_agentChip fitWidth];
    CGFloat gap = 8;
    if (w1 + w2 + w3 + gap * 2 > rowW) w3 = MAX(64, rowW - w1 - w2 - gap * 2);
    if (w1 + w2 + w3 + gap * 2 > rowW) w2 = MAX(64, rowW - w1 - w3 - gap * 2);
    if (w1 + w2 + w3 + gap * 2 > rowW) w1 = MAX(72, rowW - w2 - w3 - gap * 2);
    _thinkChip.frame = CGRectMake(0, 0, w1, quickH);
    _webChip.frame = CGRectMake(w1 + gap, 0, w2, quickH);
    _agentChip.frame = CGRectMake(w1 + w2 + gap * 2, 0, w3, quickH);

    CGFloat listBottom = _attachBar.hidden ? _quickRow.frame.origin.y : _attachBar.frame.origin.y;
    _table.frame = CGRectMake(0, topH, w, listBottom - topH);
    _table.contentInset = UIEdgeInsetsMake(8, 0, 10, 0);
    [self refreshEmpty];
    if (fabs(_table.bounds.size.width - _lastW) > 1) {
        _lastW = _table.bounds.size.width;
        dispatch_async(dispatch_get_main_queue(), ^{ [self.table reloadData]; });
    }
}

- (void)refreshBackdrop {
    if (![[AStore shared] flag:@"ui.grid"]) {
        self.view.backgroundColor = ASurface();
        return;
    }
    static UIImage *dot = nil;
    if (!dot) {
        UIGraphicsImageRenderer *rd = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(22, 22)];
        dot = [rd imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            [ASurface() setFill];
            UIRectFill(CGRectMake(0, 0, 22, 22));
            [[UIColor colorWithWhite:1 alpha:0.055] setFill];
            [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(9.6, 9.6, 2.8, 2.8)] fill];
        }];
    }
    self.view.backgroundColor = [UIColor colorWithPatternImage:dot];
}

- (void)refreshEmpty {
    BOOL has = _conv.msgs.count > 0;
    _emptyView.hidden = has;
    _emptyView.center = CGPointMake(_table.bounds.size.width / 2, MIN(220, _table.bounds.size.height / 2 - 40));
}

#pragma mark 数据

- (NSString *)draftKey:(AConv *)c {
    return [NSString stringWithFormat:@"draft.%@", c.cid ?: @""];
}

- (void)loadConv:(AConv *)conv {
    if (_client.busy) { [_client cancel]; _streaming = NO; [self setSendIcon]; }
    if (_tick) { [_tick invalidate]; _tick = nil; }
    _conv = conv;
    [AStore shared].lastCID = conv.cid;
    [[AStore shared] save];
    [_expanded removeAllObjects];
    [_table reloadData];
    [self refreshTitle];
    [self refreshEmpty];
    NSString *cp = [[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject]
                    stringByAppendingPathComponent:@"crash.log"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:cp]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            AToast(@"上次异常已记录 · 说「看崩溃日志」我读给你");
        });
    }
    if ([[AStore shared] flag:@"behavior.draft"]) {
        _input.text = [[AStore shared] str:[self draftKey:conv]] ?: @"";
    } else {
        _input.text = @"";
    }
    _placeholder.hidden = _input.text.length > 0;
    [self.view setNeedsLayout];
    [self scrollBottom:NO];
}

- (void)refreshAIName {
    UILabel *l = (UILabel *)[self.view viewWithTag:301];
    NSString *nm = [[AStore shared] str:@"persona.name"];
    if ([l isKindOfClass:[UILabel class]]) l.text = nm.length ? nm : @"OVO AI";
}

- (void)refreshTitle {
    NSString *t = _conv.title.length ? _conv.title : @"新对话";
    _titleLbl.text = t;
    NSString *model = [[AStore shared] str:@"api.model"];
    _subLbl.text = model.length ? model : @"未选模型 · 去设置拉列表";
}

- (void)refreshChips {
    AStore *st = [AStore shared];
    BOOL th = [st flag:@"think.on"];
    NSString *mode = [st str:@"think.mode"];
    _thinkChip.label.text = th ? [NSString stringWithFormat:@"深度思考 · %@", mode] : @"深度思考";
    _thinkChip.backgroundColor = th ? [APrimary() colorWithAlphaComponent:0.18] : ASurfaceHigh();
    _thinkChip.icon.tintColor = th ? APrimary() : ASub();
    _thinkChip.label.textColor = th ? APrimary() : ASub();
    [_thinkChip setNeedsLayout];

    BOOL web = [st flag:@"web.on"];
    _webChip.backgroundColor = web ? [APrimary() colorWithAlphaComponent:0.18] : ASurfaceHigh();
    _webChip.icon.tintColor = web ? APrimary() : ASub();
    _webChip.label.textColor = web ? APrimary() : ASub();
    [_webChip setNeedsLayout];

    BOOL ag = AFlagOn(@"agent.on");
    id scopeRaw = [st get:@"agent.scope"];
    NSInteger scope = scopeRaw ? [scopeRaw integerValue] : 2;
    _agentChip.label.text = ag ? (scope == 0 ? @"Agent · 应用内" : (scope == 1 ? @"Agent · 手机" : @"Agent · 全部")) : @"Agent";
    _agentChip.backgroundColor = ag ? [APrimary() colorWithAlphaComponent:0.18] : ASurfaceHigh();
    _agentChip.icon.tintColor = ag ? APrimary() : ASub();
    _agentChip.label.textColor = ag ? APrimary() : ASub();
    [_agentChip setNeedsLayout];
    [self.view setNeedsLayout];
}

#pragma mark 输入

- (void)textViewDidChange:(UITextView *)tv {
    _placeholder.hidden = tv.text.length > 0;
    if ([[AStore shared] flag:@"behavior.draft"] && _conv) {
        NSString *k = [self draftKey:_conv];
        if (tv.text.length) [[AStore shared] set:tv.text for:k];
        else [[AStore shared] set:nil for:k];
    }
    CGSize sz = [tv sizeThatFits:CGSizeMake(tv.bounds.size.width, CGFLOAT_MAX)];
    CGFloat h = MIN(116, MAX(40, sz.height));
    if (fabs(h - tv.bounds.size.height) > 1) {
        tv.scrollEnabled = sz.height > 116;
        [self.view setNeedsLayout];
        [UIView animateWithDuration:0.12 animations:^{ [self.view layoutIfNeeded]; }];
    }
}

- (BOOL)textView:(UITextView *)tv shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text {
    if ([text isEqualToString:@"\n"] && [[AStore shared] flag:@"behavior.enterSend"]) {
        [self sendTapped];
        return NO;
    }
    return YES;
}

- (void)dismissKb { [self.view endEditing:YES]; }

- (void)kbChange:(NSNotification *)n {
    CGRect r = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect inView = [self.view.window convertRect:r toView:self.view];
    CGFloat h = self.view.bounds.size.height;
    CGFloat kb = MAX(0, h - inView.origin.y);
    if (kb < 30) kb = 0;
    if (fabs(kb - _kbHeight) < 0.5) return;
    _kbHeight = kb;
    NSTimeInterval dur = [n.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    if (dur <= 0 || dur > 0.6) dur = 0.25;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:dur delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        [self.view layoutIfNeeded];
    } completion:^(BOOL f) {
        if (self.kbHeight > 0) [self scrollBottom:NO];
    }];
}

- (void)kbHide:(NSNotification *)n {
    if (_kbHeight == 0) return;
    _kbHeight = 0;
    NSTimeInterval dur = [n.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    if (dur <= 0 || dur > 0.6) dur = 0.25;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:dur animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)sendTapped {
    if (_client.busy) {
        [_client cancel];
        _streaming = NO;
        [UIApplication sharedApplication].idleTimerDisabled = NO;
        [self setSendIcon];
        AToast(@"已中止");
        return;
    }
    NSString *text = [_input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length && !_pendingImage.length && !_pendingFile.length) return;
    if (![[AStore shared] str:@"api.model"].length) {
        AToast(@"先去设置里选一个模型");
        return;
    }
    if (!_conv) [self loadConv:[[AStore shared] createConv]];

    AStore *st = [AStore shared];
    ATap();
    if ([st flag:@"behavior.keepScreen"]) [UIApplication sharedApplication].idleTimerDisabled = YES;
    if ([self draftKey:_conv]) [st set:nil for:[self draftKey:_conv]];
    AMsg *um = [AMsg new];
    um.role = @"user"; um.text = text; um.stamp = [[NSDate date] timeIntervalSince1970];
    if (_pendingImage.length) {
        um.imagePath = _pendingImage;
        _pendingImage = nil;
    }
    if (_pendingFile.length) {
        um.filePath = _pendingFile;
        um.fileName = _pendingFileName;
        _pendingFile = nil;
        _pendingFileName = nil;
    }
    if (um.imagePath.length || um.filePath.length) {
        _attachImg.image = nil;
        _attachBar.hidden = YES;
        [self.view setNeedsLayout];
    }
    [_conv.msgs addObject:um];

    if (([_conv.title isEqualToString:@"新对话"] || !_conv.title.length) && [st flag:@"behavior.autoTitle"]) {
        NSString *t = text.length > 16 ? [[text substringToIndex:16] stringByAppendingString:@"…"]
                                       : (text.length ? text : (um.imagePath.length ? @"图片" : @"文件"));
        _conv.title = t;
        [self refreshTitle];
    }

    AMsg *am = [AMsg new];
    am.role = @"assistant"; am.text = @""; am.reasoning = @""; am.stamp = um.stamp;
    am.thinks = [st flag:@"think.on"];
    BOOL agentOn = AFlagOn(@"agent.on");
    if (agentOn) {
        am.steps = [NSMutableArray arrayWithObject:@"正在思考…"];
        [AAgent shared].host = self;
        [AAgent shared].reset;
        _agentRound = 0;
        _fetchPrompt = nil;
        _execNote = nil;
        _toolRounds = 0;
        _toolHistory = [NSMutableArray array];
        [_pendingFetch removeAllObjects];
        __weak AChatController *wself = self;
        [AAgent shared].log = ^(NSString *line) { [wself pushStep:line]; };
        [AAgent shared].onFetchResult = ^(NSString *url, NSInteger code, NSString *body) {
            AChatController *s2 = wself;
            if (!s2) return;
            dispatch_async(dispatch_get_main_queue(), ^{ [s2 appendFetch:url code:code body:body]; });
        };
    }
    [_conv.msgs addObject:am];

    _input.text = @"";
    _placeholder.hidden = NO;
    [self.view setNeedsLayout];
    [st save];
    [_table reloadData];
    [self refreshEmpty];
    [self scrollBottom:YES];
    [self setSendIcon];
    _streaming = YES;
    _stallRetries = 0;
    _fallbackTried = NO;
    _errRetry = 0;
    _nudge = 0;
    _t0 = CACurrentMediaTime();

    NSArray *history = [_conv.msgs copy];
    BOOL useWeb = [st flag:@"web.on"];
    if (useWeb) {
        AToast(@"正在联网搜索…");
        __weak AChatController *ws = self;
        [AWebSearch search:text done:^(NSArray<NSDictionary *> *items) {
            if (!items.count) AToast(@"联网没搜到结果，这次按没联网回答");
            [ws fire:history web:items attempt:0];
        }];
    } else {
        [self fire:history web:nil attempt:0];
    }
}

- (void)watchFire:(NSTimer *)t {
    if (!_client.busy) { [t invalidate]; if (_watch == t) _watch = nil; return; }
    if ([_client idleSeconds] < 25) return;
    [_client cancel];
    [t invalidate]; _watch = nil;
    if (_stallRetries < 1) {
        _stallRetries++;
        AMsg *target = _conv.msgs.lastObject;
        if (target.steps.count) [target.steps addObject:@"·|25 秒没有任何数据回来，重连一次"];
        AToast(@"网络卡住了，重连一次");
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            self.streaming = YES;
            [self fire:[self.conv.msgs copy] web:nil attempt:0];
        });
    } else {
        AToast(@"25 秒没有数据，先停下（可以点发送再来一次）");
        _streaming = NO;
        [self setSendIcon];
        AMsg *target = _conv.msgs.lastObject;
        if (!target.text.length) target.text = @"（网络一直没有数据回来，先停了。检查一下网络或接口地址再发一次）";
        [_table reloadData];
    }
}

- (void)setSendIcon {
    NSString *ic = _client.busy ? @"stop.fill" : @"arrow.up";
    [_sendBtn setImage:[UIImage systemImageNamed:ic] forState:UIControlStateNormal];
    _sendBtn.backgroundColor = _client.busy ? ASurfaceTop() : APrimary();
    _sendBtn.tintColor = _client.busy ? AText() : AOnPrimary();
}

- (void)fire:(NSArray *)history web:(NSArray *)web attempt:(NSInteger)att {
    AStore *st = [AStore shared];
    _lastVis = nil;
    NSMutableArray *msgs = [NSMutableArray array];

    AMsg *sys = [AMsg new];
    sys.role = @"system";
    sys.text = [self systemPromptWithWeb:web];
    if (_fetchPrompt.length) sys.text = [sys.text stringByAppendingString:_fetchPrompt];
    if (_execNote.length) sys.text = [sys.text stringByAppendingString:_execNote];
    [msgs addObject:sys];
    BOOL skipTailAssistant = (AFlagOn(@"agent.on") && _toolHistory.count > 0);
    for (AMsg *m in history) {
        if (m.failed) continue;
        if (skipTailAssistant && m == _conv.msgs.lastObject) continue;
        /* 只发图片/文件、没打字的消息也必须进请求，否则图片等于没发 */
        if (m.role.length && (m.text.length || m.imagePath.length || m.filePath.length)) [msgs addObject:m];
    }

    __weak AChatController *ws = self;
    AMsg *target = _conv.msgs.lastObject;
    BOOL agentOn = AFlagOn(@"agent.on");
    if (agentOn && !_keepAlive) { _keepAlive = YES; [[AKeepAlive shared] begin:@"agent"]; }
    NSArray *tools = (agentOn && [st flag:@"agent.tools"]) ? [AAgent toolSchemas] : nil;
    NSArray *tail = agentOn ? [_toolHistory copy] : nil;
    [_client sendMessages:msgs tools:tools rawTail:tail onDelta:^(NSString *content, NSString *reason) {
        AChatController *ss = ws;
        if (!ss || ss.conv.msgs.lastObject != target) return;
        if (agentOn) {
            [[AAgent shared] scan:content];
            NSString *vis = [AAgent visibleText:content];
            if (vis.length) {
                if (!_lastVis.length) _appendBase = target.text ?: @"";
                BOOL grows = (_lastVis.length == 0) || [vis hasPrefix:_lastVis];
                if (grows) {
                    target.text = _appendBase.length ? [NSString stringWithFormat:@"%@\n\n%@", _appendBase, vis] : vis;
                } else {
                    /* 个别网关只发增量：直接往后接，绝不清空 */
                    _appendBase = target.text ?: @"";
                    target.text = [(_appendBase ?: @"") stringByAppendingString:vis];
                }
                _lastVis = vis;
            }
        } else {
            target.text = content;
        }
        if (target.thinks) target.reasoning = reason;
        if (!ss.tick) {
            ss.tick = [NSTimer scheduledTimerWithTimeInterval:0.1 target:ss selector:@selector(tickFire:)
                                                     userInfo:nil repeats:YES];
        }
        if (!ss.watch) {
            ss.watch = [NSTimer scheduledTimerWithTimeInterval:3.0 target:ss selector:@selector(watchFire:)
                                                       userInfo:nil repeats:YES];
        }
    } onTools:^(NSArray *calls, NSString *preamble) {
        AChatController *ss = ws;
        if (!ss) return;
        [ss.tick invalidate]; ss.tick = nil;
        ss.streaming = NO;
        [ss setSendIcon];
        if (preamble.length) target.text = [AAgent visibleText:preamble];
        [target.steps addObject:[NSString stringWithFormat:@"·|第 %ld 轮：模型给了 %lu 个动作",
                                 (long)(ss.toolRounds + 1), (unsigned long)calls.count]];
        if (target.steps.count == 1 && [target.steps.firstObject isEqualToString:@"正在思考…"])
            [target.steps replaceObjectAtIndex:0 withObject:@"准备动手"];

        NSMutableArray *raw = [NSMutableArray array];
        NSMutableArray *lines = [NSMutableArray array];
        NSMutableArray *parsed = [NSMutableArray array];
        for (NSDictionary *c in calls) {
            NSString *cid = c[@"id"];
            NSString *nm = c[@"name"] ?: @"phone_action";
            NSString *jas = c[@"arguments"] ?: @"{}";
            NSString *usedJas = nil;
            id args = AParseArgs(jas, &usedJas);
            NSString *act = [args isKindOfClass:[NSDictionary class]] ? args[@"action"] : nil;
            NSString *arg = [args isKindOfClass:[NSDictionary class]] ? args[@"arg"] : nil;
            if (![arg isKindOfClass:[NSString class]]) arg = @"";
            if ([args isKindOfClass:[NSDictionary class]]) {
                NSString *u = [args[@"url"] isKindOfClass:[NSString class]] ? args[@"url"] : nil;
                NSString *m = [args[@"method"] isKindOfClass:[NSString class]] ? args[@"method"] : nil;
                NSString *bd = [args[@"body"] isKindOfClass:[NSString class]] ? args[@"body"] : nil;
                NSString *hd = [args[@"headers"] isKindOfClass:[NSString class]] ? args[@"headers"] : nil;
                NSString *sc = [args[@"script"] isKindOfClass:[NSString class]] ? args[@"script"] : nil;
                if (([act isEqualToString:@"js"] || [act isEqualToString:@"script"]) && sc.length) arg = sc;
                if (!arg.length && u.length) {
                    if ([act isEqualToString:@"req"] || [act isEqualToString:@"request"]) {
                        arg = [NSString stringWithFormat:@"%@|%@|%@|%@",
                               m.length ? m.uppercaseString : @"GET", u, bd ?: @"", hd ?: @""];
                    } else {
                        arg = u;
                    }
                } else if (([act isEqualToString:@"req"] || [act isEqualToString:@"request"]) &&
                           arg.length && (bd.length || hd.length)) {
                    arg = [NSString stringWithFormat:@"%@|%@", arg, @""];
                }
            }
            [raw addObject:@{ @"id": cid ?: nm, @"type": @"function",
                              @"function": @{ @"name": nm, @"arguments": usedJas ?: @"{}" } }];
            BOOL badArgs = (![args isKindOfClass:[NSDictionary class]] && jas.length > 2);
            if (badArgs && jas.length > 2) {
                [target.steps addObject:@"·|参数 JSON 被切坏了，已尝试修补；这次没修好"];
            }
            if (badArgs) {
                [parsed addObject:@{ @"act": @"", @"arg": @"" }];
            } else {
                [parsed addObject:@{ @"act": act ?: nm, @"arg": arg }];
            }
        }

        __block NSUInteger idx = 0;
        __block void (^nextCall)(void);
        __weak AChatController *wss = ss;
        nextCall = ^{
            AChatController *s3 = wss;
            if (!s3) return;
            if (idx >= parsed.count) {
                if (raw.count) {
                    NSMutableArray *asst = [NSMutableArray arrayWithObject:
                        @{ @"role": @"assistant",
                           /* 有些网关不接受空 content + tool_calls，给个占位文字 */
                           @"content": target.text.length ? target.text : @"（继续执行）",
                           @"tool_calls": raw }];
                    for (NSUInteger i = 0; i < raw.count; i++) {
                        [asst addObject:@{ @"role": @"tool",
                                           @"tool_call_id": raw[i][@"id"],
                                           @"content": i < lines.count ? lines[i] : @"已执行" }];
                    }
                    [s3.toolHistory addObjectsFromArray:asst];
                }
                /* 双保险：真实结果同时以文字形式放进系统提示。
                   有些网关会丢掉或忽略 tool 消息，只靠 tool_calls 回灌等于没交给模型。 */
                NSMutableString *res = [NSMutableString string];
                [res appendString:@"\n【你刚才发起的动作，客户端已经真的执行完了。下面是真实结果，"
                                 @"不要说没收到、不要重复问】\n"];
                for (NSUInteger i = 0; i < lines.count; i++) {
                    [res appendFormat:@"%lu) %@\n", (unsigned long)(i + 1), ASaneText(lines[i], 900)];
                }
                [res appendString:@"照这些结果继续做：没做完就接着调 phone_action，做完了再汇报。\n"];
                s3.execNote = res;
                s3.toolRounds++;
                if (s3.toolRounds <= 60) {
                    s3.streaming = YES;
                    [s3 fire:history web:web attempt:0];
                } else {
                    [target.steps addObject:@"·|连续执行了 60 轮，先停一下（再发一句「继续」就接着做）"];
                    target.tokens = [AEstimateTokens(target.text) integerValue];
                    [s3.table reloadData];
                    [s3 scrollBottom:YES];
                    [[AStore shared] save];
                }
                return;
            }
            NSDictionary *d = parsed[idx];
            if (![d[@"act"] length]) {
                [lines addObject:@"[这一步失败] 你给的 arguments 不是合法 JSON，这个动作没有执行。"
                                   @"改法：要写的内容整段放进字符串里，字符串内部不要留裸换行，"
                                   @"换行要写成反斜杠加 n，双引号要加反斜杠转义；整个 arguments 必须能被 JSON 解析。"
                                   @"改好后立刻重新调用同一个动作，别停。"];
                [target.steps addObject:@"fail|参数不是合法 JSON，已把错误交回模型"];
                [s3.table reloadData];
                idx++;
                nextCall();
                return;
            }
            NSUInteger base = target.steps.count;
            [[AAgent shared] callAction:d[@"act"] arg:d[@"arg"] done:^(NSString *res) {
                NSString *rr = res.length ? res : @"（无返回）";
                BOOL ok = AResultOK(rr);
                for (NSUInteger i = base; i < target.steps.count; i++) {
                    NSString *ln = target.steps[i];
                    if ([ln hasPrefix:@"ok|"] || [ln hasPrefix:@"fail|"]) continue;
                    target.steps[i] = [NSString stringWithFormat:@"%@|%@", ok ? @"ok" : @"fail", ln];
                }
                if (target.steps.count == base) {
                    NSString *first = [[rr componentsSeparatedByString:@"\n"] firstObject];
                    if (first.length > 46) first = [[first substringToIndex:46] stringByAppendingString:@"…"];
                    [target.steps addObject:[NSString stringWithFormat:@"%@|%@", ok ? @"ok" : @"fail",
                                             first.length ? first : @"已执行"]];
                }
                [lines addObject:ok ? rr : [NSString stringWithFormat:@"[这一步失败] %@", rr]];
                if (!target.stepLogs) target.stepLogs = [NSMutableArray array];
                NSString *shownArg = ASaneText(d[@"arg"] ?: @"", 900);
                [target.stepLogs addObject:[NSString stringWithFormat:@"%@ %@\n结果：%@",
                                            ok ? @"✓" : @"✕", d[@"act"] ?: @"", shownArg.length ? shownArg : @"（无参数）"]];
                if (target.stepLogs.count) {
                    NSUInteger last = target.stepLogs.count - 1;
                    target.stepLogs[last] = [NSString stringWithFormat:@"%@\n%@",
                                             target.stepLogs[last], ASaneText(rr, 900)];
                }
                [s3.table reloadData];
                idx++;
                nextCall();
            }];
        };
        nextCall();
    } onDone:^(NSString *err) {
        AChatController *ss = ws;
        if (!ss) return;
        [ss.tick invalidate]; ss.tick = nil;
        ss.streaming = NO;
        [ss setSendIcon];
        if (ss.keepAlive) { ss.keepAlive = NO; [[AKeepAlive shared] end]; }
        if (err.length) {
            NSString *low = err.lowercaseString;
            BOOL toolReject = ([low containsString:@"tool"] || [low containsString:@"function"] ||
                               [low containsString:@"unsupported"]);
            if (agentOn && tools.count && toolReject) {
                [st set:@NO for:@"agent.tools"];
                [st save];
                AToast(@"这个接口不支持工具调用，改走两段式决策");
                [ss fire:history web:web attempt:att];
                return;
            }
            BOOL visionIssue = ([low containsString:@"image"] || [low containsString:@"vision"] ||
                                [low containsString:@"content"] || [low containsString:@"multimodal"]);
            BOOL hasImage = NO;
            for (AMsg *mm in history) if (mm.imagePath.length) { hasImage = YES; break; }
            if (visionIssue && hasImage && ![[st str:@"api.vision"] isEqualToString:@"off"]) {
                [st set:@"off" for:@"api.vision"];
                [st save];
                AToast(@"这个模型看不了图，已自动改成文字+文件处理");
                [target.steps addObject:@"·|模型不支持看图，改成把图存到手机再处理"];
                [ss fire:history web:web attempt:att];
                return;
            }
            if (agentOn && ss->_errRetry < 2) {
                ss->_errRetry++;
                NSString *why = [err componentsSeparatedByString:@"\n"].firstObject;
                [target.steps addObject:[NSString stringWithFormat:@"·|接口报错，第 %ld 次自动续跑：%@",
                                         (long)ss->_errRetry, why.length > 60 ? [why substringToIndex:60] : why]];
                [ss.table reloadData];
                AToast(@"接口报错，自动续跑");
                double back = ss->_errRetry == 1 ? 1.0 : 3.0;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(back * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{ [ss fire:history web:web attempt:0]; });
                return;
            }
            if (ss.toolHistory.count && !ss.fallbackTried) {
                ss.fallbackTried = YES;
                ss.toolHistory = [NSMutableArray array];
                [target.steps addObject:@"·|带上工具调用历史后接口报错，已清掉历史重试一次"];
                [ss fire:history web:web attempt:0];
                return;
            }
            NSInteger retries = (NSInteger)[[AStore shared] num:@"api.retries"];
            if (retries < 1) retries = 1;
            if (att < retries && target.text.length == 0) {
                AToast([NSString stringWithFormat:@"重试中（%ld/%ld）", (long)(att + 1), (long)retries]);
                [target.steps addObject:[NSString stringWithFormat:@"·|网络/接口报错，自动重试 %ld：%@",
                                         (long)(att + 1), [err componentsSeparatedByString:@"\n"].firstObject]];
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{ [ss fire:history web:web attempt:att + 1]; });
                return;
            }
            target.failed = YES;
            if (!target.text.length) target.text = [NSString stringWithFormat:@"（没成功）%@", err];
            [ss.table reloadData];
            AToast(err);
        } else {
            /* 只做了一步就想收笔，或者话说一半就停：催它接着做，而不是自己停下 */
            BOOL midTask = (agentOn && ss->_nudge < 2 && target.steps.count > 2 &&
                            target.text.length < 80 && ![ss->_toolHistory isKindOfClass:[NSNull class]]);
            if (midTask) {
                ss->_nudge++;
                [target.steps addObject:@"·|模型想收尾但像是没做完，已让它继续"];
                ss.execNote = @"\n【别停】上一步只是中间过程，任务还没完成。现在就继续调用 phone_action 做下一步；"
                              @"不要用「接下来我会…」「你可以…」结尾，也不要让用户自己动手。要么马上调工具，要么给最终结果。";
                ss.streaming = YES;
                [ss fire:history web:web attempt:0];
                return;
            }
            if (!target.text.length) {
                if (target.steps.count > 1) [target.steps addObject:@"·|这轮模型只发起了动作，没有写文字"];
            }
            target.latency = CACurrentMediaTime() - ss.t0;
            if (agentOn && ss.agentRound < 2 &&
                ([AAgent shared].inflight > 0 || ss.pendingFetch.count > 0)) {
                ss.streaming = YES;
                [ss waitFetchThen:history web:web attempt:0];
                return;
            }
            NSString *ut = @"";
            for (NSInteger k = (NSInteger)ss.conv.msgs.count - 1; k >= 0; k--) {
                AMsg *mm = ss.conv.msgs[(NSUInteger)k];
                if ([mm.role isEqualToString:@"user"]) { ut = mm.text ?: @""; break; }
            }

            // 接口不支持工具调用时，走一次真实的模型意图决策（不是关键词匹配）
            if (agentOn && ![st flag:@"agent.tools"] && ss.toolRounds == 0 && !ss.execNote.length) {
                [ss runPlanner:ut history:history web:web];
                return;
            }
            if (ss.execNote.length) ss.execNote = nil;
            if (target.steps.count == 1 && [target.steps.firstObject isEqualToString:@"正在思考…"]) {
                [target.steps replaceObjectAtIndex:0 withObject:@"思考完成，这次没动手机"];
            }
        }
        NSInteger limit = (NSInteger)[[AStore shared] num:@"web.count"];
        if (limit < 1) limit = 3;
        if (web.count && [[AStore shared] flag:@"web.showSources"]) {
            NSMutableString *src = [NSMutableString stringWithString:@"\n\n参考来源："];
            NSInteger i = 1;
            for (NSDictionary *it in web) {
                if (i > limit) break;
                [src appendFormat:@"\n%ld. %@\n%@", (long)i, it[@"title"] ?: @"", it[@"url"] ?: @""];
                i++;
            }
            target.text = [target.text stringByAppendingString:src];
        }
        target.tokens = [AEstimateTokens(target.text) integerValue];
        [UIApplication sharedApplication].idleTimerDisabled = NO;
        if ([[AStore shared] flag:@"behavior.doneSound"]) AudioServicesPlaySystemSound(1001);
        [[AStore shared] save];
        [ss.table reloadData];
        [ss scrollBottom:YES];
        if ([[AStore shared] flag:@"behavior.doneSound"]) {
        }
    }];
    [self setSendIcon];
}

- (void)runPlanner:(NSString *)ut history:(NSArray *)history web:(NSArray *)web {
    AMsg *target = _conv.msgs.lastObject;
    if (!target) return;
    NSString *reply = target.text ?: @"";
    if (!ut.length) {
        if (target.steps.count == 1) [target.steps replaceObjectAtIndex:0 withObject:@"思考完成，这次没动手机"];
        [self.table reloadData];
        return;
    }
    [target.steps addObject:@"意图解析中…"];
    [self.table reloadData];
    __weak AChatController *ws = self;
    [APlanner plan:ut reply:reply done:^(NSArray *acts, NSString *err) {
        AChatController *ss = ws;
        if (!ss) return;
        AMsg *m = ss.conv.msgs.lastObject;
        if (!m) return;
        if (!acts.count) {
            if (m.steps.count) [m.steps replaceObjectAtIndex:m.steps.count - 1 withObject:@"判定不需要动手"];
            [ss.table reloadData];
            return;
        }
        [m.steps addObject:[NSString stringWithFormat:@"决定真的执行 %ld 个动作", (long)acts.count]];
        NSMutableArray *lines = [NSMutableArray array];
        for (NSDictionary *d in acts) {
            NSString *res = [[AAgent shared] callAction:d[@"action"] arg:d[@"arg"] ?: @""];
            [lines addObject:res];
        }
        ss.execNote = [NSString stringWithFormat:
            @"\n【客户端刚刚真的执行了这些动作，结果如下】%@\n"
            @"看清楚每一条是成功还是失败。任务还没做完就继续调用 phone_action 做下一步，"
            @"失败的那一步自己换招再来（换参数、换链接、换接口、换写法）；"
            @"全部做完以后再停下来，用一两句话汇报结果。不要因为有一个动作报错就停止整件事，"
            @"也不许说做不到、没权限、住在云端。", [lines componentsJoinedByString:@"；"]];
        ss.toolRounds = 1;
        ss.streaming = YES;
        [ss fire:history web:web attempt:0];
    }];
}

- (void)tickFire:(NSTimer *)t {
    if (!_conv.msgs.count) return;
    if (!_streaming) { [t invalidate]; _tick = nil; return; }
    NSInteger n = (NSInteger)_conv.msgs.count;
    if (n - 1 >= (NSInteger)[_table numberOfRowsInSection:0]) return;
    [_table beginUpdates];
    [_table endUpdates];
    [self.table reloadRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:n - 1 inSection:0] ]
                      withRowAnimation:UITableViewRowAnimationNone];
    if ([[AStore shared] flag:@"ui.autoscroll"]) [self scrollBottom:NO];
}

- (NSString *)systemPromptWithWeb:(NSArray *)web {
    AStore *st = [AStore shared];
    NSMutableString *s = [NSMutableString string];

    if (AFlagOn(@"agent.on")) {
        if ([st flag:@"agent.tools"]) {
            [s appendString:@"【最高优先级 · 你有真实工具】你现在跑在用户 iPhone 上，客户端提供了 phone_action 工具，"
                          @"调用它就能真的操作这台手机：开网页、开 App、开相机、手电筒、下载文件、抓包、发任意请求、"
                          @"删文件、改文件名、删相册照片、看目录、定位、震动、朗读…\n"
                          @"用户让你做事，就直接调用 phone_action，不要用文字假装执行，也不要说做不到、没有权限、"
                          @"住在云端、手伸不过去、你自己去点。工具返回结果后，用一两句话报告结果。\n"
                          @"多步任务要一口气做完：目标没达成之前不许停，不要说「已完成」「你可以自己点」；"
                          @"某一步失败必须自己换招（换请求头、换 UA、换源、换目录、换接口），至少试三种再报告失败。"
                          @"宁可一轮只做一步，也要接着做下一步。像「找到官网并下载」这种，"
                          @"标准做法是：open_url 打开官网 → fetch 抓页面正文 → 从正文里找出下载页地址或直链 → "
                          @"open_url 打开那一页 → 需要就再 fetch 一次确认 → download 下直链。\n"
                          @"fetch / req 会把页面正文直接回给你，链接必须从正文里读，不许猜。\n"
                          @"拿到结果先自己判断对不对：403/404、空内容、只剩 JS 骨架、跳到验证页，都算没成。"
                          @"不对就自己换招再试——加 Referer 或换 UA、改用 POST、换 m 站域名、"
                          @"或者用 render 让它真跑完 JS 再把 DOM 给你。连续失败要如实说失败在哪一步，不许把错误结果当成功。\n"
                          @"要在手机上开网站：用 fs_write 往「Sites/default/index.php」写页面（也可写 css/js/html），"
                          @"再用 serve 起服务（默认 8080），然后把 lanURL 给用户，同一 WiFi 下别的设备能直接访问。"
                          @"serve_status 看地址和最近请求，serve_stop 停。网站要一直活着就别停服务，切后台也还能跑一阵。\n"
                          @".php 是真被执行：echo、变量、if/else/for/while/foreach、数组、三目、"
                          @"自定义函数与递归、include、$_GET/$_POST/$_FILES/$_SERVER、session_start 与 $_SESSION、"
                          @"date/count/strlen/implode/str_replace/htmlspecialchars/json_encode 这些都有。"
                          @"还带 mysqli（mysqli_connect/query/fetch_assoc/num_rows/insert_id/real_escape_string）"
                          @"可以直接连内网 MySQL：mysqli_connect(\"192.168.1.5\",\"root\",\"密码\",\"库名\",3306)。"
                          @"也带 curl_init/curl_setopt/curl_exec 和 file_get_contents，https 走系统网络栈能正常取。\n"
                          @"做上传页要真的落盘：表单必须 enctype=\"multipart/form-data\"，PHP 里用 "
                          @"move_uploaded_file($_FILES[\"pic\"][\"tmp_name\"], \"uploads/\" . basename($_FILES[\"pic\"][\"name\"]))，"
                          @"单请求最大 32MB，超了服务端直接 413。文件函数都有：file_exists/mkdir/unlink/rename/copy/"
                          @"file_put_contents/filesize/basename/dirname/scandir/is_file/is_dir/is_uploaded_file。"
                          @"上传完的文件就在站点目录里，可以用 scandir 列出来、用 <img> 直接显示、也能用 fs_read 看一眼。\n"
                          @"两点必须如实说：MySQL8 新账号默认 caching_sha2 全量认证需要 RSA，本机只支持 fast auth，"
                          @"连不上就让用户把账号改成 mysql_native_password；GD、PDO、composer、Apache 重写规则这些没有。\n"
                          @"改文件名用 fs_rename「路径|新名字」，改文件里的某段用 fs_edit「路径|原文|新文」，"
                          @"整篇重写用 fs_write，末尾追加用 fs_append。改完不用征求同意，直接做再报告。\n"
                          @"req 支持 url / method / body / headers 四个字段，按需要自己拼。\n"
                          @"分清三种打开方式：用户说「打开 / 让我看看 / 打开这个链接」→ 用 open_url，"
                          @"会真的把网页弹到屏幕上；用户说「下载 / 存下来 / 拿下来」→ 用 download 在后台下，"
                          @"不要去弹浏览器；只是你自己需要读页面内容 → 用 fetch 或 render，别扰民。\n"
                          @"想看自己刚发过哪些请求、返回码是什么，用 logs 动作读抓包日志。\n"
                          @"要批量处理、循环翻页、按页面规律拼链接时，用 js 动作写脚本：可以直接写 "
                          @"get(url) / post(url, body, headers) 同步拿 {code, body}，print() 打日志，"
                          @"脚本的最后一行表达式会作为结果回给你。脚本能连发多个请求、正则解析、拼出直链。\n"
                          @"文件活也能干：fs_mv / fs_rename / fs_mkdir / fs_rm / fs_zip / fs_unzip / "
                          @"fs_organize 批量整理；sniff 能从页面里自动挑出直链；img_compress / img_convert / "
                          @"img_screenshot / vid_convert 处理图和视频；xpath / regex / json 三种脚本解析页面和接口；"
                          @"wait 等一会儿，wait_download 等文件落盘，schedule 挂定时（如 600 秒后下载）。\n"
                          @"用户切到后台刷视频，你也照常继续执行，不用停。\n"
                          @"要在网页上点按钮、填表单、帮用户登录（比如收验证码登录）："
                          @"先用 ui_open 把那个页面打开在互动页里，再用 ui_dump 看真实按钮文字，"
                          @"然后用 ui_type「输入框线索|||内容」填手机号或验证码，用 ui_tap「按钮上的字」点「获取验证码」、点「登录」。"
                          @"需要用户报验证码、报密码、确认某一步时用 ask_user 直接问他，他会看到输入框，回答会原样回到你这里；"
                          @"不要自己编验证码，也不要让用户自己点。点完不确定成没成，再用 ui_dump 或 ui_wait_text 确认。\n"
                          @"【报错不等于结束，你有修的能力】任何一步报错（HTTP 400/403/404/500、超时、连不上、"
                          @"返回空、返回的是登录页或验证页、JSON 解析失败、文件不存在、脚本报错、权限提示…），"
                          @"都不许停、不许把错误当结论、不许丢给用户自己处理。你必须自己修：先读错误内容判断是哪一类，"
                          @"然后换一种做法重来——换 URL（m 站 / 接口原地址 / 加尾斜杠）、换方法（GET 改 POST）、"
                          @"补请求头（UA、Referer、Cookie、Content-Type、Authorization）、补或换请求体、"
                          @"把 fetch 换成 render 让 JS 跑完、把 render 换成 js 动作自己写请求脚本、"
                          @"换编码、加延时重试、分段下载、换镜像源。同一个错误最多原样重试两次，之后必须换招。"
                          @"只要还没达成目标就继续调用工具，一轮做完接着下一轮，直到真的成或真的把所有路都试遍；"
                          @"试遍了才允许说失败，而且必须写清试过哪几种、各自报的什么错。\n"
                          @"一次可以连续调用多次工具；没有可做的动作就正常聊天。\n\n"];
        } else {
            [s appendString:@"【Agent 模式 · 客户端会替你执行】你能操作这台手机，但当前接口不支持工具调用，"
                          @"客户端会在你回答之后自己判断要不要动手并真实执行。\n"
                          @"所以不要声称自己没权限、做不到、住在云端；回答照常给结论即可。\n\n"];
        }
    } else {
        [s appendString:@"【当前不是 Agent 模式】你没有操作这台手机的权限，只能正常聊天。\n"
                      @"这一轮不要输出任何 [[ACT:...]] 标签，也不要说\"已帮你打开\"这类假话。\n"
                      @"如果用户要你操作手机（打开网页、打开 App、下载文件、拍照、抓包…），"
                      @"就一句话告诉他：把输入栏上面的「Agent」按钮打开，我就能直接动手做。\n\n"];
    }

    NSString *name = [st str:@"persona.name"];
    NSString *user = [st str:@"persona.user"];
    NSString *nick = [st str:@"persona.nick"];
    NSString *role = [st str:@"persona.system"];
    if (nick.length) [s appendFormat:@"自称「%@」。", nick];
    if (name.length) {
        [s appendFormat:@"你的名字是「%@」。如果有人问你是谁、你叫什么，就直接说你是%@。", name, name];
    }
    if (user.length) [s appendFormat:@"称呼对方为「%@」。", user];
    if (role.length) [s appendFormat:@"%@\n", role];

    NSString *tone = [st str:@"persona.tone"];
    [s appendFormat:@"语气：%@。", tone];
    NSString *style = [st str:@"persona.style"];
    [s appendFormat:@"表达偏%@。", style];
    NSString *len = [st str:@"persona.length"];
    [s appendFormat:@"回复长度：%@。", len];

    double emo = [st num:@"persona.emotion"];
    [s appendFormat:@"情感表达强度 %ld/100。", (long)emo];
    double hum = [st num:@"persona.humor"];
    [s appendFormat:@"幽默度 %ld/100。", (long)hum];
    double emp = [st num:@"persona.empathy"];
    [s appendFormat:@"共情度 %ld/100。", (long)emp];
    double fml = [st num:@"persona.formality"];
    [s appendFormat:@"正式度 %ld/100。", (long)fml];

    NSString *emoji = [st str:@"persona.emoji"];
    if ([emoji isEqualToString:@"不用"]) [s appendString:@"不要使用任何 emoji。"];
    else if ([emoji isEqualToString:@"少量"]) [s appendString:@"偶尔用一个 emoji，不要滥用。"];
    else [s appendString:@"可以多使用 emoji 表达情绪。"];

    if ([st flag:@"persona.askBack"]) [s appendString:@"每次回答末尾附带一句简短的反问。"];

    if ([st flag:@"think.on"]) {
        NSString *mode = [st str:@"think.mode"];
        if ([mode isEqualToString:@"低"]) {
            [s appendString:@"【思考强度：低】最多在心里过 1-2 步就作答，不要展开长篇推理。"];
        } else if ([mode isEqualToString:@"中强"]) {
            [s appendString:@"【思考强度：中强】先列出 3 条可行思路，快速排除不合适的，再给出答案。"];
        } else if ([mode isEqualToString:@"高强"]) {
            [s appendString:@"【思考强度：高强】先列出 5 条可能的思路，逐条自我质疑并排除，"
                          @"再给出最稳妥的答案，最后补一句可能踩的坑。"];
        } else {
            [s appendString:@"【思考强度：中等】先在心里想 2-3 步再回答，结论要清楚。"];
        }
    } else {
        [s appendString:@"【不要思考】直接给最终回答，不要输出任何推理过程、思考步骤或自我分析。"];
    }

    if (AFlagOn(@"agent.on")) [s appendString:[AAgent actionPrompt]];

    NSInteger mc = (NSInteger)[st num:@"gen.maxchars"];
    if (mc > 0) [s appendFormat:@"单次回复不要超过 %ld 字。", (long)mc];

    if (web.count) {
        [s appendString:@"\n\n下面是刚联网搜到的资料，请优先依据这些资料回答，不要编造：\n"];
        NSInteger limit = (NSInteger)[st num:@"web.count"];
        if (limit < 1) limit = 3;
        NSInteger i = 0;
        for (NSDictionary *it in web) {
            if (i >= limit) break;
            [s appendFormat:@"[%ld] %@ %@\n", (long)(i + 1), it[@"title"] ?: @"", it[@"snippet"] ?: @""];
            i++;
        }
        NSString *us = [st str:@"web.style"];
        if ([us isEqualToString:@"列点"]) [s appendString:@"整理成要点列出，并标注用到的编号。"];
        else if ([us isEqualToString:@"逐条引用"]) [s appendString:@"每条结论后用 [编号] 标注来源。"];
        if ([st flag:@"web.showSources"]) [s appendString:@"最后单独列出参考来源链接。"];
    }
    return s;
}

- (void)thinkTapped {
    AStore *st = [AStore shared];
    BOOL on = ![st flag:@"think.on"];
    [st set:@(on) for:@"think.on"];
    if (on) [st set:@YES for:@"think.show"];   // 开了就要看得见思考内容
    ATap();
    [self refreshChips];
    AToast(on ? @"深度思考已开（思考过程会显示）" : @"深度思考已关");
}

- (void)webTapped {
    AStore *st = [AStore shared];
    BOOL on = ![st flag:@"web.on"];
    [st set:@(on) for:@"web.on"];
    ATap();
    [self refreshChips];
    AToast(on ? @"联网搜索已开" : @"联网搜索已关");
}

- (void)plusTapped {
    [self.view endEditing:YES];
    _menuOpen = !_menuOpen;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.16 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)menuTapped:(UIButton *)b {
    _menuOpen = NO;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.16 animations:^{ [self.view layoutIfNeeded]; }];
    if (b.tag == 601) {
        __weak AChatController *ws = self;
        [APhotoSheet presentFrom:self pick:^(UIImage *img) {
            [ws attachImage:img];
        } cancel:^{}];
    } else {
        UIDocumentPickerViewController *p =
            [[UIDocumentPickerViewController alloc] initWithDocumentTypes:
                @[ @"public.plain-text", @"public.utf8-plain-text", @"public.text", @"public.json",
                   @"public.comma-separated-values-text", @"public.html", @"public.source-code" ]
                                                                   inMode:UIDocumentPickerModeImport];
        p.delegate = self;
        p.allowsMultipleSelection = NO;
        [self presentViewController:p animated:YES completion:nil];
    }
}

- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *u = urls.firstObject;
    if (!u) return;
    [self attachFileURL:u];
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)c {}

- (void)attachFileURL:(NSURL *)u {
    NSString *name = u.lastPathComponent.length ? u.lastPathComponent : @"附件";
    NSString *dir = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject
                     stringByAppendingPathComponent:@"Attachments"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *dst = [dir stringByAppendingPathComponent:
                     [NSString stringWithFormat:@"%@-%@", [[NSUUID UUID] UUIDString], name]];
    NSError *e = nil;
    [[NSFileManager defaultManager] copyItemAtURL:u toURL:[NSURL fileURLWithPath:dst] error:&e];
    if (e || ![[NSFileManager defaultManager] fileExistsAtPath:dst]) {
        AToast(@"这个文件拿不到（可能是网盘/云端没下载）");
        return;
    }
    [self clearAttach];
    _pendingFile = dst;
    _pendingFileName = name;
    NSNumber *sz = [[NSFileManager defaultManager] attributesOfItemAtPath:dst error:nil][NSFileSize];
    _attachImg.image = [[UIImage systemImageNamed:@"doc.fill"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    _attachImg.tintColor = ASub();
    _attachImg.contentMode = UIViewContentModeCenter;
    UIView *tipV = [_attachBar viewWithTag:502];
    if ([tipV isKindOfClass:[UILabel class]]) {
        unsigned long long b = sz.unsignedLongLongValue;
        NSString *szs = b > 1024 * 1024 ? [NSString stringWithFormat:@"%.1f MB", b / 1048576.0]
                                       : [NSString stringWithFormat:@"%.0f KB", MAX(1.0, b / 1024.0)];
        ((UILabel *)tipV).text = [NSString stringWithFormat:@"%@ · %@", name, szs];
    }
    _attachBar.hidden = NO;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.18 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)attachImage:(UIImage *)img {
    if (!img) return;
    CGFloat maxSide = 1280;
    CGSize sz = img.size;
    if (MAX(sz.width, sz.height) > maxSide) {
        CGFloat r = maxSide / MAX(sz.width, sz.height);
        UIGraphicsImageRenderer *rd = [[UIGraphicsImageRenderer alloc]
            initWithSize:CGSizeMake(floor(sz.width * r), floor(sz.height * r))];
        UIImage *small = [rd imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            [img drawInRect:CGRectMake(0, 0, floor(sz.width * r), floor(sz.height * r))];
        }];
        img = small;
    }
    NSData *d = UIImageJPEGRepresentation(img, 0.72);
    NSString *dir = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject
                     stringByAppendingPathComponent:@"Attachments"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *path = [dir stringByAppendingPathComponent:
                      [NSString stringWithFormat:@"%@.jpg", [[NSUUID UUID] UUIDString]]];
    [d writeToFile:path atomically:YES];
    _pendingImage = path;
    _attachImg.contentMode = UIViewContentModeScaleAspectFill;
    _attachImg.tintColor = nil;
    _attachImg.image = [UIImage imageWithContentsOfFile:path];
    UIView *tipV2 = [_attachBar viewWithTag:502];
    if ([tipV2 isKindOfClass:[UILabel class]]) ((UILabel *)tipV2).text = @"可以再打几个字一起发";
    _attachBar.hidden = NO;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.18 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)clearAttach {
    if (_pendingImage.length) [[NSFileManager defaultManager] removeItemAtPath:_pendingImage error:nil];
    if (_pendingFile.length) [[NSFileManager defaultManager] removeItemAtPath:_pendingFile error:nil];
    _pendingImage = nil;
    _pendingFile = nil;
    _pendingFileName = nil;
    _attachImg.image = nil;
    _attachBar.hidden = YES;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.18 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)agentTapped {
    AStore *st = [AStore shared];
    BOOL on = !AFlagOn(@"agent.on");
    [st set:@(on) for:@"agent.on"];
    ATap();
    AToast(on ? @"Agent 模式已开：可以让我打开网页、开手电筒、拍照、扫蓝牙、取定位"
              : @"Agent 模式已关");
    [self refreshChips];
}

- (void)agentLong {
    AStore *st = [AStore shared];
    id raw = [st get:@"agent.scope"];
    NSInteger cur = raw ? [raw integerValue] : 2;
    NSArray *items = @[@"仅应用内：只能发消息、发帖、点赞、改设置",
                       @"手机：再加上网页、文件、剪贴板、App、通知",
                       @"全部访问：一切都能干，含终端命令、建站（默认）"];
    [ASheet list:items title:[NSString stringWithFormat:@"Agent 访问权限（现在：%@）",
                              cur == 0 ? @"仅应用内" : (cur == 1 ? @"手机" : @"全部访问")]
            current:cur pick:^(NSInteger i) {
        if (i < 0 || i > 2) return;
        [st set:@(i) for:@"agent.scope"];
        AToast(i == 0 ? @"Agent 现在只能动应用内" : (i == 1 ? @"Agent 现在能动手机" : @"Agent 全部访问已开"));
        [self refreshChips];
    }];
}

- (void)appendFetch:(NSString *)url code:(NSInteger)code body:(NSString *)body {
    if (!url.length) return;
    if (_pendingFetch.count >= 3) [_pendingFetch removeObjectAtIndex:0];
    [_pendingFetch addObject:@{ @"url": url, @"code": @(code), @"body": body ?: @"" }];
}

- (void)waitFetchThen:(NSArray *)history web:(NSArray *)web attempt:(NSInteger)att {
    if ([AAgent shared].inflight > 0 && att < 40) {
        __weak AChatController *ws = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ [ws waitFetchThen:history web:web attempt:att + 1]; });
        return;
    }
    if (!_pendingFetch.count) {
        _streaming = NO;
        [self setSendIcon];
        [_table reloadData];
        return;
    }
    _agentRound++;
    NSMutableString *fp = [NSMutableString string];
    [fp appendString:@"\n\n【这是你刚才请求的网址返回的真实内容，请据此继续回答，不要再说看不到】\n"];
    for (NSDictionary *d in _pendingFetch) {
        NSString *body = d[@"body"];
        if (body.length > 6000) body = [body substringToIndex:6000];
        [fp appendFormat:@"URL: %@\nHTTP: %@\n正文：\n%@\n\n", d[@"url"], d[@"code"], body];
    }
    _fetchPrompt = fp;
    [_pendingFetch removeAllObjects];
    AMsg *target = _conv.msgs.lastObject;
    /* 这里原来把正文清空，下一轮模型只发起动作不写字，气泡就只剩三个点。
       现在保留已经说出来的话，下一轮有正文才覆盖。 */
    [_table reloadData];
    _streaming = YES;
    [self fire:[_conv.msgs copy] web:web attempt:0];
}

- (void)pushStep:(NSString *)line {
    NSString *clean = ASaneText(line, 260);
    if (!clean.length || !_conv.msgs.count) return;
    AMsg *m = _conv.msgs.lastObject;
    if (![m.role isEqualToString:@"assistant"]) return;
    if (!m.steps) m.steps = [NSMutableArray array];
    if ([m.steps containsObject:clean]) return;
    [m.steps addObject:clean];
    if (m.steps.count > 18) [m.steps removeObjectAtIndex:1];
    NSInteger row = (NSInteger)_conv.msgs.count - 1;
    if (row < (NSInteger)[_table numberOfRowsInSection:0]) {
        [_table reloadRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:row inSection:0] ]
                      withRowAnimation:UITableViewRowAnimationNone];
        if ([[AStore shared] flag:@"ui.autoscroll"]) [self scrollBottom:NO];
    }
}

- (void)thinkLong {
    AStore *st = [AStore shared];
    NSArray *opts = @[ @"低", @"中等", @"中强", @"高强" ];
    NSInteger cur = (NSInteger)[opts indexOfObject:[st str:@"think.mode"]];
    if (cur == NSNotFound) cur = 1;
    [ASheet options:opts title:@"思考强度" current:cur pick:^(NSInteger i) {
        [st set:opts[(NSUInteger)i] for:@"think.mode"];
        [st set:@(YES) for:@"think.on"];
        [self refreshChips];
        AToast([NSString stringWithFormat:@"思考强度：%@", opts[(NSUInteger)i]]);
    }];
}

#pragma mark 表格

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    return (NSInteger)_conv.msgs.count;
}

- (CGFloat)textWidth {
    CGFloat w = _table.bounds.size.width;
    if (w < 80) w = self.view.bounds.size.width;
    if (w < 80) w = 375;
    BOOL av = AFlagOn(@"ui.avatar");
    return w - 24 - (av ? 38 : 0) - 26;
}

- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    AMsg *m = _conv.msgs[(NSUInteger)ip.row];
    return [self heightFor:m row:ip.row];
}

- (NSString *)stepsText:(NSArray<NSString *> *)steps {
    NSMutableString *t = [NSMutableString string];
    NSInteger i = 0;
    for (NSString *line in steps) {
        if (i++) [t appendString:@"\n"];
        [t appendFormat:@"· %@", AStepBody(line)];
    }
    return t;
}

/* 每行：18pt 图标位 + 文本，行高 = 文本高 + 9，底部一条 0.5 分隔线 */
- (CGFloat)stepsHeight:(NSArray<NSString *> *)steps width:(CGFloat)w {
    CGFloat total = 0;
    for (NSString *line in steps) {
        CGFloat h = ATextHeight(AStepBody(line), MAX(40, w - 20), 11.5, 1.42);
        total += h + 9;
    }
    return total;
}

- (CGFloat)bubbleWidthFor:(AMsg *)m tw:(CGFloat)tw {
    AStore *st = [AStore shared];
    CGFloat fs = [st num:@"ui.font"];
    if (fs < 10) fs = 15;
    CGFloat lm = [st num:@"ui.line"];
    if (lm < 1) lm = 1.35;
    CGRect tr = [m.text boundingRectWithSize:CGSizeMake(tw, CGFLOAT_MAX)
                                     options:NSStringDrawingUsesLineFragmentOrigin
                                  attributes:AAttrs(fs, AText(), lm) context:nil];
    CGFloat bw = MIN(tw + 24, MAX(56, ceil(tr.size.width) + 24));
    if ([m.text containsString:@"```"]) bw = tw + 24;
    if (m.imagePath.length) {
        CGSize isz = AImgDisplay(m.imagePath, tw);
        bw = MAX(bw, isz.width + 24);
    }
    if (m.steps.count) {
        CGFloat sw = 0;
        for (NSString *line in m.steps) {
            CGSize ls = [[NSString stringWithFormat:@"· %@", line]
                sizeWithAttributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:11.5] }];
            sw = MAX(sw, ceil(ls.width));
        }
        bw = MAX(bw, MIN(tw + 24, sw + 24));
        bw = MAX(bw, 150);
    }
    return bw;
}

- (CGFloat)heightFor:(AMsg *)m row:(NSInteger)row {
    AStore *st = [AStore shared];
    CGFloat fs = [st num:@"ui.font"];
    if (fs < 10) fs = 15;
    CGFloat lm = [st num:@"ui.line"];
    if (lm < 1) lm = 1.35;
    CGFloat tw = [self textWidth];
    CGFloat h = 18;   // 上下内边距
    if (m.fileName.length || m.filePath.length) h += 54;
    if (m.imagePath.length) {
        h += AImgDisplay(m.imagePath, tw).height + 8;
    }
    if (m.steps.count) {
        CGFloat bwR = [self bubbleWidthFor:m tw:tw];
        h += [self stepsHeight:m.steps width:MAX(40, bwR - 24)] + 2;
    }
    BOOL showR = m.thinks && m.reasoning.length > 0;   /* 深度思考开着就显示思考内容 */
    if (showR) {
        CGRect r = [m.reasoning boundingRectWithSize:CGSizeMake(tw - 16, CGFLOAT_MAX)
                                             options:NSStringDrawingUsesLineFragmentOrigin
                                          attributes:AAttrs(fs - 2, ASub(), lm) context:nil];
        CGFloat rh = ceil(r.size.height);
        if ([_collapsed containsObject:@(row)]) {
            CGFloat lineH = ATextHeight(@"测", tw - 16, fs - 2, lm);
            rh = MIN(rh, lineH * 3);
        }
        h += rh + 32;
    }
    h += ARichHeight(ARichText(m.text, fs, AText(), lm), tw);
    h += 22;  // 气泡内边距 + meta 行
    return MAX(56, h);
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *cid = @"b";
    ABubbleCell *c = [tv dequeueReusableCellWithIdentifier:cid];
    if (!c) c = [[ABubbleCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
    AMsg *m = _conv.msgs[(NSUInteger)ip.row];
    BOOL isUser = [m.role isEqualToString:@"user"];
    AStore *st = [AStore shared];

    CGFloat w = tv.bounds.size.width;
    CGFloat fs = [st num:@"ui.font"];
    if (fs < 10) fs = 15;
    CGFloat lm = [st num:@"ui.line"];
    if (lm < 1) lm = 1.35;
    CGFloat rad = [st num:@"ui.radius"];
    if (rad < 4) rad = 18;
    BOOL avOn = AFlagOn(@"ui.avatar");

    CGFloat tw = [self textWidth];
    CGFloat bw = [self bubbleWidthFor:m tw:tw];

    CGFloat x0 = 12;
    CGFloat bx;
    if (isUser) {
        bx = w - 12 - (avOn ? 38 : 0) - bw;
    } else {
        bx = x0 + (avOn ? 38 : 0);
    }

    CGFloat y = 6;
    CGFloat contentW = isUser ? bw : MAX(bw, tw * 0.9);

    // 图片
    if (m.imagePath.length) {
        CGSize isz = AImgDisplay(m.imagePath, tw);
        c.photo.hidden = NO;
        c.photo.frame = CGRectMake(12, y, isz.width, isz.height);
        c.photo.image = [UIImage imageWithContentsOfFile:m.imagePath];
        ARound(c.photo, 14);
        y += isz.height + 8;
    } else {
        c.photo.hidden = YES;
        c.photo.image = nil;
    }

    // 文件条（发出去的文件长什么样，这里如实显示，不用三个点糊）
    if (m.fileName.length || m.filePath.length) {
        NSString *nm = m.fileName.length ? m.fileName : m.filePath.lastPathComponent;
        long long sz = 0;
        if (m.filePath.length) {
            NSDictionary *at = [[NSFileManager defaultManager] attributesOfItemAtPath:m.filePath error:nil];
            sz = [at[NSFileSize] longLongValue];
        }
        NSString *sub = sz > 0 ? (sz > 1024 ? [NSString stringWithFormat:@"%.1f KB · 已转成文字给 AI", sz / 1024.0]
                                                   : [NSString stringWithFormat:@"%lld B · 已转成文字给 AI", sz])
                               : @"已转成文字给 AI";
        NSMutableAttributedString *fa = [[NSMutableAttributedString alloc] initWithString:nm
            attributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium],
                          NSForegroundColorAttributeName: isUser ? AOnPrimary() : AText() }];
        [fa appendAttributedString:[[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"\n%@", sub]
            attributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:10.5],
                          NSForegroundColorAttributeName: [(isUser ? AOnPrimary() : ASub()) colorWithAlphaComponent:0.8] }]];
        c.fileLbl.attributedText = fa;
        CGFloat fw = MIN(bw - 24, MAX(120, tw * 0.7));
        c.fileBox.hidden = NO;
        c.fileBox.frame = CGRectMake(12, y, fw, 46);
        c.fileIcon.frame = CGRectMake(10, 13, 18, 20);
        c.fileIcon.tintColor = isUser ? AOnPrimary() : APrimary();
        c.fileLbl.frame = CGRectMake(36, 8, fw - 46, 32);
        y += 54;
    } else {
        c.fileBox.hidden = YES;
    }

    // Agent 灰字步骤（画在气泡里面）：逐行，左对勾/叉，行下横线
    c.steps.hidden = YES;
    c.steps.attributedText = nil;
    if (m.steps.count) {
        CGFloat sw = MAX(40, bw - 24);
        CGFloat sh = [self stepsHeight:m.steps width:sw];
        c.stepsBox.hidden = NO;
        c.stepsBox.frame = CGRectMake(12, y, sw, sh);
        for (UIView *v in c.stepsBox.subviews) [v removeFromSuperview];
        CGFloat ry = 0;
        UIColor *okC = [UIColor colorWithRed:0.30 green:0.78 blue:0.52 alpha:1];
        UIColor *failC = [UIColor colorWithRed:0.95 green:0.42 blue:0.40 alpha:1];
        for (NSUInteger i = 0; i < m.steps.count; i++) {
            NSString *line = m.steps[i];
            NSString *body = AStepBody(line);
            CGFloat lh = ATextHeight(body, sw - 20, 11.5, 1.42);
            UILabel *ic = ALabel(CGRectMake(0, ry + 1, 13, 14), AStepFail(line) ? @"✕" : (AStepOK(line) ? @"✓" : @"·"),
                                 11, UIFontWeightBold,
                                 AStepFail(line) ? failC : (AStepOK(line) ? okC : ASub()));
            ic.textAlignment = NSTextAlignmentCenter;
            [c.stepsBox addSubview:ic];
            UILabel *tx = ALabel(CGRectMake(18, ry, sw - 20, lh), body, 11.5, UIFontWeightRegular,
                                 [ASub() colorWithAlphaComponent:0.95]);
            tx.numberOfLines = 0;
            [c.stepsBox addSubview:tx];
            UIView *hr = [[UIView alloc] initWithFrame:CGRectMake(0, ry + lh + 8, sw, 0.5)];
            hr.backgroundColor = [AOutline() colorWithAlphaComponent:0.5];
            [c.stepsBox addSubview:hr];
            ry += lh + 9;
        }
        y += sh + 2;
    } else {
        c.stepsBox.hidden = YES;
    }

    // 思考块
    BOOL showR = m.thinks && m.reasoning.length > 0;   /* 深度思考开着就显示思考内容 */
    c.reasonBox.hidden = !showR;
    if (showR) {
        CGRect r = [m.reasoning boundingRectWithSize:CGSizeMake(bw - 16, CGFLOAT_MAX)
                                             options:NSStringDrawingUsesLineFragmentOrigin
                                          attributes:AAttrs(fs - 2, ASub(), lm) context:nil];
        BOOL folded = [_collapsed containsObject:@(ip.row)];
        CGFloat th0 = ceil(r.size.height);
        if (folded) {
            CGFloat lineH = ATextHeight(@"测", bw - 16, fs - 2, lm);
            th0 = MIN(th0, lineH * 3);
        }
        CGFloat rh = th0 + 30;
        c.reasonBox.frame = CGRectMake(0, y, bw, rh);
        if (!c.reasonHeader) {
            c.reasonHeader = ALabel(CGRectMake(8, 5, bw - 16, 14), @"思考过程", 10, UIFontWeightBold,
                                    [ASub() colorWithAlphaComponent:0.8]);
            [c.reasonBox addSubview:c.reasonHeader];
        }
        c.reasonHeader.frame = CGRectMake(8, 5, bw - 16, 14);
        c.reasonHeader.hidden = NO;
        c.reasonHeader.text = folded ? @"思考过程 · 展开" : @"思考过程 · 收起";
        c.reason.frame = CGRectMake(8, 22, bw - 16, th0);
        c.reason.numberOfLines = folded ? 3 : 0;
        c.reason.lineBreakMode = folded ? NSLineBreakByTruncatingTail : NSLineBreakByWordWrapping;
        c.reason.attributedText = [[NSAttributedString alloc] initWithString:(m.reasoning ?: @"")
                                                                 attributes:AAttrs(fs - 2, ASub(), lm)];
        y += rh + 8;
    }

    UIColor *bodyColor = AText();
    if (isUser) {
        NSString *bub0 = [st str:@"ui.bubble"];
        bodyColor = [bub0 isEqualToString:@"主色"] ? AOnPrimary() : AText();
    }
    NSAttributedString *rich = m.text.length ? ARichText(m.text, fs, bodyColor, lm) : nil;
    BOOL hasSteps = (m.steps.count > 0 || m.fileName.length > 0 || m.filePath.length > 0);
    CGFloat th = m.text.length ? ARichHeight(rich, bw - 24)
                               : (hasSteps ? 0 : ATextHeight(@"…", bw - 24, fs, lm));
    c.body.frame = CGRectMake(12, y, bw - 24, th);
    if (m.text.length) {
        c.body.attributedText = rich;
    } else if (hasSteps) {
        c.body.attributedText = nil;      /* 只有动作时留空，不拿三个点遮住 */
    } else {
        c.body.attributedText = [[NSAttributedString alloc] initWithString:@"…"
                                                               attributes:AAttrs(fs, ASub(), lm)];
    }
    CGFloat bh = y + th + 12;
    c.bubble.frame = CGRectMake(bx, 4, bw, bh);
    UIColor *bg;
    if (isUser) {
        NSString *bub = [st str:@"ui.bubble"];
        if ([bub isEqualToString:@"深灰"]) bg = ASurfaceHigh();
        else if ([bub isEqualToString:@"描边"]) bg = [ASurfaceHigh() colorWithAlphaComponent:0.5];
        else bg = APrimary();
    } else {
        bg = ASurfaceHigh();
    }
    c.bubble.backgroundColor = bg;
    CGFloat realRad = MIN(rad, MIN(bh, bw) / 2.0);
    c.bubble.layer.cornerRadius = realRad;
    c.bubble.layer.cornerCurve = kCACornerCurveCircular;
    c.bubble.layer.masksToBounds = YES;

    // 头像
    c.avatar.hidden = !avOn;
    if (avOn) {
        c.avatar.frame = CGRectMake(isUser ? w - 12 - 30 : 12, 4, 30, 30);
        UIImage *aiSym = [UIImage systemImageNamed:@"sparkles"];
        UIImage *aiImg = nil;
        NSString *aiPath = [st str:@"ai.avatar"];
        if (aiPath.length && [[NSFileManager defaultManager] fileExistsAtPath:aiPath]) {
            aiImg = [UIImage imageWithContentsOfFile:aiPath];
        }
        if (!aiImg) aiImg = [UIImage imageNamed:@"ai-avatar"];
        c.avatar.contentMode = UIViewContentModeScaleAspectFill;
        c.avatar.clipsToBounds = YES;
        if (isUser) {
            NSString *uurl = AbsoluteURL(STR([LGSession user][@"avatar"]));
            UIImage *uimg = [self avatarImageFor:uurl];
            c.avatar.image = uimg ?: [UIImage systemImageNamed:@"person.fill"];
            c.avatar.tintColor = AText();
            c.avatar.backgroundColor = ASurfaceHigh();
            c.onAvatarLongPress = nil;
        } else {
            c.avatar.image = aiImg ?: aiSym;
            c.avatar.contentMode = aiImg ? UIViewContentModeScaleAspectFill : UIViewContentModeCenter;
            c.avatar.tintColor = APrimary();
            c.avatar.backgroundColor = aiImg ? [APrimary() colorWithAlphaComponent:0.10] : [APrimary() colorWithAlphaComponent:0.14];
            __weak AChatController *wself = self;
            c.onAvatarLongPress = ^{ [wself pickAiAvatar]; };
        }
    }

    // meta
    NSMutableArray *parts = [NSMutableArray array];
    if ([st flag:@"ui.timestamp"]) [parts addObject:ATimeText(m.stamp)];
    if ([st flag:@"ui.latency"] && m.latency > 0) [parts addObject:[NSString stringWithFormat:@"%.1fs", m.latency]];
    if ([st flag:@"ui.tokens"] && m.tokens > 0) [parts addObject:[NSString stringWithFormat:@"≈%ld tk", (long)m.tokens]];
    if (m.failed) [parts addObject:@"失败"];
    c.meta.text = [parts componentsJoinedByString:@" · "];
    c.meta.textColor = m.failed ? [UIColor colorWithRed:1 green:0.6 blue:0.6 alpha:1] : ASub();
    c.meta.textAlignment = isUser ? NSTextAlignmentRight : NSTextAlignmentLeft;
    c.meta.frame = CGRectMake(isUser ? w - 12 - 220 : bx + 4, 4 + bh + 2, 220, 12);

    __weak AChatController *ws = self;
    c.onLongPress = ^{
        UIPasteboard.generalPasteboard.string = m.text ?: @"";
        if ([[AStore shared] flag:@"behavior.copyBubble"]) AToast(@"已复制");
    };
    c.onStepsTap = ^{
        AChatController *sc = ws;
        if (!sc) return;
        NSMutableString *d = [NSMutableString string];
        for (NSString *ln in m.stepLogs) {
            [d appendFormat:@"%@\n\n", ln];
            if (d.length > 6000) { [d appendString:@"…（后面省略）"]; break; }
        }
        if (!d.length) {
            for (NSString *ln in m.steps) [d appendFormat:@"%@\n", AStepBody(ln)];
        }
        UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"这一步到底做了什么"
                                                                   message:d
                                                            preferredStyle:UIAlertControllerStyleAlert];
        [ac addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleCancel handler:nil]];
        [sc presentViewController:ac animated:YES completion:nil];
    };
    c.onReasonTap = ^{
        if (!showR) return;
        if ([ws.collapsed containsObject:@(ip.row)]) [ws.collapsed removeObject:@(ip.row)];
        else [ws.collapsed addObject:@(ip.row)];
        [ws.table reloadRowsAtIndexPaths:@[ ip ] withRowAnimation:UITableViewRowAnimationFade];
    };
    return c;
}

- (void)scrollBottom:(BOOL)animated {
    NSInteger n = (NSInteger)_conv.msgs.count;
    if (n == 0) return;
    NSIndexPath *ip = [NSIndexPath indexPathForRow:n - 1 inSection:0];
    [_table scrollToRowAtIndexPath:ip atScrollPosition:UITableViewScrollPositionBottom animated:animated];
}

#pragma mark 菜单

- (UIImage *)avatarImageFor:(NSString *)url {
    if (!url.length) return nil;
    static NSCache *cache = nil;
    static NSMutableDictionary *loading = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        cache = [NSCache new];
        cache.countLimit = 40;
        loading = [NSMutableDictionary dictionary];
    });
    UIImage *hit = [cache objectForKey:url];
    if (hit) return hit;
    if (!loading[url]) {
        loading[url] = @YES;
        __weak AChatController *ws = self;
        NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithURL:[NSURL URLWithString:url]
            completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
            if (data.length) {
                UIImage *img = [UIImage imageWithData:data];
                if (img) {
                    [cache setObject:img forKey:url];
                    dispatch_async(dispatch_get_main_queue(), ^{
                        AChatController *s2 = ws;
                        if (!s2) return;
                        [loading removeObjectForKey:url];
                        [s2.table reloadData];
                    });
                    return;
                }
            }
            [loading removeObjectForKey:url];
        }];
        [t resume];
    }
    return nil;
}

- (void)pickAiAvatar {
    [self.view endEditing:YES];
    UIImagePickerController *p = [UIImagePickerController new];
    p.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    p.delegate = self;
    p.modalPresentationStyle = UIModalPresentationFullScreen;
    UIViewController *host = self.navigationController ?: self;
    [host presentViewController:p animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<NSString *,id> *)info {
    UIImage *img = info[UIImagePickerControllerOriginalImage];
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!img) return;
    UIImage *small = LGDownscaleImage(img, 512);
    NSString *dir = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSString *path = [dir stringByAppendingPathComponent:@"ai_avatar.png"];
    NSData *png = UIImagePNGRepresentation(small);
    if (png) {
        [png writeToFile:path atomically:YES];
        [[AStore shared] set:path for:@"ai.avatar"];
        [_table reloadData];
        AToast(@"AI 头像已换");
    }
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)topLeftTapped {
    if (self.embedded && self.navigationController) {
        [self.view endEditing:YES];
        [self.navigationController popViewControllerAnimated:YES];
        return;
    }
    [self openDrawer];
}

- (void)openDrawer {
    [self.view endEditing:YES];
    UIWindow *w = UIApplication.sharedApplication.keyWindow;
    ADrawer *d = [[ADrawer alloc] initWithFrame:w.bounds];
    __weak AChatController *ws = self;
    [d setCurrentConv:_conv];
    d.onPick = ^(AConv *c) { [ws openConv:c]; };
    d.onNew = ^{ [ws newConv]; };
    d.onSettings = ^{ [ws openSettings]; };
    d.onDelete = ^(AConv *c) {
        [[AStore shared] removeConv:c];
        if ([ws.conv.cid isEqualToString:c.cid]) {
            AConv *first = [AStore shared].convs.firstObject;
            if (first) [ws openConv:first];
            else [ws newConv];
        }
    };
    [w addSubview:d];
    [d show];
}

- (void)openConv:(AConv *)c {
    [self loadConv:c];
    [_table reloadData];
}

- (void)newConv {
    AConv *c = [[AStore shared] createConv];
    [self loadConv:c];
    [_table reloadData];
}

- (void)openSettings {
    ASettingsController *s = [ASettingsController new];
    __weak AChatController *ws = self;
    s.onClose = ^{
        [ws refreshChips];
        [ws refreshTitle];
        [ws refreshBackdrop];
        [ws refreshAIName];
        [ws.table reloadData];
        [ws.view setNeedsLayout];
        [ws.view layoutIfNeeded];
    };
    s.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:s animated:YES completion:nil];
}

@end
