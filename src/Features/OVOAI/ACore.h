#import <UIKit/UIKit.h>

#ifdef __cplusplus
extern "C" {
#endif
int  AFCrashGuardBegin(void);   /* 0 = 正常进入，非 0 = 已拦下崩溃 */
void AFCrashGuardEnd(void);
int  AFCrashGuardSig(void);     /* 被拦下的信号值 */
#ifdef __cplusplus
}
#endif

/* ---------- 颜色 ---------- */
UIColor *ASurface(void);
UIColor *ASurfaceHigh(void);
UIColor *ASurfaceTop(void);
UIColor *APrimary(void);
UIColor *AOnPrimary(void);
UIColor *AText(void);
UIColor *ASub(void);
UIColor *AOutline(void);
UIColor *AAccent(void);          // 设置里可换的强调色

/* ---------- 小工具 ---------- */
UILabel *ALabel(CGRect f, NSString *t, CGFloat size, UIFontWeight w, UIColor *c);
void ARound(UIView *v, CGFloat r);
NSString *ATimeText(double stamp);
NSString *AEstimateTokens(NSString *s);
void AToast(NSString *msg);   // 轻提示
void AHUD(NSString *text, BOOL show);   // 居中加载框

/* ---------- 数据 ---------- */
@interface AMsg : NSObject
@property (nonatomic, copy) NSString *role;        // user / assistant / system
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *reasoning;   // 思考过程（有的模型会给）
@property (nonatomic, assign) double stamp;
@property (nonatomic, assign) double latency;      // 秒
@property (nonatomic, assign) NSInteger tokens;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) BOOL thinks;    // 这条回复生成时是否开了深度思考
@property (nonatomic, strong) NSMutableArray<NSString *> *steps;  // Agent 模式的灰字步骤
@property (nonatomic, strong) NSMutableArray<NSString *> *stepLogs; // 每步的完整指令/结果（点开看）
@property (nonatomic, copy) NSString *imagePath;    // 这条消息带的图片（本地路径）
@property (nonatomic, copy) NSString *filePath;     // 这条消息带的文件（本地路径）
@property (nonatomic, copy) NSString *fileName;
@end

@interface AConv : NSObject
@property (nonatomic, copy) NSString *cid;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSMutableArray<AMsg *> *msgs;
@end

@interface AStore : NSObject
+ (instancetype)shared;
@property (nonatomic, strong) NSMutableArray<AConv *> *convs;
@property (nonatomic, copy) NSString *lastCID;
- (AConv *)createConv;
- (void)save;
- (void)removeConv:(AConv *)c;
- (AConv *)convWithCID:(NSString *)cid;
- (id)get:(NSString *)k;
- (BOOL)flag:(NSString *)k;
- (double)num:(NSString *)k;
- (NSString *)str:(NSString *)k;
- (void)set:(id)v for:(NSString *)k;
- (long)settingCount;
@end

/* 设置表：@{@"title":分组名, @"rows":@[ @{@"k":key, @"t":标题, @"type":switch/slider/text/choice,
   @"def":默认值, @"min":最小, @"max":最大, @"opts":@[选项...], @"note":说明} ]} */
NSArray *ASettingGroups(void);
NSString *ASaneText(NSString *s, NSUInteger maxLen);   // 去掉控制字符/乱码并截断
NSString *AImDescribe(NSString *path);                 // 本机识别图片：类别 + 图上文字
NSDictionary *ASettingRow(NSString *key);

/* ---------- 底部面板 ---------- */
@interface ASheet : UIView
+ (void)options:(NSArray<NSString *> *)opts
          title:(NSString *)title
        current:(NSInteger)cur
           pick:(void (^)(NSInteger idx))pick;

+ (void)list:(NSArray<NSString *> *)items
       title:(NSString *)title
     current:(NSInteger)cur
        pick:(void (^)(NSInteger idx))pick;

+ (void)input:(NSString *)title
        value:(NSString *)value
       secure:(BOOL)secure
    multiline:(BOOL)multiline
         done:(void (^)(NSString *text))done;
@end

/* ---------- 网络 ---------- */
@interface AChatClient : NSObject
- (NSTimeInterval)idleSeconds;    // 距离上一次收到数据过了多久
- (void)sendMessages:(NSArray<AMsg *> *)msgs
               tools:(NSArray *)tools
             rawTail:(NSArray *)rawTail
             onDelta:(void (^)(NSString *, NSString *))onDelta
             onTools:(void (^)(NSArray *calls, NSString *preamble))onTools
              onDone:(void (^)(NSString *))onDone;
- (void)sendMessages:(NSArray<AMsg *> *)msgs
             onDelta:(void (^)(NSString *content, NSString *reasoning))onDelta
              onDone:(void (^)(NSString *error))onDone;
- (void)cancel;
@property (nonatomic, assign) BOOL busy;
@end

/* 拉取接口支持的模型列表（GET {base}/models） */
@interface AModels : NSObject
+ (void)fetch:(void (^)(NSArray<NSString *> *ids, NSString *error))done;
@end

/* 联网搜索（真去抓搜索结果，抓不到会如实返回空） */
@interface AWebSearch : NSObject
+ (void)search:(NSString *)query done:(void (^)(NSArray<NSDictionary *> *items))done;
@end

/* ---------- 相册选图 ---------- */
@interface APhotoSheet : NSObject
+ (void)presentFrom:(UIViewController *)host pick:(void (^)(UIImage *img))pick
             cancel:(void (^)(void))cancel;
@end

/* ---------- Agent（让 AI 动手机：开网页 / 手电筒 / 相机 / 蓝牙 / 定位 / 剪贴板 / 震动 / 电量） ---------- */
@interface AAgent : NSObject
+ (instancetype)shared;
@property (nonatomic, weak) UIViewController *host;   // 用来弹出相机、浏览器等
@property (nonatomic, copy) void (^log)(NSString *line);   // 每次动作给一行灰字
@property (nonatomic, copy) void (^onFetchResult)(NSString *url, NSInteger code, NSString *body);
@property (nonatomic, assign) NSInteger inflight;              // 还在跑的请求数
+ (NSString *)actionPrompt;                        // 追加给模型的可用动作说明
+ (NSString *)visibleText:(NSString *)s;           // 去掉 [[ACT:...]] 标签后的正文
- (void)reset;
- (void)scan:(NSString *)full;
+ (NSArray<NSDictionary *> *)toolSchemas;                     // OpenAI 兼容工具定义
- (NSString *)callAction:(NSString *)act arg:(NSString *)arg; // 真执行一个动作，返回结果描述
- (void)callAction:(NSString *)act arg:(NSString *)arg done:(void (^)(NSString *result))done;                     // 扫描模型输出，执行新出现的动作
+ (BOOL)autoRunForUser:(NSString *)user reply:(NSString *)reply;   // 模型没写标签时兜底判断
+ (NSArray<NSDictionary *> *)catalog;              // 能力清单
@end

/* ---------- 意图决策（接口不支持工具调用时用） ---------- */
@interface APlanner : NSObject
+ (void)plan:(NSString *)user reply:(NSString *)reply done:(void (^)(NSArray *acts, NSString *err))done;
@end

/* ---------- 内网 Web 服务 ---------- */
@interface AWebServer : NSObject
+ (instancetype)shared;
- (BOOL)running;
- (BOOL)start:(NSInteger)port root:(NSString *)root error:(NSString **)err;
- (void)stop;
- (NSString *)lanURL;
- (NSString *)statusText;
@end

/* ---------- 后台保活 ---------- */
@interface AKeepAlive : NSObject
+ (instancetype)shared;
- (void)begin:(NSString *)why;   // 计数式开启：切后台也能继续跑
- (void)end;
@end

/* ---------- 页面 ---------- */
@interface ASettingsController : UIViewController
@property (nonatomic, copy) void (^onClose)(void);
@end

@interface AChatController : UIViewController
@property (nonatomic, strong) AConv *conv;
@property (nonatomic) BOOL embedded;   /* 内嵌到聊天软件：顶栏换成返回+历史 */
- (void)loadConv:(AConv *)c;
@end
