#import "LGUmbrella.h"

#pragma mark - 单个接口调用页

@implementation APIRequestViewController

- (instancetype)initWithEntry:(NSDictionary *)entry {
    self = [super init];
    if (self) { _entry = [entry copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.tag = 801;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scroll];

    UIButton *back = BTN(CGRectMake(6, 48, 44, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [scroll addSubview:back];
    [scroll addSubview:LBL(CGRectMake(52, 54, w - 120, 30), STR(self.entry[@"path"]), 20, UIFontWeightBold, M3OnSurface())];

    UISegmentedControl *method = [[UISegmentedControl alloc] initWithItems:@[@"GET", @"POST"]];
    method.frame = CGRectMake(16, 96, 140, 32);
    method.selectedSegmentIndex = [self.entry[@"get"] boolValue] ? 0 : 1;
    method.tag = 802;
    [scroll addSubview:method];

    CGFloat y = 142;
    self.fields = [NSMutableArray array];
    NSArray *names = self.entry[@"fields"];
    if (!names.count) {
        [scroll addSubview:LBL(CGRectMake(16, y, w - 32, 20), @"该接口不需要参数", 12, UIFontWeightRegular, M3Variant())];
        y += 34;
    }
    for (NSString *name in names) {
        UILabel *label = LBL(CGRectMake(16, y, w - 32, 16), name, 11, UIFontWeightSemibold, M3Primary());
        [scroll addSubview:label];
        UITextField *field = FIELD(CGRectMake(16, y + 18, w - 32, 42), [NSString stringWithFormat:@"%@（可留空）", name], NO);
        field.tag = 900 + self.fields.count;
        field.delegate = self;
        [scroll addSubview:field];
        [self.fields addObject:@{@"name": name, @"field": field}];
        y += 70;
    }

    UIButton *run = FILLED(CGRectMake(16, y, w - 32, 48), @"执行请求", self, @selector(runTapped));
    [scroll addSubview:run];
    y += 64;

    UILabel *resultTitle = LBL(CGRectMake(16, y, w - 32, 20), @"返回结果", 12, UIFontWeightSemibold, M3Variant());
    [scroll addSubview:resultTitle];
    y += 24;

    UITextView *output = [[UITextView alloc] initWithFrame:CGRectMake(12, y, w - 24, 320)];
    output.tag = 803;
    output.backgroundColor = M3Container();
    output.textColor = M3OnSurface();
    output.font = [UIFont fontWithName:@"Menlo" size:11] ?: [UIFont systemFontOfSize:11];
    output.text = @"等待执行…";
    output.editable = NO;
    output.layer.cornerRadius = 16;
    output.layer.cornerCurve = kCACornerCurveContinuous;
    output.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [scroll addSubview:output];
    y += 332;
    scroll.contentSize = CGSizeMake(w, y + 40);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self.view viewWithTag:801].frame = self.view.bounds;
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)runTapped {
    [self.view endEditing:YES];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    for (NSDictionary *item in self.fields) {
        NSString *text = [item[@"field"] text];
        if (!text.length) { continue; }
        NSString *name = item[@"name"];
        if ([name isEqualToString:@"ids"] || [name isEqualToString:@"members"] || [name isEqualToString:@"mentions"]) {
            NSMutableArray *list = [NSMutableArray array];
            for (NSString *part in [text componentsSeparatedByString:@","]) {
                NSString *trimmed = [part stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if (!trimmed.length) { continue; }
                [list addObject:@([trimmed integerValue])];
            }
            body[name] = list;
        } else if ([name isEqualToString:@"all"] || [name isEqualToString:@"force"] || [name isEqualToString:@"ok"] || [name isEqualToString:@"on"]) {
            body[name] = @([text boolValue]);
        } else if ([name isEqualToString:@"gid"] || [name isEqualToString:@"to"] || [name isEqualToString:@"uid"] || [name isEqualToString:@"id"] ||
                   [name isEqualToString:@"mid"] || [name isEqualToString:@"pid"] || [name isEqualToString:@"cid"] ||
                   [name isEqualToString:@"fid"] || [name isEqualToString:@"comment_id"] || [name isEqualToString:@"reply_to"] ||
                   [name isEqualToString:@"packId"] || [name isEqualToString:@"packid"]) {
            body[name] = @([text integerValue]);
        } else if ([name isEqualToString:@"share"] || [name isEqualToString:@"settings"] || [name isEqualToString:@"permissions"] ||
                   [name isEqualToString:@"stickers"] || [name isEqualToString:@"urls"] || [name isEqualToString:@"mute"] ||
                   [name isEqualToString:@"pinned"]) {
            id json = [NSJSONSerialization JSONObjectWithData:[text dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
            body[name] = json ? json : text;
        } else {
            body[name] = text;
        }
    }
    UISegmentedControl *method = (UISegmentedControl *)[self.view viewWithTag:802];
    NSString *path = STR(self.entry[@"path"]);
    UITextView *output = (UITextView *)[self.view viewWithTag:803];
    output.text = @"请求中…";
    __weak typeof(self) weakSelf = self;
    void (^done)(NSDictionary *, NSError *) = ^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) {
                output.text = [NSString stringWithFormat:@"请求失败\n%@", error.localizedDescription];
                return;
            }
            NSData *data = [NSJSONSerialization dataWithJSONObject:json ?: @{} options:NSJSONWritingPrettyPrinted error:nil];
            NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            output.text = text.length ? text : @"(空响应)";
        });
    };
    if (method.selectedSegmentIndex == 0) { [LGAPI get:path completion:done]; }
    else { [LGAPI post:path body:body completion:done]; }
}

@end
