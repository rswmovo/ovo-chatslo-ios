#import <UIKit/UIKit.h>
@interface GroupTodoViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *todos;
- (instancetype)initWithGid:(NSInteger)gid;
@end

@interface GroupPollViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *polls;
- (instancetype)initWithGid:(NSInteger)gid;
@end
#import <UIKit/UIKit.h>

@interface VaccHomeViewController : UIViewController <UIScrollViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, assign) NSInteger uid;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) NSDictionary *account;
@property (nonatomic, strong) NSArray *videos;
@property (nonatomic, strong) UIButton *followButton;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, copy) NSString *pickerKind;
- (instancetype)initWithUid:(NSInteger)uid;
@end
#import <AVFoundation/AVFoundation.h>
#import <WebKit/WebKit.h>
#import <CommonCrypto/CommonCryptor.h>
#import <CommonCrypto/CommonDigest.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <Photos/Photos.h>
#import <PhotosUI/PhotosUI.h>
#import <Speech/Speech.h>
#import <UserNotifications/UserNotifications.h>

static void LGAddHeader(id target, UIViewController *vc, NSString *title);

#pragma mark - 常量

static NSString *const kAPIBase = @"https://chatluo.rf.gd/0.php/api";
static NSString *const kOrigin  = @"https://chatluo.rf.gd";

@class AccountViewController;
@class LGVideoTagViewController;
static NSArray *LGTagsFromMoment(NSDictionary *moment);
static NSString *LGContentWithoutTags(NSString *content);

@interface LGUploadHUD : UIView
+ (instancetype)showInView:(UIView *)view totalBytes:(NSUInteger)total;
- (void)updateProgress:(double)progress;
- (void)finishSuccess:(BOOL)success message:(NSString *)message;
@end

@interface LGKeyboardKeeper : NSObject
@property (nonatomic, weak) UIView *target;
@property (nonatomic, assign) CGFloat gap;
+ (instancetype)keep:(UIView *)target gap:(CGFloat)gap;
@end
@class VaccViewController;
static NSString *LGMeId(void);
static NSString *LGTimeText(double ts);

@interface LGLegalTextPresenter : NSObject
+ (void)presentFrom:(UIViewController *)host;
@end
static NSString *LGCommentAvatarURL(NSString *uid);
static void LGToast(NSString *text);
static void LGUploadImageProgress(UIImage *image, void (^progress)(double), void (^done)(NSString *url));
static void LGUploadFileProgress(NSData *data, NSString *filename, NSString *mime,
                                 void (^progress)(double value), void (^done)(NSString *url));
static NSString *LGUploadLastError(void);

#pragma mark - Material 3 调色板

static UIColor *LGAdaptive(UIColor *light, UIColor *dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *trait) {
        return trait.userInterfaceStyle == UIUserInterfaceStyleLight ? light : dark;
    }];
}

static BOOL LGDynamicColor(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.dynamicColor"] == 1;
}

static UIColor *LGSeedColor(void) {
    NSString *hex = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.seed"];
    if (hex.length != 7 || ![hex hasPrefix:@"#"]) { hex = @"#6D4CC8"; }
    unsigned int value = 0;
    [[NSScanner scannerWithString:[hex substringFromIndex:1]] scanHexInt:&value];
    return [UIColor colorWithRed:((value >> 16) & 0xFF) / 255.0
                            green:((value >> 8) & 0xFF) / 255.0
                             blue:(value & 0xFF) / 255.0 alpha:1.0];
}

static void LGRGB2HSL(CGFloat r, CGFloat g, CGFloat b, CGFloat *h, CGFloat *sat, CGFloat *l) {
    CGFloat maxV = MAX(r, MAX(g, b)), minV = MIN(r, MIN(g, b));
    CGFloat delta = maxV - minV;
    CGFloat light = (maxV + minV) / 2;
    CGFloat hue = 0, s = 0;
    if (delta > 0.0001) {
        s = light > 0.5 ? delta / (2 - maxV - minV) : delta / (maxV + minV);
        if (maxV == r) { hue = (g - b) / delta + (g < b ? 6 : 0); }
        else if (maxV == g) { hue = (b - r) / delta + 2; }
        else { hue = (r - g) / delta + 4; }
        hue /= 6;
    }
    *h = hue; *sat = s; *l = light;
}

static UIColor *LGHSL(CGFloat h, CGFloat s, CGFloat l) {
    if (s < 0.0001) { return [UIColor colorWithWhite:l alpha:1.0]; }
    CGFloat q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    CGFloat p = 2 * l - q;
    CGFloat r = fabs(h + 1.0 / 3), g = h, b = fabs(h - 1.0 / 3);
    NSArray *(^comp)(CGFloat) = ^NSArray *(CGFloat t) {
        if (t < 1.0 / 6) { return @[@(p + (q - p) * 6 * t)]; }
        if (t < 0.5) { return @[@(q)]; }
        if (t < 2.0 / 3) { return @[@(p + (q - p) * 6 * (2.0 / 3 - t))]; }
        return @[@(p)];
    };
    CGFloat rr = [comp(r)[0] doubleValue], gg = [comp(g)[0] doubleValue], bb = [comp(b)[0] doubleValue];
    return [UIColor colorWithRed:rr green:gg blue:bb alpha:1.0];
}

static UIColor *LGTone(CGFloat satFactor, CGFloat lightL, CGFloat darkL) {
    if (!LGDynamicColor()) { return nil; }
    CGFloat h = 0.72, sat = 0.5, l = 0.54;
    LGRGB2HSL(0, 0, 0, &h, &sat, &l);
    CGColorRef cg = LGSeedColor().CGColor;
    const CGFloat *comps = CGColorGetComponents(cg);
    LGRGB2HSL(comps[0], comps[1], comps[2], &h, &sat, &l);
    CGFloat sat2 = MIN(MAX(sat * satFactor, satFactor * 0.12), 0.62);
    return LGAdaptive(LGHSL(h, sat2, lightL), LGHSL(h, MIN(sat2, 0.42), darkL));
}

static UIColor *M3Surface(void) {
    UIColor *d = LGTone(0.16, 0.975, 0.075);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.976 green:0.965 blue:0.996 alpha:1.0],
                      [UIColor colorWithRed:0.071 green:0.067 blue:0.082 alpha:1.0]);
}
static UIColor *M3Container(void) {
    UIColor *d = LGTone(0.22, 0.945, 0.135);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.945 green:0.933 blue:0.976 alpha:1.0],
                      [UIColor colorWithRed:0.129 green:0.125 blue:0.149 alpha:1.0]);
}
static UIColor *M3High(void) {
    UIColor *d = LGTone(0.28, 0.905, 0.180);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.910 green:0.894 blue:0.953 alpha:1.0],
                      [UIColor colorWithRed:0.169 green:0.165 blue:0.192 alpha:1.0]);
}
static UIColor *M3Primary(void) {
    UIColor *d = LGTone(1.0, 0.42, 0.76);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.427 green:0.298 blue:0.784 alpha:1.0],
                      [UIColor colorWithRed:0.796 green:0.737 blue:1.000 alpha:1.0]);
}
static UIColor *M3PrimaryContainer(void) {
    UIColor *d = LGTone(0.55, 0.885, 0.300);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.882 green:0.843 blue:1.000 alpha:1.0],
                      [UIColor colorWithRed:0.310 green:0.216 blue:0.545 alpha:1.0]);
}
static UIColor *M3OnSurface(void) {
    UIColor *d = LGTone(0.18, 0.110, 0.905);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.106 green:0.090 blue:0.157 alpha:1.0],
                      [UIColor colorWithRed:0.902 green:0.882 blue:0.914 alpha:1.0]);
}
static UIColor *M3Variant(void) {
    UIColor *d = LGTone(0.14, 0.400, 0.770);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.373 green:0.345 blue:0.424 alpha:1.0],
                      [UIColor colorWithRed:0.792 green:0.769 blue:0.816 alpha:1.0]);
}

#pragma mark - 多语言

static NSString *LGLanguage(void) {
    NSString *code = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.lang"];
    return code.length ? code : @"zh-Hans";
}

static NSString *LGT(NSString *zh) {
    NSString *code = LGLanguage();
    if (!zh.length || [code isEqualToString:@"zh-Hans"]) { return zh; }
    
    static NSDictionary *table = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = @{
            @"聊天":      @[@"聊天", @"聊天", @"Chats", @"チャット", @"الرسائل", @"채팅", @"Discussions", @"Chats", @"Chats", @"Чаты"],
            @"视频":      @[@"视频", @"视频", @"Video", @"動画", @"فيديو", @"동영상", @"Vidéos", @"Videos", @"Vídeos", @"Видео"],
            @"搜索":      @[@"搜索", @"搜索", @"Search", @"検索", @"بحث", @"검색", @"Recherche", @"Suche", @"Buscar", @"Поиск"],
            @"消息":      @[@"消息", @"消息", @"Alerts", @"通知", @"تنبيهات", @"알림", @"Alertes", @"Hinweise", @"Avisos", @"Оповещения"],
            @"我的":      @[@"我的", @"我的", @"Me", @"マイページ", @"أنا", @"내 정보", @"Moi", @"Ich", @"Yo", @"Я"],
            @"返回":      @[@"返回", @"返回", @"Back", @"戻る", @"رجوع", @"뒤로", @"Retour", @"Zurück", @"Atrás", @"Назад"],
            @"关闭":      @[@"关闭", @"关闭", @"Close", @"閉じる", @"إغلاق", @"닫기", @"Fermer", @"Schließen", @"Cerrar", @"Закрыть"],
            @"取消":      @[@"取消", @"取消", @"Cancel", @"キャンセル", @"إلغاء", @"취소", @"Annuler", @"Abbrechen", @"Cancelar", @"Отмена"],
            @"确定":      @[@"确定", @"确定", @"OK", @"OK", @"موافق", @"확인", @"OK", @"OK", @"Aceptar", @"ОК"],
            @"保存":      @[@"保存", @"保存", @"Save", @"保存", @"حفظ", @"저장", @"Enregistrer", @"Speichern", @"Guardar", @"Сохранить"],
            @"删除":      @[@"删除", @"删除", @"Delete", @"削除", @"حذف", @"삭제", @"Supprimer", @"Löschen", @"Eliminar", @"Удалить"],
            @"加载中…":   @[@"加载中…", @"加载中…", @"Loading…", @"読み込み中…", @"جارٍ التحميل…", @"불러오는 중…", @"Chargement…", @"Lädt…", @"Cargando…", @"Загрузка…"],
            @"发送":      @[@"发送", @"发送", @"Send", @"送信", @"إرسال", @"보내기", @"Envoyer", @"Senden", @"Enviar", @"Отправить"],
            @"发布":      @[@"发布", @"发布", @"Publish", @"公開", @"نشر", @"게시", @"Publier", @"Veröffentlichen", @"Publicar", @"Опубликовать"],
            @"界面美化":  @[@"介面美化", @"界面美化", @"Appearance", @"外観", @"المظهر", @"모양", @"Apparence", @"Erscheinungsbild", @"Apariencia", @"Оформление"],
            @"更换字体":  @[@"更換字體", @"更换字体", @"Font", @"フォント", @"الخط", @"글꼴", @"Police", @"Schrift", @"Fuente", @"Шрифт"],
            @"更方便、更安全的聊天": @[@"更方便、更安全的聊天", @"更方便、更安全的聊天", @"Chat that is easier and safer", @"もっと便利で安全なチャット", @"محادثة أسهل وأكثر أمانًا", @"더 편리하고 안전한 채팅", @"Un chat plus simple et plus sûr", @"Bequemer und sicherer chatten", @"Chat más fácil y seguro", @"Удобнее и безопаснее общаться"],
            @"关于":      @[@"關於", @"关于", @"About", @"このアプリについて", @"حول", @"정보", @"À propos", @"Über", @"Acerca de", @"О приложении"],
            @"语言":      @[@"語言", @"语言", @"Language", @"言語", @"اللغة", @"언어", @"Langue", @"Sprache", @"Idioma", @"Язык"],
            @"主题":      @[@"主題", @"主题", @"Theme", @"テーマ", @"السمة", @"테마", @"Thème", @"Design", @"Tema", @"Тема"],
            @"深色":      @[@"深色", @"深色", @"Dark", @"ダーク", @"داكن", @"어둡게", @"Sombre", @"Dunkel", @"Oscuro", @"Тёмная"],
            @"浅色":      @[@"淺色", @"浅色", @"Light", @"ライト", @"فاتح", @"밝게", @"Clair", @"Hell", @"Claro", @"Светлая"],
            @"跟随系统":  @[@"跟隨系統", @"跟随系统", @"System", @"システム", @"النظام", @"시스템", @"Système", @"System", @"Sistema", @"Системная"],
            @"黑名单":    @[@"黑名單", @"黑名单", @"Blocklist", @"ブロック", @"القائمة السوداء", @"차단 목록", @"Bloqués", @"Blockiert", @"Bloqueados", @"Заблокированные"],
            @"每日签到":  @[@"每日簽到", @"每日签到", @"Check-in", @"デイリーチェックイン", @"تسجيل يومي", @"일일 출석", @"Pointage", @"Check-in", @"Registro diario", @"Ежедневная отметка"],
            @"公告":      @[@"公告", @"公告", @"Announcements", @"お知らせ", @"إعلانات", @"공지", @"Annonces", @"Ankündigungen", @"Anuncios", @"Объявления"],
            @"修改密码":  @[@"修改密碼", @"修改密码", @"Password", @"パスワード", @"كلمة المرور", @"비밀번호", @"Mot de passe", @"Passwort", @"Contraseña", @"Пароль"],
            @"贡献者":    @[@"貢獻者", @"贡献者", @"Contributors", @"コントリビューター", @"المساهمون", @"기여자", @"Contributeurs", @"Mitwirkende", @"Colaboradores", @"Участники"],
            @"我的资料":  @[@"我的資料", @"我的资料", @"My profile", @"プロフィール", @"ملفي", @"내 프로필", @"Mon profil", @"Mein Profil", @"Mi perfil", @"Мой профиль"],
            @"我的视频号": @[@"我的視頻號", @"我的视频号", @"My channel", @"マイチャンネル", @"قناتي", @"내 채널", @"Ma chaîne", @"Mein Kanal", @"Mi canal", @"Мой канал"],
            @"表情商店":  @[@"表情商店", @"表情商店", @"Stickers", @"スタンプ", @"الملصقات", @"스티커", @"Stickers", @"Sticker", @"Stickers", @"Стикеры"],
            @"登录":      @[@"登入", @"登录", @"Sign in", @"ログイン", @"تسجيل الدخول", @"로그인", @"Connexion", @"Anmelden", @"Iniciar sesión", @"Войти"],
            @"注册":      @[@"註冊", @"注册", @"Sign up", @"登録", @"إنشاء حساب", @"가입", @"S’inscrire", @"Registrieren", @"Registrarse", @"Регистрация"],
            @"账号":      @[@"帳號", @"账号", @"Account", @"アカウント", @"الحساب", @"계정", @"Compte", @"Konto", @"Cuenta", @"Аккаунт"],
            @"密码":      @[@"密碼", @"密码", @"Password", @"パスワード", @"كلمة المرور", @"비밀번호", @"Mot de passe", @"Passwort", @"Contraseña", @"Пароль"],
            @"游客模式":  @[@"訪客模式", @"游客模式", @"Guest mode", @"ゲストモード", @"وضع الزائر", @"게스트 모드", @"Mode invité", @"Gastmodus", @"Modo invitado", @"Гостевой режим"],
            @"退出登录":  @[@"登出", @"退出登录", @"Sign out", @"ログアウト", @"تسجيل الخروج", @"로그아웃", @"Déconnexion", @"Abmelden", @"Cerrar sesión", @"Выйти"],
            @"拉入黑名单": @[@"加入黑名單", @"拉入黑名单", @"Block", @"ブロックする", @"حظر", @"차단", @"Bloquer", @"Blockieren", @"Bloquear", @"Заблокировать"],
            @"删除好友":  @[@"刪除好友", @"删除好友", @"Remove friend", @"友だちを削除", @"إزالة صديق", @"친구 삭제", @"Retirer l’ami", @"Freund entfernen", @"Eliminar amigo", @"Удалить друга"],
            @"聊天设置":  @[@"聊天設定", @"聊天设置", @"Chat settings", @"チャット設定", @"إعدادات المحادثة", @"채팅 설정", @"Réglages de discussion", @"Chat-Einstellungen", @"Ajustes de chat", @"Настройки чата"],
            @"查看对方资料": @[@"查看對方資料", @"查看对方资料", @"Contact profile", @"相手のプロフィール", @"ملف الطرف الآخر", @"상대 프로필", @"Profil du contact", @"Kontaktprofil", @"Perfil del contacto", @"Профиль собеседника"],
            @"消息免打扰": @[@"訊息勿擾", @"消息免打扰", @"Mute", @"通知オフ", @"كتم", @"알림 끄기", @"Silencieux", @"Stummschalten", @"Silenciar", @"Без звука"],
            @"置顶会话":  @[@"置頂對話", @"置顶会话", @"Pin chat", @"ピン留め", @"تثبيت", @"상단 고정", @"Épingler", @"Anheften", @"Fijar", @"Закрепить"]
        };
    });
    NSArray *row = table[zh];
    if (!row) {
        if ([code isEqualToString:@"en"]) { return zh; }
        return zh;
    }
    NSUInteger index = 1;
    if ([code isEqualToString:@"zh-Hant"]) { index = 0; }
    else if ([code isEqualToString:@"zh-Hans"]) { index = 1; }
    else if ([code isEqualToString:@"en"]) { index = 2; }
    else if ([code isEqualToString:@"ja"]) { index = 3; }
    else if ([code isEqualToString:@"ar"]) { index = 4; }
    else if ([code isEqualToString:@"ko"]) { index = 5; }
    else if ([code isEqualToString:@"fr"]) { index = 6; }
    else if ([code isEqualToString:@"de"]) { index = 7; }
    else if ([code isEqualToString:@"es"]) { index = 8; }
    else if ([code isEqualToString:@"ru"]) { index = 9; }
    if (index >= row.count) { return zh; }
    return row[index];
}

#pragma mark - 文本小工厂

static UILabel *LBL(CGRect frame, NSString *text, CGFloat size, UIFontWeight weight, UIColor *color) {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

static BOOL LGIsM3(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.designM3"] == 1;
}

static UIButton *BTN(CGRect frame, NSString *title, id target, SEL action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = frame;
    button.backgroundColor = M3High();
    button.layer.cornerRadius = LGIsM3() ? 12 : CGRectGetHeight(frame) / 2;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

static UIButton *FILLED(CGRect frame, NSString *title, id target, SEL action) {
    UIButton *button = BTN(frame, title, target, action);
    if (LGIsM3()) {
        button.backgroundColor = M3Primary();
        button.layer.cornerRadius = CGRectGetHeight(frame) / 2;
        [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    } else {
        button.backgroundColor = M3PrimaryContainer();
        [button setTitleColor:M3Primary() forState:UIControlStateNormal];
    }
    return button;
}

static UITextField *FIELD(CGRect frame, NSString *placeholder, BOOL secure) {
    UITextField *field = [[UITextField alloc] initWithFrame:frame];
    field.backgroundColor = M3High();
    field.textColor = M3OnSurface();
    field.font = [UIFont systemFontOfSize:16];
    field.secureTextEntry = secure;
    field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholder
                                                                  attributes:@{NSForegroundColorAttributeName: M3Variant()}];
    field.layer.cornerRadius = LGIsM3() ? 4 : 14;
    field.layer.cornerCurve = kCACornerCurveContinuous;
    if (LGIsM3()) { field.layer.borderWidth = 1; field.layer.borderColor = M3Variant().CGColor; field.backgroundColor = [UIColor clearColor]; }
    field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, CGRectGetHeight(frame))];
    field.leftViewMode = UITextFieldViewModeAlways;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    return field;
}

static NSString *STR(id obj) {
    if (!obj || [obj isKindOfClass:[NSNull class]]) { return @""; }
    return [NSString stringWithFormat:@"%@", obj];
}
static NSString *LGMediaURLField(id value) {
    if ([value isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = value;
        NSString *url = STR(dict[@"url"]);
        if (url.length) { return url; }
        return STR(dict[@"src"]);
    }
    return STR(value);
}

static NSString *AbsoluteURL(id raw) {
    NSString *url = STR(raw);
    if (!url.length) { return @""; }
    if ([url hasPrefix:@"http"]) { return url; }
    if ([url hasPrefix:@"/"]) { return [kOrigin stringByAppendingString:url]; }
    return [kOrigin stringByAppendingFormat:@"/%@", url];
}

static void LGToast(NSString *text);
static void LGUploadImage(UIImage *image, void (^done)(NSString *url));
static void LGSetFollowOverride(NSInteger uid, BOOL following);
static NSNumber *LGFollowOverride(NSInteger uid);
static NSMutableDictionary *LGForumReplyCache(void);
static void LGForumReplyCacheReset(void);
static void LGUploadAvatarImage(UIImage *image, void (^done)(NSString *url));
static void LGUploadFile(NSData *data, NSString *filename, NSString *mime, void (^done)(NSString *url));

static void LGChatResetAll(void);

#pragma mark - 会话

@interface LGSession : NSObject
@property (class, nonatomic, readonly) NSString *token;
@property (class, nonatomic, readonly) NSDictionary *user;
+ (void)saveToken:(NSString *)token user:(NSDictionary *)user;
+ (void)clear;
@end

@implementation LGSession

+ (NSString *)token {
    return [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.token"] ?: @"";
}

+ (NSDictionary *)user {
    NSData *data = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.user"];
    return data ? ([NSJSONSerialization JSONObjectWithData:data options:0 error:nil] ?: @{}) : @{};
}

+ (void)saveToken:(NSString *)token user:(NSDictionary *)user {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *oldUid = STR([self user][@"id"]);
    NSString *newUid = STR(user[@"id"]);
    if (newUid.length && oldUid.length && ![newUid isEqualToString:oldUid]) { LGChatResetAll(); }
    [defaults setObject:token forKey:@"lg.token"];
    if (user) {
        NSData *data = [NSJSONSerialization dataWithJSONObject:user options:0 error:nil];
        [defaults setObject:data forKey:@"lg.user"];
    }
    [defaults synchronize];
}

+ (void)clear {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults removeObjectForKey:@"lg.token"];
    [defaults removeObjectForKey:@"lg.user"];
    [defaults synchronize];
}

@end

#pragma mark - 反爬挑战桥（/aes.js · 加速乐 __jsl_clearance）

static NSString *kChallengeCookie = nil;

static NSData *LGHexToData(NSString *hex) {
    if (!hex.length || hex.length % 2) { return nil; }
    NSMutableData *data = [NSMutableData dataWithLength:hex.length / 2];
    unsigned char *bytes = data.mutableBytes;
    for (NSUInteger i = 0; i < hex.length / 2; i++) {
        unsigned int value = 0;
        [[NSScanner scannerWithString:[hex substringWithRange:NSMakeRange(i * 2, 2)]] scanHexInt:&value];
        bytes[i] = (unsigned char)value;
    }
    return data;
}

static NSString *LGDataToHex(NSData *data) {
    NSMutableString *hex = [NSMutableString stringWithCapacity:data.length * 2];
    const unsigned char *bytes = data.bytes;
    for (NSUInteger i = 0; i < data.length; i++) {
        [hex appendFormat:@"%02x", bytes[i]];
    }
    return hex;
}

static void LGSeedPreviewData(void);
static BOOL gGuestMode = NO;
static BOOL gForceLandscape = NO;
static void LGSetDeviceOrientation(UIInterfaceOrientation orientation) {
    @try {
        [[UIDevice currentDevice] setValue:@(orientation) forKey:@"orientation"];
        [UIViewController attemptRotationToDeviceOrientation];
    } @catch (__unused NSException *exception) { }
}
static BOOL LGIsGuest(void) { return gGuestMode; }

static BOOL LGSolveChallenge(NSString *text) {
    NSRegularExpression *re = [NSRegularExpression
        regularExpressionWithPattern:@"toNumbers\\(\"([0-9a-fA-F]+)\"\\),b=toNumbers\\(\"([0-9a-fA-F]+)\"\\),c=toNumbers\\(\"([0-9a-fA-F]+)\"\\)"
                             options:0 error:nil];
    NSTextCheckingResult *match = [re firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!match || match.numberOfRanges < 4) { return NO; }
    NSData *key = LGHexToData([text substringWithRange:[match rangeAtIndex:1]]);
    NSData *iv  = LGHexToData([text substringWithRange:[match rangeAtIndex:2]]);
    NSData *cipher = LGHexToData([text substringWithRange:[match rangeAtIndex:3]]);
    if (key.length != 16 || iv.length != 16 || cipher.length == 0 || cipher.length % 16 != 0) { return NO; }

    NSMutableData *out = [NSMutableData dataWithLength:cipher.length];
    size_t moved = 0;
    CCCryptorStatus status = CCCrypt(kCCDecrypt, kCCAlgorithmAES128, 0,
                                     key.bytes, key.length, iv.bytes,
                                     cipher.bytes, cipher.length,
                                     out.mutableBytes, out.length, &moved);
    if (status != kCCSuccess || moved == 0) { return NO; }
    out.length = moved;
    kChallengeCookie = [@"__test=" stringByAppendingString:LGDataToHex(out)];
    return YES;
}

@interface LGAntiBot : NSObject <WKNavigationDelegate>
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) NSMutableArray *waiters;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) NSUInteger downloadBytes;
@property (nonatomic, assign) NSInteger downloadRequests;
@property (nonatomic, assign) CFAbsoluteTime downloadStart;
@property (nonatomic, assign) NSInteger ticks;
+ (instancetype)shared;
+ (BOOL)isChallenge:(NSString *)text;
+ (BOOL)hasCookie;
- (void)ensure:(void (^)(BOOL ok))completion;
@end

@implementation LGAntiBot

+ (instancetype)shared {
    static LGAntiBot *bot = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ bot = [[LGAntiBot alloc] init]; bot.waiters = [NSMutableArray array]; });
    return bot;
}

+ (BOOL)isChallenge:(NSString *)text {
    if (!text.length) { return NO; }
    return [text rangeOfString:@"__test="].location != NSNotFound ||
           [text rangeOfString:@"slowAES"].location != NSNotFound ||
           [text rangeOfString:@"aes.js"].location != NSNotFound ||
           [text rangeOfString:@"__jsl"].location != NSNotFound;
}

+ (BOOL)hasCookie {
    for (NSHTTPCookie *cookie in [[NSHTTPCookieStorage sharedHTTPCookieStorage] cookies]) {
        if ([cookie.domain rangeOfString:@"chatluo.rf.gd"].location != NSNotFound &&
            [cookie.name rangeOfString:@"jsl"].location != NSNotFound) { return YES; }
    }
    return NO;
}

- (void)ensure:(void (^)(BOOL))completion {
    if ([LGAntiBot hasCookie] && !self.running) {
        completion(YES);
        return;
    }
    [self.waiters addObject:[completion copy]];
    if (self.running) { return; }
    self.running = YES;
    self.ticks = 0;

    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    config.websiteDataStore = [WKWebsiteDataStore defaultDataStore];
    self.webView = [[WKWebView alloc] initWithFrame:CGRectMake(0, 0, 320, 480) configuration:config];
    self.webView.navigationDelegate = self;
    self.webView.customUserAgent = nil;
    NSURLRequest *request = [NSURLRequest requestWithURL:[NSURL URLWithString:@"https://chatluo.rf.gd/"]
                                             cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                         timeoutInterval:20];
    [self.webView loadRequest:request];
    [self poll];
}

- (void)poll {
    self.ticks++;
    if (self.ticks > 24) { [self finish:NO]; return; }
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.55 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) self_ = weakSelf;
        if (!self_ || !self_.running) { return; }
        [self_.webView evaluateJavaScript:@"document.cookie" completionHandler:^(id result, NSError *error) {
            NSString *cookieText = [result isKindOfClass:[NSString class]] ? result : @"";
            BOOL gotJS = [cookieText rangeOfString:@"jsl"].location != NSNotFound;
            [self_ harvest:gotJS];
        }];
    });
}

- (void)harvest:(BOOL)gotJS {
    __weak typeof(self) weakSelf = self;
    [[WKWebsiteDataStore defaultDataStore].httpCookieStore getAllCookies:^(NSArray<NSHTTPCookie *> *cookies) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSHTTPCookieStorage *storage = [NSHTTPCookieStorage sharedHTTPCookieStorage];
        BOOL copied = NO;
        for (NSHTTPCookie *cookie in cookies) {
            if ([cookie.domain rangeOfString:@"chatluo.rf.gd"].location != NSNotFound) {
                [storage setCookie:cookie];
                if ([cookie.name rangeOfString:@"jsl"].location != NSNotFound) { copied = YES; }
            }
        }
        if (copied) { [self_ finish:YES]; return; }
        if (!self_.running) { return; }
        [self_ poll];
    }];
}

- (void)finish:(BOOL)ok {
    if (!self.running) { return; }
    self.running = NO;
    NSArray *waiters = [self.waiters copy];
    [self.waiters removeAllObjects];
    for (void (^block)(BOOL) in waiters) { block(ok); }
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    [self harvest:YES];
}

@end

#pragma mark - 通讯加密

static NSString *const LGCryptoSecret = @"ovo-chatslo-e2e-v1-2026-1204-9f3a7c";

static NSString *const LGClientKey = @"PUT_YOUR_CLIENT_KEY_HERE";
static NSString *const LGCryptoTag = @"ENC1:";

static NSData *LGCryptoKeyData(void) {
    static NSData *key = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        const char *raw = LGCryptoSecret.UTF8String;
        unsigned char digest[CC_SHA256_DIGEST_LENGTH];
        CC_SHA256(raw, (CC_LONG)strlen(raw), digest);
        key = [NSData dataWithBytes:digest length:CC_SHA256_DIGEST_LENGTH];
    });
    return key;
}

static NSString *LGEncryptText(NSString *plain) {
    if (![plain isKindOfClass:[NSString class]]) { return @""; }
    if (!plain.length) { return @""; }
    if ([plain hasPrefix:LGCryptoTag]) { return plain; }
    NSData *data = [plain dataUsingEncoding:NSUTF8StringEncoding];
    if (!data.length) { return @""; }
    unsigned char iv[kCCBlockSizeAES128];
    arc4random_buf(iv, sizeof(iv));
    size_t outLen = data.length + kCCBlockSizeAES128;
    NSMutableData *out = [NSMutableData dataWithLength:outLen];
    size_t moved = 0;
    CCCryptorStatus st = CCCrypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding,
                                 LGCryptoKeyData().bytes, kCCKeySizeAES256,
                                 iv, data.bytes, data.length,
                                 out.mutableBytes, outLen, &moved);
    if (st != kCCSuccess) { return plain; }
    [out setLength:moved];
    NSMutableData *blob = [NSMutableData dataWithBytes:iv length:sizeof(iv)];
    [blob appendData:out];
    return [LGCryptoTag stringByAppendingString:[blob base64EncodedStringWithOptions:0]];
}

static NSString *LGDecryptText(NSString *cipher) {
    if (![cipher isKindOfClass:[NSString class]]) { return @""; }
    if (![cipher hasPrefix:LGCryptoTag]) { return cipher; }
    NSString *b64 = [cipher substringFromIndex:LGCryptoTag.length];
    NSData *blob = [[NSData alloc] initWithBase64EncodedString:b64 options:0];
    if (blob.length <= kCCBlockSizeAES128) { return @""; }
    NSData *iv = [blob subdataWithRange:NSMakeRange(0, kCCBlockSizeAES128)];
    NSData *ct = [blob subdataWithRange:NSMakeRange(kCCBlockSizeAES128, blob.length - kCCBlockSizeAES128)];
    size_t outLen = ct.length + kCCBlockSizeAES128;
    NSMutableData *out = [NSMutableData dataWithLength:outLen];
    size_t moved = 0;
    CCCryptorStatus st = CCCrypt(kCCDecrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding,
                                 LGCryptoKeyData().bytes, kCCKeySizeAES256,
                                 iv.bytes, ct.bytes, ct.length,
                                 out.mutableBytes, outLen, &moved);
    
    if (st != kCCSuccess) { return cipher; }
    [out setLength:moved];
    NSString *text = [[NSString alloc] initWithData:out encoding:NSUTF8StringEncoding];
    return text ?: cipher;
}

static id LGCryptoWalk(id node, BOOL enc) {
    if ([node isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithCapacity:[(NSDictionary *)node count]];
        [(NSDictionary *)node enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
            BOOL isTextKey = [key isEqualToString:@"content"] || [key isEqualToString:@"text"];
            if (isTextKey && [value isKindOfClass:[NSString class]]) {
                dict[key] = enc ? LGEncryptText(value) : LGDecryptText(value);
            } else {
                id walked = LGCryptoWalk(value, enc);
                if (walked) { dict[key] = walked; }
            }
        }];
        return dict;
    }
    if ([node isKindOfClass:[NSArray class]]) {
        NSMutableArray *arr = [NSMutableArray arrayWithCapacity:[(NSArray *)node count]];
        for (id value in (NSArray *)node) {
            id walked = LGCryptoWalk(value, enc);
            [arr addObject:walked ?: [NSNull null]];
        }
        return arr;
    }
    return node;
}

static void LGEncryptBody(NSMutableURLRequest *request, NSDictionary *body) {
    if (!body) { return; }
    id payload = LGCryptoWalk(body, YES);
    NSData *data = [NSJSONSerialization dataWithJSONObject:payload ?: @{} options:0 error:nil];
    if (data) { request.HTTPBody = data; }
}

static NSDictionary *LGDecryptJSON(NSDictionary *json) {
    if (![json isKindOfClass:[NSDictionary class]]) { return json; }
    id walked = LGCryptoWalk(json, NO);
    return [walked isKindOfClass:[NSDictionary class]] ? walked : json;
}

#pragma mark - 网络

@interface LGAPI : NSObject
+ (void)get:(NSString *)path completion:(void (^)(NSDictionary *json, NSError *error))completion;
+ (void)getRetry:(NSString *)path tries:(NSInteger)tries completion:(void (^)(NSDictionary *json, NSError *error))completion;
+ (void)post:(NSString *)path body:(NSDictionary *)body completion:(void (^)(NSDictionary *json, NSError *error))completion;
+ (void)postRetry:(NSString *)path body:(NSDictionary *)body tries:(NSInteger)tries completion:(void (^)(NSDictionary *json, NSError *error))completion;
@end

@implementation LGAPI

static NSString *gGoodPrefix = nil;
static BOOL LGIsLatencySensitivePath(NSString *path) {
    return [path isEqualToString:@"/typing"] ||
           [path isEqualToString:@"/ack"] || [path isEqualToString:@"/read"] ||
           [path hasPrefix:@"/stream"] || [path hasPrefix:@"/comment"];
}
static NSArray *Candidates(NSString *path) {
    NSString *api = @"https://chatluo.rf.gd/0.php/api";
    NSString *root = @"https://chatluo.rf.gd/0.php";
    NSMutableArray *list = [NSMutableArray array];
    if (gGoodPrefix && [gGoodPrefix isEqualToString:root]) {
        [list addObject:[root stringByAppendingString:path]];
        [list addObject:[api stringByAppendingString:path]];
    } else {
        [list addObject:[api stringByAppendingString:path]];
        [list addObject:[root stringByAppendingString:path]];
    }
    return list;
}

+ (NSDictionary *)normalize:(NSDictionary *)json {
    NSMutableDictionary *out = [json mutableCopy];
    if (!out[@"ok"]) {
        id code = out[@"code"] ?: out[@"status"];
        if ([code respondsToSelector:@selector(integerValue)]) {
            out[@"ok"] = @([code integerValue] == 0);
        } else if (out[@"success"]) {
            out[@"ok"] = out[@"success"];
        }
    }
    if (!out[@"token"] && [out[@"data"] isKindOfClass:[NSDictionary class]]) {
        NSDictionary *data = out[@"data"];
        if (data[@"token"]) { out[@"token"] = data[@"token"]; }
        if (!out[@"user"] && [data[@"user"] isKindOfClass:[NSDictionary class]]) { out[@"user"] = data[@"user"]; }
    }
    return out;
}

+ (void)request:(NSString *)method path:(NSString *)path body:(NSDictionary *)body
     completion:(void (^)(NSDictionary *, NSError *))completion {
    if (gGuestMode) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil, [NSError errorWithDomain:@"lg.guest" code:-1
                                            userInfo:@{NSLocalizedDescriptionKey: @"游客模式：请登录账号后使用该功能"}]);
        });
        return;
    }
    NSArray *urls = Candidates(path);
    [self attempt:method urls:[urls mutableCopy] body:body index:0
         completion:completion lastStatus:0 lastSnippet:@""];
}

+ (void)attempt:(NSString *)method urls:(NSMutableArray *)urls body:(NSDictionary *)body index:(NSUInteger)index
      completion:(void (^)(NSDictionary *, NSError *))completion lastStatus:(NSInteger)lastStatus lastSnippet:(NSString *)lastSnippet {
    [self attempt:method urls:urls body:body index:index completion:completion
        lastStatus:lastStatus lastSnippet:lastSnippet botTries:0];
}

+ (void)attempt:(NSString *)method urls:(NSMutableArray *)urls body:(NSDictionary *)body index:(NSUInteger)index
      completion:(void (^)(NSDictionary *, NSError *))completion lastStatus:(NSInteger)lastStatus
     lastSnippet:(NSString *)lastSnippet botTries:(NSInteger)botTries {
    if (index >= urls.count) {
        NSString *message = [NSString stringWithFormat:@"服务器返回异常 (HTTP %ld) %@", (long)lastStatus, lastSnippet];
        completion(nil, [NSError errorWithDomain:@"lg" code:lastStatus
                                         userInfo:@{NSLocalizedDescriptionKey: message}]);
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urls[index]]];
    request.HTTPMethod = method;
    BOOL isVaccCreate = [urls[index] rangeOfString:@"/vacc"].location != NSNotFound &&
                        [urls[index] rangeOfString:@"/vacc_of"].location == NSNotFound;
    BOOL isSend = [urls[index] rangeOfString:@"/send"].location != NSNotFound;
    BOOL isComment = [urls[index] rangeOfString:@"/comment"].location != NSNotFound;
    BOOL isStream = [urls[index] rangeOfString:@"/stream"].location != NSNotFound;
    BOOL isDanmaku = [urls[index] rangeOfString:@"/danmaku"].location != NSNotFound;
    BOOL isForum = [urls[index] rangeOfString:@"/forum_"].location != NSNotFound;
    BOOL isMoment = [urls[index] rangeOfString:@"/moment"].location != NSNotFound;
    BOOL isAI = [urls[index] rangeOfString:@"/ai"].location != NSNotFound;
    if (isAI) { request.timeoutInterval = 120; }
    else if (isVaccCreate) { request.timeoutInterval = 30; }
    else if (isStream) { request.timeoutInterval = 9; }
    else if (isForum || isMoment || isDanmaku || isSend || isComment) { request.timeoutInterval = 60; }
    else { request.timeoutInterval = 20; }
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
    NSString *token = [LGSession token];
    if (token.length) { [request setValue:token forHTTPHeaderField:@"X-Token"]; }
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    if (body) {
        [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        LGEncryptBody(request, body);
    }
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                NSHTTPURLResponse *http = [response isKindOfClass:[NSHTTPURLResponse class]] ? (NSHTTPURLResponse *)response : nil;
                NSInteger status = http ? http.statusCode : 0;
                NSString *text = data.length ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"";
                if (!text.length && data.length) {
                    text = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding] ?: @"";
                }
                NSString *snippet = text.length > 90 ? [[text substringToIndex:90] stringByReplacingOccurrencesOfString:@"\n" withString:@" "] : [text stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
                id json = nil;
                if (data.length) { json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil]; }
                if ([json isKindOfClass:[NSDictionary class]]) {
                    NSString *full = urls[index];
                    for (NSString *prefix in @[@"https://chatluo.rf.gd/0.php/api", @"https://chatluo.rf.gd/0.php"]) {
                        if ([full hasPrefix:prefix]) { gGoodPrefix = prefix; break; }
                    }
                    completion([self normalize:LGDecryptJSON(json)], nil);
                    return;
                }
                if (error && status == 0) {
                    completion(nil, error);
                    return;
                }
                if ([LGAntiBot isChallenge:text] && botTries < 3) {
                    if (LGSolveChallenge(text)) {
                        [self attempt:method urls:urls body:body index:index completion:completion
                            lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries + 1];
                        return;
                    }
                    if (botTries < 1) {
                        [[LGAntiBot shared] ensure:^(BOOL ok) {
                            [self attempt:method urls:urls body:body index:index completion:completion
                                lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries + 1];
                        }];
                    } else {
                        [self attempt:method urls:urls body:body index:index completion:completion
                            lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries + 1];
                    }
                    return;
                }
                [self attempt:method urls:urls body:body index:index + 1
                     completion:completion lastStatus:status lastSnippet:snippet ?: @"" botTries:botTries];
            });
        }];
    [task resume];
}

+ (void)postRetry:(NSString *)path body:(NSDictionary *)body tries:(NSInteger)tries completion:(void (^)(NSDictionary *, NSError *))completion {
    if (LGIsLatencySensitivePath(path)) { tries = 1; }
    [self post:path body:body completion:^(NSDictionary *json, NSError *error) {
        BOOL transient = error && (error.code == NSURLErrorTimedOut || error.code == NSURLErrorNetworkConnectionLost ||
                                   error.code == NSURLErrorCannotConnectToHost || [error.localizedDescription rangeOfString:@"超时"].location != NSNotFound);
        if (transient && tries > 1) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self postRetry:path body:body tries:tries - 1 completion:completion];
            });
            return;
        }
        completion(json, error);
    }];
}

+ (void)get:(NSString *)path completion:(void (^)(NSDictionary *, NSError *))completion {
    [self request:@"GET" path:path body:nil completion:completion];
}

+ (void)getRetry:(NSString *)path tries:(NSInteger)tries completion:(void (^)(NSDictionary *, NSError *))completion {
    [self get:path completion:^(NSDictionary *json, NSError *error) {
        BOOL transient = error && (error.code == NSURLErrorTimedOut || error.code == NSURLErrorNetworkConnectionLost ||
                                   error.code == NSURLErrorCannotConnectToHost || error.code == NSURLErrorNotConnectedToInternet ||
                                   [error.localizedDescription rangeOfString:@"超时"].location != NSNotFound);
        if (transient && tries > 1) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self getRetry:path tries:tries - 1 completion:completion];
            });
            return;
        }
        completion(json, error);
    }];
}

+ (void)post:(NSString *)path body:(NSDictionary *)body completion:(void (^)(NSDictionary *, NSError *))completion {
    [self request:@"POST" path:path body:body ?: @{} completion:completion];
}

@end

static NSMutableDictionary *gStickerURLs = nil;

static NSString *LGStickerURLForSid(NSString *sid) {
    if (!sid.length) { return @""; }
    if (!gStickerURLs) { gStickerURLs = [NSMutableDictionary dictionary]; }
    return gStickerURLs[sid] ?: @"";
}

static void LGPreloadStickers(void) {
    [LGAPI get:@"/sticker_list" completion:^(NSDictionary *json, NSError *error) {
        if (error || ![json isKindOfClass:[NSDictionary class]]) { return; }
        NSArray *stickers = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        if (!gStickerURLs) { gStickerURLs = [NSMutableDictionary dictionary]; }
        for (NSDictionary *sticker in stickers) {
            if (![sticker isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *sid = STR(sticker[@"sid"] ?: sticker[@"id"]);
            NSString *url = STR(sticker[@"url"]);
            if (sid.length && url.length) { gStickerURLs[sid] = url; }
        }
    }];
}

@interface APICenterViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@end

@interface APIRequestViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *entry;
@property (nonatomic, strong) NSMutableArray *fields;
- (instancetype)initWithEntry:(NSDictionary *)entry;
@end

@interface FriendRequestViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *uidField;
@property (nonatomic, strong) UITextField *msgField;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, strong) UIView *sendButton;
@property (nonatomic, strong) LGKeyboardKeeper *keeper;
@end

@interface SplashViewController : UIViewController
@property (nonatomic, copy) void (^onReady)(void);
@end

@interface CallViewController : UIViewController
- (instancetype)initWithPeer:(NSInteger)peer name:(NSString *)name kind:(NSString *)kind
                        room:(NSString *)room incoming:(BOOL)incoming;
+ (CallViewController *)current;
@property (nonatomic, copy) void (^onFinish)(void);
@end

@interface AddFriendViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *uidField;
@property (nonatomic, strong) UITextField *msgField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *candidates;
@property (nonatomic, copy) void (^onDone)(void);
@end

@interface CreateGroupViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *friends;
@property (nonatomic, strong) NSMutableSet *selected;
@property (nonatomic, copy) void (^onDone)(NSString *gid);
@property (nonatomic, strong) UIButton *createButton;
@property (nonatomic, strong) LGKeyboardKeeper *keeper;
@end

@interface FriendsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *friends;
@end

@interface UserProfileViewController : UIViewController
@property (nonatomic, strong) NSDictionary *user;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *signLabel;
@property (nonatomic, strong) UILabel *idLabel;
- (instancetype)initWithUser:(NSDictionary *)user;
@end

@interface FeatureHubViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@end

@interface ChatSettingsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *convKey;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *muteList;
@property (nonatomic, strong) NSMutableArray *pinList;
- (instancetype)initWithKey:(NSString *)key;
@end

@interface GroupInfoViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) NSDictionary *group;
@property (nonatomic, strong) UITableView *table;
- (instancetype)initWithGid:(NSInteger)gid;
- (void)loadGroup;
@end

@interface GroupNoticeViewController : UIViewController <UITextViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, copy) NSString *notice;
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, copy) void (^onDone)(void);
- (instancetype)initWithGid:(NSInteger)gid notice:(NSString *)notice;
@end

@interface StickerStoreViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UISegmentedControl *segment;
@property (nonatomic, strong) NSArray *packs;
@property (nonatomic, strong) NSArray *mine;
@property (nonatomic, copy) NSString *pendingStickerName;
@end

@interface StickerPackViewController : UIViewController
@property (nonatomic, strong) NSDictionary *pack;
@property (nonatomic, strong) UILabel *info;
@property (nonatomic, strong) UIScrollView *grid;
- (instancetype)initWithPack:(NSDictionary *)pack;
@end

@interface PublishViewController : UIViewController <UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextView *contentView;
@property (nonatomic, strong) UITextField *imageField;
@property (nonatomic, strong) UITextField *videoField;
@property (nonatomic, strong) UISegmentedControl *visibility;
@property (nonatomic, strong) UIImageView *videoPreview;
@property (nonatomic, strong) UIImageView *videoPlayIcon;
@property (nonatomic, strong) UILabel *videoHint;
@property (nonatomic, strong) UILabel *videoMeta;
@property (nonatomic, strong) UIView *uploadTrack;
@property (nonatomic, strong) UIView *uploadFill;
@property (nonatomic, strong) UILabel *uploadLabel;
@property (nonatomic, strong) UILabel *captionPlaceholder;
@property (nonatomic, strong) UILabel *captionCount;
@property (nonatomic, strong) NSData *selectedVideoData;
@property (nonatomic, assign) double selectedDuration;
@property (nonatomic, assign) BOOL uploadingVideo;
@property (nonatomic, strong) UIButton *publishButton;
@property (nonatomic, strong) UIScrollView *scroll;
@end

@interface ProfileEditViewController : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *signField;
@property (nonatomic, strong) UITextField *avatarField;
@end

@interface ChangePasswordViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *oldField;
@property (nonatomic, strong) UITextField *freshField;
@end

@interface BlockListViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *blocks;
@property (nonatomic, strong) UILabel *emptyLabel;
@end

@interface CheckinViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UILabel *statLabel;
@property (nonatomic, strong) NSArray *rank;
@end

@interface AnnouncementViewController : UIViewController <UITextViewDelegate>
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UITextField *editField;
@end

@interface AppearanceViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@end

@interface LanguageViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@end

@interface GlassDiagnoseViewController : UIViewController
@end

@interface FontSettingsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UIDocumentPickerDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *fonts;
@property (nonatomic, strong) UILabel *preview;
@end

@interface AboutViewController : UIViewController
@end

@interface ContributorsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, strong) UILabel *status;
@end

@interface PluginsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, assign) NSInteger mode;
@end

@interface PluginUploadViewController : UIViewController <UITextViewDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *versionField;
@property (nonatomic, strong) UITextView *codeView;
@property (nonatomic, copy) void (^onDone)(void);
@end

@interface BuddyFormViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *taglineField;
@property (nonatomic, strong) UITextField *tagsField;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UILabel *taglineCount;
@property (nonatomic, strong) UILabel *tagPreview;
@property (nonatomic, strong) UIView *submitButton;
@property (nonatomic, strong) LGKeyboardKeeper *keeper;
@property (nonatomic, copy) void (^onDone)(void);
@end

@interface BuddyViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, strong) UIView *submitButton;
@end

@interface FontViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@end

@interface QRLoginViewController : UIViewController
@property (nonatomic, copy) NSString *code;
@property (nonatomic, strong) UILabel *codeLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@interface AdminViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *admins;
@property (nonatomic, strong) NSArray *banned;
@property (nonatomic, strong) NSArray *videos;
@property (nonatomic, strong) NSArray *comments;
@property (nonatomic, strong) NSArray *stickers;
@end

@interface MemberPickerViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) NSInteger gid;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *friends;
@end

#pragma mark - 底部栏

@interface LGBar : UIView
@property (nonatomic, copy) void (^onSelect)(NSInteger index);
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, strong) UIView *indicator;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) UIView *dot;
@property (nonatomic, assign) NSInteger badgeIndex;
@property (nonatomic, assign) NSInteger style;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIVisualEffect *commonEffect;
@property (nonatomic, strong) UIVisualEffectView *glassHost;
- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated;
- (void)lgApplyStyle:(NSInteger)style;
- (void)setBadgeHidden:(BOOL)hidden;
@end

static id LGMakeGlassEffectLegacy(void);

static id LGMakeGlassEffect(void) {
    
    Class glassClass = NSClassFromString(@"UIGlassEffect");
    if (glassClass) {
        SEL withStyle = NSSelectorFromString(@"effectWithStyle:");
        if ([glassClass respondsToSelector:withStyle]) {
            for (NSInteger style = 0; style <= 3; style++) {
                @try {
                    id effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassClass, withStyle, style);
                    if ([effect isKindOfClass:[UIVisualEffect class]]) {
                        @try { [effect setValue:@YES forKey:@"interactive"]; } @catch (__unused NSException *e) { }
                        return effect;
                    }
                } @catch (__unused NSException *e) { }
            }
        }
        SEL defaultSel = NSSelectorFromString(@"effect");
        if ([glassClass respondsToSelector:defaultSel]) {
            @try {
                id effect = ((id (*)(id, SEL))objc_msgSend)(glassClass, defaultSel);
                if ([effect isKindOfClass:[UIVisualEffect class]]) { return effect; }
            } @catch (__unused NSException *e) { }
        }
    }
    return LGMakeGlassEffectLegacy();
}

static id LGMakeGlassEffectLegacy(void) {
    
    NSArray *classNames = @[@"UIGlassEffect", @"_UIGlassEffect", @"UILiquidGlassEffect"];
    for (NSString *className in classNames) {
        Class glassClass = NSClassFromString(className);
        if (!glassClass) { continue; }

        NSArray *factoryNames = @[@"effect", @"glassEffect", @"defaultEffect"];
        for (NSString *name in factoryNames) {
            SEL sel = NSSelectorFromString(name);
            if (![glassClass respondsToSelector:sel]) { continue; }
            @try {
                id effect = ((id (*)(id, SEL))objc_msgSend)(glassClass, sel);
                if ([effect isKindOfClass:[UIVisualEffect class]]) { return effect; }
            } @catch (__unused NSException *e) { }
        }

        SEL withStyle = NSSelectorFromString(@"effectWithStyle:");
        if ([glassClass respondsToSelector:withStyle]) {
            for (NSInteger style = 0; style <= 4; style++) {
                @try {
                    id effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassClass, withStyle, style);
                    if ([effect isKindOfClass:[UIVisualEffect class]]) { return effect; }
                } @catch (__unused NSException *e) { }
            }
        }

        @try {
            id effect = [[glassClass alloc] init];
            if ([effect isKindOfClass:[UIVisualEffect class]]) { return effect; }
        } @catch (__unused NSException *e) { }
    }
    return nil;
}

static UIVisualEffectView *LGMakeGlassHost(UIView *bar) {
    id glass = LGMakeGlassEffect();
    if (!glass) { return nil; }
    Class containerClass = NSClassFromString(@"UIGlassContainerEffect");
    UIVisualEffectView *host = nil;
    if (containerClass && [containerClass respondsToSelector:NSSelectorFromString(@"effect")]) {
        id container = ((id (*)(id, SEL))objc_msgSend)(containerClass, NSSelectorFromString(@"effect"));
        if ([container isKindOfClass:[UIVisualEffect class]]) {
            host = [[UIVisualEffectView alloc] initWithEffect:(UIVisualEffect *)container];
        }
    }
    if (!host) { host = [[UIVisualEffectView alloc] initWithEffect:(UIVisualEffect *)glass]; }
    host.userInteractionEnabled = NO;
    host.clipsToBounds = YES;
    if (!host.contentView.subviews.count) {
        UIVisualEffectView *glassView = [[UIVisualEffectView alloc] initWithEffect:(UIVisualEffect *)glass];
        glassView.userInteractionEnabled = NO;
        glassView.clipsToBounds = YES;
        glassView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [host.contentView addSubview:glassView];
    }
    [bar insertSubview:host atIndex:0];
    return host;
}

static NSString *LGGlassStatusText(void) {
    id glass = LGMakeGlassEffect();
    if (glass) {
        NSString *cls = NSStringFromClass([glass class]);
        return [NSString stringWithFormat:@"系统液态玻璃已启用（%@）", cls];
    }
    BOOL hasClass = NSClassFromString(@"UIGlassEffect") != nil || NSClassFromString(@"_UIGlassEffect") != nil;
    return hasClass ? @"检测到 UIGlassEffect 但构造失败，已降级为磨砂" : @"系统没有 UIGlassEffect，已降级为磨砂";
}

static BOOL gMaterialIconsReady = NO;

static BOOL LGMatIconsEnabled(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.matIcons"] == 1;
}

static NSString *LGMaterialIconFont(void) {
    for (NSString *family in [UIFont familyNames]) {
        if ([family rangeOfString:@"Material" options:NSCaseInsensitiveSearch].location != NSNotFound) {
            NSArray *names = [UIFont fontNamesForFamilyName:family];
            if (names.count) { return names.firstObject; }
        }
    }
    for (NSString *family in [UIFont familyNames]) {
        if ([family rangeOfString:@"Icon" options:NSCaseInsensitiveSearch].location != NSNotFound) {
            NSArray *names = [UIFont fontNamesForFamilyName:family];
            if (names.count) { return names.firstObject; }
        }
    }
    return nil;
}

static BOOL LGMaterialIconsRegister(void) {
    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSString *cached = [docs stringByAppendingPathComponent:@"MaterialIcons.otf"];
    NSString *bundled = [[NSBundle mainBundle] pathForResource:@"MaterialIcons" ofType:@"otf"];
    NSString *target = [[NSFileManager defaultManager] fileExistsAtPath:cached] ? cached : bundled;
    if (!target.length) { return NO; }
    NSURL *url = [NSURL fileURLWithPath:target];
    CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url, kCTFontManagerScopeProcess, NULL);
    gMaterialIconsReady = (LGMaterialIconFont() != nil);
    return gMaterialIconsReady;
}

static void LGDownloadMaterialIcons(void (^done)(BOOL ok)) {
    NSString *remote = @"https://raw.githubusercontent.com/google/material-design-icons/master/font/MaterialIconsOutlined-Regular.otf";
    NSURL *url = [NSURL URLWithString:remote];
    if (!url) { if (done) { done(NO); } return; }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.timeoutInterval = 25;
    [[[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            BOOL ok = NO;
            if (data.length > 100000) {
                NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
                NSString *path = [docs stringByAppendingPathComponent:@"MaterialIcons.otf"];
                ok = [data writeToFile:path atomically:YES];
            }
            if (ok) { ok = LGMaterialIconsRegister(); }
            dispatch_async(dispatch_get_main_queue(), ^{ if (done) { done(ok); } });
        }] resume];
}

static UIImage *LGIconImage(NSString *symbol, CGFloat size) {
    if (!LGMatIconsEnabled() || !gMaterialIconsReady) {
        return [UIImage systemImageNamed:symbol];
    }
    static NSDictionary *map = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @"bubble.left.and.bubble.right.fill": @0xe0cb,
            @"play.rectangle.fill": @0xe037,
            @"magnifyingglass": @0xe8b6,
            @"bell.fill": @0xe7f5,
            @"person.crop.circle.fill": @0xe7fd,
            @"face.smiling.fill": @0xe87c,
            @"face.smiling": @0xe87c,
            @"photo.fill": @0xe412,
            @"video.fill": @0xe04b,
            @"mic.fill": @0xe029,
            @"ellipsis": @0xe5d3,
            @"chevron.left": @0xe5cb,
            @"xmark": @0xe5cd,
            @"square.and.arrow.up": @0xe163,
            @"heart": @0xe25b,
            @"info.circle": @0xe88e,
            @"wifi": @0xe63e,
            @"internaldrive": @0xe2c7,
            @"person.crop.circle": @0xe853,
            @"lock.rotation": @0xe899,
            @"qrcode": @0xe00a,
            @"shield.lefthalf.fill": @0xe32a,
            @"rectangle.portrait.and.arrow.right": @0xe9ba,
            @"rectangle.bottomthird.inset.filled": @0xe1a5,
            @"textformat.size": @0xe1a1,
            @"checkmark.seal": @0xe86b,
            @"megaphone": @0xe0e2,
            @"hand.raised": @0xe567,
            @"square.and.arrow.down": @0xe2c4,
            @"waveform": @0xe188
        };
    });
    NSNumber *code = map[symbol];
    if (!code) { return [UIImage systemImageNamed:symbol]; }
    NSString *fontName = LGMaterialIconFont();
    if (!fontName) { return [UIImage systemImageNamed:symbol]; }
    UIFont *font = [UIFont fontWithName:fontName size:size];
    NSString *glyph = [NSString stringWithFormat:@"%C", (unichar)code.unsignedShortValue];
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size)];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [glyph drawInRect:CGRectMake(0, 0, size, size)
                withAttributes:@{NSFontAttributeName: font, NSForegroundColorAttributeName: [UIColor blackColor]}];
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

@implementation LGBar

- (instancetype)initWithTitles:(NSArray *)titles symbols:(NSArray *)symbols {
    self = [super initWithFrame:CGRectZero];
    if (!self) { return nil; }
    self.backgroundColor = M3Container();
    self.layer.cornerRadius = 28;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.shadowColor = [UIColor blackColor].CGColor;
    self.layer.shadowOpacity = 0.35;
    self.layer.shadowRadius = 16;
    self.layer.shadowOffset = CGSizeMake(0, 6);

    self.indicator = [[UIView alloc] initWithFrame:CGRectZero];
    self.indicator.backgroundColor = M3PrimaryContainer();
    self.indicator.layer.cornerRadius = 18;
    self.indicator.layer.cornerCurve = kCACornerCurveContinuous;
    [self addSubview:self.indicator];

    self.items = [NSMutableArray array];
    for (NSUInteger i = 0; i < titles.count; i++) {
        UIView *item = [[UIView alloc] initWithFrame:CGRectZero];
        item.tag = (NSInteger)i;
        item.userInteractionEnabled = NO;

        UIImageView *icon = [[UIImageView alloc] initWithImage:LGIconImage(symbols[i], 24)];
        icon.tag = 100;
        icon.tintColor = M3Variant();
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [item addSubview:icon];

        UILabel *label = LBL(CGRectZero, titles[i], 10.5, UIFontWeightMedium, M3Variant());
        label.textAlignment = NSTextAlignmentCenter;
        label.tag = 101;
        [item addSubview:label];

        [self addSubview:item];
        [self.items addObject:item];
    }

    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)]];
    _selectedIndex = 0;
    return self;
}

- (void)lgApplyStyle:(NSInteger)style {
    @try {
    if (!self.commonEffect) {
        self.commonEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark];
    }
    if (!self.blurView) {
        self.blurView = [[UIVisualEffectView alloc] initWithEffect:self.commonEffect];
        self.blurView.userInteractionEnabled = NO;
        [self insertSubview:self.blurView atIndex:0];
    }
    self.blurView.effect = self.commonEffect;
    self.glassHost.hidden = YES;
    self.style = style;
    self.blurView.hidden = YES;
    self.backgroundColor = M3Container();
    self.layer.borderWidth = 0;
    self.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner |
                               kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    switch (style) {
        case 1: {   
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 22;
            self.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
            self.layer.shadowOpacity = 0.12;
            self.layer.shadowRadius = 8;
            break;
        }
        case 2: {   
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 30;
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22].CGColor;
            self.layer.shadowOpacity = 0.10;
            self.layer.shadowRadius = 10;
            break;
        }
        case 3: {   
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 0;
            self.layer.shadowOpacity = 0;
            self.layer.borderWidth = 0.3;
            self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12].CGColor;
            break;
        }
        case 4: {   
            self.backgroundColor = M3Container();
            self.layer.cornerRadius = 20;
            self.layer.shadowOpacity = 0.22;
            self.layer.shadowRadius = 12;
            break;
        }
        case 99: {  
            id glass = nil;
            @try { glass = LGMakeGlassEffect(); } @catch (__unused NSException *e) { glass = nil; }
            if (glass && !self.glassHost && self.bounds.size.width > 1) {
                @try { self.glassHost = LGMakeGlassHost(self); } @catch (__unused NSException *e) { self.glassHost = nil; }
            }
            if (self.glassHost) {
                self.glassHost.hidden = NO;
                self.blurView.hidden = YES;
                self.backgroundColor = [UIColor clearColor];
                self.glassHost.frame = self.bounds;
                self.glassHost.layer.cornerRadius = 30;
                self.glassHost.layer.cornerCurve = kCACornerCurveContinuous;
                if (self.glassHost.contentView.subviews.count) {
                    UIView *glassView = self.glassHost.contentView.subviews.firstObject;
                    glassView.frame = self.glassHost.contentView.bounds;
                    glassView.layer.cornerRadius = 30;
                    glassView.layer.cornerCurve = kCACornerCurveContinuous;
                    glassView.clipsToBounds = YES;
                }
                self.layer.cornerRadius = 30;
                self.layer.shadowOpacity = 0.08;
                self.layer.shadowRadius = 14;
                break;
            }
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            if (glass) {
                @try { [glass setValue:@YES forKey:@"interactive"]; } @catch (__unused NSException *e) { }
                self.blurView.effect = (UIVisualEffect *)glass;
                self.layer.borderWidth = 0;
            } else {
                self.blurView.effect = self.commonEffect;
                self.layer.borderWidth = 0.5;
                self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22].CGColor;
            }
            self.layer.cornerRadius = 30;
            self.layer.shadowOpacity = glass ? 0.08 : 0.14;
            self.layer.shadowRadius = 14;
            break;
        }
        case 5: {   
            self.blurView.hidden = YES;
            self.backgroundColor = M3Container();
            self.layer.cornerRadius = 0;
            self.layer.shadowOpacity = 0;
            break;
        }
        case 6: {   
            self.blurView.hidden = YES;
            self.backgroundColor = M3Container();
            self.layer.cornerRadius = 26;
            self.layer.shadowOpacity = 0.18;
            self.layer.shadowRadius = 8;
            break;
        }
        case 7: {   
            self.blurView.hidden = NO;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 28;
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.30].CGColor;
            self.layer.shadowOpacity = 0.12;
            self.layer.shadowRadius = 12;
            break;
        }
        case 8: {   
            self.blurView.hidden = YES;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 0;
            self.layer.shadowOpacity = 0;
            break;
        }
        case 9: {   
            self.blurView.hidden = YES;
            self.backgroundColor = [UIColor clearColor];
            self.layer.cornerRadius = 0;
            self.layer.shadowOpacity = 0;
            break;
        }
        default: {  
            self.backgroundColor = M3Container();
            self.layer.cornerRadius = 28;
            self.layer.shadowOpacity = 0.35;
            self.layer.shadowRadius = 16;
            break;
        }
    }
    self.indicator.hidden = (style == 3);
    self.indicator.layer.cornerRadius = (style == 4) ? 14 : (style == 5 ? 0 : (style == 9 ? 19 : 18));
    self.indicator.layer.borderWidth = 0;
    if (style == 5) { self.indicator.backgroundColor = M3Primary(); }
    else if (style == 9) { self.indicator.backgroundColor = M3PrimaryContainer(); }
    if (style == 5) {
        self.indicator.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.16];
        self.indicator.layer.borderWidth = 0.5;
        self.indicator.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.30].CGColor;
    } else if (style != 3) {
        self.indicator.backgroundColor = M3PrimaryContainer();
        self.indicator.layer.borderWidth = 0;
    }
    self.selectedIndex = self.selectedIndex;
    [self setNeedsLayout];
    [self layoutIfNeeded];
    } @catch (__unused NSException *exception) {
        self.blurView.hidden = NO;
        self.glassHost.hidden = YES;
        self.backgroundColor = M3Container();
        self.layer.cornerRadius = 28;
        self.layer.borderWidth = 0;
        self.layer.shadowOpacity = 0.35;
        self.layer.shadowRadius = 16;
        self.indicator.hidden = NO;
    }
}

- (void)setBadgeHidden:(BOOL)hidden {
    if (!self.dot) {
        self.dot = [[UIView alloc] initWithFrame:CGRectZero];
        self.dot.backgroundColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.35 alpha:1.0];
        self.dot.layer.cornerRadius = 4;
        [self addSubview:self.dot];
    }
    self.dot.hidden = hidden;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.blurView.frame = self.bounds;
    if (self.glassHost) {
        self.glassHost.frame = self.bounds;
        self.glassHost.layer.cornerRadius = self.layer.cornerRadius;
    }
    self.blurView.layer.cornerRadius = self.layer.cornerRadius;
    self.blurView.clipsToBounds = YES;
    CGFloat slot = self.bounds.size.width / MAX((CGFloat)self.items.count, 1);
    BOOL iconOnly = (self.style == 3 || self.style == 9);
    BOOL block = (self.style == 4);
    BOOL card = (self.style == 8);
    BOOL tiny = (self.style == 6);
    for (NSUInteger i = 0; i < self.items.count; i++) {
        UIView *item = self.items[i];
        CGFloat inset = card ? 5 : 0;
        item.frame = CGRectMake(slot * i + inset, 0, slot - inset * 2, self.bounds.size.height);
        if (card) {
            item.layer.cornerRadius = 14;
            item.layer.cornerCurve = kCACornerCurveContinuous;
        }
        UIImageView *icon = [item viewWithTag:100];
        UILabel *label = [item viewWithTag:101];
        label.hidden = iconOnly;
        if (iconOnly) {
            CGFloat side = (self.style == 9) ? 24 : 26;
            icon.frame = CGRectMake((CGRectGetWidth(item.frame) - side) / 2, (self.bounds.size.height - side) / 2, side, side);
        } else if (tiny) {
            icon.frame = CGRectMake((CGRectGetWidth(item.frame) - 19) / 2, 8, 19, 19);
            label.font = [UIFont systemFontOfSize:9 weight:UIFontWeightMedium];
            label.frame = CGRectMake(0, 29, CGRectGetWidth(item.frame), 11);
        } else if (block) {
            icon.frame = CGRectMake((slot - 24) / 2, 9, 24, 24);
            label.frame = CGRectMake(0, 34, slot, 14);
        } else {
            icon.frame = CGRectMake((slot - 22) / 2, 11, 22, 22);
            label.frame = CGRectMake(0, 34, slot, 14);
        }
    }
    if (self.style == 3) {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex + slot / 2 - 12, self.bounds.size.height - 5, 24, 3);
    } else if (block) {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex + (slot - 52) / 2, 5, 52, self.bounds.size.height - 10);
    } else if (self.style == 5) {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex, self.bounds.size.height - 4, slot, 3);
    } else if (self.style == 9) {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex + slot / 2 - 19, self.bounds.size.height / 2 - 19, 38, 38);
    } else {
        self.indicator.frame = CGRectMake(slot * self.selectedIndex + 8, 7, slot - 16, self.bounds.size.height - 14);
    }
    self.indicator.alpha = 0.9;
    if (self.dot && !self.dot.hidden) {
        NSInteger index = MIN(self.badgeIndex, (NSInteger)self.items.count - 1);
        UIView *item = self.items[index];
        self.dot.frame = CGRectMake(CGRectGetMidX(item.frame) + 8, 9, 8, 8);
    }
}

- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated {
    if (index < 0 || index >= (NSInteger)self.items.count) { return; }
    _selectedIndex = index;
    [self refreshColors];
    CGFloat slot = self.bounds.size.width / self.items.count;
    CGRect target;
    if (self.style == 3) { target = CGRectMake(slot * index + slot / 2 - 12, self.bounds.size.height - 5, 24, 3); }
    else if (self.style == 4) { target = CGRectMake(slot * index + (slot - 52) / 2, 5, 52, self.bounds.size.height - 10); }
    else if (self.style == 5) { target = CGRectMake(slot * index, self.bounds.size.height - 4, slot, 3); }
    else if (self.style == 9) { target = CGRectMake(slot * index + slot / 2 - 19, self.bounds.size.height / 2 - 19, 38, 38); }
    else { target = CGRectMake(slot * index + 8, 7, slot - 16, self.bounds.size.height - 14); }
    if (animated) {
        [UIView animateWithDuration:0.34 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0.3
                             options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                          animations:^{ self.indicator.frame = target; } completion:nil];
    } else {
        self.indicator.frame = target;
    }
}

- (void)refreshColors {
    for (NSUInteger i = 0; i < self.items.count; i++) {
        UIView *item = self.items[i];
        UIImageView *icon = [item viewWithTag:100];
        UILabel *label = [item viewWithTag:101];
        BOOL on = ((NSInteger)i == self.selectedIndex);
        UIColor *tint = on ? M3Primary() : M3Variant();
        icon.tintColor = tint;
        label.textColor = tint;
        if (self.style == 8) {
            item.backgroundColor = on ? M3PrimaryContainer() : [UIColor clearColor];
        } else if (self.style == 9) {
            UIImageView *mark = [item viewWithTag:100];
            mark.backgroundColor = [UIColor clearColor];
        }
    }
}

- (void)tapped:(UITapGestureRecognizer *)gesture {
    CGFloat slot = self.bounds.size.width / self.items.count;
    CGPoint point = [gesture locationInView:self];
    NSInteger index = MAX(0, MIN((NSInteger)self.items.count - 1, (NSInteger)(point.x / slot)));
    if (index == self.selectedIndex) { return; }
    [self setSelectedIndex:index animated:YES];
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [haptic impactOccurred];
    if (self.onSelect) { self.onSelect(index); }
}

@end

#pragma mark - 媒体缓存

#import <CommonCrypto/CommonDigest.h>

@interface LGDownloader : NSObject <NSURLSessionDownloadDelegate>
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) NSMutableDictionary *handlers;
+ (instancetype)shared;
@end

@implementation LGDownloader

+ (instancetype)shared {
    static LGDownloader *d = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        d = [[LGDownloader alloc] init];
        d.handlers = [NSMutableDictionary dictionary];
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 30;
        cfg.timeoutIntervalForResource = 180;
        d.session = [NSURLSession sessionWithConfiguration:cfg delegate:d delegateQueue:[NSOperationQueue mainQueue]];
    });
    return d;
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)task
                        didWriteData:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten
              totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
    NSDictionary *h = self.handlers[@(task.taskIdentifier)];
    void (^progress)(double) = h[@"p"];
    if (progress) { progress(totalBytesExpectedToWrite > 0 ? (double)totalBytesWritten / (double)totalBytesExpectedToWrite : 0); }
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)task
                     didFinishDownloadingToURL:(NSURL *)location {
    NSDictionary *h = self.handlers[@(task.taskIdentifier)];
    NSString *dest = h[@"dest"];
    NSString *err = nil;
    if (dest.length) {
        [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
        NSError *moveErr = nil;
        if (![[NSFileManager defaultManager] moveItemAtURL:location toURL:[NSURL fileURLWithPath:dest] error:&moveErr]) {
            err = moveErr.localizedDescription ?: @"保存失败";
        }
    }
    void (^done)(NSString *, NSString *) = h[@"c"];
    [self.handlers removeObjectForKey:@(task.taskIdentifier)];
    if (done) { done(err ? nil : dest, err); }
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    NSDictionary *h = self.handlers[@(task.taskIdentifier)];
    if (!h) { return; }
    void (^done)(NSString *, NSString *) = h[@"c"];
    [self.handlers removeObjectForKey:@(task.taskIdentifier)];
    if (done) { done(nil, error.localizedDescription ?: @"下载失败"); }
}

@end

@interface LGMedia : NSObject
+ (void)imageFor:(NSString *)url completion:(void (^)(UIImage *image))completion;
+ (void)videoFor:(NSString *)url progress:(void (^)(double value))progress
       completion:(void (^)(NSString *path, NSString *error))completion;
+ (void)cancelFor:(NSString *)url;
@end

@implementation LGMedia

+ (NSString *)dir {
    NSString *base = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dir = [base stringByAppendingPathComponent:@"LGMedia"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

+ (NSString *)keyFor:(NSString *)string {
    const char *c = [string UTF8String];
    unsigned char digest[CC_MD5_DIGEST_LENGTH];
    CC_MD5(c, (CC_LONG)strlen(c), digest);
    NSMutableString *hex = [NSMutableString string];
    for (int i = 0; i < CC_MD5_DIGEST_LENGTH; i++) { [hex appendFormat:@"%02x", digest[i]]; }
    return hex;
}

+ (void)prefetch:(NSArray *)urls limit:(NSInteger)limit {
    NSInteger count = 0;
    for (id raw in urls) {
        if (count >= limit) { break; }
        NSString *url = AbsoluteURL(STR(raw));
        if (!url.length) { continue; }
        count++;
        [self imageFor:url completion:^(UIImage *image) { }];
    }
}

+ (void)imageFor:(NSString *)url completion:(void (^)(UIImage *))completion {
    if (!url.length) { return; }
    static NSCache *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [[NSCache alloc] init]; cache.countLimit = 200; });
    UIImage *cached = [cache objectForKey:url];
    if (cached) { completion(cached); return; }
    NSString *path = [[self dir] stringByAppendingPathComponent:[self keyFor:url]];
    if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
        UIImage *image = [UIImage imageWithContentsOfFile:path];
        if (image) { [cache setObject:image forKey:url]; completion(image); return; }
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    request.timeoutInterval = 20;
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
    [request setValue:@"*/*" forHTTPHeaderField:@"Accept"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (!data.length) { return; }
            UIImage *image = [UIImage imageWithData:data];
            if (image) {
                [data writeToFile:path atomically:YES];
                [cache setObject:image forKey:url];
                completion(image);
                return;
            }
            NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
            if ([LGAntiBot isChallenge:text] && LGSolveChallenge(text) && kChallengeCookie.length) {
                NSMutableURLRequest *retry = [request mutableCopy];
                [retry setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"];
                [[[NSURLSession sharedSession] dataTaskWithRequest:retry completionHandler:^(NSData *d2, NSURLResponse *r2, NSError *e2) {
                    if (!d2.length) { return; }
                    UIImage *img2 = [UIImage imageWithData:d2];
                    if (!img2) { return; }
                    [d2 writeToFile:path atomically:YES];
                    [cache setObject:img2 forKey:url];
                    completion(img2);
                }] resume];
            }
        }];
    [task resume];
}

+ (void)videoFor:(NSString *)url progress:(void (^)(double))progress completion:(void (^)(NSString *, NSString *))completion {
    if (!url.length) { completion(nil, @"没有视频地址"); return; }
    NSString *dir = [[self dir] stringByAppendingPathComponent:@"videos"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *path = [dir stringByAppendingPathComponent:[[self keyFor:url] stringByAppendingString:@".mp4"]];
    if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
        completion(path, nil);
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    NSURLSessionDownloadTask *task = [[LGDownloader shared].session downloadTaskWithRequest:request];
    NSMutableDictionary *handler = [NSMutableDictionary dictionary];
    handler[@"dest"] = path;
    if (progress) { handler[@"p"] = [progress copy]; }
    handler[@"c"] = [completion copy];
    [LGDownloader shared].handlers[@(task.taskIdentifier)] = handler;
    [task resume];
}

@end

#pragma mark - 弹幕

static UIColor *LGDamakuColor(NSString *hex) {
    if (![hex isKindOfClass:[NSString class]] || hex.length < 7) { return [UIColor whiteColor]; }
    unsigned int v = 0;
    if (![[NSScanner scannerWithString:[hex substringFromIndex:1]] scanHexInt:&v]) { return [UIColor whiteColor]; }
    return [UIColor colorWithRed:((v >> 16) & 0xFF) / 255.0 green:((v >> 8) & 0xFF) / 255.0 blue:(v & 0xFF) / 255.0 alpha:1];
}

@interface LGDamakuView : UIView
@property (nonatomic, copy) NSString *mid;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) NSMutableSet *emitted;
@property (nonatomic, strong) NSMutableArray *live;
@property (nonatomic, strong) CADisplayLink *link;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) NSInteger laneCursor;
@property (nonatomic, assign) double lastTime;
@property (nonatomic, copy) double (^timeProvider)(void);
@property (nonatomic, copy) void (^onError)(NSString *message);
- (void)bindMoment:(NSDictionary *)moment;
- (void)setRunning:(BOOL)running;
- (void)sendText:(NSString *)text completion:(void (^)(BOOL ok, NSString *error))completion;
@end

@implementation LGDamakuView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.clipsToBounds = YES;
        self.userInteractionEnabled = NO;
        self.items = [NSMutableArray array];
        self.emitted = [NSMutableSet set];
        self.live = [NSMutableArray array];
    }
    return self;
}

- (void)dealloc { [self.link invalidate]; }

- (void)bindMoment:(NSDictionary *)moment {
    NSString *mid = STR(moment[@"id"]);
    if ([mid isEqualToString:self.mid ?: @""]) { return; }
    [self reset];
    self.mid = mid;
    self.loaded = NO;
    self.loading = NO;
    self.items = [NSMutableArray array];
}

- (void)reset {
    [self.link invalidate];
    self.link = nil;
    for (UIView *v in self.subviews) { [v removeFromSuperview]; }
    [self.live removeAllObjects];
    [self.emitted removeAllObjects];
    self.laneCursor = 0;
    self.lastTime = 0;
}

- (void)loadIfNeeded {
    if (self.loaded || self.loading || !self.mid.length) { return; }
    self.loading = YES;
    NSString *encoded = [self.mid stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    __weak typeof(self) weakSelf = self;
    [LGAPI getRetry:[NSString stringWithFormat:@"/danmaku_list?mid=%@", encoded] tries:2 completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.loading = NO;
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.loaded = YES;
            NSString *message = STR(json[@"error"]);
            if (!message.length) { message = error.localizedDescription ?: @"弹幕加载失败"; }
            if (self_.onError) { self_.onError(message); }
            return;
        }
        self_.loading = NO;
        self_.loaded = YES;
        NSArray *raw = [json[@"items"] isKindOfClass:[NSArray class]] ? json[@"items"] : @[];
        [self_.items removeAllObjects];
        for (id item in raw) { if ([item isKindOfClass:[NSDictionary class]]) { [self_.items addObject:item]; } }
        [self_.items sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            double ta = [a[@"at"] doubleValue], tb = [b[@"at"] doubleValue];
            return ta < tb ? NSOrderedAscending : (ta > tb ? NSOrderedDescending : NSOrderedSame);
        }];
    }];
}

- (void)setRunning:(BOOL)running {
    _running = running;
    if (!running) { self.link.paused = YES; return; }
    if (!self.link) {
        self.link = [CADisplayLink displayLinkWithTarget:self selector:@selector(step:)];
        [self.link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
    self.link.paused = NO;
}

- (void)step:(CADisplayLink *)link {
    if (!self.running) { return; }
    double now = self.timeProvider ? self.timeProvider() : 0;
    if (now <= 0) { return; }
    if (now < self.lastTime - 0.8) {
        [self.emitted removeAllObjects];
        [self.live removeAllObjects];
        for (UIView *v in self.subviews) { [v removeFromSuperview]; }
    }
    self.lastTime = now;
    for (NSDictionary *item in self.items) {
        double at = [item[@"at"] doubleValue];
        NSString *key = STR(item[@"id"]);
        if (!key.length) { key = [NSString stringWithFormat:@"%p", item]; }
        if (at > now + 0.18) { continue; }
        if (at < now - 0.6) { continue; }
        if ([self.emitted containsObject:key]) { continue; }
        [self.emitted addObject:key];
        [self spawn:item at:now];
    }
    CGFloat width = self.bounds.size.width;
    NSMutableArray *dead = [NSMutableArray array];
    for (NSMutableDictionary *live in self.live) {
        UILabel *label = live[@"label"];
        double born = [live[@"born"] doubleValue];
        double elapsed = now - born;
        CGFloat lw = label.bounds.size.width;
        CGFloat x = width - (CGFloat)(elapsed / 7.2) * (width + lw);
        label.frame = CGRectMake(x, [live[@"y"] doubleValue], lw, 24);
        if (x + lw < -10 || elapsed > 7.5) {
            [label removeFromSuperview];
            [dead addObject:live];
        }
    }
    [self.live removeObjectsInArray:dead];
}

- (void)spawn:(NSDictionary *)item at:(double)now {
    NSString *text = STR(item[@"text"]);
    if (!text.length) { return; }
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = text;
    label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightHeavy];
    label.textColor = LGDamakuColor(STR(item[@"color"]));
    label.layer.shadowColor = [UIColor blackColor].CGColor;
    label.layer.shadowOpacity = 0.75;
    label.layer.shadowRadius = 2.0;
    label.layer.shadowOffset = CGSizeMake(0, 1);
    [label sizeToFit];
    CGFloat lw = MIN(label.bounds.size.width + 8, self.bounds.size.width - 24);
    NSInteger lanes = 5;
    CGFloat y = 8 + (self.laneCursor % lanes) * 28;
    self.laneCursor += 1;
    label.frame = CGRectMake(self.bounds.size.width, y, lw, 24);
    [self addSubview:label];
    NSMutableDictionary *live = [NSMutableDictionary dictionary];
    live[@"label"] = label;
    live[@"born"] = @(now);
    live[@"y"] = @(y);
    [self.live addObject:live];
    if (self.live.count > 22) {
        NSMutableDictionary *first = self.live.firstObject;
        UILabel *old = first[@"label"];
        [old removeFromSuperview];
        [self.live removeObjectAtIndex:0];
    }
}

- (void)sendText:(NSString *)text completion:(void (^)(BOOL, NSString *))completion {
    NSString *trim = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trim.length || !self.mid.length) { if (completion) { completion(NO, @"弹幕不能为空"); } return; }
    double at = self.timeProvider ? self.timeProvider() : 0;
    NSString *cid = [[NSUUID UUID] UUIDString];
    __weak typeof(self) weakSelf = self;
    [LGAPI postRetry:@"/danmaku_send" body:@{@"mid": self.mid, @"text": trim, @"at": @(at), @"color": @"#ffffff", @"cid": cid} tries:2
       completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *message = STR(json[@"error"]);
            if (!message.length) { message = error.localizedDescription ?: @"弹幕发送失败"; }
            if (completion) { completion(NO, message); }
            return;
        }
        NSDictionary *item = [json[@"item"] isKindOfClass:[NSDictionary class]] ? json[@"item"] : nil;
        if (item) {
            [self_.items addObject:item];
            [self_.items sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
                double ta = [a[@"at"] doubleValue], tb = [b[@"at"] doubleValue];
                return ta < tb ? NSOrderedAscending : (ta > tb ? NSOrderedDescending : NSOrderedSame);
            }];
            [self_.emitted removeObject:STR(item[@"id"])];
        }
        if (completion) { completion(YES, @""); }
    }];
}

@end

#pragma mark - 视频单元

@interface LGVideoCell : UIView
@property (nonatomic, strong) NSDictionary *moment;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) AVPlayerLayer *playerLayer;
@property (nonatomic, strong) UILabel *authorLabel;
@property (nonatomic, strong) UIButton *followButton;
@property (nonatomic, assign) BOOL following;
@property (nonatomic, strong) UILabel *captionLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UIImageView *coverView;
@property (nonatomic, strong) UIView *loadingBar;
@property (nonatomic, strong) UILabel *loadingLabel;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, copy) void (^onComment)(NSDictionary *moment);
@property (nonatomic, copy) void (^onLike)(NSDictionary *moment);
@property (nonatomic, copy) void (^onAuthor)(NSDictionary *moment);
@property (nonatomic, strong) UIButton *playBadge;
@property (nonatomic, strong) UIView *progressTrack;
@property (nonatomic, strong) UIView *progressFill;
@property (nonatomic, copy) NSString *videoURL;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UIScrollView *tagBar;
@property (nonatomic, strong) NSArray *tags;
@property (nonatomic, assign) BOOL tagLocked;
@property (nonatomic, assign) BOOL viewReported;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) NSTimer *ticker;
@property (nonatomic, assign) BOOL ready;
@property (nonatomic, assign) BOOL landscapeVideo;
@property (nonatomic, assign) CGFloat videoAspect;
@property (nonatomic, copy) NSString *localPath;
@property (nonatomic, strong) UIButton *fullscreenButton;
@property (nonatomic, strong) LGDamakuView *danmakuView;
@property (nonatomic, strong) UIButton *danmakuButton;
@property (nonatomic, assign) BOOL preloadOnly;
- (void)configure:(NSDictionary *)moment;
- (void)prepare;
- (void)preload;
- (void)play;
- (void)pause;
@end

@interface LGVideoFullscreenViewController : UIViewController
@property (nonatomic, copy) NSString *path;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) AVPlayerLayer *playerLayer;
@property (nonatomic, strong) UIButton *playButton;
@property (nonatomic, assign) double startTime;
@property (nonatomic, copy) void (^onClose)(double time);
@property (nonatomic, strong) NSDictionary *moment;
@property (nonatomic, strong) LGDamakuView *danmakuView;
@property (nonatomic, strong) NSTimer *danmakuTimer;
- (instancetype)initWithPath:(NSString *)path startTime:(double)startTime moment:(NSDictionary *)moment;
@end

@implementation LGVideoFullscreenViewController

- (instancetype)initWithPath:(NSString *)path startTime:(double)startTime moment:(NSDictionary *)moment {
    self = [super init];
    if (self) { _path = [path copy]; _startTime = startTime; _moment = moment; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.player = [AVPlayer playerWithURL:[NSURL fileURLWithPath:self.path]];
    self.playerLayer = [AVPlayerLayer playerLayerWithPlayer:self.player];
    self.playerLayer.frame = self.view.bounds;
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
    [self.view.layer addSublayer:self.playerLayer];

    self.danmakuView = [[LGDamakuView alloc] initWithFrame:self.view.bounds];
    __weak typeof(self) weakSelf = self;
    self.danmakuView.timeProvider = ^double {
        LGVideoFullscreenViewController *page = weakSelf;
        return page.player ? CMTimeGetSeconds(page.player.currentTime) : 0;
    };
    [self.danmakuView bindMoment:self.moment];
    [self.view addSubview:self.danmakuView];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(20, 18, 52, 36);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    [close setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    self.playButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.playButton.frame = CGRectMake(0, 0, 62, 62);
    self.playButton.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
    self.playButton.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    self.playButton.layer.cornerRadius = 31;
    [self.playButton setImage:[UIImage systemImageNamed:@"pause.fill"] forState:UIControlStateNormal];
    self.playButton.tintColor = [UIColor whiteColor];
    self.playButton.hidden = YES;
    [self.playButton addTarget:self action:@selector(togglePlay) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.playButton];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(togglePlay)];
    [self.view addGestureRecognizer:tap];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reachedEnd:)
                                                 name:AVPlayerItemDidPlayToEndTimeNotification object:self.player.currentItem];
    if (self.startTime > 0.2) {
        __weak typeof(self) weakSelf = self;
        [self.player seekToTime:CMTimeMakeWithSeconds(self.startTime, NSEC_PER_SEC)
              toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero
              completionHandler:^(BOOL finished) { [weakSelf.player play]; }];
    } else {
        [self.player play];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.playerLayer.frame = self.view.bounds;
    self.danmakuView.frame = self.view.bounds;
    self.playButton.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    gForceLandscape = YES;
    LGSetDeviceOrientation(UIInterfaceOrientationLandscapeRight);
    __weak typeof(self) weakSelf = self;
    [self.danmakuTimer invalidate];
    self.danmakuTimer = [NSTimer scheduledTimerWithTimeInterval:0.2 repeats:YES block:^(NSTimer *timer) {
        LGVideoFullscreenViewController *page = weakSelf;
        if (!page) { return; }
        AVPlayerItem *item = page.player.currentItem;
        BOOL playing = page.player.rate > 0 && page.player.timeControlStatus == AVPlayerTimeControlStatusPlaying;
        if (playing && item.status == AVPlayerItemStatusReadyToPlay && !page.danmakuView.loaded) {
            [page.danmakuView loadIfNeeded];
        }
        [page.danmakuView setRunning:playing];
    }];
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationLandscapeRight; }
- (BOOL)prefersStatusBarHidden { return YES; }

- (void)togglePlay {
    if (self.player.rate > 0) {
        [self.player pause];
        [self.danmakuView setRunning:NO];
        self.playButton.hidden = NO;
        [self.playButton setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
    } else {
        [self.player play];
        [self.danmakuView setRunning:YES];
        self.playButton.hidden = YES;
    }
}

- (void)reachedEnd:(NSNotification *)note {
    [self.player seekToTime:kCMTimeZero];
    [self.player play];
}

- (void)closeTapped {
    double current = self.player ? CMTimeGetSeconds(self.player.currentTime) : self.startTime;
    [self.danmakuTimer invalidate];
    self.danmakuTimer = nil;
    [self.danmakuView setRunning:NO];
    [self.player pause];
    [self dismissViewControllerAnimated:YES completion:^{
        gForceLandscape = NO;
        LGSetDeviceOrientation(UIInterfaceOrientationPortrait);
        if (self.onClose) { self.onClose(current); }
    }];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self.danmakuTimer invalidate];
    [self.danmakuView setRunning:NO];
    [self.player pause];
}

@end

@implementation LGVideoCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) { return nil; }
    self.backgroundColor = [UIColor blackColor];
    self.clipsToBounds = YES;
    self.layer.cornerRadius = 22;
    self.layer.cornerCurve = kCACornerCurveContinuous;

    self.coverView = [[UIImageView alloc] initWithFrame:self.bounds];
    self.coverView.contentMode = UIViewContentModeScaleAspectFill;
    self.coverView.clipsToBounds = YES;
    self.coverView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:self.coverView];

    self.playerLayer = [AVPlayerLayer layer];
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    [self.layer addSublayer:self.playerLayer];

    UIView *shade = [[UIView alloc] initWithFrame:self.bounds];
    shade.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = shade.bounds;
    gradient.colors = @[(id)[UIColor colorWithWhite:0 alpha:0.0].CGColor,
                        (id)[UIColor colorWithWhite:0 alpha:0.60].CGColor];
    gradient.locations = @[@0.5, @1.0];
    [shade.layer addSublayer:gradient];
    shade.userInteractionEnabled = NO;
    [self addSubview:shade];

    self.danmakuView = [[LGDamakuView alloc] initWithFrame:CGRectZero];
    __weak typeof(self) weakDanmaku = self;
    self.danmakuView.timeProvider = ^double {
        LGVideoCell *cell = weakDanmaku;
        if (!cell.player) { return 0; }
        return CMTimeGetSeconds(cell.player.currentTime);
    };
    self.danmakuView.onError = ^(NSString *message) {
        if (message.length) { LGToast(message); }
    };
    [self addSubview:self.danmakuView];

    self.playBadge = [UIButton buttonWithType:UIButtonTypeCustom];
    self.playBadge.frame = CGRectMake(0, 0, 64, 64);
    self.playBadge.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    self.playBadge.layer.cornerRadius = 32;
    [self.playBadge setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
    self.playBadge.tintColor = [UIColor whiteColor];
    self.playBadge.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin
                                    | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [self.playBadge addTarget:self action:@selector(togglePlay) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.playBadge];

    self.loadingBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.loadingBar.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
    self.loadingBar.layer.cornerRadius = 2;
    [self addSubview:self.loadingBar];

    self.loadingLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, [UIColor colorWithWhite:1 alpha:0.85]);
    [self addSubview:self.loadingLabel];

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.avatarView.layer.cornerRadius = 18;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    self.avatarView.backgroundColor = M3High();
    self.avatarView.userInteractionEnabled = YES;
    UITapGestureRecognizer *avatarTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(avatarTapped)];
    [self.avatarView addGestureRecognizer:avatarTap];
    [self addSubview:self.avatarView];

    self.authorLabel = LBL(CGRectZero, @"", 15, UIFontWeightSemibold, [UIColor whiteColor]);
    [self addSubview:self.authorLabel];

    self.captionLabel = LBL(CGRectZero, @"", 13, UIFontWeightRegular, [UIColor colorWithWhite:1 alpha:0.88]);
    self.captionLabel.numberOfLines = 2;
    [self addSubview:self.captionLabel];

    self.tagBar = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.tagBar.showsHorizontalScrollIndicator = NO;
    self.tagBar.alwaysBounceHorizontal = YES;
    [self addSubview:self.tagBar];

    UIButton *comment = [UIButton buttonWithType:UIButtonTypeSystem];
    [comment setImage:[UIImage systemImageNamed:@"bubble.left.fill"] forState:UIControlStateNormal];
    comment.tintColor = [UIColor whiteColor];
    comment.tag = 200;
    [comment addTarget:self action:@selector(commentTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:comment];

    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    [like setImage:[UIImage systemImageNamed:@"heart.fill"] forState:UIControlStateNormal];
    like.tintColor = [UIColor whiteColor];
    like.tag = 201;
    [like addTarget:self action:@selector(likeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:like];
    self.likeButton = like;

    self.countLabel = LBL(CGRectZero, @"", 12, UIFontWeightMedium, [UIColor whiteColor]);
    self.countLabel.textAlignment = NSTextAlignmentRight;
    [self addSubview:self.countLabel];

    self.progressTrack = [[UIView alloc] initWithFrame:CGRectZero];
    self.progressTrack.backgroundColor = [UIColor colorWithWhite:1 alpha:0.25];
    self.progressTrack.layer.cornerRadius = 1.5;
    [self addSubview:self.progressTrack];

    self.progressFill = [[UIView alloc] initWithFrame:CGRectZero];
    self.progressFill.backgroundColor = M3Primary();
    self.progressFill.layer.cornerRadius = 1.5;
    [self.progressTrack addSubview:self.progressFill];

    self.timeLabel = LBL(CGRectZero, @"", 11, UIFontWeightMedium, [UIColor colorWithWhite:1 alpha:0.75]);
    [self addSubview:self.timeLabel];

    self.fullscreenButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.fullscreenButton.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
    self.fullscreenButton.layer.cornerRadius = 17;
    self.fullscreenButton.layer.cornerCurve = kCACornerCurveContinuous;
    [self.fullscreenButton setTitle:@" 全屏观看" forState:UIControlStateNormal];
    [self.fullscreenButton setImage:[UIImage systemImageNamed:@"arrow.up.left.and.arrow.down.right"] forState:UIControlStateNormal];
    self.fullscreenButton.tintColor = [UIColor whiteColor];
    [self.fullscreenButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.fullscreenButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.fullscreenButton.hidden = YES;
    [self.fullscreenButton addTarget:self action:@selector(fullscreenTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.fullscreenButton];

    self.danmakuButton = [UIButton buttonWithType:UIButtonTypeSystem];
    
    [self.danmakuButton setTitle:nil forState:UIControlStateNormal];
    [self.danmakuButton setImage:[UIImage systemImageNamed:@"text.bubble.fill"] forState:UIControlStateNormal];
    self.danmakuButton.tintColor = [UIColor whiteColor];
    self.danmakuButton.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.42];
    self.danmakuButton.layer.cornerRadius = 19;
    self.danmakuButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.danmakuButton.hidden = YES;
    [self.danmakuButton addTarget:self action:@selector(danmakuTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.danmakuButton];

    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(togglePlay)]];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGFloat aspect = self.videoAspect > 0 ? self.videoAspect : (16.0 / 9.0);
    CGRect videoRect = self.bounds;
    if (self.landscapeVideo) {
        CGFloat vh = w / aspect;
        CGFloat maxH = h - 150;
        if (vh > maxH) { vh = maxH; }
        videoRect = CGRectMake(0, (h - vh) / 2 - 10, w, vh);
    }
    self.playerLayer.frame = videoRect;
    self.coverView.frame = videoRect;
    self.danmakuView.frame = videoRect;
    self.playBadge.center = CGPointMake(w / 2, CGRectGetMidY(videoRect) - 20);
    self.avatarView.frame = CGRectMake(18, h - 158, 36, 36);
    self.authorLabel.frame = CGRectMake(62, h - 156, w - 160, 20);
    self.captionLabel.frame = CGRectMake(62, h - 136, w - 140, 38);
    self.tagBar.frame = CGRectMake(62, h - 94, w - 140, 24);
    UIButton *comment = [self viewWithTag:200];
    comment.frame = CGRectMake(w - 62, h - 150, 40, 40);
    UIButton *like = [self viewWithTag:201];
    like.frame = CGRectMake(w - 62, h - 100, 40, 40);
    self.countLabel.frame = CGRectMake(w - 100, h - 64, 78, 20);
    self.progressTrack.frame = CGRectMake(20, h - 22, w - 120, 3);
    self.progressFill.frame = CGRectMake(0, 0, self.progressTrack.bounds.size.width * 0.0, 3);
    self.timeLabel.frame = CGRectMake(20, h - 42, 90, 16);
    self.loadingBar.frame = CGRectMake(w / 2 - 60, CGRectGetMidY(videoRect) + 42, 120, 3);
    self.loadingLabel.frame = CGRectMake(w / 2 - 70, CGRectGetMidY(videoRect) + 50, 140, 16);
    self.loadingLabel.textAlignment = NSTextAlignmentCenter;
    self.fullscreenButton.frame = CGRectMake(w / 2 - 64, CGRectGetMaxY(videoRect) + 12, 128, 34);
    self.fullscreenButton.hidden = !self.landscapeVideo;
    self.danmakuButton.frame = CGRectMake(w - 54, CGRectGetMinY(videoRect) + 10, 38, 38);
    self.danmakuButton.hidden = !self.videoURL.length;
}

- (void)avatarTapped {
    if (self.onAuthor) { self.onAuthor(self.moment); }
}

- (void)configure:(NSDictionary *)moment {
    self.moment = moment;
    self.ready = NO;
    self.tagLocked = NO;
    self.viewReported = NO;
    self.landscapeVideo = NO;
    self.videoAspect = 0;
    self.fullscreenButton.hidden = YES;
    self.coverView.contentMode = UIViewContentModeScaleAspectFill;
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    [self.player pause];
    self.player = nil;
    self.playerLayer.player = nil;
    self.playBadge.hidden = YES;
    self.loadingBar.hidden = NO;
    self.loadingLabel.hidden = NO;
    self.loadingBar.alpha = 1;

    NSDictionary *video = [moment[@"video"] isKindOfClass:[NSDictionary class]] ? moment[@"video"]
                        : ([moment[@"video"] isKindOfClass:[NSString class]] ? @{@"url": moment[@"video"]} : nil);
    NSString *urlString = AbsoluteURL(video[@"url"]);
    NSString *thumb = AbsoluteURL(video[@"thumb"] ?: moment[@"image"]);

    if (thumb.length) {
        __weak typeof(self) weakSelf = self;
        [LGMedia imageFor:thumb completion:^(UIImage *image) {
            typeof(self) self_ = weakSelf;
            if (self_) { self_.coverView.image = image; }
        }];
    }

    NSDictionary *author = [moment[@"author"] isKindOfClass:[NSDictionary class]] ? moment[@"author"] : nil;
    NSDictionary *vacc = [moment[@"vaccount"] isKindOfClass:[NSDictionary class]] ? moment[@"vaccount"] : nil;
    NSString *name = STR(vacc[@"name"]);
    if (!name.length) { name = STR(author[@"name"]); }
    if (!name.length) { name = STR(moment[@"user_name"]); }
    if (!name.length) { name = @"匿名用户"; }
    self.authorLabel.text = name;
    self.tags = LGTagsFromMoment(moment);
    NSString *caption = LGContentWithoutTags(STR(moment[@"content"]));
    self.captionLabel.text = caption;
    self.captionLabel.hidden = !caption.length;
    [self renderTags];

    NSString *avatar = AbsoluteURL(vacc[@"avatar"] ?: author[@"avatar"]);
    if (avatar.length) {
        __weak typeof(self) weakSelf = self;
        [LGMedia imageFor:avatar completion:^(UIImage *image) {
            typeof(self) self_ = weakSelf;
            if (self_) { self_.avatarView.image = image; }
        }];
    }

    NSInteger comments = [moment[@"comments"] isKindOfClass:[NSArray class]] ? [moment[@"comments"] count] : 0;
    NSInteger likes = [moment[@"likes"] isKindOfClass:[NSArray class]] ? [moment[@"likes"] count] : 0;
    NSString *me = LGMeId();
    BOOL liked = NO;
    for (id who in (NSArray *)(moment[@"likes"] ?: @[])) { if ([STR(who) isEqualToString:me]) { liked = YES; break; } }
    [self applyLiked:liked];
    self.countLabel.text = [NSString stringWithFormat:@"%ld 赞 · %ld 评", (long)likes, (long)comments];

    self.videoURL = urlString;
    self.preloadOnly = NO;
    [self.danmakuView bindMoment:moment];
    [self.danmakuView setRunning:NO];
    self.danmakuButton.hidden = !urlString.length;
    self.ready = NO;
    self.loadingBar.alpha = 0;
    self.loadingLabel.text = urlString.length ? @"点击播放" : @"没有视频地址";
    self.playBadge.hidden = !urlString.length;

    if (!urlString.length) {
        return;
    }
}

- (void)preload {
    if (self.ready || self.loading) { return; }
    self.preloadOnly = YES;
    [self prepare];
}

- (void)prepare {
    if (self.ready || self.loading) { return; }
    NSString *urlString = self.videoURL;
    if (!urlString.length) { return; }
    self.loading = YES;

    __weak typeof(self) weakSelf = self;
    [LGMedia videoFor:urlString progress:^(double value) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        CGFloat width = self_.loadingBar.bounds.size.width;
        self_.loadingBar.alpha = 1;
        UIView *fill = [self_.loadingBar viewWithTag:900];
        if (!fill) {
            fill = [[UIView alloc] initWithFrame:CGRectZero];
            fill.backgroundColor = M3Primary();
            fill.tag = 900;
            [self_.loadingBar addSubview:fill];
        }
        fill.frame = CGRectMake(0, 0, width * value, 3);
        self_.loadingLabel.text = [NSString stringWithFormat:@"正在加载 %.0f%%", value * 100];
    } completion:^(NSString *path, NSString *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!path) {
            self_.loading = NO;
            self_.loadingLabel.text = error.length ? error : @"加载失败，点击重试";
            return;
        }
        self_.loading = NO;
        self_.loadingBar.hidden = YES;
        self_.loadingLabel.hidden = YES;
        BOOL autoPlay = !self_.preloadOnly;
        self_.preloadOnly = NO;
        [self_ startPlayingPath:path autoPlay:autoPlay];
    }];
}

- (void)startPlayingPath:(NSString *)path autoPlay:(BOOL)autoPlay {
    if (self.ready) { return; }
    self.ready = YES;
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL fileURLWithPath:path]];
    AVPlayer *player = [AVPlayer playerWithPlayerItem:item];
    player.muted = NO;
    player.volume = 1.0;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback
                                     withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    self.localPath = path;
    AVAssetTrack *track = [[item.asset tracksWithMediaType:AVMediaTypeVideo] firstObject];
    if (track) {
        CGSize natural = track.naturalSize;
        CGAffineTransform transform = track.preferredTransform;
        CGRect box = CGRectApplyAffineTransform(CGRectMake(0, 0, natural.width, natural.height), transform);
        CGFloat dw = fabs(box.size.width), dh = fabs(box.size.height);
        if (dw > 0 && dh > 0) {
            self.videoAspect = dw / dh;
            self.landscapeVideo = dw > dh;
        }
    }
    self.coverView.contentMode = self.landscapeVideo ? UIViewContentModeScaleAspectFit : UIViewContentModeScaleAspectFill;
    self.playerLayer.videoGravity = self.landscapeVideo ? AVLayerVideoGravityResizeAspect : AVLayerVideoGravityResizeAspectFill;
    [self setNeedsLayout];
    self.player = player;
    self.playerLayer.player = player;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reachedEnd:)
                                                 name:AVPlayerItemDidPlayToEndTimeNotification object:item];
    if (autoPlay) {
        [player play];
        self.playBadge.hidden = YES;
        [self.danmakuView setRunning:YES];
    } else {
        self.playBadge.hidden = YES;
        [self.danmakuView setRunning:NO];
    }
    [self startTicker];
}

- (void)startTicker {
    [self.ticker invalidate];
    __weak typeof(self) weakSelf = self;
    self.ticker = [NSTimer scheduledTimerWithTimeInterval:0.2 repeats:YES block:^(NSTimer *timer) {
        typeof(self) self_ = weakSelf;
        if (!self_ || !self_.player) { return; }
        AVPlayerItem *item = self_.player.currentItem;
        BOOL playing = self_.player.rate > 0 && self_.player.timeControlStatus == AVPlayerTimeControlStatusPlaying;
        if (playing && item.status == AVPlayerItemStatusReadyToPlay && !self_.danmakuView.loaded) {
            [self_.danmakuView loadIfNeeded];
        }
        [self_.danmakuView setRunning:playing];
        double duration = CMTimeGetSeconds(item.duration);
        double current = CMTimeGetSeconds(self_.player.currentTime);
        if (duration > 0 && isfinite(duration)) {
            CGFloat width = self_.progressTrack.bounds.size.width;
            self_.progressFill.frame = CGRectMake(0, 0, width * (current / duration), 3);
            self_.timeLabel.text = [NSString stringWithFormat:@"%d:%02d / %d:%02d",
                                    (int)current / 60, (int)current % 60, (int)duration / 60, (int)duration % 60];
        }
    }];
}

- (void)reachedEnd:(NSNotification *)note {
    [self reportVideoView];
    [self.player seekToTime:kCMTimeZero];
    [self.player play];
}

- (void)reportVideoView {
    if (self.viewReported) { return; }
    self.viewReported = YES;
    NSString *mid = STR(self.moment[@"id"]);
    if (!mid.length) { return; }
    [LGAPI post:@"/video_view" body:@{@"moment_id": mid} completion:^(NSDictionary *json, NSError *error) {
        if (!error && [json[@"view_count"] isKindOfClass:[NSNumber class]]) {
            NSMutableDictionary *m = [self.moment mutableCopy];
            m[@"view_count"] = json[@"view_count"];
            self.moment = m;
        }
    }];
}

- (void)togglePlay {
    if (!self.player) { [self prepare]; return; }
    if (self.player.rate > 0) {
        [self.player pause];
        [self.danmakuView setRunning:NO];
        self.playBadge.hidden = NO;
    } else {
        [self.player play];
        [self.danmakuView setRunning:YES];
        self.playBadge.hidden = YES;
    }
}

- (void)play {
    if (!self.player) {
        self.preloadOnly = NO;
        [self prepare];
        return;
    }
    [self.player play];
    [self.danmakuView setRunning:YES];
    self.playBadge.hidden = YES;
}

- (void)pause {
    [self.player pause];
    [self.danmakuView setRunning:NO];
    if (self.player) { self.playBadge.hidden = NO; }
}

- (UIViewController *)hostViewController {
    UIResponder *responder = self.nextResponder;
    while (responder && ![responder isKindOfClass:[UIViewController class]]) { responder = responder.nextResponder; }
    return (UIViewController *)responder;
}

- (void)fullscreenTapped {
    if (!self.localPath.length) { [self prepare]; return; }
    UIViewController *host = [self hostViewController];
    if (!host) { return; }
    double current = self.player ? CMTimeGetSeconds(self.player.currentTime) : 0;
    if (!isfinite(current) || current < 0) { current = 0; }
    [self pause];
    LGVideoFullscreenViewController *fullscreen = [[LGVideoFullscreenViewController alloc] initWithPath:self.localPath startTime:current moment:self.moment];
    fullscreen.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    fullscreen.onClose = ^(double time) {
        LGVideoCell *cell = weakSelf;
        if (!cell) { return; }
        if (cell.player && time > 0.2) {
            [cell.player seekToTime:CMTimeMakeWithSeconds(time, NSEC_PER_SEC)
                    toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero completionHandler:nil];
        }
        [cell play];
    };
    gForceLandscape = YES;
    [host presentViewController:fullscreen animated:YES completion:nil];
}

- (void)renderTags {
    for (UIView *v in self.tagBar.subviews) { [v removeFromSuperview]; }
    NSArray *tags = self.tags ?: @[];
    self.tagBar.hidden = tags.count == 0;
    CGFloat x = 0;
    for (NSString *tag in tags) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        NSString *title = [NSString stringWithFormat:@"#%@", tag];
        [b setTitle:title forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        b.contentEdgeInsets = UIEdgeInsetsMake(0, 10, 0, 10);
        b.layer.cornerRadius = 11;
        b.layer.cornerCurve = kCACornerCurveContinuous;
        b.backgroundColor = [[UIColor colorWithRed:0.16 green:0.48 blue:0.94 alpha:1] colorWithAlphaComponent:0.16];
        [b setTitleColor:[UIColor colorWithRed:0.32 green:0.66 blue:1 alpha:1] forState:UIControlStateNormal];
        CGSize size = [title sizeWithAttributes:@{NSFontAttributeName: b.titleLabel.font}];
        CGFloat bw = ceil(size.width) + 20;
        b.frame = CGRectMake(x, 1, bw, 22);
        [b addTarget:self action:@selector(tagTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.tagBar addSubview:b];
        x += bw + 8;
    }
    self.tagBar.contentSize = CGSizeMake(x, 24);
}

- (void)applyLiked:(BOOL)liked {
    [self.likeButton setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    self.likeButton.tintColor = liked ? [UIColor colorWithRed:1.0 green:0.16 blue:0.32 alpha:1] : [UIColor whiteColor];
}

- (void)tagTapped:(UIButton *)sender {
    NSString *title = [sender titleForState:UIControlStateNormal];
    title = [title stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([title hasPrefix:@"#"]) { title = [title substringFromIndex:1]; }
    if (!title.length) { return; }
    UIViewController *host = [self hostViewController];
    Class cls = NSClassFromString(@"LGVideoTagViewController");
    if (!host || !cls) { return; }
    UIViewController *page = [[cls alloc] init];
    [page setValue:title forKey:@"tag"];
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [host presentViewController:page animated:YES completion:nil];
}

- (void)danmakuTapped {
    if (!self.danmakuView.mid.length) { LGToast(@"这条视频暂时不能发弹幕"); return; }
    if (!self.player) { LGToast(@"等视频加载好再发弹幕"); return; }
    UIViewController *host = [self hostViewController];
    if (!host) { return; }
    BOOL wasPlaying = self.player.rate > 0;
    [self.player pause];
    [self.danmakuView setRunning:NO];
    self.playBadge.hidden = NO;

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发弹幕"
                                                                 message:@"发送时视频已暂停，发送完成后继续播放"
                                                          preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"说点什么…";
        textField.returnKeyType = UIReturnKeySend;
    }];
    __weak typeof(self) weakSelf = self;
    UIAlertAction *send = [UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        LGVideoCell *cell = weakSelf;
        if (!cell) { return; }
        NSString *text = alert.textFields.firstObject.text;
        [cell.danmakuView sendText:text completion:^(BOOL ok, NSString *error) {
            if (wasPlaying) { [cell play]; }
            if (!ok) { LGToast(error.length ? error : @"弹幕发送失败"); }
        }];
    }];
    UIAlertAction *cancel = [UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        LGVideoCell *cell = weakSelf;
        if (!cell) { return; }
        if (wasPlaying) { [cell play]; }
    }];
    [alert addAction:cancel];
    [alert addAction:send];
    [host presentViewController:alert animated:YES completion:nil];
}

- (void)commentTapped {
    if (self.onComment) { self.onComment(self.moment); }
}

- (void)likeTapped {
    if (self.onLike) { self.onLike(self.moment); }
}

@end

#pragma mark - 表情面板

@interface StickerPanel : UIViewController <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) NSArray *stickers;
@property (nonatomic, copy) void (^onPick)(NSDictionary *sticker);
@end

static NSArray *LGPresetEmojis(void) {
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

@interface LGPlayer : NSObject
@property (nonatomic, strong) AVAudioPlayer *player;
+ (instancetype)shared;
- (void)playURL:(NSString *)url;
- (void)playFile:(NSString *)path;
- (void)stop;
@end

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
}

- (void)playFile:(NSString *)path {
    if (!path.length) { return; }
    [self stop];
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback error:nil];
    [session setActive:YES error:nil];
    AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithContentsOfURL:[NSURL fileURLWithPath:path] error:nil];
    if (!player) { return; }
    self.player = player;
    [player play];
}

- (void)playURL:(NSString *)url {
    if (!url.length) { return; }
    [self stop];
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback error:nil];
    [session setActive:YES error:nil];
    __weak typeof(self) weakSelf = self;
    [[[NSURLSession sharedSession] dataTaskWithURL:[NSURL URLWithString:url]
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (!data.length) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:data error:nil];
                if (!player) { return; }
                weakSelf.player = player;
                [player play];
            });
        }] resume];
}

@end

@interface LGRecorder : NSObject
@property (nonatomic, strong) AVAudioRecorder *recorder;
@property (nonatomic, strong) NSString *path;
@property (nonatomic, assign) CFAbsoluteTime startAt;
@property (nonatomic, assign) BOOL recording;
+ (instancetype)shared;
- (BOOL)start;
- (NSData *)stopWithDuration:(double *)duration;
- (void)cancel;
- (double)currentSeconds;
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

@interface StickerTray : UIView <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) NSArray *stickers;
@property (nonatomic, copy) void (^onPick)(NSDictionary *sticker);
@property (nonatomic, copy) void (^onDice)(void);
- (void)reload;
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

#pragma mark - 评论面板

static NSString *LGCommentCID(NSDictionary *comment) {
    NSString *cid = STR(comment[@"cid"]);
    if (!cid.length) { cid = STR(comment[@"id"]); }
    return cid;
}

static NSString *LGCommentParentCID(NSDictionary *comment) {
    NSString *parent = STR(comment[@"reply_to"]);
    if (!parent.length) { parent = STR(comment[@"comment_id"]); }
    return parent;
}

static UIColor *LGCommentAvatarColor(NSString *key) {
    static NSArray *colors = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        colors = @[[UIColor colorWithRed:0.42 green:0.30 blue:0.78 alpha:1],
                   [UIColor colorWithRed:0.24 green:0.55 blue:0.86 alpha:1],
                   [UIColor colorWithRed:0.90 green:0.42 blue:0.55 alpha:1],
                   [UIColor colorWithRed:0.20 green:0.68 blue:0.55 alpha:1],
                   [UIColor colorWithRed:0.93 green:0.56 blue:0.28 alpha:1]];
    });
    NSUInteger h = key.length ? [key hash] : 0;
    return colors[h % colors.count];
}

static NSArray *LGTagsFromMoment(NSDictionary *moment) {
    NSArray *tags = [moment[@"tags"] isKindOfClass:[NSArray class]] ? moment[@"tags"] : nil;
    if (tags.count) {
        NSMutableArray *out = [NSMutableArray array];
        for (id t in tags) {
            NSString *s = [STR(t) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            s = [s stringByReplacingOccurrencesOfString:@"#" withString:@""];
            if (s.length && ![out containsObject:s]) { [out addObject:s]; }
        }
        if (out.count) { return out; }
    }
    NSString *content = STR(moment[@"content"]);
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"#([^\\s#，。,.!?！？、:：;；]+)" options:0 error:nil];
    NSMutableArray *out = [NSMutableArray array];
    for (NSTextCheckingResult *r in [re matchesInString:content options:0 range:NSMakeRange(0, content.length)]) {
        if (r.numberOfRanges > 1) {
            NSString *tag = [content substringWithRange:[r rangeAtIndex:1]];
            if (tag.length && ![out containsObject:tag]) { [out addObject:tag]; }
        }
    }
    return out;
}

static NSString *LGContentWithoutTags(NSString *content) {
    if (!content.length) { return @""; }
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"#[^\\s#，。,.!?！？、:：;；]+" options:0 error:nil];
    NSString *clean = [re stringByReplacingMatchesInString:content options:0 range:NSMakeRange(0, content.length) withTemplate:@""];
    return [clean stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

@interface LGCommentCell : UITableViewCell
@property (nonatomic, strong) UIView *avatarView;
@property (nonatomic, strong) UIImageView *avatarImageView;
@property (nonatomic, strong) UILabel *avatarLabel;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *contentLabel;
@property (nonatomic, strong) UIImageView *stickerView;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) UIButton *replyButton;
@property (nonatomic, strong) UIButton *repliesButton;
@property (nonatomic, strong) UIButton *pinButton;
@property (nonatomic, assign) BOOL isOwner;
@property (nonatomic, assign) BOOL showUpBadge;
@property (nonatomic, copy) void (^onPin)(void);
@property (nonatomic, strong) UIView *threadLine;
@property (nonatomic, copy) NSString *stickerURLString;
@property (nonatomic, copy) NSString *avatarURLString;
@property (nonatomic, copy) void (^onLike)(void);
@property (nonatomic, copy) void (^onReply)(void);
@property (nonatomic, copy) void (^onToggleReplies)(void);
- (void)configureWithComment:(NSDictionary *)comment
                        reply:(BOOL)isReply
                     expanded:(BOOL)expanded
                   replyCount:(NSInteger)replyCount
                        width:(CGFloat)width;
+ (CGFloat)heightForComment:(NSDictionary *)comment
                      reply:(BOOL)isReply
                replyCount:(NSInteger)replyCount
                      width:(CGFloat)width;
@end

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

@interface CommentViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *moment;
@property (nonatomic, strong) NSMutableArray *comments;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIButton *emojiButton;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, strong) NSString *replyTo;
@property (nonatomic, strong) NSString *replyName;
@property (nonatomic, copy) void (^onChanged)(void);
@property (nonatomic, strong) UIView *dimView;
@property (nonatomic, strong) UIView *sheetView;
@property (nonatomic, strong) UIView *emojiPanel;
@property (nonatomic, assign) CGFloat keyboardOverlap;
@property (nonatomic, assign) BOOL didAnimate;
@property (nonatomic, assign) BOOL emojiOpen;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) NSMutableSet *expandedCIDs;
@property (nonatomic, strong) NSMutableSet *likingCIDs;
@property (nonatomic, strong) UILabel *emptyLabel;
@end

@implementation CommentViewController

- (instancetype)initWithMoment:(NSDictionary *)moment {
    self = [super init];
    if (self) {
        _moment = moment;
        _comments = [NSMutableArray arrayWithArray:[self normalizedComments:[moment[@"comments"] isKindOfClass:[NSArray class]] ? moment[@"comments"] : @[]]];
        _expandedCIDs = [NSMutableSet set];
        _likingCIDs = [NSMutableSet set];
    }
    return self;
}

- (NSMutableArray *)normalizedComments:(NSArray *)list {
    NSMutableArray *out = [NSMutableArray array];
    for (id raw in list) {
        if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
        NSMutableDictionary *comment = [raw mutableCopy];
        if ([comment[@"likes"] isKindOfClass:[NSArray class]]) {
            comment[@"likes"] = [comment[@"likes"] mutableCopy];
        }
        [out addObject:comment];
    }
    return out;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    self.dimView = [[UIView alloc] initWithFrame:self.view.bounds];
    self.dimView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.34];
    self.dimView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.dimView];
    [self.dimView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeTapped)]];

    self.sheetView = [[UIView alloc] initWithFrame:CGRectZero];
    self.sheetView.backgroundColor = M3Surface();
    self.sheetView.layer.cornerRadius = 24;
    self.sheetView.layer.cornerCurve = kCACornerCurveContinuous;
    self.sheetView.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    self.sheetView.clipsToBounds = YES;
    [self.view addSubview:self.sheetView];

    UIView *grabber = [[UIView alloc] initWithFrame:CGRectMake(0, 7, 38, 4)];
    grabber.tag = 7001;
    grabber.backgroundColor = [M3Variant() colorWithAlphaComponent:0.30];
    grabber.layer.cornerRadius = 2;
    [self.sheetView addSubview:grabber];

    self.titleLabel = LBL(CGRectMake(20, 18, 240, 26), @"评论", 20, UIFontWeightBold, M3OnSurface());
    [self.sheetView addSubview:self.titleLabel];

    UIButton *close = BTN(CGRectMake(self.view.bounds.size.width - 78, 16, 60, 30), @"关闭", self, @selector(closeTapped));
    close.tag = 7100;
    close.backgroundColor = M3High();
    close.layer.cornerRadius = 15;
    close.layer.cornerCurve = kCACornerCurveContinuous;
    close.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [close setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [self.sheetView addSubview:close];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.estimatedRowHeight = 86;
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.table.contentInset = UIEdgeInsetsMake(4, 0, 8, 0);
    [self.sheetView addSubview:self.table];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(pullRefresh) forControlEvents:UIControlEventValueChanged];
    self.table.refreshControl = refresh;

    self.emptyLabel = LBL(CGRectZero, @"还没有评论，来抢沙发", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.hidden = YES;
    [self.sheetView addSubview:self.emptyLabel];

    self.emojiButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.emojiButton.backgroundColor = M3High();
    self.emojiButton.layer.cornerRadius = 22;
    self.emojiButton.layer.cornerCurve = kCACornerCurveContinuous;
    [self.emojiButton setImage:LGIconImage(@"face.smiling.fill", 20) forState:UIControlStateNormal];
    self.emojiButton.tintColor = M3Primary();
    [self.emojiButton addTarget:self action:@selector(toggleEmoji) forControlEvents:UIControlEventTouchUpInside];
    [self.sheetView addSubview:self.emojiButton];

    self.input = FIELD(CGRectZero, @"说点什么…", NO);
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeySend;
    self.input.backgroundColor = M3High();
    self.input.layer.cornerRadius = 22;
    self.input.layer.cornerCurve = kCACornerCurveContinuous;
    self.input.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 1)];
    self.input.leftViewMode = UITextFieldViewModeAlways;
    [self.sheetView addSubview:self.input];

    self.sendButton = FILLED(CGRectZero, @"发送", self, @selector(sendTapped));
    [self.sheetView addSubview:self.sendButton];

    self.hintLabel = LBL(CGRectZero, @"", 11, UIFontWeightRegular, M3Variant());
    [self.sheetView addSubview:self.hintLabel];

    [self buildEmojiPanel];
    [self rebuildRows];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardChanged:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardChanged:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat overlap = MIN(self.keyboardOverlap, MAX(0, h - 140));
    CGFloat base = MAX(340, h * 0.58);
    CGFloat sheetH = MIN(base, MAX(280, h - overlap - 34));
    CGFloat y = h - sheetH - overlap;
    self.sheetView.frame = CGRectMake(0, y, w, sheetH);
    self.emojiPanel.frame = CGRectMake(0, h - 240, w, 240);
    self.emojiPanel.hidden = !self.emojiOpen;

    UIView *grabber = [self.sheetView viewWithTag:7001];
    grabber.center = CGPointMake(w / 2, 9);
    UIButton *close = [self.sheetView viewWithTag:7100];
    close.frame = CGRectMake(w - 78, 16, 60, 30);
    self.titleLabel.frame = CGRectMake(20, 18, w - 110, 26);

    CGFloat bottomPad = overlap > 0 ? 8 : MAX(10, self.view.safeAreaInsets.bottom);
    CGFloat inputY = sheetH - 52 - bottomPad;
    self.input.frame = CGRectMake(68, inputY, w - 68 - 16 - 78, 44);
    self.emojiButton.frame = CGRectMake(16, inputY, 44, 44);
    self.sendButton.frame = CGRectMake(w - 86, inputY, 70, 44);
    self.hintLabel.frame = CGRectMake(20, inputY - 17, w - 40, 15);
    self.table.frame = CGRectMake(0, 54, w, MAX(0, inputY - 54 - 18));
    self.emptyLabel.frame = CGRectMake(24, CGRectGetMidY(self.table.frame) - 10, w - 48, 24);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.didAnimate) { return; }
    self.didAnimate = YES;
    CGFloat h = self.view.bounds.size.height;
    self.sheetView.transform = CGAffineTransformMakeTranslation(0, h);
    self.dimView.alpha = 0;
    [UIView animateWithDuration:0.30 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.sheetView.transform = CGAffineTransformIdentity;
        self.dimView.alpha = 1;
    } completion:nil];
}

- (void)keyboardChanged:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect converted = [self.view convertRect:frame fromView:nil];
    BOOL hiding = [note.name isEqualToString:UIKeyboardWillHideNotification];
    CGFloat overlap = hiding ? (self.emojiOpen ? 240 : 0)
                             : MAX(0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(converted));
    if (!hiding && overlap > 0) {
        self.emojiOpen = NO;
        self.emojiPanel.hidden = YES;
    }
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    self.keyboardOverlap = overlap;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25)
                          delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        [self.view layoutIfNeeded];
    } completion:nil];
}

- (void)rebuildRows {
    NSMutableArray *roots = [NSMutableArray array];
    NSMutableDictionary *byID = [NSMutableDictionary dictionary];
    NSMutableDictionary *children = [NSMutableDictionary dictionary];
    for (NSDictionary *comment in self.comments) {
        NSString *cid = LGCommentCID(comment);
        if (cid.length) { byID[cid] = comment; }
    }
    for (NSDictionary *comment in self.comments) {
        NSString *cid = LGCommentCID(comment);
        NSString *parent = LGCommentParentCID(comment);
        if (parent.length && byID[parent] && ![parent isEqualToString:cid]) {
            NSMutableArray *list = children[parent];
            if (!list) { list = [NSMutableArray array]; children[parent] = list; }
            [list addObject:comment];
        } else {
            [roots addObject:comment];
        }
    }
    [roots sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        BOOL pa = [a[@"pinned"] boolValue], pb = [b[@"pinned"] boolValue];
        if (pa != pb) { return pa ? NSOrderedAscending : NSOrderedDescending; }
        return NSOrderedSame;
    }];
    self.rows = [NSMutableArray array];
    for (NSDictionary *root in roots) {
        NSString *cid = LGCommentCID(root);
        NSMutableArray *kids = cid.length ? children[cid] : nil;
        NSInteger declared = [root[@"replies"] isKindOfClass:[NSArray class]] ? [(NSArray *)root[@"replies"] count] : 0;
        NSInteger count = MAX((NSInteger)(kids ? kids.count : 0), declared);
        BOOL expanded = cid.length && [self.expandedCIDs containsObject:cid];
        [self.rows addObject:@{@"comment": root, @"reply": @NO, @"count": @(count), @"expanded": @(expanded)}];
        if (expanded && kids.count) {
            for (NSDictionary *kid in kids) {
                [self.rows addObject:@{@"comment": kid, @"reply": @YES, @"count": @0, @"expanded": @NO}];
            }
        }
    }
    self.titleLabel.text = self.comments.count ? [NSString stringWithFormat:@"评论 · %lu", (unsigned long)self.comments.count] : @"评论";
    self.emptyLabel.hidden = self.rows.count > 0;
}

- (NSDictionary *)commentForCID:(NSString *)cid {
    if (!cid.length) { return nil; }
    for (NSDictionary *comment in self.comments) {
        if ([LGCommentCID(comment) isEqualToString:cid]) { return comment; }
    }
    return nil;
}

- (NSInteger)numberOfRows {
    return self.rows.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.rows.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *comment = row[@"comment"];
    return [LGCommentCell heightForComment:comment reply:[row[@"reply"] boolValue]
                                replyCount:[row[@"count"] integerValue] width:tableView.bounds.size.width];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    LGCommentCell *cell = [tableView dequeueReusableCellWithIdentifier:@"comment-v2"];
    if (!cell) { cell = [[LGCommentCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"comment-v2"]; }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *comment = row[@"comment"];
    NSString *cid = LGCommentCID(comment);
    [cell configureWithComment:comment reply:[row[@"reply"] boolValue]
                       expanded:[row[@"expanded"] boolValue] replyCount:[row[@"count"] integerValue]
                          width:tableView.bounds.size.width];
    __weak typeof(self) weakSelf = self;
    cell.onLike = ^{ [weakSelf toggleLikeForCID:cid]; };
    cell.onReply = ^{ [weakSelf beginReplyForCID:cid]; };
    cell.onToggleReplies = ^{ [weakSelf toggleRepliesForCID:cid]; };
    cell.isOwner = [self isMyMoment];
    NSInteger authorId = [self.moment[@"user_id"] integerValue];
    cell.showUpBadge = authorId > 0 && [comment[@"user_id"] integerValue] == authorId;
    cell.pinButton.hidden = ![self isMyMoment];
    cell.onPin = ^{ [weakSelf togglePinForCID:cid pinned:[comment[@"pinned"] boolValue]]; };
    return cell;
}

- (BOOL)isMyMoment {
    if ([self.moment[@"is_mine"] boolValue]) { return YES; }
    NSInteger uid = [self.moment[@"user_id"] integerValue];
    return uid > 0 && uid == [LGMeId() integerValue];
}

- (void)togglePinForCID:(NSString *)cid pinned:(BOOL)pinned {
    if (!cid.length) { return; }
    NSString *momentId = STR(self.moment[@"id"]);
    if (!momentId.length) { momentId = STR(self.moment[@"_id"]); }
    if (!momentId.length) { LGToast(@"这条视频信息缺失，刷新再试"); return; }
    
    for (NSUInteger i = 0; i < self.comments.count; i++) {
        NSDictionary *raw = self.comments[i];
        if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
        NSMutableDictionary *c = [raw mutableCopy];
        BOOL isTarget = [LGCommentCID(c) isEqualToString:cid];
        c[@"pinned"] = @(isTarget ? !pinned : NO);
        self.comments[i] = c;
    }
    [self rebuildRows];
    [self.table reloadData];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/comment_pin" body:@{@"moment_id": momentId, @"cid": (pinned ? @"" : cid)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"置顶失败，稍后再试"); }
            else { LGToast(pinned ? @"已取消置顶" : @"已置顶"); }
            if (self_.onChanged) { self_.onChanged(); }
        });
    }];
}

- (void)commentLongPressed:(UILongPressGestureRecognizer *)sender {
    if (sender.state != UIGestureRecognizerStateBegan) { return; }
    UITableViewCell *cell = (UITableViewCell *)sender.view;
    NSIndexPath *indexPath = [self.table indexPathForCell:cell];
    if (!indexPath || indexPath.row >= (NSInteger)self.rows.count) { return; }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *comment = row[@"comment"];
    NSString *cid = LGCommentCID(comment);
    if (!cid.length) { return; }
    BOOL pinned = [comment[@"pinned"] boolValue];
    NSString *momentId = STR(self.moment[@"id"]);
    if (!momentId.length) { momentId = STR(self.moment[@"_id"]); }

    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:(pinned ? @"取消置顶" : @"置顶这条评论") style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        for (NSMutableDictionary *item in self.rows) {
            NSMutableDictionary *c = [item[@"comment"] mutableCopy];
            BOOL isTarget = [LGCommentCID(c) isEqualToString:cid];
            c[@"pinned"] = @(isTarget ? !pinned : NO);
            item[@"comment"] = c;
        }
        [self.table reloadData];
        [LGAPI post:@"/comment_pin" body:@{@"moment_id": momentId, @"id": momentId, @"cid": (pinned ? @"" : cid)} completion:^(NSDictionary *json, NSError *error) {
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"置顶失败，稍后再试"); }
            if (self.onChanged) { self.onChanged(); }
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = cell;
    sheet.popoverPresentationController.sourceRect = cell.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *row = self.rows[indexPath.row];
    [self beginReplyForCID:LGCommentCID(row[@"comment"])];
}

- (void)beginReplyForCID:(NSString *)cid {
    NSDictionary *comment = [self commentForCID:cid];
    if (!comment) { return; }
    self.replyTo = cid;
    NSString *name = STR(comment[@"user_name"]);
    if (!name.length) { name = @"这条评论"; }
    self.replyName = name;
    self.input.placeholder = [NSString stringWithFormat:@"回复 %@…", name];
    if (self.emojiOpen) {
        self.emojiOpen = NO; self.emojiPanel.hidden = YES; self.keyboardOverlap = 0;
        [self.view setNeedsLayout]; [self.view layoutIfNeeded];
    }
    [self.input becomeFirstResponder];
}

- (void)toggleRepliesForCID:(NSString *)cid {
    if (!cid.length) { return; }
    if ([self.expandedCIDs containsObject:cid]) { [self.expandedCIDs removeObject:cid]; }
    else { [self.expandedCIDs addObject:cid]; }
    [self rebuildRows];
    [UIView transitionWithView:self.table duration:0.22 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [self.table reloadData]; } completion:nil];
}

- (void)toggleLikeForCID:(NSString *)cid {
    if (!cid.length || [self.likingCIDs containsObject:cid]) { return; }
    NSDictionary *found = [self commentForCID:cid];
    if (!found) { return; }
    NSMutableDictionary *comment = (NSMutableDictionary *)found;
    NSMutableArray *oldLikes = [comment[@"likes"] isKindOfClass:[NSArray class]] ? [comment[@"likes"] mutableCopy] : [NSMutableArray array];
    NSInteger oldCount = comment[@"like_count"] ? [comment[@"like_count"] integerValue] : (NSInteger)oldLikes.count;
    NSString *me = LGMeId();
    NSMutableArray *likes = [oldLikes mutableCopy];
    BOOL nowLiked = YES;
    NSInteger pos = NSNotFound;
    for (NSUInteger i = 0; i < likes.count; i++) {
        if ([STR(likes[i]) isEqualToString:me]) { pos = i; break; }
    }
    if (pos != NSNotFound) { [likes removeObjectAtIndex:pos]; nowLiked = NO; }
    else if (me.length) { [likes addObject:me]; }
    comment[@"likes"] = likes;
    comment[@"like_count"] = @(MAX(0, oldCount + (nowLiked ? 1 : -1)));
    [self.likingCIDs addObject:cid];
    [self.table reloadData];

    __weak typeof(self) weakSelf = self;
    [LGAPI postRetry:@"/comment_like" body:@{@"moment_id": STR(self.moment[@"id"]), @"comment_id": cid} tries:1
           completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_.likingCIDs removeObject:cid];
        NSMutableDictionary *target = (NSMutableDictionary *)[self_ commentForCID:cid];
        if (!target) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            target[@"likes"] = oldLikes;
            target[@"like_count"] = @(oldCount);
            [self_.table reloadData];
            LGToast(error.localizedDescription.length ? error.localizedDescription : @"点赞失败，请重试");
            return;
        }
        BOOL liked = [json[@"liked"] boolValue];
        NSMutableArray *serverLikes = [target[@"likes"] isKindOfClass:[NSArray class]] ? [target[@"likes"] mutableCopy] : [NSMutableArray array];
        BOOL hasMe = NO;
        for (id who in serverLikes) { if ([STR(who) isEqualToString:me]) { hasMe = YES; break; } }
        if (liked && !hasMe && me.length) { [serverLikes addObject:me]; }
        if (!liked && hasMe) {
            NSMutableArray *clean = [NSMutableArray array];
            for (id who in serverLikes) { if (![STR(who) isEqualToString:me]) { [clean addObject:who]; } }
            serverLikes = clean;
        }
        target[@"likes"] = serverLikes;
        if (json[@"likes"]) { target[@"like_count"] = @([json[@"likes"] integerValue]); }
        [self_.table reloadData];
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)pullRefresh {
    [self reloadComments];
}

- (void)reloadComments {
    __weak typeof(self) weakSelf = self;
    NSString *mid = STR(self.moment[@"id"]);
    [LGAPI getRetry:@"/vfeed" tries:1 completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_.table.refreshControl endRefreshing];
        if (error || [json[@"ok"] isEqual:@NO]) { return; }
        NSArray *feed = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        for (NSDictionary *moment in feed) {
            if (![moment isKindOfClass:[NSDictionary class]]) { continue; }
            if (![STR(moment[@"id"]) isEqualToString:mid]) { continue; }
            self_.moment = moment;
            NSMutableArray *server = [self_ normalizedComments:[moment[@"comments"] isKindOfClass:[NSArray class]] ? moment[@"comments"] : @[]];
            NSMutableSet *serverIDs = [NSMutableSet set];
            for (NSDictionary *c in server) { NSString *cidd = LGCommentCID(c); if (cidd.length) { [serverIDs addObject:cidd]; } }
            for (NSDictionary *local in self_.comments) {
                if (![local[@"local_only"] boolValue]) { continue; }
                NSString *localID = LGCommentCID(local);
                if (localID.length && ![serverIDs containsObject:localID]) { [server addObject:local]; }
            }
            self_.comments = server;
            break;
        }
        [self_ rebuildRows];
        [self_.table reloadData];
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)buildEmojiPanel {
    CGFloat w = self.view.bounds.size.width;
    self.emojiPanel = [[UIView alloc] initWithFrame:CGRectMake(0, self.view.bounds.size.height - 240, w, 240)];
    self.emojiPanel.backgroundColor = M3Container();
    self.emojiPanel.hidden = YES;
    self.emojiPanel.clipsToBounds = YES;

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, w, 204)];
    scroll.showsVerticalScrollIndicator = NO;
    NSArray *emojis = LGPresetEmojis();
    CGFloat bw = floor((w - 16) / 8.0);
    CGFloat bh = 40;
    for (NSUInteger i = 0; i < emojis.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        NSUInteger col = i % 8, row = i / 8;
        b.frame = CGRectMake(8 + col * bw, 6 + row * bh, bw, bh);
        [b setTitle:emojis[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:24];
        [b addTarget:self action:@selector(emojiPicked:) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:b];
    }
    scroll.contentSize = CGSizeMake(w, 12 + ceil(emojis.count / 8.0) * bh);
    [self.emojiPanel addSubview:scroll];

    UIButton *del = [UIButton buttonWithType:UIButtonTypeSystem];
    del.frame = CGRectMake(w - 62, 206, 54, 30);
    [del setTitle:@"⌫" forState:UIControlStateNormal];
    del.titleLabel.font = [UIFont systemFontOfSize:20];
    del.tintColor = M3OnSurface();
    [del addTarget:self action:@selector(emojiDelete) forControlEvents:UIControlEventTouchUpInside];
    [self.emojiPanel addSubview:del];
    [self.view addSubview:self.emojiPanel];
}

- (void)emojiPicked:(UIButton *)sender {
    NSString *emoji = [sender titleForState:UIControlStateNormal];
    if (!emoji.length) { return; }
    [self.input insertText:emoji];
}

- (void)emojiDelete {
    [self.input deleteBackward];
}

- (void)toggleEmoji {
    if (self.emojiOpen) {
        self.emojiOpen = NO;
        self.emojiPanel.hidden = YES;
        self.keyboardOverlap = 0;
        [self.view setNeedsLayout];
        [UIView animateWithDuration:0.22 animations:^{ [self.view layoutIfNeeded]; }];
        [self.input becomeFirstResponder];
        return;
    }
    self.emojiOpen = YES;
    [self.input resignFirstResponder];
    self.emojiPanel.hidden = NO;
    self.keyboardOverlap = 240;
    [self.view setNeedsLayout];
    [UIView animateWithDuration:0.22 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)openStickers { [self toggleEmoji]; }

- (BOOL)textFieldShouldBeginEditing:(UITextField *)textField {
    if (self.emojiOpen) {
        self.emojiOpen = NO;
        self.emojiPanel.hidden = YES;
        self.keyboardOverlap = 0;
        [self.view setNeedsLayout];
        [self.view layoutIfNeeded];
    }
    return YES;
}

- (void)sendTapped {
    NSString *text = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { self.hintLabel.text = @"说点什么再发送"; return; }
    self.hintLabel.text = @"";
    [self postContent:text stickerSid:@"" stickerURL:@""];
}

- (void)postContent:(NSString *)content stickerSid:(NSString *)sid stickerURL:(NSString *)url {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"moment_id"] = STR(self.moment[@"id"]);
    if (content.length) { body[@"content"] = content; }
    if (sid.length) { body[@"sticker_sid"] = sid; }
    if (url.length) { body[@"sticker_url"] = url; }
    NSString *replyTo = self.replyTo;
    NSString *replyName = self.replyName;
    if (replyTo.length) { body[@"comment_id"] = replyTo; }

    self.sendButton.enabled = NO;
    self.hintLabel.text = @"发送中…";
    __weak typeof(self) weakSelf = self;
    NSString *path = replyTo.length ? @"/comment_reply" : @"/comment";
    [LGAPI postRetry:path body:body tries:1 completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.sendButton.enabled = YES;
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *message = STR(json[@"error"]);
            if (!message.length) { message = error.localizedDescription ?: @"发送失败"; }
            if ([message rangeOfString:@"注册 LU 视频账号"].location != NSNotFound ||
                [message rangeOfString:@"注册视频号"].location != NSNotFound) {
                message = @"评论视频需要先创建视频号：去「我的 → 视频号」创建后再发";
            } else if ([error.domain isEqualToString:NSURLErrorDomain] &&
                       (error.code == NSURLErrorTimedOut || [message rangeOfString:@"超时"].location != NSNotFound)) {
                message = @"评论发送超时，内容已保留，检查网络后点发送重试";
            }
            self_.hintLabel.text = message;
            return;
        }

        NSDictionary *returned = [json[@"comment"] isKindOfClass:[NSDictionary class]] ? json[@"comment"] : nil;
        NSMutableDictionary *created = returned ? [returned mutableCopy] : [NSMutableDictionary dictionary];
        if (!LGCommentCID(created).length) {
            NSString *cid = [NSString stringWithFormat:@"local-%@", [[NSUUID UUID] UUIDString]];
            created[@"id"] = cid; created[@"cid"] = cid;
        }
        if (!STR(created[@"content"]).length) { created[@"content"] = content ?: @""; }
        if (!STR(created[@"user_name"]).length) { created[@"user_name"] = STR([LGSession user][@"name"]) ?: @"我"; }
        if (!created[@"ts"]) { created[@"ts"] = @([[NSDate date] timeIntervalSince1970]); }
        if (!STR(created[@"user_id"]).length) { created[@"user_id"] = STR(LGMeId()); }
        if (!created[@"likes"]) { created[@"likes"] = [NSMutableArray array]; }
        if (replyTo.length) {
            created[@"reply_to"] = replyTo;
            created[@"reply_name"] = replyName ?: @"";
        }
        created[@"local_only"] = @YES;
        [self_.comments addObject:created];
        if (replyTo.length) { [self_.expandedCIDs addObject:replyTo]; }
        [self_ rebuildRows];
        [self_.table reloadData];
        [self_ scrollToLastComment];

        self_.input.text = @"";
        self_.input.placeholder = @"说点什么…";
        self_.replyTo = nil;
        self_.replyName = nil;
        self_.hintLabel.text = @"已发送";
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if ([self_.hintLabel.text isEqualToString:@"已发送"]) { self_.hintLabel.text = @""; }
        });
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)scrollToLastComment {
    if (!self.rows.count) { return; }
    NSIndexPath *last = [NSIndexPath indexPathForRow:self.rows.count - 1 inSection:0];
    [self.table scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:YES];
}

- (void)closeTapped {
    self.emojiOpen = NO;
    self.emojiPanel.hidden = YES;
    [self.view endEditing:YES];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
#pragma mark - 首页视频流

@interface FeedViewController : UIViewController <UIScrollViewDelegate>
@property (nonatomic, assign) BOOL onScreen;
@property (nonatomic, assign) BOOL profileLoading;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) NSMutableArray *cells;
@property (nonatomic, strong) NSArray *moments;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIRefreshControl *refresh;
- (void)resumePlayback;
- (void)pausePlayback;
@end

@implementation FeedViewController

- (void)showProfileLoading {
    [self hideProfileLoading];
    UIView *mask = [[UIView alloc] initWithFrame:self.view.bounds];
    mask.tag = 7300;
    mask.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    mask.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.26];
    UIActivityIndicatorView *spin = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
    spin.color = [UIColor whiteColor];
    spin.center = CGPointMake(CGRectGetWidth(mask.bounds) / 2, CGRectGetHeight(mask.bounds) / 2);
    [spin startAnimating];
    [mask addSubview:spin];
    [self.view addSubview:mask];
}

- (void)hideProfileLoading {
    [[self.view viewWithTag:7300] removeFromSuperview];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();

    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.scroll.pagingEnabled = YES;
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.delegate = self;
    self.scroll.backgroundColor = M3Surface();
    [self.view addSubview:self.scroll];

    self.statusLabel = LBL(CGRectZero, @"正在拉取视频…", 14, UIFontWeightRegular, M3Variant());
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];

    self.refresh = [[UIRefreshControl alloc] init];
    [self.refresh addTarget:self action:@selector(loadFeed) forControlEvents:UIControlEventValueChanged];
    [self.scroll addSubview:self.refresh];

    [self loadCachedFeed];
    [self loadFeed];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.scroll.frame = self.view.bounds;
    self.statusLabel.frame = CGRectMake(20, self.view.bounds.size.height / 2 - 20,
                                        self.view.bounds.size.width - 40, 40);
    [self layoutCells];
}

- (void)layoutCells {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat inset = 12;
    CGFloat barSpace = 96;
    CGFloat cellHeight = h;
    for (NSUInteger i = 0; i < self.cells.count; i++) {
        LGVideoCell *cell = self.cells[i];
        cell.frame = CGRectMake(inset, i * cellHeight + 8 + self.view.safeAreaInsets.top,
                                w - inset * 2, h - barSpace - self.view.safeAreaInsets.top);
    }
    self.scroll.contentSize = CGSizeMake(w, cellHeight * self.cells.count);
    self.scroll.contentInset = UIEdgeInsetsMake(0, 0, barSpace, 0);
}

- (void)loadCachedFeed {
    NSArray *cached = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.feed.cache.v1"];
    if (!cached.count) { return; }
    NSMutableArray *valid = [NSMutableArray array];
    for (id item in cached) { if ([item isKindOfClass:[NSDictionary class]]) { [valid addObject:item]; } }
    if (!valid.count) { return; }
    self.moments = valid;
    [self renderMoments:valid];
}

- (void)saveFeedToCache:(NSArray *)moments {
    NSMutableArray *valid = [NSMutableArray array];
    for (id item in moments) { if ([item isKindOfClass:[NSDictionary class]]) { [valid addObject:item]; } }
    if (valid.count) { [[NSUserDefaults standardUserDefaults] setObject:valid forKey:@"lg.feed.cache.v1"]; }
}

- (void)appendNewMoments:(NSArray *)feed {
    NSMutableSet *ids = [NSMutableSet set];
    for (NSDictionary *m in self.moments) {
        NSString *mid = STR(m[@"id"]);
        if (mid.length) { [ids addObject:mid]; }
    }
    NSMutableArray *newItems = [NSMutableArray array];
    for (id item in feed) {
        if (![item isKindOfClass:[NSDictionary class]]) { continue; }
        NSString *mid = STR(item[@"id"]);
        if (mid.length && [ids containsObject:mid]) { continue; }
        if (mid.length) { [ids addObject:mid]; }
        [newItems addObject:item];
    }
    if (!newItems.count) { return; }
    NSMutableArray *merged = [self.moments mutableCopy];
    [merged addObjectsFromArray:newItems];
    self.moments = merged;
    for (NSDictionary *moment in newItems) {
        LGVideoCell *cell = [self cellForMoment:moment];
        if (!cell) { continue; }
        [self.scroll addSubview:cell];
        [self.cells addObject:cell];
    }
    [self layoutCells];
    if (self.onScreen) { [self resumePlayback]; }
}

- (void)loadFeed {
    __weak typeof(self) weakSelf = self;
    [LGAPI getRetry:@"/vfeed" tries:2 completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_.refresh endRefreshing];
        if (error) {
            self_.statusLabel.text = [NSString stringWithFormat:@"网络错误：%@", error.localizedDescription];
            return;
        }
        if ([json[@"ok"] boolValue] == NO) {
            NSString *message = STR(json[@"error"]).length ? STR(json[@"error"]) : @"拉取失败";
            self_.statusLabel.text = message;
            if ([message containsString:@"视频账号"]) { [self_ showVaccEntry]; }
            return;
        }
        NSArray *all = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        NSArray *moments = all.count > 30 ? [all subarrayWithRange:NSMakeRange(0, 30)] : all;
        [self_ saveFeedToCache:moments];
        if (!self_.moments.count) {
            self_.moments = moments;
            [self_ renderMoments:moments];
        } else {
            [self_ appendNewMoments:moments];
        }
    }];
}

- (void)showVaccEntry {
    if ([self.view viewWithTag:800]) { return; }
    UIButton *button = FILLED(CGRectMake(40, self.view.bounds.size.height / 2 + 26,
                                         self.view.bounds.size.width - 80, 46), @"去开通视频号", self, @selector(vaccTapped));
    button.tag = 800;
    [self.view addSubview:button];
}

- (void)vaccTapped {
    Class cls = NSClassFromString(@"VaccViewController");
    if (!cls) { return; }
    UIViewController *page = [[cls alloc] init];
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    __weak UIViewController *weakPage = page;
    void (^done)(void) = ^{
        [weakPage dismissViewControllerAnimated:YES completion:^{ [weakSelf loadFeed]; }];
    };
    [page setValue:[done copy] forKey:@"onDone"];
    [self presentViewController:page animated:YES completion:nil];
}

- (LGVideoCell *)cellForMoment:(NSDictionary *)moment {
    if (![moment isKindOfClass:[NSDictionary class]]) { return nil; }
    __weak typeof(self) weakSelf = self;
    LGVideoCell *cell = [[LGVideoCell alloc] initWithFrame:CGRectZero];
    cell.onComment = ^(NSDictionary *m) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        CommentViewController *sheet = [[CommentViewController alloc] initWithMoment:m];
        sheet.modalPresentationStyle = UIModalPresentationOverFullScreen;
        sheet.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
        sheet.onChanged = ^{
            
            typeof(self) strong = weakSelf;
            if (!strong) { return; }
            NSMutableArray *list = [strong.moments mutableCopy];
            NSInteger mid = [m[@"id"] integerValue];
            for (NSUInteger i = 0; i < list.count; i++) {
                NSDictionary *item = list[i];
                if ([item[@"id"] integerValue] != mid) { continue; }
                NSMutableDictionary *copy = [item mutableCopy];
                copy[@"comments"] = [sheet.comments copy];
                list[i] = copy;
                break;
            }
            strong.moments = list;
            for (LGVideoCell *c in strong.cells) {
                if ([[c.moment objectForKey:@"id"] integerValue] == mid) { [c configure:c.moment]; }
            }
        };
        [self_ presentViewController:sheet animated:YES completion:nil];
    };
    __weak LGVideoCell *weakCell = cell;
    cell.onLike = ^(NSDictionary *m) {
        typeof(self) self_ = weakSelf;
        LGVideoCell *cell_ = weakCell;
        if (!self_ || !cell_) { return; }
        NSArray *oldLikes = [m[@"likes"] isKindOfClass:[NSArray class]] ? m[@"likes"] : @[];
        NSString *me = LGMeId();
        BOOL liked = NO;
        for (id who in oldLikes) { if ([STR(who) isEqualToString:me]) { liked = YES; break; } }
        BOOL next = !liked;
        NSInteger count = (NSInteger)oldLikes.count + (next ? 1 : -1);
        if (count < 0) count = 0;
        NSInteger comments = [m[@"comments"] isKindOfClass:[NSArray class]] ? [m[@"comments"] count] : 0;
        [cell_ applyLiked:next];
        cell_.countLabel.text = [NSString stringWithFormat:@"%ld 赞 · %ld 评", (long)count, (long)comments];
        [LGAPI post:@"/like" body:@{@"moment_id": STR(m[@"id"])} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error || [json[@"ok"] isEqual:@NO]) {
                    [cell_ applyLiked:liked];
                    cell_.countLabel.text = [NSString stringWithFormat:@"%ld 赞 · %ld 评", (long)oldLikes.count, (long)comments];
                    LGToast(error ? error.localizedDescription : @"点赞失败");
                    return;
                }
                BOOL serverLiked = [json[@"liked"] boolValue];
                NSInteger serverCount = [json[@"likes"] integerValue];
                [cell_ applyLiked:serverLiked];
                cell_.countLabel.text = [NSString stringWithFormat:@"%ld 赞 · %ld 评", (long)serverCount, (long)comments];
            });
        }];
    };
    cell.onAuthor = ^(NSDictionary *m) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSInteger uid = [m[@"user_id"] integerValue];
        if (uid <= 0) {
            NSDictionary *author = [m[@"author"] isKindOfClass:[NSDictionary class]] ? m[@"author"] : nil;
            uid = [author[@"id"] integerValue];
        }
        if (uid <= 0) { LGToast(@"拿不到作者主页"); return; }
        
        if (self_.profileLoading) { return; }
        self_.profileLoading = YES;
        [self_ showProfileLoading];
        __weak typeof(self_) weakFeed = self_;
        [LGAPI get:[NSString stringWithFormat:@"/profile?id=%ld", (long)uid] completion:^(NSDictionary *json, NSError *error) {
            FeedViewController *feed = weakFeed;
            if (!feed) { return; }
            feed.profileLoading = NO;
            [feed hideProfileLoading];
            if (error) { LGToast(@"主页加载失败，请稍后重试"); return; }
            NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            if (!user) { LGToast(@"这个主页还在准备中"); return; }
            VaccHomeViewController *home = [[VaccHomeViewController alloc] initWithUid:uid];
            if (feed.navigationController) { [feed.navigationController pushViewController:home animated:YES]; }
            else {
                UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:home];
                nav.navigationBarHidden = YES;
                nav.modalPresentationStyle = UIModalPresentationFullScreen;
                [feed presentViewController:nav animated:YES completion:nil];
            }
        }];
    };
    [cell configure:moment];
    return cell;

}

- (void)renderMoments:(NSArray *)moments {
    for (LGVideoCell *cell in self.cells) { [cell pause]; [cell removeFromSuperview]; }
    self.cells = [NSMutableArray array];

    if (!moments.count) {
        self.statusLabel.text = @"还没有人发视频";
        return;
    }
    self.statusLabel.text = @"";

    for (NSDictionary *moment in moments) {
        LGVideoCell *cell = [self cellForMoment:moment];
        if (!cell) { continue; }
        [self.scroll addSubview:cell];
        [self.cells addObject:cell];
    }
    [self layoutCells];
    if (self.onScreen) { [self resumePlayback]; }
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFeedLoaded" object:self];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    self.onScreen = YES;
    [self resumePlayback];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    self.onScreen = NO;
    [self pausePlayback];
}

- (void)prepareNextTwo:(NSInteger)index {
    for (NSInteger i = index + 1; i <= index + 2 && i < (NSInteger)self.cells.count; i++) {
        [self.cells[(NSUInteger)i] preload];
    }
}

- (void)resumePlayback {
    if (!self.cells.count) { return; }
    CGFloat h = self.view.bounds.size.height;
    if (h <= 0) { return; }
    NSInteger index = (NSInteger)(self.scroll.contentOffset.y / h);
    for (NSUInteger i = 0; i < self.cells.count; i++) {
        LGVideoCell *cell = self.cells[i];
        if ((NSInteger)i == index && self.onScreen) { [cell play]; }
        else { [cell pause]; }
    }
    if (self.onScreen) { [self prepareNextTwo:index]; }
}

- (void)pausePlayback {
    for (LGVideoCell *cell in self.cells) { [cell pause]; }
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    CGFloat h = self.view.bounds.size.height;
    NSInteger index = (NSInteger)(scrollView.contentOffset.y / h);
    for (NSUInteger i = 0; i < self.cells.count; i++) {
        LGVideoCell *cell = self.cells[i];
        if ((NSInteger)i == index) { [cell play]; }
        else { [cell pause]; }
    }
    [self prepareNextTwo:index];
}

@end
#pragma mark - 视频标签页

@interface LGVideoTagViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *tag;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *moments;
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, strong) UILabel *likeStat;
@property (nonatomic, strong) UILabel *viewStat;
@property (nonatomic, strong) UILabel *videoStat;
@end

@implementation LGVideoTagViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIButton *back = BTN(CGRectMake(10, 52, 40, 36), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    back.tintColor = M3Primary();
    [self.view addSubview:back];
    UILabel *title = LBL(CGRectMake(54, 54, w - 70, 30), @"标签", 18, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 102, w - 32, 104)];
    hero.backgroundColor = M3Container();
    hero.layer.cornerRadius = 18;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:hero];
    UILabel *tagLabel = LBL(CGRectMake(18, 14, w - 68, 30), [NSString stringWithFormat:@"#%@", self.tag ?: @""], 24, UIFontWeightBold,
                            [UIColor colorWithRed:0.16 green:0.48 blue:0.94 alpha:1]);
    [hero addSubview:tagLabel];
    self.likeStat = LBL(CGRectMake(18, 58, (w - 70) / 3, 18), @"0 人点赞", 11, UIFontWeightMedium, M3Variant());
    self.viewStat = LBL(CGRectMake(18 + (w - 70) / 3, 58, (w - 70) / 3, 18), @"0 人浏览", 11, UIFontWeightMedium, M3Variant());
    self.videoStat = LBL(CGRectMake(18 + (w - 70) / 3 * 2, 58, (w - 70) / 3, 18), @"0 条视频", 11, UIFontWeightMedium, M3Variant());
    [hero addSubview:self.likeStat];
    [hero addSubview:self.viewStat];
    [hero addSubview:self.videoStat];
    self.status = LBL(CGRectMake(20, 212, w - 40, 24), @"正在加载…", 13, UIFontWeightRegular, M3Variant());
    self.status.textAlignment = NSTextAlignmentCenter;
    self.status.userInteractionEnabled = YES;
    [self.status addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(statusTapped)]];
    [self.view addSubview:self.status];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 240, w, self.view.bounds.size.height - 240)
                                                 style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 94;
    [self.view addSubview:self.table];
    [self load];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.status.frame = CGRectMake(20, 212, w - 40, 24);
    self.table.frame = CGRectMake(0, 240, w, MAX(0, h - 240));
}

- (void)backTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)statusTapped {
    [self load];
}

- (void)load {
    NSString *tag = self.tag ?: @"";
    NSString *encoded = [tag stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    self.status.text = @"正在加载…";
    __weak typeof(self) weakSelf = self;
    [LGAPI getRetry:[NSString stringWithFormat:@"/tag_info?tag=%@", encoded] tries:3 completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                self_.table.hidden = YES;
                self_.status.text = error ? @"加载失败，点此重试" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"标签加载失败，点此重试");
                return;
            }
            self_.moments = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
            self_.likeStat.text = [NSString stringWithFormat:@"%@ 人点赞", json[@"likes"] ?: @0];
            self_.viewStat.text = [NSString stringWithFormat:@"%@ 人浏览", json[@"views"] ?: @0];
            self_.videoStat.text = [NSString stringWithFormat:@"%@ 条视频", json[@"video_count"] ?: @0];
            self_.table.hidden = self_.moments.count == 0;
            self_.status.text = self_.moments.count ? @"" : @"这个标签还没有视频，点此重试";
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.moments.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"tag-video"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"tag-video"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
    NSDictionary *m = self.moments[indexPath.row];
    NSDictionary *video = [m[@"video"] isKindOfClass:[NSDictionary class]] ? m[@"video"]
                        : ([m[@"video"] isKindOfClass:[NSString class]] ? @{@"url": m[@"video"]} : nil);
    UIImageView *thumb = [[UIImageView alloc] initWithFrame:CGRectMake(16, 10, 72, 72)];
    thumb.backgroundColor = M3High();
    thumb.layer.cornerRadius = 12;
    thumb.clipsToBounds = YES;
    thumb.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:thumb];
    NSString *url = AbsoluteURL(video[@"thumb"] ?: m[@"image"]);
    if (url.length) { [LGMedia imageFor:url completion:^(UIImage *img) { thumb.image = img; }]; }
    UIImageView *play = [[UIImageView alloc] initWithFrame:CGRectMake(34, 28, 36, 36)];
    play.image = [UIImage systemImageNamed:@"play.circle.fill"];
    play.tintColor = [UIColor colorWithWhite:1 alpha:0.9];
    [thumb addSubview:play];

    NSDictionary *author = [m[@"author"] isKindOfClass:[NSDictionary class]] ? m[@"author"] : nil;
    NSString *name = STR(m[@"vaccount"][@"name"]);
    if (!name.length) { name = STR(author[@"name"]); }
    if (!name.length) { name = @"视频号"; }
    [cell.contentView addSubview:LBL(CGRectMake(100, 12, self.view.bounds.size.width - 116, 18), name, 13, UIFontWeightSemibold, M3OnSurface())];
    NSString *caption = LGContentWithoutTags(STR(m[@"content"]));
    UILabel *text = LBL(CGRectMake(100, 34, self.view.bounds.size.width - 116, 34), caption, 12, UIFontWeightRegular, M3Variant());
    text.numberOfLines = 2;
    [cell.contentView addSubview:text];
    NSInteger likes = [m[@"likes"] isKindOfClass:[NSArray class]] ? [m[@"likes"] count] : 0;
    NSInteger views = [m[@"view_count"] integerValue];
    [cell.contentView addSubview:LBL(CGRectMake(100, 68, self.view.bounds.size.width - 116, 16),
                                     [NSString stringWithFormat:@"%ld 赞 · %ld 浏览", (long)likes, (long)views],
                                     10, UIFontWeightMedium, M3Variant())];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *m = self.moments[indexPath.row];
    NSDictionary *video = [m[@"video"] isKindOfClass:[NSDictionary class]] ? m[@"video"]
                        : ([m[@"video"] isKindOfClass:[NSString class]] ? @{@"url": m[@"video"]} : nil);
    if (!STR(video[@"url"]).length) { LGToast(@"这条标签视频没有地址"); return; }
    Class cls = NSClassFromString(@"MomentPlayerViewController");
    if (!cls) { return; }
    UIViewController *player = [[cls alloc] init];
    [player setValue:AbsoluteURL(video[@"url"]) forKey:@"videoURLString"];
    [player setValue:m forKey:@"moment"];
    [player setValue:@"" forKey:@"vaccName"];
    [player setValue:^{ } forKey:@"onChanged"];
    player.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:player animated:YES completion:nil];
}

@end

#pragma mark - 搜索

@interface SearchViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *all;
@property (nonatomic, strong) NSArray *filtered;
@property (nonatomic, copy) void (^onMessages)(void);
@property (nonatomic, copy) void (^onBack)(void);
@property (nonatomic, strong) UILabel *emptyLabel;
- (instancetype)initWithMoments:(NSArray *)moments;
@end

@implementation SearchViewController

- (instancetype)initWithMoments:(NSArray *)moments {
    self = [super init];
    if (self) { _all = moments ?: @[]; _filtered = @[]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();

    
    UIButton *msgButton = [UIButton buttonWithType:UIButtonTypeSystem];
    msgButton.frame = CGRectMake(16, 60, 40, 36);
    [msgButton setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    msgButton.tintColor = M3Primary();
    msgButton.backgroundColor = M3Container();
    msgButton.layer.cornerRadius = 18;
    msgButton.layer.cornerCurve = kCACornerCurveContinuous;
    [msgButton addTarget:self action:@selector(messagesTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:msgButton];
    [self.view addSubview:LBL(CGRectMake(66, 62, 220, 30), @"搜索视频", 24, UIFontWeightBold, M3OnSurface())];

    self.searchField = FIELD(CGRectZero, @"搜视频、作者或 #标签", NO);
    self.searchField.delegate = self;
    self.searchField.returnKeyType = UIReturnKeySearch;
    self.searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    [self.searchField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:self.searchField];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 92;
    [self.view addSubview:self.table];

    self.emptyLabel = LBL(CGRectZero, @"输入关键词或 #标签开始搜索", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.hidden = self.filtered.count > 0;
    [self.view addSubview:self.emptyLabel];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.searchField.frame = CGRectMake(20, 100, w - 40, 46);
    self.table.frame = CGRectMake(0, 156, w, self.view.bounds.size.height - 156 - 96);
    self.emptyLabel.frame = CGRectMake(20, 220, w - 40, 30);
}

- (void)messagesTapped {
    if (self.onBack) { self.onBack(); return; }
    if (self.onMessages) { self.onMessages(); }
}

- (void)updateMoments:(NSArray *)moments {
    self.all = moments ?: @[];
    [self textChanged];
}

- (void)textChanged {
    NSString *keyword = [self.searchField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([keyword hasPrefix:@"#"]) { keyword = [keyword substringFromIndex:1]; }
    if (!keyword.length) {
        self.filtered = @[];
        self.emptyLabel.text = @"输入关键词或 #标签开始搜索";
    } else {
        NSMutableArray *matches = [NSMutableArray array];
        for (NSDictionary *moment in self.all) {
            if (![moment isKindOfClass:[NSDictionary class]]) { continue; }
            NSDictionary *author = [moment[@"author"] isKindOfClass:[NSDictionary class]] ? moment[@"author"] : nil;
            NSDictionary *vacc = [moment[@"vaccount"] isKindOfClass:[NSDictionary class]] ? moment[@"vaccount"] : nil;
            NSArray *tags = LGTagsFromMoment(moment);
            NSString *haystack = [NSString stringWithFormat:@"%@ %@ %@ %@ %@",
                                  STR(moment[@"content"]), STR(vacc[@"name"]),
                                  STR(author[@"name"]), STR(moment[@"user_name"]),
                                  [tags componentsJoinedByString:@" "]];
            if ([haystack rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound) {
                [matches addObject:moment];
            }
        }
        self.filtered = matches;
        self.emptyLabel.text = [NSString stringWithFormat:@"没有找到“%@”相关视频", keyword];
    }
    self.emptyLabel.hidden = self.filtered.count > 0;
    [self.table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.filtered.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"search"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"search"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }
    NSDictionary *moment = self.filtered[indexPath.row];
    if (![moment isKindOfClass:[NSDictionary class]]) { moment = @{}; }

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 5, self.view.bounds.size.width - 32, 82)];
    card.backgroundColor = M3High();
    card.layer.cornerRadius = 18;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    NSDictionary *video = [moment[@"video"] isKindOfClass:[NSDictionary class]] ? moment[@"video"] : nil;
    NSString *thumb = AbsoluteURL(video[@"thumb"] ?: moment[@"image"]);
    UIImageView *cover = [[UIImageView alloc] initWithFrame:CGRectMake(12, 11, 60, 60)];
    cover.backgroundColor = M3Container();
    cover.layer.cornerRadius = 12;
    cover.layer.cornerCurve = kCACornerCurveContinuous;
    cover.clipsToBounds = YES;
    cover.contentMode = UIViewContentModeScaleAspectFill;
    [card addSubview:cover];
    if (thumb.length) { [LGMedia imageFor:thumb completion:^(UIImage *img) { cover.image = img; }]; }

    NSDictionary *author = [moment[@"author"] isKindOfClass:[NSDictionary class]] ? moment[@"author"] : nil;
    NSDictionary *vacc = [moment[@"vaccount"] isKindOfClass:[NSDictionary class]] ? moment[@"vaccount"] : nil;
    NSString *name = STR(vacc[@"name"]);
    if (!name.length) { name = STR(author[@"name"]); }
    if (!name.length) { name = STR(moment[@"user_name"]); }
    if (!name.length) { name = @"匿名用户"; }
    [card addSubview:LBL(CGRectMake(82, 12, card.bounds.size.width - 96, 20), name, 14, UIFontWeightSemibold, M3Primary())];
    UILabel *text = LBL(CGRectMake(82, 34, card.bounds.size.width - 96, 38), STR(moment[@"content"]),
                        12, UIFontWeightRegular, M3OnSurface());
    text.numberOfLines = 2;
    [card addSubview:text];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *moment = self.filtered[indexPath.row];
    CommentViewController *sheet = [[CommentViewController alloc] initWithMoment:moment];
    sheet.modalPresentationStyle = UIModalPresentationOverFullScreen;
    sheet.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    [self presentViewController:sheet animated:YES completion:nil];
}

@end

#pragma mark - 我的

@interface MeViewController : UIViewController
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *idLabel;
@property (nonatomic, strong) UILabel *statLabel;
@property (nonatomic, strong) UILabel *vaccLabel;
@property (nonatomic, strong) UIButton *checkinButton;
@property (nonatomic, assign) BOOL checkedInToday;
@property (nonatomic, copy) void (^onLogout)(void);
@end

@interface ToolboxAuthSettingsViewController : UIViewController
@property (nonatomic, strong) UILabel *stateLabel;
@property (nonatomic, strong) UIButton *actionButton;
@end

@implementation ToolboxAuthSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"授权管理");
    CGFloat w = self.view.bounds.size.width;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 112, w - 32, 108)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];
    UIView *iconBox = [[UIView alloc] initWithFrame:CGRectMake(14, 18, 52, 52)];
    iconBox.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    iconBox.layer.cornerRadius = 15;
    iconBox.layer.cornerCurve = kCACornerCurveContinuous;
    [card addSubview:iconBox];
    UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(12, 12, 28, 28)];
    icon.image = [UIImage systemImageNamed:@"square.grid.2x2.fill"];
    icon.tintColor = [UIColor whiteColor];
    [iconBox addSubview:icon];
    [card addSubview:LBL(CGRectMake(80, 20, w - 130, 24), @"OVO 工具箱", 17, UIFontWeightSemibold, M3OnSurface())];
    self.stateLabel = LBL(CGRectMake(80, 46, w - 130, 20), @"", 12, UIFontWeightRegular, M3Variant());
    [card addSubview:self.stateLabel];

    self.actionButton = FILLED(CGRectMake(24, 252, w - 48, 50), @"", self, @selector(actionTapped));
    [self.view addSubview:self.actionButton];
    UILabel *tip = LBL(CGRectMake(24, 316, w - 48, 44), @"取消授权后，工具箱会立即退出登录，只保留前 63 个工具。重新授权需要从工具箱发起。",
                       12, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    [self.view addSubview:tip];
    [self refresh];
}

- (void)refresh {
    BOOL authorized = [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.toolbox.authorized"];
    self.stateLabel.text = authorized ? @"已授权 · 工具箱可使用全部工具" : @"未授权 · 工具箱仅开放前 63 个工具";
    [self.actionButton setTitle:(authorized ? @"取消对 OVO 工具箱的授权" : @"去工具箱重新授权") forState:UIControlStateNormal];
    self.actionButton.backgroundColor = authorized ? [UIColor colorWithRed:0.72 green:0.20 blue:0.25 alpha:1.0] : M3Primary();
}

- (void)actionTapped {
    BOOL authorized = [[NSUserDefaults standardUserDefaults] boolForKey:@"lg.toolbox.authorized"];
    if (authorized) {
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"lg.toolbox.authorized"];
        NSURL *url = [NSURL URLWithString:@"ovotoolbox://auth?revoke=1"];
        if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
        [self refresh];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"已取消授权"
                                                                       message:@"OVO 工具箱已退出登录，只保留前 63 个工具。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    } else {
        NSURL *url = [NSURL URLWithString:@"ovotoolbox://auth?prompt=1"];
        if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
    }
}

@end

@interface AuthCenterViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *apps;
@end

@implementation AuthCenterViewController

- (NSArray *)authorizedApps {
    NSMutableArray *apps = [NSMutableArray array];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults boolForKey:@"lg.toolbox.authorized"]) {
        [apps addObject:@{@"name": @"OVO 工具箱", @"bundle": @"ovotoolbox://", @"desc": @"全部工具已解锁"}];
    }
    NSArray *extra = [defaults arrayForKey:@"lg.auth.apps"];
    if ([extra isKindOfClass:[NSArray class]]) {
        for (NSDictionary *item in extra) {
            if (![item isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *name = STR(item[@"name"]);
            if (!name.length) { continue; }
            [apps addObject:@{@"name": name, @"bundle": STR(item[@"bundle"]), @"desc": STR(item[@"desc"])}];
        }
    }
    return apps;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"授权管理";
    self.view.backgroundColor = M3Surface();
    self.apps = [self authorizedApps];
    CGFloat w = self.view.bounds.size.width;
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, self.view.bounds.size.height) style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];

    if (!self.apps.count) {
        UILabel *empty = LBL(CGRectMake(32, 120, w - 64, 60), @"暂无已授权的应用", 15, UIFontWeightMedium, M3Variant());
        empty.textAlignment = NSTextAlignmentCenter;
        empty.numberOfLines = 2;
        [self.view addSubview:empty];
        self.table.hidden = YES;
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.apps.count; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.apps.count ? @"已授权的应用" : nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"auth"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"auth"]; }
    NSDictionary *app = self.apps[indexPath.row];
    cell.textLabel.text = STR(app[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3OnSurface();
    NSString *desc = STR(app[@"desc"]);
    NSString *bundle = STR(app[@"bundle"]);
    cell.detailTextLabel.text = desc.length ? [NSString stringWithFormat:@"%@ · %@", desc, bundle] : bundle;
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    cell.imageView.image = [UIImage systemImageNamed:@"checkmark.shield.fill"];
    cell.imageView.tintColor = M3Primary();
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    return cell;
}

@end

@interface LGQRCodeViewController : UIViewController
@property (nonatomic, copy) NSString *payload;
@property (nonatomic, copy) NSString *titleText;
@end

@implementation LGQRCodeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.titleText.length ? self.titleText : @"二维码";
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(24, 120, w - 48, w - 48)];
    card.backgroundColor = [UIColor whiteColor];
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];
    UIImageView *qr = [[UIImageView alloc] initWithFrame:CGRectInset(card.bounds, 18, 18)];
    qr.contentMode = UIViewContentModeScaleAspectFit;
    [card addSubview:qr];
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    [filter setValue:[self.payload dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    [filter setValue:@"H" forKey:@"inputCorrectionLevel"];
    CIImage *output = filter.outputImage;
    if (output) {
        CGAffineTransform scale = CGAffineTransformMakeScale(10, 10);
        qr.image = [UIImage imageWithCIImage:[output imageByApplyingTransform:scale]];
    }
    UILabel *tip = LBL(CGRectMake(24, CGRectGetMaxY(card.frame) + 20, w - 48, 50),
                       self.payload, 12, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    tip.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:tip];
}

@end

@interface ProfileQRCodeViewController : LGQRCodeViewController
@end
@implementation ProfileQRCodeViewController
- (void)viewDidLoad {
    self.payload = [NSString stringWithFormat:@"ovo-chatslo://user?id=%@", LGMeId()];
    self.titleText = @"我的二维码";
    [super viewDidLoad];
}
@end

@interface GroupQRCodeViewController : LGQRCodeViewController
@property (nonatomic, assign) NSInteger gid;
@end
@implementation GroupQRCodeViewController
- (void)viewDidLoad {
    self.payload = [NSString stringWithFormat:@"ovo-chatslo://group?gid=%ld", (long)self.gid];
    self.titleText = @"群二维码";
    [super viewDidLoad];
}
@end

@implementation MeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    [self.view addSubview:LBL(CGRectMake(24, 62, 200, 30), @"我的", 26, UIFontWeightBold, M3OnSurface())];

    
    CGFloat wTop = self.view.bounds.size.width;
    self.checkinButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.checkinButton.frame = CGRectMake(wTop - 112, 60, 96, 34);
    self.checkinButton.backgroundColor = M3Container();
    self.checkinButton.layer.cornerRadius = 17;
    self.checkinButton.layer.cornerCurve = kCACornerCurveContinuous;
    self.checkinButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.checkinButton setImage:[UIImage systemImageNamed:@"calendar"] forState:UIControlStateNormal];
    [self.checkinButton setTitle:@" 签到" forState:UIControlStateNormal];
    [self.checkinButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    self.checkinButton.tintColor = M3Primary();
    [self.checkinButton addTarget:self action:@selector(checkinTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.checkinButton];
    [self refreshCheckinState];

    self.avatarView = [[UIImageView alloc] initWithFrame:CGRectMake(24, 118, 72, 72)];
    self.avatarView.backgroundColor = M3PrimaryContainer();
    self.avatarView.layer.cornerRadius = 36;
    self.avatarView.layer.cornerCurve = kCACornerCurveContinuous;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
    [self.view addSubview:self.avatarView];

    NSDictionary *user = [LGSession user];
    NSString *name = STR(user[@"name"]);
    if (LGIsGuest()) { name = @"游客"; }
    else if (!name.length) { name = @"我"; }
    UILabel *initial = LBL(self.avatarView.bounds, name.length ? [name substringToIndex:1] : @"?",
                           28, UIFontWeightBold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 700;
    [self.avatarView addSubview:initial];

    self.nameLabel = LBL(CGRectMake(112, 128, self.view.bounds.size.width - 140, 26), name, 20, UIFontWeightSemibold, M3OnSurface());
    [self.view addSubview:self.nameLabel];
    self.idLabel = LBL(CGRectMake(112, 156, self.view.bounds.size.width - 140, 20),
                       [NSString stringWithFormat:@"UID %@", STR(user[@"id"])], 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.idLabel];

    self.statLabel = LBL(CGRectMake(24, 216, self.view.bounds.size.width - 48, 24), @"我的视频 · 加载中", 14, UIFontWeightMedium, M3OnSurface());
    [self.view addSubview:self.statLabel];
    self.vaccLabel = LBL(CGRectMake(24, 246, self.view.bounds.size.width - 48, 24), @"视频号 · 加载中", 13, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.vaccLabel];

    [self buildFeatureList];

    [self loadProfile];
}

- (void)refreshCheckinState {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/checkin_my" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *checkin = [json[@"checkin"] isKindOfClass:[NSDictionary class]] ? json[@"checkin"] : @{};
        [self_ applyCheckin:[checkin[@"today"] boolValue]];
    }];
}

- (void)applyCheckin:(BOOL)done {
    self.checkedInToday = done;
    if (done) {
        [self.checkinButton setImage:[UIImage systemImageNamed:@"calendar.badge.checkmark"] forState:UIControlStateNormal];
        [self.checkinButton setTitle:@" 已签到" forState:UIControlStateNormal];
        [self.checkinButton setTitleColor:M3Variant() forState:UIControlStateNormal];
        self.checkinButton.tintColor = M3Variant();
    } else {
        [self.checkinButton setImage:[UIImage systemImageNamed:@"calendar"] forState:UIControlStateNormal];
        [self.checkinButton setTitle:@" 签到" forState:UIControlStateNormal];
        [self.checkinButton setTitleColor:M3Primary() forState:UIControlStateNormal];
        self.checkinButton.tintColor = M3Primary();
    }
}

- (void)checkinTapped {
    if (self.checkedInToday) { LGToast(@"今天已经签过了"); return; }
    self.checkinButton.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/checkin" body:@{} completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.checkinButton.enabled = YES;
        if (error || [json[@"ok"] isEqual:@NO]) {
            LGToast(error.localizedDescription ?: @"签到失败");
            return;
        }
        BOOL already = [json[@"already"] boolValue];
        [self_ applyCheckin:YES];
        LGToast(already ? @"今天已经签过了" : @"签到成功");
    }];
}

- (void)loadProfile {
    NSDictionary *user = [LGSession user];
    NSString *uid = STR(user[@"id"]);
    __weak typeof(self) weakSelf = self;

    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (!row) { return; }
        NSString *name = STR(row[@"name"]);
        if (name.length) { self_.nameLabel.text = name; }
        NSString *avatar = AbsoluteURL(row[@"avatar"]);
        if (avatar.length) {
            [LGMedia imageFor:avatar completion:^(UIImage *img) {
                typeof(self) self_2 = weakSelf;
                if (!self_2 || !img) { return; }
                self_2.avatarView.image = img;
                [[self_2.avatarView viewWithTag:700] removeFromSuperview];
            }];
        }
    }];

    [LGAPI get:[NSString stringWithFormat:@"/videos_of?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *videos = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        self_.statLabel.text = [NSString stringWithFormat:@"我的视频 · %lu 条", (unsigned long)videos.count];
    }];

    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if ([json[@"ok"] isEqual:@NO]) {
            self_.vaccLabel.text = @"视频号：未开通";
            return;
        }
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (!account) { self_.vaccLabel.text = @"视频号：未开通"; return; }
        NSString *vaccName = STR(account[@"name"]);
        self_.vaccLabel.text = [NSString stringWithFormat:@"视频号 · %@", vaccName.length ? vaccName : @"未命名"];
        NSString *avatar = AbsoluteURL(account[@"avatar"]);
        if (avatar.length) {
            [LGMedia imageFor:avatar completion:^(UIImage *img) {
                typeof(self) self_2 = weakSelf;
                if (!self_2 || !img) { return; }
                self_2.avatarView.image = img;
                [[self_2.avatarView viewWithTag:700] removeFromSuperview];
            }];
        }
    }];
}

- (void)buildFeatureList {
    CGFloat w = self.view.bounds.size.width;
    CGFloat top = 286;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, top, w, self.view.bounds.size.height - top)];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.contentInset = UIEdgeInsetsMake(0, 0, 120, 0);
    [self.view addSubview:scroll];

    NSArray *items = [self featureItems];
    CGFloat y = 8;
    for (NSDictionary *item in items) {
        UIControl *row = [[UIControl alloc] initWithFrame:CGRectMake(16, y, w - 32, 60)];
        row.backgroundColor = M3Container();
        row.layer.cornerRadius = 18;
        row.layer.cornerCurve = kCACornerCurveContinuous;
        row.tag = [items indexOfObject:item];
        [row addTarget:self action:@selector(featureRowTapped:) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:row];

        UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(14, 14, 32, 32)];
        icon.image = [UIImage systemImageNamed:STR(item[@"symbol"])];
        icon.tintColor = M3Primary();
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [row addSubview:icon];

        UILabel *title = LBL(CGRectMake(58, 12, w - 140, 22), LGT(STR(item[@"title"])), 15, UIFontWeightSemibold, M3OnSurface());
        [row addSubview:title];
        UILabel *desc = LBL(CGRectMake(58, 32, w - 140, 18), LGT(STR(item[@"desc"])), 12, UIFontWeightRegular, M3Variant());
        [row addSubview:desc];

        UIImageView *arrow = [[UIImageView alloc] initWithFrame:CGRectMake(w - 52, 22, 16, 16)];
        arrow.image = [UIImage systemImageNamed:@"chevron.right"];
        arrow.tintColor = M3Variant();
        [row addSubview:arrow];

        y += 68;
    }
    scroll.contentSize = CGSizeMake(w, y + 20);
}

- (NSArray *)featureItems {
    NSMutableArray *items = [@[
        @{@"title": @"我的资料", @"desc": @"昵称、头像、签名", @"symbol": @"person.crop.circle", @"cls": @"ProfileEditViewController"},
        @{@"title": @"我的二维码", @"desc": @"加好友扫码", @"symbol": @"qrcode", @"cls": @"ProfileQRCodeViewController"},
        @{@"title": @"授权管理", @"desc": @"查看已授权的 OVO 应用", @"symbol": @"checkmark.shield", @"cls": @"AuthCenterViewController"},
        @{@"title": @"我的视频号", @"desc": @"主页、作品、关注", @"symbol": @"play.rectangle.on.rectangle", @"cls": @"VaccHomeViewController"},
        @{@"title": @"发布动态 / 视频", @"desc": @"发一条动态或视频", @"symbol": @"square.and.arrow.up", @"cls": @"PublishViewController"},
        @{@"title": @"提到我的", @"desc": @"群里 @ 我的消息", @"symbol": @"at", @"cls": @"LGMentionsViewController"},
        @{@"title": @"好友", @"desc": @"好友房与新的好友请求", @"symbol": @"person.2.fill", @"cls": @"AddFriendViewController"},
        @{@"title": @"表情商店", @"desc": @"浏览、下载、上传表情", @"symbol": @"face.smiling", @"cls": @"StickerStoreViewController"},
        @{@"title": @"每日签到", @"desc": @"签到与排行榜", @"symbol": @"checkmark.seal", @"cls": @"CheckinViewController"},
        @{@"title": @"公告", @"desc": @"查看系统公告", @"symbol": @"megaphone", @"cls": @"AnnouncementViewController"},
        @{@"title": @"黑名单", @"desc": @"屏蔽与解除", @"symbol": @"hand.raised", @"cls": @"BlockListViewController"},
        @{@"title": @"界面美化", @"desc": @"悬浮底栏 / Flexible navigation bar", @"symbol": @"rectangle.bottomthird.inset.filled", @"cls": @"AppearanceViewController"},
        @{@"title": @"更换字体", @"desc": @"上传字体文件并全局切换", @"symbol": @"textformat.size", @"cls": @"FontSettingsViewController"},
        @{@"title": @"关于", @"desc": @"版本信息与官方 QQ 群", @"symbol": @"info.circle", @"cls": @"AboutViewController"},
        @{@"title": @"网络诊断", @"desc": @"服务器连通性与网速测试", @"symbol": @"wifi", @"cls": @"SpeedTestViewController"},
        @{@"title": @"相册与存储空间", @"desc": @"查看占用、清理缓存与聊天记录", @"symbol": @"internaldrive", @"cls": @"StorageViewController"},
        @{@"title": @"修改密码", @"desc": @"账号安全", @"symbol": @"lock.rotation", @"cls": @"ChangePasswordViewController"},

        @{@"title": @"二维码登录", @"desc": @"扫码登录其他设备", @"symbol": @"qrcode", @"cls": @"QRLoginViewController"},
        @{@"title": @"贡献者", @"desc": @"项目贡献名单", @"symbol": @"heart", @"cls": @"ContributorsViewController"}
    ] mutableCopy];
    if ([LGMeId() integerValue] == 1) {
        [items addObject:@{@"title": @"管理员", @"desc": @"封禁、下架、备份", @"symbol": @"shield.lefthalf.fill", @"cls": @"AdminViewController"}];
    }
    [items addObject:@{@"title": @"退出登录", @"desc": @"退出当前账号", @"symbol": @"rectangle.portrait.and.arrow.right", @"cls": @""}];
    return items;
}

- (void)featureRowTapped:(UIControl *)sender {
    NSArray *items = [self featureItems];
    NSInteger index = sender.tag;
    if (index < 0 || index >= (NSInteger)items.count) { return; }
    NSDictionary *item = items[index];
    NSString *cls = STR(item[@"cls"]);
    if (!cls.length) { [self logoutTapped]; return; }
    Class pageClass = NSClassFromString(cls);
    if (!pageClass) { LGToast(@"这个功能暂不可用"); return; }
    UIViewController *page = [[pageClass alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)featureTapped {
    FeatureHubViewController *page = [[FeatureHubViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)apiTapped {
    APICenterViewController *page = [[APICenterViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)friendsTapped {
    FriendsViewController *page = [[FriendsViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)logoutTapped {
    LGChatResetAll();
    [LGSession clear];
    if (self.onLogout) { self.onLogout(); }
    [LGAPI post:@"/logout" body:@{} completion:^(NSDictionary *json, NSError *error) { }];
}

@end

#pragma mark - AI 问答

static CGFloat LGAITextHeight(NSString *text, CGFloat maxW, CGFloat fontSize) {
    if (!text.length) { return 20; }
    CGRect r = [text boundingRectWithSize:CGSizeMake(maxW, 9999)
                                  options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                               attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:fontSize]}
                                  context:nil];
    return ceil(r.size.height);
}

@interface AIChatViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, copy) void (^onMessages)(void);
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIView *inputBar;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, assign) CGFloat keyboardTop;
@property (nonatomic, assign) CGFloat bottomInset;
@property (nonatomic, assign) BOOL pending;
@end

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
    self.inputBar.backgroundColor = M3Container();
    [self.view addSubview:self.inputBar];

    self.input = FIELD(CGRectMake(12, 12, w - 88, 44), @"问 AI 任何问题", NO);
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeySend;
    [self.inputBar addSubview:self.input];

    self.sendButton = FILLED(CGRectMake(w - 68, 14, 56, 40), @"发送", self, @selector(sendTapped));
    [self.inputBar addSubview:self.sendButton];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    
    CGFloat resting = h - MAX(self.bottomInset, 0);
    CGFloat bottom = (self.keyboardTop > 0 && self.keyboardTop < h) ? self.keyboardTop : resting;
    self.inputBar.frame = CGRectMake(0, bottom - 72, w, 72);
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

    UIView *bubble = [[UIView alloc] initWithFrame:CGRectMake(x, 7, bubbleW, bubbleH)];
    bubble.backgroundColor = mine ? M3Primary() : M3Container();
    bubble.layer.cornerRadius = 18;
    bubble.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:bubble];

    UILabel *label = LBL(CGRectMake(14, 12, bubbleW - 28, bubbleH - 24), text,
                         15, UIFontWeightRegular, mine ? [UIColor whiteColor] : M3OnSurface());
    label.numberOfLines = 0;
    [bubble addSubview:label];
    return cell;
}

@end
#pragma mark - 论坛

static CGFloat LGForumTextH(NSString *text, CGFloat width, UIFont *font, NSInteger maxLines) {
    if (!text.length || width <= 0) { return 0; }
    CGRect r = [text boundingRectWithSize:CGSizeMake(width, CGFLOAT_MAX)
                                  options:(NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading)
                               attributes:@{NSFontAttributeName: font} context:nil];
    CGFloat h = ceil(r.size.height);
    if (maxLines > 0) {
        CGFloat cap = ceil(font.lineHeight * maxLines);
        if (h > cap) { h = cap; }
    }
    return h;
}

static NSString *LGForumTimeText(id raw) {
    NSInteger ts = [raw respondsToSelector:@selector(integerValue)] ? [raw integerValue] : 0;
    if (ts <= 0) { return @""; }
    NSTimeInterval delta = [[NSDate date] timeIntervalSince1970] - (NSTimeInterval)ts;
    if (delta < 60) { return @"刚刚"; }
    if (delta < 3600) { return [NSString stringWithFormat:@"%ld 分钟前", (long)(delta / 60)]; }
    if (delta < 86400) { return [NSString stringWithFormat:@"%ld 小时前", (long)(delta / 3600)]; }
    if (delta < 86400 * 7) { return [NSString stringWithFormat:@"%ld 天前", (long)(delta / 86400)]; }
    static NSDateFormatter *fmt = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ fmt = [[NSDateFormatter alloc] init]; fmt.dateFormat = @"MM-dd HH:mm"; });
    return [fmt stringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)ts]];
}

static NSString *LGForumTagsText(NSDictionary *post) {
    NSArray *tags = [post[@"tags"] isKindOfClass:[NSArray class]] ? post[@"tags"] : @[];
    if (!tags.count) { return @""; }
    NSMutableArray *parts = [NSMutableArray array];
    for (id t in tags) {
        NSString *tag = STR(t);
        if (tag.length) { [parts addObject:[@"#" stringByAppendingString:tag]]; }
    }
    return [parts componentsJoinedByString:@"  "];
}

@interface LGForumCell : UITableViewCell
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *avatarLetter;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UILabel *bodyLabel;
@property (nonatomic, strong) UIButton *expandButton;
@property (nonatomic, strong) UILabel *tagLabel;
@property (nonatomic, strong) UIImageView *image1;
@property (nonatomic, strong) UIImageView *image2;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) UIButton *replyButton;
+ (CGFloat)heightForPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded;
- (void)applyPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded target:(id)target;
@end

@implementation LGForumCell

+ (CGFloat)cardWidth:(CGFloat)width { return width - 32; }

+ (CGFloat)heightForPost:(NSDictionary *)post width:(CGFloat)width expanded:(BOOL)expanded {
    CGFloat cardW = width - 32;
    CGFloat inner = cardW - 28;
    UIFont *bodyFont = [UIFont systemFontOfSize:14];
    CGFloat full = LGForumTextH(STR(post[@"text"]), inner, bodyFont, 0);
    CGFloat bodyH = expanded ? full : MIN(full, ceil(bodyFont.lineHeight * 6));
    CGFloat y = 58 + bodyH;
    if (full > bodyH + 1) { y += 24; }              
    if (LGForumTagsText(post).length) { y += 24; }
    NSArray *images = [post[@"images"] isKindOfClass:[NSArray class]] ? post[@"images"] : @[];
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        y += ih + 8;
    }
    y += 38;                                        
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

    self.likeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.likeButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    self.likeButton.tintColor = M3Variant();
    [self.card addSubview:self.likeButton];
    self.replyButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.replyButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    self.replyButton.tintColor = M3Variant();
    [self.replyButton setTitleColor:M3Variant() forState:UIControlStateNormal];
    [self.card addSubview:self.replyButton];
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
        [LGMedia imageFor:avatar completion:^(UIImage *img) { if (img) { iv.image = img; } }];
    }

    self.nameLabel.frame = CGRectMake(58, 15, inner - 44, 18);
    self.nameLabel.text = name.length ? name : @"用户";
    self.timeLabel.frame = CGRectMake(58, 34, inner - 44, 14);
    self.timeLabel.text = LGForumTimeText(post[@"ts"]);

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

    BOOL liked = [post[@"liked"] boolValue];
    NSInteger likeCount = [post[@"likeCount"] integerValue];
    self.likeButton.frame = CGRectMake(10, y + 4, 96, 30);
    [self.likeButton setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    [self.likeButton setTitle:[NSString stringWithFormat:@" %ld", (long)likeCount] forState:UIControlStateNormal];
    [self.likeButton setTitleColor:(liked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    self.likeButton.tintColor = liked ? M3Primary() : M3Variant();
    self.likeButton.tag = [post[@"id"] integerValue];
    [self.likeButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
    [self.likeButton addTarget:target action:@selector(forumLikeTapped:) forControlEvents:UIControlEventTouchUpInside];

    NSInteger replyCount = [post[@"replyCount"] integerValue];
    self.replyButton.frame = CGRectMake(104, y + 4, 110, 30);
    [self.replyButton setImage:[UIImage systemImageNamed:@"bubble.left"] forState:UIControlStateNormal];
    [self.replyButton setTitle:[NSString stringWithFormat:@" %ld", (long)replyCount] forState:UIControlStateNormal];
    self.replyButton.tag = [post[@"id"] integerValue];
    [self.replyButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
    [self.replyButton addTarget:target action:@selector(forumReplyTapped:) forControlEvents:UIControlEventTouchUpInside];
}

@end

@interface ForumViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *posts;
@property (nonatomic, strong) NSMutableSet *expandedIds;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, assign) NSInteger page;
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, copy) NSString *tag;
@property (nonatomic, copy) void (^onSearch)(void);
- (void)reloadPosts;
@end

@interface ForumDetailViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *post;
@property (nonatomic, strong) NSMutableArray *replies;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UILabel *replyTargetLabel;
@property (nonatomic, assign) NSInteger replyParent;
@property (nonatomic, copy) NSString *replyToName;
@property (nonatomic, assign) CGFloat keyboardTop;
@property (nonatomic, assign) NSInteger detailTries;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) NSMutableSet *expanded;
@property (nonatomic, copy) void (^onChanged)(void);
- (instancetype)initWithPost:(NSDictionary *)post;
@end

@interface ForumComposeViewController : UIViewController <UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UILabel *placeholder;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UITextField *tagField;
@property (nonatomic, strong) NSMutableArray *imageURLs;
@property (nonatomic, strong) NSMutableArray *imageViews;
@property (nonatomic, strong) UIButton *addImageButton;
@property (nonatomic, strong) UIButton *publishButton;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, assign) BOOL uploading;
@property (nonatomic, copy) void (^onPublished)(void);
@end

@implementation ForumViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.posts = [NSMutableArray array];
    self.expandedIds = [NSMutableSet set];
    self.page = 0;
    self.hasMore = YES;
    CGFloat w = self.view.bounds.size.width;

    UILabel *title = LBL(CGRectMake(24, 62, 200, 30), @"论坛", 26, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];

    UIButton *search = [UIButton buttonWithType:UIButtonTypeSystem];
    search.frame = CGRectMake(w - 124, 62, 40, 32);
    [search setImage:[UIImage systemImageNamed:@"magnifyingglass"] forState:UIControlStateNormal];
    search.tintColor = M3Primary();
    search.backgroundColor = M3Container();
    search.layer.cornerRadius = 16;
    search.layer.cornerCurve = kCACornerCurveContinuous;
    [search addTarget:self action:@selector(searchTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:search];

    UIButton *compose = [UIButton buttonWithType:UIButtonTypeSystem];
    compose.frame = CGRectMake(w - 76, 62, 56, 32);
    [compose setImage:[UIImage systemImageNamed:@"square.and.pencil"] forState:UIControlStateNormal];
    compose.tintColor = [UIColor whiteColor];
    compose.backgroundColor = M3Primary();
    compose.layer.cornerRadius = 16;
    compose.layer.cornerCurve = kCACornerCurveContinuous;
    [compose addTarget:self action:@selector(composeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:compose];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.estimatedRowHeight = 160;
    [self.view addSubview:self.table];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(reloadPosts) forControlEvents:UIControlEventValueChanged];
    self.table.refreshControl = refresh;

    self.emptyLabel = LBL(CGRectZero, @"还没有帖子，点右上角发第一条", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.color = M3Primary();
    self.spinner.hidesWhenStopped = YES;
    [self.view addSubview:self.spinner];

    [self reloadPosts];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.table.frame = CGRectMake(0, 100, w, h - 100 - 96);
    self.emptyLabel.frame = CGRectMake(24, 180, w - 48, 24);
    self.spinner.center = CGPointMake(w / 2, 160);
}

- (void)reloadPosts {
    self.page = 0;
    self.hasMore = YES;
    [self loadPage:1];
}

- (void)loadPage:(NSInteger)page {
    if (self.loading) { return; }
    self.loading = YES;
    if (page > 1) { [self.spinner startAnimating]; }
    NSMutableString *path = [NSMutableString stringWithFormat:@"/forum_posts?page=%ld&size=9", (long)page];
    if (self.tag.length) {
        [path appendFormat:@"&tag=%@", [self.tag stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]]];
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.loading = NO;
        [self_.spinner stopAnimating];
        [self_.table.refreshControl endRefreshing];
        if (error || [json[@"ok"] isEqual:@NO]) {
            if (page == 1) { self_.hasMore = NO; [self_.table reloadData]; }
            return;
        }
        NSArray *list = [json[@"posts"] isKindOfClass:[NSArray class]] ? json[@"posts"] : @[];
        if (page == 1) { [self_.posts removeAllObjects]; }
        [self_.posts addObjectsFromArray:list];
        self_.page = page;
        self_.hasMore = [json[@"hasMore"] boolValue];
        self_.emptyLabel.hidden = self_.posts.count > 0;
        [self_.table reloadData];
        if (page == 1) { LGForumReplyCacheReset(); }
        [self_ prefetchReplies:list];
    }];
}

- (void)prefetchReplies:(NSArray *)list {
    NSInteger limit = MIN((NSInteger)list.count, 9);
    for (NSInteger i = 0; i < limit; i++) {
        NSInteger pid = [list[i][@"id"] integerValue];
        if (pid <= 0) { continue; }
        NSString *key = [NSString stringWithFormat:@"%ld", (long)pid];
        if (LGForumReplyCache()[key]) { continue; }
        [LGAPI get:[NSString stringWithFormat:@"/forum_replies?id=%ld&page=1&size=20", (long)pid] completion:^(NSDictionary *json, NSError *error) {
            if (error || [json[@"ok"] isEqual:@NO]) { return; }
            NSArray *replies = [json[@"replies"] isKindOfClass:[NSArray class]] ? json[@"replies"] : @[];
            dispatch_async(dispatch_get_main_queue(), ^{
                LGForumReplyCache()[key] = replies;
            });
        }];
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.posts.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *post = self.posts[indexPath.row];
    BOOL expanded = [self.expandedIds containsObject:(post[@"id"] ?: @0)];
    return [LGForumCell heightForPost:post width:tableView.bounds.size.width expanded:expanded];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    LGForumCell *cell = [tableView dequeueReusableCellWithIdentifier:@"forum"];
    if (!cell) { cell = [[LGForumCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"forum"]; }
    NSDictionary *post = self.posts[indexPath.row];
    BOOL expanded = [self.expandedIds containsObject:(post[@"id"] ?: @0)];
    [cell applyPost:post width:tableView.bounds.size.width expanded:expanded target:self];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [self openDetail:self.posts[indexPath.row]];
}

- (void)openDetail:(NSDictionary *)post {
    ForumDetailViewController *page = [[ForumDetailViewController alloc] initWithPost:post];
    page.onChanged = ^{
        
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)forumExpandTapped:(UIButton *)sender {
    NSNumber *key = @(sender.tag);
    if ([self.expandedIds containsObject:key]) { [self.expandedIds removeObject:key]; }
    else { [self.expandedIds addObject:key]; }
    [self.table reloadData];
}

- (void)forumLikeTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    NSInteger index = NSNotFound;
    for (NSInteger i = 0; i < (NSInteger)self.posts.count; i++) {
        if ([self.posts[i][@"id"] integerValue] == pid) { index = i; break; }
    }
    if (index == NSNotFound) { return; }
    NSMutableDictionary *post = [self.posts[index] mutableCopy];
    BOOL liked = ![post[@"liked"] boolValue];
    post[@"liked"] = @(liked);
    post[@"likeCount"] = @([post[@"likeCount"] integerValue] + (liked ? 1 : -1));
    self.posts[index] = post;
    [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:index inSection:0]]
                      withRowAnimation:UITableViewRowAnimationNone];
    [LGAPI post:@"/forum_like" body:@{@"pid": @(pid)} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)forumReplyTapped:(UIButton *)sender {
    NSInteger pid = sender.tag;
    for (NSDictionary *post in self.posts) {
        if ([post[@"id"] integerValue] == pid) { [self openDetail:post]; return; }
    }
}

- (void)searchTapped { if (self.onSearch) { self.onSearch(); } }

- (void)composeTapped {
    ForumComposeViewController *page = [[ForumComposeViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onPublished = ^{
        [weakSelf performSelector:@selector(reloadPosts) withObject:nil afterDelay:0.35];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.navigationBarHidden = YES;
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (!self.hasMore || self.loading) { return; }
    CGFloat offset = scrollView.contentOffset.y;
    CGFloat total = scrollView.contentSize.height;
    if (offset + scrollView.bounds.size.height > total - 200) {
        [self loadPage:self.page + 1];
    }
}

@end

@implementation ForumDetailViewController

- (instancetype)initWithPost:(NSDictionary *)post {
    self = [super init];
    if (self) {
        _post = post;
        _replies = [NSMutableArray array];
        NSArray *cached = LGForumReplyCache()[[NSString stringWithFormat:@"%ld", (long)[post[@"id"] integerValue]]];
        if ([cached isKindOfClass:[NSArray class]]) { [_replies addObjectsFromArray:cached]; }
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    UIButton *back = BTN(CGRectMake(16, 52, 44, 34), @"返回", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:back];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.table];

    UIView *inputBar = [[UIView alloc] initWithFrame:CGRectMake(0, h - 64, w, 64)];
    inputBar.backgroundColor = M3Container();
    inputBar.tag = 7100;
    [self.view addSubview:inputBar];
    self.inputField = FIELD(CGRectMake(12, 12, w - 92, 40), @"写评论…", NO);
    self.inputField.delegate = self;
    self.inputField.returnKeyType = UIReturnKeySend;
    [inputBar addSubview:self.inputField];
    self.replyTargetLabel = LBL(CGRectMake(16, 0, w - 100, 14), @"", 10, UIFontWeightMedium, M3Primary());
    [inputBar addSubview:self.replyTargetLabel];
    self.sendButton = FILLED(CGRectMake(w - 72, 12, 60, 40), @"发送", self, @selector(sendTapped));
    [inputBar addSubview:self.sendButton];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];

    if (self.replies.count) {
        [self rebuildRows];
        [self.table reloadData];
        [self updateEmptyState];
    }
    [self loadDetail];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat bottom = (self.keyboardTop > 0 && self.keyboardTop < h) ? self.keyboardTop : h;
    UIView *bar = [self.view viewWithTag:7100];
    if (bar) { bar.frame = CGRectMake(0, bottom - 64, w, 64); }
    self.table.frame = CGRectMake(0, 92, w, MAX(120, bottom - 64 - 92));
}

- (void)backTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)loadDetail {
    NSInteger pid = [self.post[@"id"] integerValue];
    __weak typeof(self) weakSelf = self;
    [self loadReplies:pid];
    [LGAPI get:[NSString stringWithFormat:@"/forum_post?id=%ld", (long)pid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        BOOL failed = (error || [json[@"ok"] isEqual:@NO] || ![json isKindOfClass:[NSDictionary class]]);
        if (failed) {
            
            self_.detailTries += 1;
            if (self_.detailTries <= 2) {
                [self_ performSelector:@selector(loadDetail) withObject:nil afterDelay:1.0];
            } else {
                LGToast(@"评论加载失败，下拉再试");
            }
            return;
        }
        self_.detailTries = 0;
        NSDictionary *post = [json[@"post"] isKindOfClass:[NSDictionary class]] ? json[@"post"] : nil;
        if (post) { self_.post = post; }
        NSArray *list = [json[@"replies"] isKindOfClass:[NSArray class]] ? json[@"replies"] : @[];
        [self_.replies removeAllObjects];
        [self_.replies addObjectsFromArray:list];
        [self_ rebuildRows];
        [self_.table reloadData];
        [self_ updateEmptyState];
    }];
}

- (NSString *)displayTextForReply:(NSDictionary *)reply {
    NSString *text = STR(reply[@"text"]);
    NSString *toName = STR(reply[@"toName"]);
    if (toName.length) { text = [NSString stringWithFormat:@"回复 @%@：%@", toName, text]; }
    return text;
}

- (void)rebuildRows {
    if (!self.rows) { self.rows = [NSMutableArray array]; }
    if (!self.expanded) { self.expanded = [NSMutableSet set]; }
    NSMutableDictionary *byId = [NSMutableDictionary dictionary];
    for (NSDictionary *r in self.replies) { byId[[NSString stringWithFormat:@"%ld", (long)[r[@"id"] integerValue]]] = r; }
    NSMutableDictionary *children = [NSMutableDictionary dictionary];
    NSMutableArray *roots = [NSMutableArray array];
    for (NSDictionary *r in self.replies) {
        NSInteger parent = [r[@"parent"] integerValue];
        
        NSString *key = [NSString stringWithFormat:@"%ld", (long)parent];
        if (parent > 0 && byId[key]) {
            NSInteger rootId = parent;
            NSDictionary *up = byId[key];
            if ([up[@"parent"] integerValue] > 0) { rootId = [up[@"parent"] integerValue]; }
            NSString *rk = [NSString stringWithFormat:@"%ld", (long)rootId];
            NSMutableArray *arr = children[rk];
            if (!arr) { arr = [NSMutableArray array]; children[rk] = arr; }
            [arr addObject:r];
        } else {
            [roots addObject:r];
        }
    }
    [roots sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        BOOL pa = [a[@"pinned"] boolValue], pb = [b[@"pinned"] boolValue];
        if (pa != pb) { return pa ? NSOrderedAscending : NSOrderedDescending; }
        return [a[@"ts"] integerValue] < [b[@"ts"] integerValue] ? NSOrderedAscending : NSOrderedDescending;
    }];
    [self.rows removeAllObjects];
    for (NSDictionary *root in roots) {
        NSInteger rid = [root[@"id"] integerValue];
        NSString *rk = [NSString stringWithFormat:@"%ld", (long)rid];
        NSArray *kids = children[rk] ?: @[];
        [self.rows addObject:@{@"reply": root, @"isReply": @NO, @"count": @(kids.count)}];
        if ([self.expanded containsObject:@(rid)]) {
            for (NSDictionary *kid in kids) {
                [self.rows addObject:@{@"reply": kid, @"isReply": @YES, @"count": @0}];
            }
        }
    }
}

- (void)toggleThreadTapped:(UIButton *)sender {
    NSNumber *key = @(sender.tag);
    if ([self.expanded containsObject:key]) { [self.expanded removeObject:key]; }
    else { [self.expanded addObject:key]; }
    [self rebuildRows];
    [self.table reloadData];
}

- (void)pinReplyTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    if (rid <= 0) { return; }
    NSInteger pid = [self.post[@"id"] integerValue];
    BOOL pinned = NO;
    for (NSDictionary *r in self.replies) { if ([r[@"id"] integerValue] == rid) { pinned = [r[@"pinned"] boolValue]; break; } }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_pin_reply" body:@{@"pid": @(pid), @"rid": (pinned ? @0 : @(rid))} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"置顶失败，稍后再试"); return; }
            NSMutableArray *next = [NSMutableArray array];
            for (NSDictionary *r in self_.replies) {
                NSMutableDictionary *copy = [r mutableCopy];
                copy[@"pinned"] = @([r[@"id"] integerValue] == rid ? !pinned : NO);
                [next addObject:copy];
            }
            self_.replies = next;
            [self_ rebuildRows];
            [self_.table reloadData];
            LGToast(pinned ? @"已取消置顶" : @"已置顶");
        });
    }];
}

- (void)loadReplies:(NSInteger)pid {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/forum_replies?id=%ld&page=1&size=50", (long)pid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { return; }
            NSArray *list = [json[@"replies"] isKindOfClass:[NSArray class]] ? json[@"replies"] : nil;
            if (!list) { return; }
            if (list.count >= self_.replies.count) {
                [self_.replies removeAllObjects];
                [self_.replies addObjectsFromArray:list];
                [self_ rebuildRows];
                [self_.table reloadData];
                [self_ updateEmptyState];
            }
        });
    }];
}

- (BOOL)isMyPost {
    if ([self.post[@"is_mine"] boolValue]) { return YES; }
    return [self.post[@"uid"] integerValue] > 0 && [self.post[@"uid"] integerValue] == [LGMeId() integerValue];
}

- (void)updateEmptyState {
    UILabel *lab = [self.view viewWithTag:7400];
    if (self.replies.count == 0) {
        if (!lab) {
            lab = LBL(CGRectMake(0, 180, self.view.bounds.size.width, 20), @"还没有评论，来发第一条", 13, UIFontWeightRegular, M3Variant());
            lab.tag = 7400;
            lab.textAlignment = NSTextAlignmentCenter;
            [self.view addSubview:lab];
        }
        lab.hidden = NO;
    } else if (lab) {
        lab.hidden = YES;
    }
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : self.rows.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = tableView.bounds.size.width;
    if (indexPath.section == 0) {
        return [self postHeightForWidth:w] + 12;
    }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *reply = row[@"reply"];
    BOOL nested = [row[@"isReply"] boolValue];
    CGFloat indent = nested ? 64 : 92;
    CGFloat textH = LGForumTextH([self displayTextForReply:reply], w - indent, [UIFont systemFontOfSize:13], 0);
    CGFloat extra = ([row[@"count"] integerValue] > 0) ? 26 : 0;
    return 66 + textH + extra;
}

- (CGFloat)postHeightForWidth:(CGFloat)w {
    CGFloat inner = w - 32 - 28;
    CGFloat bodyH = LGForumTextH(STR(self.post[@"text"]), inner, [UIFont systemFontOfSize:15], 0);
    CGFloat y = 58 + bodyH;
    if (LGForumTagsText(self.post).length) { y += 26; }
    NSArray *images = [self.post[@"images"] isKindOfClass:[NSArray class]] ? self.post[@"images"] : @[];
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        y += ih + 8;
    }
    return y + 46;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"fpost"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"fpost"];
            cell.backgroundColor = [UIColor clearColor];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
        }
        for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
        [self buildPostCell:cell width:tableView.bounds.size.width];
        return cell;
    }
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"freply"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"freply"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *v in cell.contentView.subviews) { [v removeFromSuperview]; }
    NSDictionary *row = self.rows[indexPath.row];
    NSDictionary *reply = row[@"reply"];
    BOOL nested = [row[@"isReply"] boolValue];
    NSInteger kids = [row[@"count"] integerValue];
    CGFloat w = tableView.bounds.size.width;
    CGFloat x = nested ? 60 : 16;

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(x, 8, nested ? 26 : 32, nested ? 26 : 32)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = (nested ? 13 : 16);
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    NSString *name = STR(reply[@"name"]);
    UILabel *letter = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?", 13, UIFontWeightSemibold, M3Primary());
    letter.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:letter];
    NSString *avatarURL = AbsoluteURL(reply[@"avatar"]);
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) { if (img) { avatar.image = img; } }];
    }

    CGFloat textX = x + (nested ? 34 : 42);
    CGFloat textW = w - textX - 34;
    NSString *showName = name.length ? name : @"用户";
    if ([reply[@"pinned"] boolValue] && !nested) { showName = [@"置顶  " stringByAppendingString:showName]; }
    NSMutableAttributedString *nameAttr = [[NSMutableAttributedString alloc] initWithString:showName attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: M3Primary()
    }];
    NSInteger postUid = [self.post[@"uid"] integerValue];
    if (postUid > 0 && [reply[@"uid"] integerValue] == postUid) {
        NSAttributedString *up = [[NSAttributedString alloc] initWithString:@" UP " attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:9 weight:UIFontWeightHeavy],
            NSForegroundColorAttributeName: [UIColor whiteColor],
            NSBackgroundColorAttributeName: [UIColor colorWithRed:0.94 green:0.19 blue:0.24 alpha:1.0]
        }];
        [nameAttr appendAttributedString:up];
    }
    UILabel *nameLab = LBL(CGRectMake(textX, 8, textW - 90, 16), @"", 12, UIFontWeightSemibold, M3Primary());
    nameLab.attributedText = nameAttr;
    [cell.contentView addSubview:nameLab];
    [cell.contentView addSubview:LBL(CGRectMake(textX, 25, textW - 90, 14), LGForumTimeText(reply[@"ts"]), 10, UIFontWeightRegular, M3Variant())];

    
    if ([self isMyPost] && !nested) {
        BOOL pinned = [reply[@"pinned"] boolValue];
        UIButton *pin = [UIButton buttonWithType:UIButtonTypeSystem];
        pin.frame = CGRectMake(w - 74, 6, 58, 22);
        pin.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        [pin setTitle:(pinned ? @"取消置顶" : @"置顶") forState:UIControlStateNormal];
        [pin setTitleColor:M3Primary() forState:UIControlStateNormal];
        pin.tag = [reply[@"id"] integerValue];
        [pin addTarget:self action:@selector(pinReplyTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:pin];
    }

    NSString *text = [self displayTextForReply:reply];
    CGFloat textH = LGForumTextH(text, textW, [UIFont systemFontOfSize:13], 0);
    UILabel *body = LBL(CGRectMake(textX, 42, textW, textH), text, 13, UIFontWeightRegular, M3OnSurface());
    body.numberOfLines = 0;
    [cell.contentView addSubview:body];

    BOOL liked = [reply[@"liked"] boolValue];
    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    like.frame = CGRectMake(textX - 6, 42 + textH + 2, 70, 24);
    like.tag = [reply[@"id"] integerValue];
    like.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [like setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    [like setTitle:[NSString stringWithFormat:@" %@", STR(reply[@"likeCount"])] forState:UIControlStateNormal];
    like.tintColor = liked ? M3Primary() : M3Variant();
    [like setTitleColor:(liked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    [like addTarget:self action:@selector(replyLikeTapped:) forControlEvents:UIControlEventTouchUpInside];
    [cell.contentView addSubview:like];

    UIButton *replyBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    replyBtn.frame = CGRectMake(textX + 64, 42 + textH + 2, 60, 24);
    replyBtn.tag = [reply[@"id"] integerValue];
    replyBtn.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [replyBtn setTitle:@"回复" forState:UIControlStateNormal];
    [replyBtn setTitleColor:M3Variant() forState:UIControlStateNormal];
    [replyBtn addTarget:self action:@selector(replyToTapped:) forControlEvents:UIControlEventTouchUpInside];
    [cell.contentView addSubview:replyBtn];

    if (kids > 0 && !nested) {
        NSInteger pid = [reply[@"id"] integerValue];
        BOOL open = [self.expanded containsObject:@(pid)];
        UIButton *toggle = [UIButton buttonWithType:UIButtonTypeSystem];
        toggle.frame = CGRectMake(textX - 6, 42 + textH + 26, 160, 22);
        toggle.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        NSString *title = open ? @"收起回复  ⌃" : [NSString stringWithFormat:@"共 %ld 条回复  ⌄", (long)kids];
        [toggle setTitle:title forState:UIControlStateNormal];
        [toggle setTitleColor:M3Primary() forState:UIControlStateNormal];
        toggle.tag = pid;
        [toggle addTarget:self action:@selector(toggleThreadTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:toggle];
    }

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(textX, 60 + textH + 24, w - textX - 16, 0.5)];
    line.backgroundColor = [M3Variant() colorWithAlphaComponent:0.18];
    [cell.contentView addSubview:line];
    return cell;
}

- (void)buildPostCell:(UITableViewCell *)cell width:(CGFloat)w {
    CGFloat inner = w - 32 - 28;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 6, w - 32, [self postHeightForWidth:w])];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(14, 14, 40, 40)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = 20;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [card addSubview:avatar];
    NSString *name = STR(self.post[@"name"]);
    UILabel *letter = LBL(avatar.bounds, name.length ? [name substringToIndex:1] : @"?", 16, UIFontWeightSemibold, M3Primary());
    letter.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:letter];
    NSString *avatarURL = AbsoluteURL(self.post[@"avatar"]);
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *img) { if (img) { avatar.image = img; } }];
    }
    [card addSubview:LBL(CGRectMake(62, 16, inner - 48, 20), name.length ? name : @"用户", 15, UIFontWeightSemibold, M3OnSurface())];
    [card addSubview:LBL(CGRectMake(62, 37, inner - 48, 14), LGForumTimeText(self.post[@"ts"]), 11, UIFontWeightRegular, M3Variant())];

    CGFloat bodyH = LGForumTextH(STR(self.post[@"text"]), inner, [UIFont systemFontOfSize:15], 0);
    UILabel *body = LBL(CGRectMake(14, 58, inner, bodyH), STR(self.post[@"text"]), 15, UIFontWeightRegular, M3OnSurface());
    body.numberOfLines = 0;
    [card addSubview:body];
    CGFloat y = 58 + bodyH;

    NSString *tags = LGForumTagsText(self.post);
    if (tags.length) {
        [card addSubview:LBL(CGRectMake(14, y + 6, inner, 18), tags, 12, UIFontWeightMedium, M3Primary())];
        y += 26;
    }

    NSArray *images = [self.post[@"images"] isKindOfClass:[NSArray class]] ? self.post[@"images"] : @[];
    if (images.count) {
        CGFloat iw = (inner - 8) / 2.0;
        CGFloat ih = images.count > 1 ? iw * 0.72 : iw * 0.6;
        NSInteger i = 0;
        for (id raw in images) {
            if (i > 1) { break; }
            UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(14 + i * (iw + 8), y + 6, iw, ih)];
            iv.backgroundColor = M3High();
            iv.contentMode = UIViewContentModeScaleAspectFill;
            iv.clipsToBounds = YES;
            iv.layer.cornerRadius = 12;
            iv.layer.cornerCurve = kCACornerCurveContinuous;
            [card addSubview:iv];
            NSString *url = AbsoluteURL(raw);
            if (url.length) { [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { iv.image = img; } }]; }
            i++;
        }
        y += ih + 8;
    }

    BOOL liked = [self.post[@"liked"] boolValue];
    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    like.frame = CGRectMake(8, y + 4, 96, 32);
    like.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [like setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
    [like setTitle:[NSString stringWithFormat:@" %@", STR(self.post[@"likeCount"])] forState:UIControlStateNormal];
    [like setTitleColor:(liked ? M3Primary() : M3Variant()) forState:UIControlStateNormal];
    like.tintColor = liked ? M3Primary() : M3Variant();
    [like addTarget:self action:@selector(postLikeTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:like];
    UIButton *replyCount = [UIButton buttonWithType:UIButtonTypeSystem];
    replyCount.frame = CGRectMake(104, y + 4, 110, 32);
    replyCount.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [replyCount setImage:[UIImage systemImageNamed:@"bubble.left"] forState:UIControlStateNormal];
    [replyCount setTitle:[NSString stringWithFormat:@" %@", STR(self.post[@"replyCount"])] forState:UIControlStateNormal];
    [replyCount setTitleColor:M3Variant() forState:UIControlStateNormal];
    replyCount.tintColor = M3Variant();
    [card addSubview:replyCount];
}

- (void)replyLikeTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    for (NSInteger i = 0; i < (NSInteger)self.replies.count; i++) {
        if ([self.replies[i][@"id"] integerValue] == rid) {
            NSMutableDictionary *reply = [self.replies[i] mutableCopy];
            BOOL liked = ![reply[@"liked"] boolValue];
            reply[@"liked"] = @(liked);
            reply[@"likeCount"] = @([reply[@"likeCount"] integerValue] + (liked ? 1 : -1));
            self.replies[i] = reply;
            [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:i inSection:1]]
                              withRowAnimation:UITableViewRowAnimationNone];
            [LGAPI post:@"/forum_like" body:@{@"pid": self.post[@"id"], @"rid": @(rid)} completion:^(NSDictionary *json, NSError *error) { }];
            return;
        }
    }
}

- (void)postLikeTapped {
    NSMutableDictionary *post = [self.post mutableCopy];
    BOOL liked = ![post[@"liked"] boolValue];
    post[@"liked"] = @(liked);
    post[@"likeCount"] = @([post[@"likeCount"] integerValue] + (liked ? 1 : -1));
    self.post = post;
    [self.table reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];
    [LGAPI post:@"/forum_like" body:@{@"pid": self.post[@"id"]} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)replyToTapped:(UIButton *)sender {
    NSInteger rid = sender.tag;
    for (NSDictionary *reply in self.replies) {
        if ([reply[@"id"] integerValue] == rid) {
            self.replyParent = rid;
            self.replyToName = STR(reply[@"name"]);
            self.inputField.placeholder = [NSString stringWithFormat:@"回复 @%@", self.replyToName];
            self.replyTargetLabel.text = [NSString stringWithFormat:@"回复 @%@ · 点空白处取消", self.replyToName];
            [self.inputField becomeFirstResponder];
            return;
        }
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.replyParent = 0;
    self.replyToName = @"";
    self.replyTargetLabel.text = @"";
    self.inputField.placeholder = @"写评论…";
    [self.inputField resignFirstResponder];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    return YES;
}

- (void)sendTapped {
    NSString *text = [self.inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { LGToast(@"说点什么吧"); return; }
    NSMutableDictionary *body = [@{@"pid": self.post[@"id"] ?: @0, @"text": text} mutableCopy];
    if (self.replyParent > 0) { body[@"parent"] = @(self.replyParent); }
    self.sendButton.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/forum_reply" body:body completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.sendButton.enabled = YES;
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *msg = error.localizedDescription ?: STR(json[@"error"]);
            LGToast(msg.length ? msg : @"回复失败");
            return;
        }
        self_.inputField.text = @"";
        self_.replyParent = 0;
        self_.replyToName = @"";
        self_.replyTargetLabel.text = @"";
        self_.inputField.placeholder = @"写评论…";
        [self_.replyTargetLabel setText:@""];
        [self_.inputField resignFirstResponder];
        NSDictionary *fresh = [json[@"reply"] isKindOfClass:[NSDictionary class]] ? json[@"reply"] : nil;
        if (fresh) {
            [self_.replies addObject:fresh];
            NSInteger parentId = [fresh[@"parent"] integerValue];
            if (parentId > 0) { [self_.expanded addObject:@(parentId)]; }
            [self_ rebuildRows];
            [self_.table reloadData];
            [self_ updateEmptyState];
            NSInteger idx = (NSInteger)self_.rows.count - 1;
            if (idx >= 0) {
                [self_.table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:idx inSection:1]
                                   atScrollPosition:UITableViewScrollPositionBottom animated:YES];
            }
        } else {
            [self_ loadDetail];
        }
        if (self_.onChanged) { self_.onChanged(); }
    }];
}

- (void)keyboardWillChange:(NSNotification *)note {
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect inView = [self.view convertRect:frame fromView:nil];
    self.keyboardTop = MIN(inView.origin.y, self.view.bounds.size.height);
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

- (void)keyboardWillHide:(NSNotification *)note {
    self.keyboardTop = 0;
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

@end

@implementation ForumComposeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.imageURLs = [NSMutableArray array];
    self.imageViews = [NSMutableArray array];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    [self.view addSubview:LBL(CGRectMake(24, 62, w - 140, 30), @"发帖", 26, UIFontWeightBold, M3OnSurface())];
    UIButton *close = BTN(CGRectMake(w - 76, 60, 56, 32), @"取消", self, @selector(closeTapped));
    close.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:close];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 100, w, h - 100 - 92)];
    scroll.backgroundColor = [UIColor clearColor];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.contentSize = CGSizeMake(w, 430);
    [self.view addSubview:scroll];
    self.scroll = scroll;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 8, w - 32, 220)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:card];
    self.textView = [[UITextView alloc] initWithFrame:CGRectMake(12, 12, w - 56, 156)];
    self.textView.backgroundColor = [UIColor clearColor];
    self.textView.textColor = M3OnSurface();
    self.textView.font = [UIFont systemFontOfSize:15];
    self.textView.delegate = self;
    [card addSubview:self.textView];
    self.placeholder = LBL(CGRectMake(17, 19, w - 70, 20), @"聊点什么…（最多 2000 字，不能发视频）", 14, UIFontWeightRegular, M3Variant());
    [card addSubview:self.placeholder];
    self.countLabel = LBL(CGRectMake(w - 116, 178, 84, 16), @"0 / 2000", 11, UIFontWeightMedium, M3Variant());
    self.countLabel.textAlignment = NSTextAlignmentRight;
    [card addSubview:self.countLabel];

    self.tagField = FIELD(CGRectMake(16, 242, w - 32, 44), @"标签，用空格分开，如：日常 提问", NO);
    [scroll addSubview:self.tagField];
    [scroll addSubview:LBL(CGRectMake(20, 294, w - 40, 16), @"帖子只能带图片，最多 2 张", 11, UIFontWeightRegular, M3Variant())];

    self.addImageButton = BTN(CGRectMake(16, 318, 108, 76), @"+ 加图片", self, @selector(addImageTapped));
    self.addImageButton.backgroundColor = M3High();
    self.addImageButton.layer.cornerRadius = 14;
    self.addImageButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.addImageButton setTitleColor:M3Primary() forState:UIControlStateNormal];
    [scroll addSubview:self.addImageButton];

    self.publishButton = FILLED(CGRectMake(16, h - 80, w - 32, 52), @"发布帖子", self, @selector(publishTapped));
    [self.view addSubview:self.publishButton];

    
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tap.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tap];
    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    bar.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
                  [[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(dismissKeyboard)]];
    [bar sizeToFit];
    self.textView.inputAccessoryView = bar;
    self.tagField.inputAccessoryView = bar;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)dismissKeyboard { [self.view endEditing:YES]; }

- (void)keyboardWillChange:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect inView = [self.view convertRect:frame fromView:nil];
    CGFloat top = MIN(inView.origin.y, h);
    self.publishButton.frame = CGRectMake(16, top - 12 - 52, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 100, w, MAX(140, CGRectGetMinY(self.publishButton.frame) - 10 - 100));
}

- (void)keyboardWillHide:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.publishButton.frame = CGRectMake(16, h - 80, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 100, w, h - 100 - 92);
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)textViewDidChange:(UITextView *)textView {
    self.placeholder.hidden = textView.text.length > 0;
    NSUInteger count = textView.text.length;
    self.countLabel.text = [NSString stringWithFormat:@"%lu / 2000", (unsigned long)count];
    self.countLabel.textColor = count > 2000 ? [UIColor colorWithRed:0.86 green:0.2 blue:0.28 alpha:1] : M3Variant();
}

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)addImageTapped {
    if (self.imageURLs.count >= 2) { LGToast(@"最多只能带 2 张图"); return; }
    if (self.uploading) { LGToast(@"图片还在上传"); return; }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey,id> *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!image) { return; }
    self.uploading = YES;
    [self.addImageButton setTitle:@"上传中…" forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    LGUploadImage(image, ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.uploading = NO;
        [self_.addImageButton setTitle:@"+ 加图片" forState:UIControlStateNormal];
        if (!url.length) { LGToast(@"图片上传失败"); return; }
        [self_.imageURLs addObject:url];
        [self_ refreshImageViews];
    });
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)refreshImageViews {
    for (UIView *v in self.imageViews) { [v removeFromSuperview]; }
    [self.imageViews removeAllObjects];
    CGFloat w = self.view.bounds.size.width;
    CGFloat x = 136;
    for (NSInteger i = 0; i < (NSInteger)self.imageURLs.count; i++) {
        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(x, 318, 76, 76)];
        iv.backgroundColor = M3High();
        iv.contentMode = UIViewContentModeScaleAspectFill;
        iv.clipsToBounds = YES;
        iv.layer.cornerRadius = 14;
        iv.layer.cornerCurve = kCACornerCurveContinuous;
        NSString *url = AbsoluteURL(self.imageURLs[i]);
        [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { iv.image = img; } }];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(removeImage:)];
        iv.userInteractionEnabled = YES;
        iv.tag = 9000 + i;
        [iv addGestureRecognizer:tap];
        [self.scroll addSubview:iv];
        [self.imageViews addObject:iv];
        x += 86;
    }
    if (self.imageURLs.count >= 2) {
        self.addImageButton.hidden = YES;
    } else {
        self.addImageButton.hidden = NO;
    }
    (void)w;
}

- (void)removeImage:(UITapGestureRecognizer *)tap {
    NSInteger index = tap.view.tag - 9000;
    if (index >= 0 && index < (NSInteger)self.imageURLs.count) {
        [self.imageURLs removeObjectAtIndex:index];
        [self refreshImageViews];
    }
}

- (void)publishTapped {
    NSString *text = [self.textView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { LGToast(@"写点内容再发"); return; }
    if (text.length > 2000) { LGToast(@"超过 2000 字，删一点"); return; }
    if (self.uploading) { LGToast(@"图片还在上传"); return; }
    NSMutableArray *tags = [NSMutableArray array];
    NSString *tagText = self.tagField.text ?: @"";
    for (NSString *raw in [tagText componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" ,，#"]]) {
        NSString *t = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length) { [tags addObject:t]; }
        if (tags.count >= 5) { break; }
    }
    self.publishButton.enabled = NO;
    [self.publishButton setTitle:@"发布中…" forState:UIControlStateNormal];
    __weak typeof(self) weakSelf = self;
    NSDictionary *body = @{@"text": text, @"tags": tags, @"images": [self.imageURLs copy]};
    [LGAPI post:@"/forum_post" body:body completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.publishButton.enabled = YES;
        [self_.publishButton setTitle:@"发布帖子" forState:UIControlStateNormal];
        if (error || [json[@"ok"] isEqual:@NO]) {
            LGToast(error.localizedDescription ?: STR(json[@"error"]));
            return;
        }
        LGToast(@"已发布");
        if (self_.onPublished) { self_.onPublished(); }
        [self_ dismissViewControllerAnimated:YES completion:nil];
    }];
}

@end

#pragma mark - 消息

@interface NotifViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, copy) void (^onLoaded)(NSInteger unread);
- (void)loadNotifs;
@end

@implementation NotifViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    
    UIButton *back = BTN(CGRectMake(16, 60, 44, 34), @"返回", self, @selector(notifBackTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:back];
    [self.view addSubview:LBL(CGRectMake(68, 62, 200, 30), @"消息", 24, UIFontWeightBold, M3OnSurface())];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 76;
    [self.view addSubview:self.table];

    self.emptyLabel = LBL(CGRectZero, @"暂时没有新消息", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];

    self.items = @[];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.table.frame = CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100);
    self.emptyLabel.frame = CGRectMake(20, 180, self.view.bounds.size.width - 40, 30);
}

- (void)notifBackTapped {
    if (self.navigationController) { [self.navigationController popViewControllerAnimated:YES]; }
}

- (void)loadNotifs {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vnotif" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.emptyLabel.text = error ? @"网络错误" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"加载失败");
            self_.emptyLabel.hidden = NO;
            return;
        }
        NSArray *list = nil;
        for (NSString *key in @[@"notifs", @"notices", @"list", @"items", @"data"]) {
            if ([json[key] isKindOfClass:[NSArray class]]) { list = json[key]; break; }
        }
        self_.items = list ?: @[];
        self_.emptyLabel.hidden = self_.items.count > 0;
        [self_.table reloadData];
        NSInteger unread = 0;
        for (NSDictionary *item in self_.items) {
            if ([item isKindOfClass:[NSDictionary class]] && [item[@"read"] boolValue] == NO) { unread++; }
        }
        if (self_.onLoaded) { self_.onLoaded(unread); }
        if (self_.items.count) {
            [LGAPI post:@"/vnotif" body:@{@"all": @YES} completion:^(NSDictionary *json, NSError *error) { }];
        }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"notif"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"notif"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }
    NSDictionary *item = self.items[indexPath.row];
    if (![item isKindOfClass:[NSDictionary class]]) { item = @{}; }
    NSString *from = STR(item[@"fromName"]);
    if (!from.length) { from = STR(item[@"user_name"]); }
    if (!from.length) { from = STR(item[@"from"]); }
    if (!from.length) { from = @"有人"; }
    NSString *text = STR(item[@"text"]);
    if (!text.length) { text = STR(item[@"summary"]); }
    NSString *kind = STR(item[@"type"]);
    NSString *title = [from stringByAppendingString:@" "];
    if ([kind isEqualToString:@"like"]) { title = [from stringByAppendingString:@" 赞了你的视频"]; }
    else if ([kind isEqualToString:@"reply"]) { title = [from stringByAppendingString:@" 回复了你的评论"]; }
    else if ([kind isEqualToString:@"comment_like"]) { title = [from stringByAppendingString:@" 赞了你的评论"]; }
    else if ([kind isEqualToString:@"follow"]) { title = [from stringByAppendingString:@" 关注了你"]; }
    else { title = [from stringByAppendingString:@" 评论了你"]; }

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 5, self.view.bounds.size.width - 32, 66)];
    card.backgroundColor = M3High();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [cell.contentView addSubview:card];
    [card addSubview:LBL(CGRectMake(14, 12, card.bounds.size.width - 28, 20), title, 13, UIFontWeightSemibold, M3Primary())];
    [card addSubview:LBL(CGRectMake(14, 34, card.bounds.size.width - 28, 22), text, 12, UIFontWeightRegular, M3OnSurface())];
    return cell;
}

@end

@interface ChatViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate, PHPickerViewControllerDelegate>
@property (nonatomic, strong) StickerTray *stickerTray;
@property (nonatomic, assign) BOOL trayOpen;
@property (nonatomic, assign) BOOL voiceMode;
@property (nonatomic, strong) UIButton *voiceButton;
@property (nonatomic, strong) UIView *recordHUD;
@property (nonatomic, strong) UILabel *recordLabel;
@property (nonatomic, assign) BOOL voiceCancelPending;
@property (nonatomic, strong) NSTimer *recordTimer;
@property (nonatomic, copy) NSString *lastMediaSignature;
@property (nonatomic, strong) UIButton *imageButton;
@property (nonatomic, strong) UIButton *voiceToggleButton;
@property (nonatomic, strong) UIView *voiceBar;
@property (nonatomic, strong) UIButton *voiceHoldButton;
@property (nonatomic, strong) UIButton *voiceCloseButton;
@property (nonatomic, assign) CGFloat keyboardOverlap;
@property (nonatomic, strong) UILabel *peerStatus;
@property (nonatomic, strong) NSTimer *peerTimer;
@property (nonatomic, assign) NSInteger peerUid;
@property (nonatomic, copy) NSString *convKey;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIButton *stickerButton;
@property (nonatomic, strong) NSArray *messages;
@property (nonatomic, strong) NSDictionary *quoteMessage;
@property (nonatomic, copy) NSString *highlightMessageId;
@property (nonatomic, strong) UIView *noticeBanner;
@property (nonatomic, strong) UILabel *noticeBannerLabel;
@property (nonatomic, strong) UIButton *diceButton;
@property (nonatomic, strong) UIView *quoteBar;
@property (nonatomic, strong) UILabel *quoteBarLabel;
@property (nonatomic, assign) NSTimeInterval lastTypingSent;
@property (nonatomic, strong) NSTimer *typingResetTimer;
- (instancetype)initWithKey:(NSString *)key;
@end

@interface PickFriendsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *groupName;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableSet *selected;
@end

static NSArray *APICatalog(void) {
    return @[
        @{@"path": @"/ack", @"group": @"消息", @"get": @NO, @"fields": @[@"ids"]},
        @{@"path": @"/history", @"group": @"消息", @"get": @NO, @"fields": @[]},
        @{@"path": @"/read", @"group": @"消息", @"get": @NO, @"fields": @[]},
        @{@"path": @"/recall", @"group": @"消息", @"get": @NO, @"fields": @[@"id"]},
        @{@"path": @"/send", @"group": @"消息", @"get": @NO, @"fields": @[@"audio", @"content", @"gid", @"image", @"mentions", @"quote", @"share", @"sid", @"sticker_sid", @"sticker_type", @"sticker_url", @"to", @"type", @"url", @"video"]},
        @{@"path": @"/block", @"group": @"好友", @"get": @NO, @"fields": @[@"uid"]},
        @{@"path": @"/blocks", @"group": @"好友", @"get": @NO, @"fields": @[]},
        @{@"path": @"/friend_accept", @"group": @"好友", @"get": @NO, @"fields": @[@"from"]},
        @{@"path": @"/friend_delete", @"group": @"好友", @"get": @NO, @"fields": @[@"uid"]},
        @{@"path": @"/friend_reject", @"group": @"好友", @"get": @NO, @"fields": @[@"from"]},
        @{@"path": @"/friend_req", @"group": @"好友", @"get": @NO, @"fields": @[@"msg", @"to"]},
        @{@"path": @"/friend_reqs", @"group": @"好友", @"get": @NO, @"fields": @[]},
        @{@"path": @"/friends", @"group": @"好友", @"get": @NO, @"fields": @[]},
        @{@"path": @"/unblock", @"group": @"好友", @"get": @NO, @"fields": @[@"uid"]},
        @{@"path": @"/group_add", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid", @"uid"]},
        @{@"path": @"/group_avatar", @"group": @"群聊", @"get": @NO, @"fields": @[@"avatar", @"gid"]},
        @{@"path": @"/group_create", @"group": @"群聊", @"get": @NO, @"fields": @[@"avatar", @"members", @"name"]},
        @{@"path": @"/group_delete", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid"]},
        @{@"path": @"/group_info", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid"]},
        @{@"path": @"/group_invites", @"group": @"群聊", @"get": @NO, @"fields": @[]},
        @{@"path": @"/group_list", @"group": @"群聊", @"get": @NO, @"fields": @[]},
        @{@"path": @"/group_notice", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid", @"notice"]},
        @{@"path": @"/group_notice_ack", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid"]},
        @{@"path": @"/group_quit", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid"]},
        @{@"path": @"/group_remove", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid", @"uid"]},
        @{@"path": @"/group_transfer", @"group": @"群聊", @"get": @NO, @"fields": @[@"gid", @"uid"]},
        @{@"path": @"/comment_like", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"comment_id", @"moment_id"]},
        @{@"path": @"/danmaku_list", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"mid"]},
        @{@"path": @"/danmaku_send", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"at", @"cid", @"color", @"mid", @"text"]},
        @{@"path": @"/like", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"comment_id", @"content", @"moment_id", @"reply_to", @"sid", @"sticker_sid", @"sticker_url", @"url"]},
        @{@"path": @"/moment_delete", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"id"]},
        @{@"path": @"/moments", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"content", @"image", @"sticker_sid", @"sticker_url", @"vdur", @"video", @"visibility"]},
        @{@"path": @"/vacc", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"avatar", @"bg", @"bio", @"name"]},
        @{@"path": @"/vacc_check", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"except", @"name"]},
        @{@"path": @"/vacc_of", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"id"]},
        @{@"path": @"/vfav", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"mid"]},
        @{@"path": @"/vfav_list", @"group": @"视频与动态", @"get": @NO, @"fields": @[]},
        @{@"path": @"/vfeed", @"group": @"视频与动态", @"get": @NO, @"fields": @[]},
        @{@"path": @"/vfollow", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"to"]},
        @{@"path": @"/videos_of", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"id"]},
        @{@"path": @"/vnotif", @"group": @"视频与动态", @"get": @NO, @"fields": @[@"all", @"id"]},
        @{@"path": @"/sticker_delete", @"group": @"表情", @"get": @NO, @"fields": @[@"id", @"packId", @"sid"]},
        @{@"path": @"/sticker_detail", @"group": @"表情", @"get": @NO, @"fields": @[@"id", @"packId", @"sid"]},
        @{@"path": @"/sticker_download", @"group": @"表情", @"get": @NO, @"fields": @[@"id", @"packId", @"sid"]},
        @{@"path": @"/sticker_list", @"group": @"表情", @"get": @NO, @"fields": @[]},
        @{@"path": @"/sticker_mine", @"group": @"表情", @"get": @NO, @"fields": @[]},
        @{@"path": @"/sticker_pack_list", @"group": @"表情", @"get": @NO, @"fields": @[]},
        @{@"path": @"/sticker_pack_upload", @"group": @"表情", @"get": @NO, @"fields": @[@"desc", @"name", @"stickers", @"urls"]},
        @{@"path": @"/sticker_pending", @"group": @"表情", @"get": @NO, @"fields": @[]},
        @{@"path": @"/sticker_review", @"group": @"表情", @"get": @NO, @"fields": @[@"id", @"msg", @"ok", @"packId", @"sid"]},
        @{@"path": @"/sticker_upload", @"group": @"表情", @"get": @NO, @"fields": @[@"name", @"type", @"url"]},
        @{@"path": @"/backup", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/bin", @"group": @"账号与系统", @"get": @YES, @"fields": @[@"url"]},
        @{@"path": @"/call", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"kind", @"room", @"to"]},
        @{@"path": @"/call_cancel", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"kind", @"reason", @"room", @"to"]},
        @{@"path": @"/call_end", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"room", @"to"]},
        @{@"path": @"/call_pending", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/call_reply", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"action", @"kind", @"room", @"to"]},
        @{@"path": @"/change_password", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"new_password", @"old_password"]},
        @{@"path": @"/health", @"group": @"账号与系统", @"get": @YES, @"fields": @[]},
        @{@"path": @"/login", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"name", @"password"]},
        @{@"path": @"/logout", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/my_ban_status", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/profile", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"avatar", @"id", @"name", @"signature"]},
        @{@"path": @"/qr_new", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/qr_poll", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/register", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"name", @"password"]},
        @{@"path": @"/restore_legacy", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/settings", @"group": @"账号与系统", @"get": @NO, @"fields": @[@"mute", @"pinned"]},
        @{@"path": @"/stream", @"group": @"账号与系统", @"get": @YES, @"fields": @[]},
        @{@"path": @"/unread", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/upload", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/users", @"group": @"账号与系统", @"get": @NO, @"fields": @[]},
        @{@"path": @"/plugin_delete", @"group": @"插件", @"get": @NO, @"fields": @[@"id", @"pid"]},
        @{@"path": @"/plugin_download", @"group": @"插件", @"get": @NO, @"fields": @[@"pid"]},
        @{@"path": @"/plugin_feedback", @"group": @"插件", @"get": @NO, @"fields": @[@"content", @"pid"]},
        @{@"path": @"/plugin_list", @"group": @"插件", @"get": @NO, @"fields": @[]},
        @{@"path": @"/plugin_mine", @"group": @"插件", @"get": @NO, @"fields": @[]},
        @{@"path": @"/plugin_pending", @"group": @"插件", @"get": @NO, @"fields": @[]},
        @{@"path": @"/plugin_review", @"group": @"插件", @"get": @NO, @"fields": @[@"msg", @"ok", @"pid"]},
        @{@"path": @"/plugin_update", @"group": @"插件", @"get": @NO, @"fields": @[@"code", @"desc", @"entry", @"icon", @"id", @"lang", @"name", @"permissions", @"pid", @"settings", @"version"]},
        @{@"path": @"/plugin_upload", @"group": @"插件", @"get": @NO, @"fields": @[@"author", @"code", @"desc", @"entry", @"icon", @"id", @"lang", @"name", @"permissions", @"settings", @"version"]},
        @{@"path": @"/admin_ban", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"on", @"uid"]},
        @{@"path": @"/admin_banned", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/admin_friend_add", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"to"]},
        @{@"path": @"/admin_list", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/admin_takedown", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"id", @"kind", @"reason"]},
        @{@"path": @"/announcement", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/announcement_set", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"force", @"text"]},
        @{@"path": @"/buddy_delete", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/buddy_list", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/buddy_mine", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/buddy_upload", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"tagline", @"tags"]},
        @{@"path": @"/checkin", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/checkin_my", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/checkin_rank", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/contributor_add", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"avatar", @"bio", @"name", @"tag", @"uid"]},
        @{@"path": @"/contributor_delete", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"cid"]},
        @{@"path": @"/contributor_update", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"avatar", @"bio", @"cid", @"name", @"tag", @"uid"]},
        @{@"path": @"/contributors", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/font_delete", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"fid"]},
        @{@"path": @"/font_download", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"fid"]},
        @{@"path": @"/font_list", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/font_mine", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/font_pending", @"group": @"素材与管理", @"get": @NO, @"fields": @[]},
        @{@"path": @"/font_review", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"fid", @"msg", @"ok"]},
        @{@"path": @"/font_upload", @"group": @"素材与管理", @"get": @NO, @"fields": @[@"ext", @"family", @"name", @"size", @"url"]},
    ];
}

#pragma mark - 聊天数据

static NSString *LGMeId(void) {
    return STR([LGSession user][@"id"]);
}

static NSString *LGConvKeyForMessage(NSDictionary *m) {
    NSInteger gid = [m[@"gid"] integerValue];
    if (gid > 0) { return [NSString stringWithFormat:@"g:%ld", (long)gid]; }
    NSInteger from = [m[@"from"] integerValue];
    NSInteger to = [m[@"to"] integerValue];
    NSInteger me = [LGMeId() integerValue];
    NSInteger peer = (from == me) ? to : from;
    return [NSString stringWithFormat:@"u:%ld", (long)peer];
}

static NSString *LGPreviewText(NSDictionary *m) {
    if ([m[@"recalled"] boolValue]) { return @"[消息已撤回]"; }
    NSString *type = STR(m[@"type"]);
    if ([type isEqualToString:@"image"]) { return @"[图片]"; }
    if ([type isEqualToString:@"video"]) { return @"[视频]"; }
    if ([type isEqualToString:@"audio"]) {
        NSDictionary *audio = [m[@"audio"] isKindOfClass:[NSDictionary class]] ? m[@"audio"] : nil;
        double duration = [audio[@"duration"] doubleValue];
        return duration > 0 ? [NSString stringWithFormat:@"🎤 %d″", (int)round(duration)] : @"🎤 语音";
    }
    if ([type isEqualToString:@"sticker"]) { return @"[表情]"; }
    if ([type isEqualToString:@"video_share"]) { return @"[视频分享]"; }
    NSString *content = STR(m[@"content"]);
    return content.length ? content : @"[消息]";
}

static NSString *LGTimeText(NSTimeInterval ts) {
    if (ts <= 0) { return @""; }
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:ts];
    NSCalendar *cal = [NSCalendar currentCalendar];
    NSDateFormatter *fmt = [[NSDateFormatter alloc] init];
    if ([cal isDateInToday:date]) {
        fmt.dateFormat = @"HH:mm";
    } else if ([cal isDateInYesterday:date]) {
        return @"昨天";
    } else {
        fmt.dateFormat = @"MM-dd";
    }
    return [fmt stringFromDate:date];
}

@interface LGChatStore : NSObject
@property (nonatomic, strong) NSMutableDictionary *conversations;
@property (nonatomic, strong) NSMutableDictionary *people;
@property (nonatomic, strong) NSMutableDictionary *groups;
@property (nonatomic, strong) NSArray *requests;
@property (nonatomic, copy) NSString *activeKey;
@property (nonatomic, assign) BOOL polling;
+ (instancetype)shared;
- (void)load;
- (void)save;
- (NSMutableDictionary *)convForKey:(NSString *)key create:(BOOL)create;
- (BOOL)ingest:(NSDictionary *)message;
- (void)markRead:(NSString *)key;
- (NSInteger)totalUnread;
- (NSInteger)unreadFor:(NSString *)key;
- (void)refreshMeta;
- (void)applyMessageEvent:(NSDictionary *)event;
- (NSArray *)sortedConversations;
- (NSString *)nameForConv:(NSDictionary *)conv;
- (NSString *)avatarForConv:(NSDictionary *)conv;
@end

@implementation LGChatStore

+ (instancetype)shared {
    static LGChatStore *store = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ store = [[LGChatStore alloc] init]; [store load]; });
    return store;
}

- (instancetype)init {
    self = [super init];
    if (!self) { return nil; }
    _conversations = [NSMutableDictionary dictionary];
    _people = [NSMutableDictionary dictionary];
    _groups = [NSMutableDictionary dictionary];
    _requests = @[];
    return self;
}

- (void)load {
    NSData *data = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.chat.convs"];
    if (!data) { return; }
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![json isKindOfClass:[NSDictionary class]]) { return; }
    for (NSString *key in json) {
        NSDictionary *raw = json[key];
        if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
        NSMutableDictionary *conv = [raw mutableCopy];
        NSArray *messages = [raw[@"messages"] isKindOfClass:[NSArray class]] ? raw[@"messages"] : @[];
        NSMutableArray *fixed = [NSMutableArray array];
        for (NSDictionary *message in messages) {
            NSMutableDictionary *copy = [message mutableCopy];
            double age = [[NSDate date] timeIntervalSince1970] - [copy[@"ts"] doubleValue];
            if ([copy[@"pending"] boolValue] && age > 90) {
                copy[@"pending"] = @NO;
                if ([copy[@"uploading"] boolValue]) {
                    copy[@"uploading"] = @NO;
                    copy[@"failed"] = @YES;
                    copy[@"metatext"] = @"发送超时";
                }
            }
            [fixed addObject:copy];
        }
        conv[@"messages"] = fixed;
        self.conversations[key] = conv;
    }
}

- (void)resetAll {
    [self.conversations removeAllObjects];
    [self.people removeAllObjects];
    [self.groups removeAllObjects];
    self.requests = @[];
    self.activeKey = nil;
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.chat.convs"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)save {
    NSMutableDictionary *snapshot = [NSMutableDictionary dictionary];
    for (NSString *key in self.conversations) {
        NSDictionary *conv = self.conversations[key];
        snapshot[key] = @{
            @"key": key,
            @"type": STR(conv[@"type"]),
            @"peer": conv[@"peer"] ?: @0,
            @"gid": conv[@"gid"] ?: @0,
            @"unread": conv[@"unread"] ?: @0,
            @"lastTs": conv[@"lastTs"] ?: @0,
            @"lastText": STR(conv[@"lastText"]),
            @"messages": conv[@"messages"] ?: @[]
        };
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:snapshot options:0 error:nil];
    [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"lg.chat.convs"];
}

- (NSMutableDictionary *)convForKey:(NSString *)key create:(BOOL)create {
    NSMutableDictionary *conv = self.conversations[key];
    if (conv || !create) { return conv; }
    NSInteger gid = 0, peer = 0;
    NSString *type = [key hasPrefix:@"g:"] ? @"g" : @"u";
    if ([type isEqualToString:@"g"]) { gid = [[key substringFromIndex:2] integerValue]; }
    else { peer = [[key substringFromIndex:2] integerValue]; }
    conv = [@{
        @"key": key,
        @"type": type,
        @"peer": @(peer),
        @"gid": @(gid),
        @"messages": [NSMutableArray array],
        @"unread": @0,
        @"lastTs": @0,
        @"lastText": @""
    } mutableCopy];
    self.conversations[key] = conv;
    return conv;
}

- (BOOL)ingest:(NSDictionary *)message {
    if (![message isKindOfClass:[NSDictionary class]] || !STR(message[@"id"]).length) { return NO; }
    NSString *key = LGConvKeyForMessage(message);
    NSMutableDictionary *conv = [self convForKey:key create:YES];
    NSString *mid = STR(message[@"id"]);
    NSArray *messages = conv[@"messages"];
    for (NSDictionary *exists in messages) {
        if ([STR(exists[@"id"]) isEqualToString:mid]) { return NO; }
    }
    
    NSString *echoType = STR(message[@"type"]);
    if ([echoType isEqualToString:@"image"] || [echoType isEqualToString:@"video"] ||
        [echoType isEqualToString:@"sticker"]) {
        NSString *echoMedia = [echoType isEqualToString:@"image"] ? LGMediaURLField(message[@"image"])
                            : ([echoType isEqualToString:@"video"] ? LGMediaURLField(message[@"video"])
                            : LGMediaURLField(message[@"sticker_url"]));
        if (echoMedia.length) {
            for (NSDictionary *exists in messages) {
                NSString *existType = STR(exists[@"type"]);
                if (![existType isEqualToString:echoType]) { continue; }
                NSString *existMedia = [existType isEqualToString:@"image"] ? LGMediaURLField(exists[@"image"])
                                     : ([existType isEqualToString:@"video"] ? LGMediaURLField(exists[@"video"])
                                     : LGMediaURLField(exists[@"sticker_url"]));
                if (existMedia.length && [existMedia isEqualToString:echoMedia]) { return NO; }
            }
        }
    }
    
    if ([message[@"from"] integerValue] == [LGMeId() integerValue]) {
        NSMutableArray *list = conv[@"messages"];
        for (NSUInteger i = 0; i < list.count; i++) {
            NSDictionary *exists = list[i];
            if (![exists[@"pending"] boolValue] && ![exists[@"uploading"] boolValue]) { continue; }
            if (![STR(exists[@"type"]) isEqualToString:STR(message[@"type"])]) { continue; }
            if (![STR(exists[@"content"]) isEqualToString:STR(message[@"content"])]) { continue; }
            NSMutableDictionary *merged = [message mutableCopy];
            merged[@"pending"] = @NO;
            merged[@"failed"] = @NO;
            merged[@"uploading"] = @NO;
            list[i] = merged;
            conv[@"lastTs"] = @([message[@"ts"] doubleValue] ?: [[NSDate date] timeIntervalSince1970]);
            conv[@"lastText"] = LGPreviewText(merged);
            [self save];
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
            return YES;
        }
    }
    NSMutableDictionary *copy = [message mutableCopy];
    copy[@"pending"] = @NO;
    [(NSMutableArray *)conv[@"messages"] addObject:copy];
    conv[@"lastTs"] = @([message[@"ts"] doubleValue] ?: [[NSDate date] timeIntervalSince1970]);
    conv[@"lastText"] = LGPreviewText(copy);
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    BOOL isSelfReceipt = [message[@"self"] boolValue];
    if (!mine && !isSelfReceipt && (!self.activeKey || ![self.activeKey isEqualToString:key])) {
        conv[@"unread"] = @([conv[@"unread"] integerValue] + 1);
    }
    [self save];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    return YES;
}

- (void)markRead:(NSString *)key {
    NSMutableDictionary *conv = self.conversations[key];
    if (!conv) { return; }
    if ([conv[@"unread"] integerValue] == 0) { return; }
    conv[@"unread"] = @0;
    [self save];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
}

- (void)applyMessageEvent:(NSDictionary *)event {
    NSString *type = STR(event[@"type"]);
    NSString *mid = STR(event[@"id"]);
    if (!mid.length) { return; }
    BOOL changed = NO;
    for (NSString *key in self.conversations) {
        NSMutableDictionary *conv = self.conversations[key];
        NSMutableArray *list = conv[@"messages"];
        for (NSMutableDictionary *m in list) {
            if (![STR(m[@"id"]) isEqualToString:mid]) { continue; }
            if ([type isEqualToString:@"read"]) {
                if ([event[@"by"] integerValue] != [LGMeId() integerValue]) { m[@"read"] = @YES; }
                if (event[@"count"]) { m[@"read_count"] = event[@"count"]; }
            } else if ([type isEqualToString:@"edit"]) {
                if (event[@"content"]) { m[@"content"] = event[@"content"]; }
                m[@"edited"] = @YES;
            } else if ([type isEqualToString:@"recall"]) {
                m[@"recalled"] = @YES;
            } else if ([type isEqualToString:@"reaction"]) {
                NSMutableArray *rs = [m[@"reactions"] isKindOfClass:[NSArray class]] ? [m[@"reactions"] mutableCopy] : [NSMutableArray array];
                [rs addObject:@{@"from": event[@"from"] ?: @0, @"emoji": event[@"emoji"] ?: @""}];
                m[@"reactions"] = rs;
            }
            changed = YES;
            break;
        }
        if (changed) { break; }
    }
    if (!changed) { return; }
    [self save];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
}

- (NSInteger)totalUnread {
    NSInteger total = 0;
    for (NSString *key in self.conversations) {
        total += [self.conversations[key][@"unread"] integerValue];
    }
    return total;
}

- (NSInteger)unreadFor:(NSString *)key {
    return [self.conversations[key][@"unread"] integerValue];
}

- (NSArray *)sortedConversations {
    NSMutableArray *list = [[self.conversations allValues] mutableCopy];
    [list sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        BOOL pa = [a[@"pinned"] boolValue], pb = [b[@"pinned"] boolValue];
        if (pa != pb) { return pa ? NSOrderedAscending : NSOrderedDescending; }
        double ta = [a[@"lastTs"] doubleValue], tb = [b[@"lastTs"] doubleValue];
        if (ta == tb) { return NSOrderedSame; }
        return ta > tb ? NSOrderedAscending : NSOrderedDescending;
    }];
    return list;
}

- (NSString *)nameForConv:(NSDictionary *)conv {
    NSString *type = STR(conv[@"type"]);
    if ([type isEqualToString:@"g"]) {
        NSDictionary *group = self.groups[STR(conv[@"gid"])];
        NSString *name = STR(group[@"name"]);
        return name.length ? name : [NSString stringWithFormat:@"群聊 %@", STR(conv[@"gid"])];
    }
    NSString *peer = STR(conv[@"peer"]);
    if ([peer isEqualToString:@"0"]) { return @"官方"; }
    NSDictionary *user = self.people[peer];
    NSString *name = STR(user[@"name"]);
    if (name.length) { return name; }
    for (NSDictionary *candidate in self.people.allValues) {
        if ([STR(candidate[@"id"]) isEqualToString:peer]) {
            name = STR(candidate[@"name"]);
            if (name.length) { return name; }
        }
    }
    return [NSString stringWithFormat:@"用户 %@", peer];
}

- (NSString *)avatarForConv:(NSDictionary *)conv {
    NSString *type = STR(conv[@"type"]);
    if ([type isEqualToString:@"g"]) {
        return AbsoluteURL(self.groups[STR(conv[@"gid"])][@"avatar"]);
    }
    NSString *peer = STR(conv[@"peer"]);
    return AbsoluteURL(self.people[peer][@"avatar"]);
}

- (void)refreshMeta {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *friends = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        for (NSDictionary *user in friends) {
            NSString *uid = STR(user[@"id"]);
            if (uid.length) { self_.people[uid] = user; }
        }
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
    [LGAPI get:@"/users" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *users = [json[@"users"] isKindOfClass:[NSArray class]] ? json[@"users"] : @[];
        for (NSDictionary *user in users) {
            NSString *uid = STR(user[@"id"]);
            if (uid.length) { self_.people[uid] = user; }
        }
    }];
    [LGAPI get:@"/group_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *groups = [json[@"groups"] isKindOfClass:[NSArray class]] ? json[@"groups"] : @[];
        for (NSDictionary *group in groups) {
            NSString *gid = STR(group[@"gid"] ?: group[@"id"]);
            if (!gid.length) { continue; }
            self_.groups[gid] = group;
            NSString *key = [NSString stringWithFormat:@"g:%@", gid];
            NSMutableDictionary *conv = [self_ convForKey:key create:YES];
            if (!STR(conv[@"lastText"]).length) { conv[@"lastText"] = @"群聊已创建，还没有消息"; }
        }
        [self_ save];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
    [LGAPI get:@"/friend_reqs" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        self_.requests = [json[@"requests"] isKindOfClass:[NSArray class]] ? json[@"requests"] : @[];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
    }];
}

static NSString *LGCommentAvatarURL(NSString *uid) {
    if (!uid.length) { return @""; }
    NSDictionary *person = [[LGChatStore shared].people objectForKey:uid];
    return AbsoluteURL(STR(person[@"avatar"]));
}

static void LGChatResetAll(void) { [[LGChatStore shared] resetAll]; }

@end

#pragma mark - 消息通道

static NSString *kLGPreviewKey = @"u:0";

static void LGSeedPreviewData(void) {
    LGChatStore *store = [LGChatStore shared];
    store.people[@"0"] = @{@"id": @"0", @"name": @"预览好友", @"online": @YES, @"signature": @"这是游客模式的预览会话"};
    NSMutableDictionary *conv = [store convForKey:kLGPreviewKey create:YES];
    conv[@"type"] = @"u";
    conv[@"peer"] = @0;
    NSMutableArray *messages = conv[@"messages"];
    if (![messages isKindOfClass:[NSMutableArray class]]) {
        messages = [NSMutableArray array];
        conv[@"messages"] = messages;
    }
    if (!messages.count) {
        double base = [[NSDate date] timeIntervalSince1970] - 3600;
        NSArray *samples = @[
            @{@"mine": @NO, @"text": @"嗨，我是预览好友 👋"},
            @{@"mine": @NO, @"text": @"这个会话只在游客模式下出现，用来预览聊天界面。"},
            @{@"mine": @YES, @"text": @"看起来气泡、时间、头像都正常。"},
            @{@"mine": @NO, @"text": @"登录账号后就能发真实消息了。"}
        ];
        for (NSDictionary *sample in samples) {
            [messages addObject:[@{
                @"id": [NSString stringWithFormat:@"preview-%lu", (unsigned long)messages.count],
                @"type": @"text",
                @"content": sample[@"text"],
                @"ts": @(base + messages.count * 120),
                @"mine": sample[@"mine"],
                @"from": sample[@"mine"] ? @"me" : @"0"
            } mutableCopy]];
        }
        conv[@"lastText"] = STR([messages.lastObject objectForKey:@"content"]);
        conv[@"lastTs"] = [messages.lastObject objectForKey:@"ts"];
    }

    NSString *groupKey = @"g:0";
    store.groups[@"0"] = @{@"id": @"0", @"name": @"预览群聊", @"owner": @"0",
                           @"members": @[@{@"id": @"0", @"name": @"预览好友"}, @{@"id": @"me", @"name": @"我"}],
                           @"notice": @"这是游客模式下的预览群聊"};
    NSMutableDictionary *groupConv = [store convForKey:groupKey create:YES];
    groupConv[@"type"] = @"g";
    groupConv[@"gid"] = @0;
    NSMutableArray *gm = groupConv[@"messages"];
    if (![gm isKindOfClass:[NSMutableArray class]]) { gm = [NSMutableArray array]; groupConv[@"messages"] = gm; }
    if (!gm.count) {
        double gbase = [[NSDate date] timeIntervalSince1970] - 1800;
        NSArray *groupSamples = @[
            @{@"from": @"0", @"name": @"预览好友", @"text": @"欢迎来到预览群聊 👋"},
            @{@"from": @"me", @"name": @"我", @"text": @"群聊的 @、接龙、群待办都在这里预览。"},
            @{@"from": @"0", @"name": @"预览好友", @"text": @"这条是假消息，不会发到服务器。"},
            @{@"from": @"0", @"name": @"预览好友", @"text": @"🎲", @"type": @"dice", @"dice": @5}
        ];
        for (NSDictionary *sample in groupSamples) {
            NSMutableDictionary *m = [@{
                @"id": [NSString stringWithFormat:@"preview-group-%lu", (unsigned long)gm.count],
                @"type": sample[@"type"] ?: @"text",
                @"content": sample[@"text"],
                @"ts": @(gbase + gm.count * 90),
                @"from_name": sample[@"name"],
                @"from": [sample[@"from"] isEqualToString:@"me"] ? @"me" : @"0"
            } mutableCopy];
            if (sample[@"dice"]) { m[@"dice"] = sample[@"dice"]; }
            [gm addObject:m];
        }
        groupConv[@"lastText"] = STR([gm.lastObject objectForKey:@"content"]);
        groupConv[@"lastTs"] = [gm.lastObject objectForKey:@"ts"];
    }
    [store save];
}

@interface LGPoller : NSObject
@property (nonatomic, assign) NSInteger cursor;
@property (nonatomic, assign) BOOL running;
+ (instancetype)shared;
- (void)start;
- (void)stop;
@end

@implementation LGPoller

+ (instancetype)shared {
    static LGPoller *poller = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ poller = [[LGPoller alloc] init]; });
    return poller;
}

- (void)start {
    if (self.running) { return; }
    self.running = YES;
    self.cursor = 0;
    [self tick];
}

- (void)stop {
    self.running = NO;
    self.cursor = 0;
}

- (void)tick {
    if (!self.running || ![LGSession token].length) { return; }
    NSString *path = [NSString stringWithFormat:@"/stream?mode=poll&fast=1&cursor=%ld", (long)self.cursor];
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || !self_.running) { return; }
        if (error || ![json isKindOfClass:[NSDictionary class]]) {
            if ([error.localizedDescription rangeOfString:@"401"].location != NSNotFound) { [self_ stop]; return; }
            [self_ performSelector:@selector(tick) withObject:nil afterDelay:2.5];
            return;
        }
        id okValue = json[@"ok"];
        if (okValue && [okValue isKindOfClass:[NSNumber class]] && ![okValue boolValue]) { [self_ stop]; return; }
        NSInteger next = [json[@"cursor"] integerValue];
        if (next > 0) { self_.cursor = next; }
        NSArray *events = [json[@"events"] isKindOfClass:[NSArray class]] ? json[@"events"] : @[];
        NSMutableArray *acks = [NSMutableArray array];
        NSMutableSet *refreshes = [NSMutableSet set];
        for (id raw in events) {
            if (![raw isKindOfClass:[NSDictionary class]]) { continue; }
            NSDictionary *event = raw;
            NSString *type = STR(event[@"type"]);
            if ([type isEqualToString:@"message"]) {
                NSDictionary *message = event[@"message"];
                if ([[LGChatStore shared] ingest:message]) {
                    NSString *mid = STR(message[@"id"]);
                    if (mid.length && ![mid hasPrefix:@"local-"]) { [acks addObject:mid]; }
                }
            } else if ([type isEqualToString:@"refresh"]) {
                NSString *what = STR(event[@"what"]);
                if (what.length) { [refreshes addObject:what]; }
            } else if ([type isEqualToString:@"snapshot"]) {
                [refreshes addObject:@"moments"];
            } else if ([type isEqualToString:@"call"]) {
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGCallSignal" object:event];
            } else if ([type isEqualToString:@"read"] || [type isEqualToString:@"reaction"] ||
                       [type isEqualToString:@"edit"] || [type isEqualToString:@"recall"]) {
                [[LGChatStore shared] applyMessageEvent:event];
            } else if ([type isEqualToString:@"typing"]) {
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatTyping" object:event];
            } else if ([type isEqualToString:@"mention"]) {
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatMention" object:event];
            } else if ([type isEqualToString:@"pat"]) {
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatPat" object:event];
            }
        }
        if (acks.count) {
            [LGAPI post:@"/ack" body:@{@"ids": acks} completion:^(NSDictionary *json, NSError *error) { }];
        }
        for (NSString *what in refreshes) {
            if ([what isEqualToString:@"friends"] || [what isEqualToString:@"friendReqs"] ||
                [what isEqualToString:@"groups"] || [what isEqualToString:@"conversations"]) {
                [[LGChatStore shared] refreshMeta];
            }
        }
        double delay = events.count ? 0.12 : 1.2;
        [self_ performSelector:@selector(tick) withObject:nil afterDelay:delay];
    }];
}

@end

#pragma mark - 聊天列表

@interface LGMentionsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *rows;
@end

@implementation LGMentionsViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"提到我的";
    self.view.backgroundColor = M3Surface();
    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    self.table.dataSource = self; self.table.delegate = self; self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];
    NSMutableArray *rows = [NSMutableArray array];
    LGChatStore *store = [LGChatStore shared];
    for (NSString *key in store.conversations) {
        NSDictionary *conv = store.conversations[key];
        NSString *cname = [store nameForConv:conv];
        for (NSDictionary *m in conv[@"messages"]) {
            NSArray *mns = m[@"mentions"];
            if (![mns isKindOfClass:[NSArray class]]) { continue; }
            BOOL hit = false;
            for (id v in mns) { NSString *sv = STR(v); if ([sv isEqualToString:@"all"] || [sv isEqualToString:@"0"] || [sv isEqualToString:LGMeId()]) { hit = true; } }
            if (!hit) { continue; }
            NSString *text = STR(m[@"content"]);
            if (!text.length) { text = LGPreviewText(m); }
            [rows addObject:@{@"key": key, @"name": cname ?: @"群聊", @"text": text, @"mid": STR(m[@"id"]), @"ts": m[@"ts"] ?: @0}];
        }
    }
    [rows sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) { return [b[@"ts"] compare:a[@"ts"]]; }];
    self.rows = rows;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rows.count; }
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 66; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"mention"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"mention"]; }
    NSDictionary *row = self.rows[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3Primary();
    cell.detailTextLabel.text = STR(row[@"text"]);
    cell.detailTextLabel.numberOfLines = 2;
    cell.detailTextLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = self.rows[indexPath.row];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:STR(row[@"key"])];
    chat.highlightMessageId = STR(row[@"mid"]);
    [self.navigationController pushViewController:chat animated:YES];
}
@end

@interface LGMessageSearchViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *allResults;
@property (nonatomic, strong) NSArray *results;
@end

@implementation LGMessageSearchViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"搜索消息";
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    self.searchField = FIELD(CGRectMake(16, 62, w - 32, 40), @"搜索聊天记录、联系人、群", NO);
    self.searchField.delegate = self;
    self.searchField.returnKeyType = UIReturnKeySearch;
    [self.searchField becomeFirstResponder];
    [self.view addSubview:self.searchField];
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 110, w, self.view.bounds.size.height - 110) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
    [self buildIndex];
}

- (void)buildIndex {
    NSMutableArray *all = [NSMutableArray array];
    LGChatStore *store = [LGChatStore shared];
    for (NSString *key in store.conversations) {
        NSDictionary *conv = store.conversations[key];
        NSString *convName = [store nameForConv:conv];
        for (NSDictionary *m in conv[@"messages"]) {
            NSString *text = STR(m[@"content"]);
            if (!text.length) { text = LGPreviewText(m); }
            if (!text.length) { continue; }
            [all addObject:@{@"convKey": key, @"convName": convName ?: @"聊天", @"text": text,
                             @"mid": STR(m[@"id"]), @"ts": m[@"ts"] ?: @0}];
        }
    }
    self.allResults = all;
    self.results = @[];
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    NSString *next = [textField.text stringByReplacingCharactersInRange:range withString:string];
    NSString *kw = [next stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!kw.length) { self.results = @[]; [self.table reloadData]; return YES; }
    NSMutableArray *matched = [NSMutableArray array];
    for (NSDictionary *row in self.allResults) {
        if ([STR(row[@"text"]) rangeOfString:kw options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [STR(row[@"convName"]) rangeOfString:kw options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [matched addObject:row];
            if (matched.count >= 100) { break; }
        }
    }
    self.results = matched;
    [self.table reloadData];
    return YES;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.results.count; }

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 66; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"search"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"search"]; }
    NSDictionary *row = self.results[indexPath.row];
    cell.textLabel.text = STR(row[@"convName"]);
    cell.textLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3Primary();
    cell.detailTextLabel.text = STR(row[@"text"]);
    cell.detailTextLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3OnSurface();
    cell.detailTextLabel.numberOfLines = 2;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = self.results[indexPath.row];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:STR(row[@"convKey"])];
    chat.highlightMessageId = STR(row[@"mid"]);
    [self.navigationController pushViewController:chat animated:YES];
}

@end

@interface ChatListViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UISegmentedControl *segment;
@property (nonatomic, copy) void (^onUnread)(NSInteger unread);
@property (nonatomic, strong) NSArray *convList;
@property (nonatomic, strong) NSArray *contactList;
@property (nonatomic, strong) NSArray *pendingList;
@property (nonatomic, copy) NSString *keyword;
- (void)reloadAll;
@end

@implementation ChatListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    [self.view addSubview:LBL(CGRectMake(24, 58, 200, 32), @"聊天", 26, UIFontWeightBold, M3OnSurface())];

    UIButton *addFriend = BTN(CGRectMake(w - 96, 58, 38, 34), @"", self, @selector(addFriendTapped));
    [addFriend setImage:[UIImage systemImageNamed:@"person.badge.plus"] forState:UIControlStateNormal];
    addFriend.tintColor = M3Primary();
    [self.view addSubview:addFriend];

    UIButton *newGroup = BTN(CGRectMake(w - 54, 58, 38, 34), @"", self, @selector(newGroupTapped));
    [newGroup setImage:[UIImage systemImageNamed:@"person.3.fill"] forState:UIControlStateNormal];
    newGroup.tintColor = M3Primary();
    [self.view addSubview:newGroup];

    self.searchField = FIELD(CGRectMake(20, 100, w - 40, 42), @"搜索会话或联系人", NO);
    self.searchField.delegate = self;
    self.searchField.returnKeyType = UIReturnKeyDone;
    UIButton *searchAll = [UIButton buttonWithType:UIButtonTypeSystem];
    searchAll.frame = CGRectMake(0, 0, 40, 40);
    [searchAll setImage:[UIImage systemImageNamed:@"magnifyingglass"] forState:UIControlStateNormal];
    searchAll.tintColor = M3Primary();
    [searchAll addTarget:self action:@selector(openMessageSearch) forControlEvents:UIControlEventTouchUpInside];
    self.searchField.rightView = searchAll;
    self.searchField.rightViewMode = UITextFieldViewModeAlways;
    [self.view addSubview:self.searchField];

    self.segment = [[UISegmentedControl alloc] initWithItems:@[@"会话", @"未读", @"联系人"]];
    self.segment.frame = CGRectMake(20, 154, w - 40, 34);
    self.segment.selectedSegmentIndex = 0;
    self.segment.tintColor = M3Primary();
    [self.segment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.segment];

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = 72;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.view addSubview:self.table];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadAll)
                                                 name:@"LGChatDidChange" object:nil];
    [self reloadAll];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 198, w, self.view.bounds.size.height - 198 - 110);
    self.searchField.frame = CGRectMake(20, 100, w - 40, 42);
    self.segment.frame = CGRectMake(20, 154, w - 40, 34);
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadAll];
}

- (void)reloadAll {
    LGChatStore *store = [LGChatStore shared];
    [store refreshMeta];
    self.convList = [store sortedConversations];
    NSMutableArray *contacts = [store.people.allValues mutableCopy];
    [contacts sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [STR(a[@"name"]) localizedCompare:STR(b[@"name"])];
    }];
    self.contactList = contacts;
    self.pendingList = store.requests ?: @[];
    [self.table reloadData];
    if (self.onUnread) { self.onUnread([store totalUnread]); }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)openMessageSearch {
    LGMessageSearchViewController *page = [[LGMessageSearchViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)segmentChanged {
    [self.table reloadData];
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    NSString *next = [textField.text stringByReplacingCharactersInRange:range withString:string];
    self.keyword = [next stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self.table reloadData];
    return YES;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

- (BOOL)textFieldShouldClear:(UITextField *)textField {
    self.keyword = @"";
    [self.table reloadData];
    return YES;
}

- (NSArray *)filteredConversations {
    if (self.segment.selectedSegmentIndex == 1) {
        NSMutableArray *unread = [NSMutableArray array];
        for (NSDictionary *conv in self.convList) { if ([conv[@"unread"] integerValue] > 0) { [unread addObject:conv]; } }
        return unread;
    }
    NSString *keyword = self.keyword.length ? self.keyword : nil;
    if (!keyword) { return self.convList; }
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *conv in self.convList) {
        NSString *name = [[LGChatStore shared] nameForConv:conv];
        NSString *preview = STR(conv[@"lastText"]);
        if ([name rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [preview rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [list addObject:conv];
        }
    }
    return list;
}

- (NSArray *)filteredContacts {
    NSString *keyword = self.keyword.length ? self.keyword : nil;
    if (!keyword) { return self.contactList; }
    NSMutableArray *list = [NSMutableArray array];
    for (NSDictionary *user in self.contactList) {
        NSString *name = STR(user[@"name"]);
        NSString *uid = STR(user[@"id"]);
        if ([name rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [uid rangeOfString:keyword].location != NSNotFound) {
            [list addObject:user];
        }
    }
    return list;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (self.segment.selectedSegmentIndex != 2) { return 1; }
    return self.pendingList.count ? 2 : 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex != 2) { return [self filteredConversations].count; }
    if (self.pendingList.count && section == 0) { return self.pendingList.count; }
    return [self filteredContacts].count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex == 2 && self.pendingList.count && section == 0) { return 34; }
    return 0.1;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if (self.segment.selectedSegmentIndex == 2 && self.pendingList.count && section == 0) {
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 34)];
        [header addSubview:LBL(CGRectMake(24, 6, 200, 22), @"新的朋友", 12, UIFontWeightSemibold, M3Variant())];
        return header;
    }
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"chatrow"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"chatrow"];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        UIView *selected = [[UIView alloc] initWithFrame:CGRectZero];
        selected.backgroundColor = M3High();
        cell.selectedBackgroundView = selected;
    }
    for (UIView *sub in cell.contentView.subviews) { [sub removeFromSuperview]; }

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(20, 12, 44, 44)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 12;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [cell.contentView addSubview:avatar];
    UILabel *initial = LBL(avatar.bounds, @"", 18, UIFontWeightSemibold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:initial];

    CGFloat w = self.view.bounds.size.width;

    if (self.segment.selectedSegmentIndex == 2 && self.pendingList.count && indexPath.section == 0) {
        NSDictionary *request = self.pendingList[indexPath.row];
        NSDictionary *user = [request[@"user"] isKindOfClass:[NSDictionary class]] ? request[@"user"] : @{};
        NSString *name = STR(user[@"name"]);
        initial.text = name.length ? [name substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(user[@"avatar"]);
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        UILabel *nameLabel = LBL(CGRectMake(76, 15, w - 200, 22), name.length ? name : @"新朋友", 15, UIFontWeightSemibold, M3OnSurface());
        [cell.contentView addSubview:nameLabel];
        UILabel *msgLabel = LBL(CGRectMake(76, 37, w - 200, 20), STR(request[@"msg"]).length ? STR(request[@"msg"]) : @"请求添加你为好友", 12, UIFontWeightRegular, M3Variant());
        [cell.contentView addSubview:msgLabel];

        UIButton *accept = FILLED(CGRectMake(w - 108, 19, 44, 32), @"接受", self, @selector(acceptTapped:));
        accept.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        accept.backgroundColor = M3PrimaryContainer();
        [cell.contentView addSubview:accept];
        UIButton *reject = BTN(CGRectMake(w - 58, 19, 44, 32), @"拒绝", self, @selector(rejectTapped:));
        [cell.contentView addSubview:reject];
        accept.tag = indexPath.row;
        reject.tag = indexPath.row;
        return cell;
    }

    BOOL contactsMode = (self.segment.selectedSegmentIndex == 2);
    NSDictionary *item = contactsMode ? [self filteredContacts][indexPath.row] : [self filteredConversations][indexPath.row];
    if (contactsMode) {
        NSString *name = STR(item[@"name"]);
        initial.text = name.length ? [name substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(item[@"avatar"]);
        if (avatarURL.length) {
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { avatar.image = image; initial.text = @""; }
            }];
        }
        if ([item[@"online"] boolValue]) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(36, 8, 10, 10)];
            dot.backgroundColor = [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0];
            dot.layer.cornerRadius = 5;
            [avatar addSubview:dot];
        }
        [cell.contentView addSubview:LBL(CGRectMake(76, 17, w - 100, 22), name, 15, UIFontWeightSemibold, M3OnSurface())];
        [cell.contentView addSubview:LBL(CGRectMake(76, 39, w - 100, 20),
                                         [NSString stringWithFormat:@"UID %@", STR(item[@"id"])], 12, UIFontWeightRegular, M3Variant())];
        return cell;
    }

    LGChatStore *store = [LGChatStore shared];
    NSString *name = [store nameForConv:item];
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *avatarURL = [store avatarForConv:item];
    if (avatarURL.length) {
        [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
            if (image) { avatar.image = image; initial.text = @""; }
        }];
    }
    NSString *type = STR(item[@"type"]);
    if ([type isEqualToString:@"g"]) {
        initial.text = @"群";
        initial.textColor = M3Primary();
    }
    if ([type isEqualToString:@"u"]) {
        NSDictionary *person = store.people[STR(item[@"peer"])];
        if ([person[@"online"] boolValue]) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(36, 8, 10, 10)];
            dot.backgroundColor = [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0];
            dot.layer.cornerRadius = 5;
            [avatar addSubview:dot];
        }
    }
    [cell.contentView addSubview:LBL(CGRectMake(76, 16, w - 190, 22), name, 15, UIFontWeightSemibold, M3OnSurface())];
    NSString *preview = STR(item[@"lastText"]);
    if ([item[@"muted"] boolValue]) { preview = [@"[免打扰] " stringByAppendingString:preview]; }
    [cell.contentView addSubview:LBL(CGRectMake(76, 38, w - 150, 20), preview, 12, UIFontWeightRegular, M3Variant())];
    if ([item[@"pinned"] boolValue]) {
        UILabel *pin = LBL(CGRectMake(w - 112, 18, 18, 18), @"📌", 11, UIFontWeightRegular, M3Variant());
        [cell.contentView addSubview:pin];
    }

    NSString *time = LGTimeText([item[@"lastTs"] doubleValue]);
    UILabel *timeLabel = LBL(CGRectMake(w - 74, 16, 58, 18), time, 11, UIFontWeightRegular, M3Variant());
    timeLabel.textAlignment = NSTextAlignmentRight;
    [cell.contentView addSubview:timeLabel];

    NSInteger unread = [item[@"unread"] integerValue];
    if (unread > 0) {
        UILabel *badge = LBL(CGRectMake(w - 44, 38, 22, 22), unread > 99 ? @"99+" : [NSString stringWithFormat:@"%ld", (long)unread],
                             11, UIFontWeightSemibold, [UIColor whiteColor]);
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.4 alpha:1.0];
        badge.layer.cornerRadius = 11;
        badge.clipsToBounds = YES;
        if (unread > 9) { badge.frame = CGRectMake(w - 52, 38, 30, 22); }
        [cell.contentView addSubview:badge];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.segment.selectedSegmentIndex == 2 && self.pendingList.count && indexPath.section == 0) { return; }
    if (self.segment.selectedSegmentIndex == 2) {
        NSDictionary *user = [self filteredContacts][indexPath.row];
        UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    NSDictionary *conv = [self filteredConversations][indexPath.row];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:STR(conv[@"key"])];
    [self.navigationController pushViewController:chat animated:YES];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.segment.selectedSegmentIndex == 2) { return nil; }
    NSDictionary *conv = [self filteredConversations][indexPath.row];
    NSString *key = STR(conv[@"key"]);
    __weak typeof(self) weakSelf = self;
    UIContextualAction *pin = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal
                                                                      title:[conv[@"pinned"] boolValue] ? @"取消置顶" : @"置顶"
                                                                    handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        NSMutableDictionary *c = [LGChatStore shared].conversations[key];
        c[@"pinned"] = @(![c[@"pinned"] boolValue]);
        [[LGChatStore shared] save];
        [weakSelf reloadAll];
        done(YES);
    }];
    pin.backgroundColor = M3Primary();
    UIContextualAction *mute = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal
                                                                      title:[conv[@"muted"] boolValue] ? @"恢复提醒" : @"免打扰"
                                                                    handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        NSMutableDictionary *c = [LGChatStore shared].conversations[key];
        c[@"muted"] = @(![c[@"muted"] boolValue]);
        [[LGChatStore shared] save];
        [weakSelf reloadAll];
        done(YES);
    }];
    mute.backgroundColor = [UIColor colorWithRed:0.45 green:0.45 blue:0.50 alpha:1.0];
    UIContextualAction *action = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive
                                                                         title:@"删除会话"
                                                                       handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        [[LGChatStore shared].conversations removeObjectForKey:key];
        [[LGChatStore shared] save];
        [self reloadAll];
        done(YES);
    }];
    return [UISwipeActionsConfiguration configurationWithActions:@[action, mute, pin]];
}

- (void)acceptTapped:(UIButton *)sender {
    NSDictionary *request = self.pendingList[sender.tag];
    NSString *from = STR(request[@"from"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_accept" body:@{@"from": @([from integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf reloadAll]; });
    }];
}

- (void)rejectTapped:(UIButton *)sender {
    NSDictionary *request = self.pendingList[sender.tag];
    NSString *from = STR(request[@"from"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_reject" body:@{@"from": @([from integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf reloadAll]; });
    }];
}

- (void)addFriendTapped {
    AddFriendViewController *page = [[AddFriendViewController alloc] init];
    page.onDone = ^{ }; 
    [self.navigationController pushViewController:page animated:YES];
}

- (void)legacy_addFriendTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"添加好友"
                                                                  message:@"输入对方的 UID"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"例如 42"; field.keyboardType = UIKeyboardTypeNumberPad; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"验证消息（可留空）"; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *uid = alert.textFields.firstObject.text;
        NSString *msg = alert.textFields.lastObject.text ?: @"";
        if (!uid.length) { return; }
        [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": msg} completion:^(NSDictionary *json, NSError *error) {
            NSString *text = error ? @"网络错误" : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送");
            UIAlertController *tip = [UIAlertController alertControllerWithTitle:nil message:text preferredStyle:UIAlertControllerStyleAlert];
            [tip addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            [weakSelf presentViewController:tip animated:YES completion:nil];
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)newGroupTapped {
    CreateGroupViewController *page = [[CreateGroupViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^(NSString *gid) {
        [weakSelf reloadAll];
        if (gid.length) {
            ChatViewController *chat = [[ChatViewController alloc] initWithKey:[NSString stringWithFormat:@"g:%@", gid]];
            [weakSelf.navigationController pushViewController:chat animated:YES];
        }
    };
    [self.navigationController pushViewController:page animated:YES];
}

- (void)legacy_newGroupTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新建群聊" message:@"给群取个名字" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"群名称"; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"下一步" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *name = alert.textFields.firstObject.text ?: @"群聊";
        PickFriendsViewController *pick = [[PickFriendsViewController alloc] init];
        pick.groupName = name;
        pick.modalPresentationStyle = UIModalPresentationPageSheet;
        [weakSelf presentViewController:pick animated:YES completion:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

#pragma mark - 选好友建群

@implementation PickFriendsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    self.selected = [NSMutableSet set];
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(24, 22, w - 140, 28), @"选择群成员", 22, UIFontWeightBold, M3OnSurface())];
    UIButton *done = FILLED(CGRectMake(w - 96, 20, 76, 34), @"创建", self, @selector(createTapped));
    done.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:done];
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 62, w, self.view.bounds.size.height - 100) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 60;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [LGChatStore shared].people.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pick"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"pick"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSDictionary *user = [LGChatStore shared].people.allValues[indexPath.row];
    NSString *name = STR(user[@"name"]);
    NSString *uid = STR(user[@"id"]);
    cell.textLabel.text = [NSString stringWithFormat:@"%@  ·  UID %@", name.length ? name : @"未命名", uid];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.imageView.image = nil;
    cell.accessoryType = [self.selected containsObject:uid] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    cell.tintColor = M3Primary();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *user = [LGChatStore shared].people.allValues[indexPath.row];
    NSString *uid = STR(user[@"id"]);
    if ([self.selected containsObject:uid]) { [self.selected removeObject:uid]; }
    else { [self.selected addObject:uid]; }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)createTapped {
    if (!self.selected.count) { return; }
    NSMutableArray *members = [NSMutableArray array];
    for (NSString *uid in self.selected) { [members addObject:@([uid integerValue])]; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_create" body:@{@"name": self.groupName ?: @"群聊", @"members": members}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            [[LGChatStore shared] refreshMeta];
            [self_ dismissViewControllerAnimated:YES completion:^{
                NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
                NSString *gid = STR(group[@"gid"] ?: group[@"id"]);
                if (gid.length) {
                    [[LGChatStore shared] convForKey:[NSString stringWithFormat:@"g:%@", gid] create:YES];
                    [[LGChatStore shared] save];
                    NSNotification *note = [NSNotification notificationWithName:@"LGChatOpenGroup" object:gid];
                    [[NSNotificationCenter defaultCenter] postNotification:note];
                }
            }];
        });
    }];
}

@end

#pragma mark - 聊天页单元

@interface LGPhotoPicker : UIViewController <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) NSArray *assets;
@property (nonatomic, strong) PHCachingImageManager *manager;
@property (nonatomic, copy) void (^onPick)(UIImage *image);
@property (nonatomic, copy) void (^onPickMedia)(NSDictionary *media);
@property (nonatomic, strong) NSString *lastAssetId;
@end

@implementation LGPhotoPicker

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    LGAddHeader(self, self, @"选择照片");
    UILabel *count = LBL(CGRectMake(16, 96, w - 32, 22), @"正在读取相册…", 12, UIFontWeightRegular, M3Variant());
    count.tag = 7200;
    [self.view addSubview:count];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    CGFloat side = (w - 5) / 4.0;
    layout.itemSize = CGSizeMake(side, side);
    layout.minimumInteritemSpacing = 1;
    layout.minimumLineSpacing = 1;
    layout.sectionInset = UIEdgeInsetsZero;
    self.grid = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 124, w, self.view.bounds.size.height - 124)
                                     collectionViewLayout:layout];
    self.grid.backgroundColor = M3Surface();
    self.grid.dataSource = self;
    self.grid.delegate = self;
    [self.grid registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"photo"];
    [self.view addSubview:self.grid];

    self.manager = [[PHCachingImageManager alloc] init];
    self.assets = @[];
    [self loadAssets];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadAssets {
    PHAuthorizationStatus status = [PHPhotoLibrary authorizationStatus];
    if (status == PHAuthorizationStatusAuthorized || status == PHAuthorizationStatusLimited) {
        [self fetchAssets];
        return;
    }
    if (status == PHAuthorizationStatusNotDetermined) {
        __weak typeof(self) weakSelf = self;
        [PHPhotoLibrary requestAuthorization:^(PHAuthorizationStatus newStatus) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!weakSelf) { return; }
                if (newStatus == PHAuthorizationStatusAuthorized || newStatus == PHAuthorizationStatusLimited) {
                    [weakSelf fetchAssets];
                } else {
                    [(UILabel *)[weakSelf.view viewWithTag:7200] setText:@"没有相册权限，请到设置里允许访问"];
                }
            });
        }];
        return;
    }
    [(UILabel *)[self.view viewWithTag:7200] setText:@"没有相册权限，请到设置里允许访问"];
}

- (void)fetchAssets {
    PHFetchOptions *options = [[PHFetchOptions alloc] init];
    options.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]];
    PHFetchResult *result = [PHAsset fetchAssetsWithOptions:options];
    NSMutableArray *list = [NSMutableArray array];
    [result enumerateObjectsUsingBlock:^(PHAsset *asset, NSUInteger idx, BOOL *stop) {
        if (asset.mediaType == PHAssetMediaTypeImage || asset.mediaType == PHAssetMediaTypeVideo) {
            [list addObject:asset];
        }
    }];
    self.assets = list;
    [(UILabel *)[self.view viewWithTag:7200] setText:[NSString stringWithFormat:@"共 %lu 项 · 照片与视频点一下即可发送", (unsigned long)list.count]];
    [self.grid reloadData];
    __weak typeof(self) weakSelf = self;
    CGSize thumb = CGSizeMake((self.view.bounds.size.width / 4.0) * 2, (self.view.bounds.size.width / 4.0) * 2);
    [self.manager startCachingImagesForAssets:list targetSize:thumb contentMode:PHImageContentModeAspectFill options:nil];
    (void)weakSelf;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.assets.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"photo" forIndexPath:indexPath];
    UIImageView *image = [cell.contentView viewWithTag:7300];
    if (!image) {
        image = [[UIImageView alloc] initWithFrame:cell.contentView.bounds];
        image.tag = 7300;
        image.contentMode = UIViewContentModeScaleAspectFill;
        image.clipsToBounds = YES;
        image.backgroundColor = M3High();
        image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [cell.contentView addSubview:image];
    }
    image.image = nil;
    UILabel *badge = [cell.contentView viewWithTag:7400];
    if (!badge) {
        badge = LBL(CGRectZero, @"", 11, UIFontWeightSemibold, [UIColor whiteColor]);
        badge.tag = 7400;
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.62];
        badge.layer.cornerRadius = 9;
        badge.clipsToBounds = YES;
        [cell.contentView addSubview:badge];
    }
    PHAsset *asset = self.assets[indexPath.item];
    BOOL isVideo = (asset.mediaType == PHAssetMediaTypeVideo);
    badge.hidden = !isVideo;
    if (isVideo) {
        NSInteger total = (NSInteger)round(asset.duration);
        badge.text = [NSString stringWithFormat:@"%@ %ld:%02ld", @"▶", (long)(total / 60), (long)(total % 60)];
        badge.frame = CGRectMake(cell.contentView.bounds.size.width - 48, cell.contentView.bounds.size.height - 20, 44, 18);
    }
    CGFloat side = (collectionView.bounds.size.width - 5) / 4.0;
    CGSize target = CGSizeMake(side * 2.5, side * 2.5);
    __weak UIImageView *weakImage = image;
    [self.manager requestImageForAsset:asset targetSize:target contentMode:PHImageContentModeAspectFill
                                options:nil resultHandler:^(UIImage *result, NSDictionary *info) {
        if (result) { weakImage.image = result; }
    }];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    PHAsset *asset = self.assets[indexPath.item];
    if (self.lastAssetId.length && [self.lastAssetId isEqualToString:asset.localIdentifier]) { return; }
    self.lastAssetId = asset.localIdentifier;

    __weak typeof(self) weakSelf = self;
    if (asset.mediaType == PHAssetMediaTypeVideo) {
        PHVideoRequestOptions *options = [[PHVideoRequestOptions alloc] init];
        options.networkAccessAllowed = YES;
        options.version = PHVideoRequestOptionsVersionCurrent;
        __block BOOL videoDelivered = NO;
        [[PHImageManager defaultManager] requestAVAssetForVideo:asset options:options
                                                  resultHandler:^(AVAsset *avAsset, AVAudioMix *audioMix, NSDictionary *info) {
            if (videoDelivered) { return; }
            videoDelivered = YES;
            NSURL *url = [avAsset isKindOfClass:[AVURLAsset class]] ? ((AVURLAsset *)avAsset).URL : nil;
            if (!url) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"这个视频需要先在相册里下载到本机"); }); return; }
            NSData *data = [NSData dataWithContentsOfURL:url];
            if (!data.length) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"读取视频失败"); }); return; }
            NSString *ext = url.pathExtension.length ? url.pathExtension : @"mov";
            NSString *mime = [ext.lowercaseString isEqualToString:@"mp4"] ? @"video/mp4" : @"video/quicktime";
            CGSize posterTarget = CGSizeMake(480, 480);
            PHImageRequestOptions *posterOptions = [[PHImageRequestOptions alloc] init];
            posterOptions.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
            posterOptions.resizeMode = PHImageRequestOptionsResizeModeFast;
            posterOptions.networkAccessAllowed = YES;
            __block BOOL posterDelivered = NO;
            [[PHImageManager defaultManager] requestImageForAsset:asset targetSize:posterTarget
                                                      contentMode:PHImageContentModeAspectFill options:posterOptions
                                                    resultHandler:^(UIImage *result, NSDictionary *info) {
                if ([info[PHImageResultIsDegradedKey] boolValue]) { return; }
                if (posterDelivered) { return; }
                posterDelivered = YES;
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (!self_) { return; }
                    NSMutableDictionary *media = [NSMutableDictionary dictionary];
                    media[@"kind"] = @"video";
                    media[@"data"] = data;
                    media[@"ext"] = ext;
                    media[@"mime"] = mime;
                    media[@"duration"] = @(round(asset.duration));
                    if (result) { media[@"poster"] = result; }
                    if (self_.onPickMedia) { self_.onPickMedia(media); }
                    [self_ dismissViewControllerAnimated:YES completion:nil];
                });
            }];
        }];
        return;
    }
    CGSize target = CGSizeMake(1440, 1440);
    PHImageRequestOptions *imageOptions = [[PHImageRequestOptions alloc] init];
    imageOptions.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
    imageOptions.resizeMode = PHImageRequestOptionsResizeModeExact;
    imageOptions.networkAccessAllowed = YES;
    __block BOOL delivered = NO;
    [[PHImageManager defaultManager] requestImageForAsset:asset targetSize:target
                                              contentMode:PHImageContentModeAspectFit
                                                  options:imageOptions
                                            resultHandler:^(UIImage *result, NSDictionary *info) {
        if (!result) { return; }
        if ([info[PHImageResultIsDegradedKey] boolValue]) { return; }
        if (delivered) { return; }
        delivered = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSMutableDictionary *media = [NSMutableDictionary dictionary];
            media[@"kind"] = @"image";
            media[@"image"] = result;
            if (self_.onPickMedia) { self_.onPickMedia(media); }
            [self_ dismissViewControllerAnimated:YES completion:nil];
        });
    }];
}

@end

@interface LGPhotoBrowser : UIViewController <UIScrollViewDelegate>
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) NSString *url;
@property (nonatomic, strong) NSString *localPath;
@end

@implementation LGPhotoBrowser

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scroll.delegate = self;
    self.scroll.minimumZoomScale = 1.0;
    self.scroll.maximumZoomScale = 4.0;
    self.scroll.showsHorizontalScrollIndicator = NO;
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.backgroundColor = [UIColor blackColor];
    [self.view addSubview:self.scroll];

    self.imageView = [[UIImageView alloc] initWithFrame:self.scroll.bounds];
    self.imageView.contentMode = UIViewContentModeScaleAspectFit;
    self.imageView.userInteractionEnabled = YES;
    [self.scroll addSubview:self.imageView];
    self.scroll.contentSize = self.scroll.bounds.size;

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(12, 50, 40, 40);
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = [UIColor whiteColor];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    UIButton *save = [UIButton buttonWithType:UIButtonTypeSystem];
    save.frame = CGRectMake(self.view.bounds.size.width - 52, 50, 40, 40);
    [save setImage:[UIImage systemImageNamed:@"square.and.arrow.down"] forState:UIControlStateNormal];
    save.tintColor = [UIColor whiteColor];
    [save addTarget:self action:@selector(saveTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:save];

    UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    spinner.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
    spinner.color = [UIColor whiteColor];
    spinner.tag = 7100;
    [spinner startAnimating];
    [self.view addSubview:spinner];

    if (self.localPath.length) {
        UIImage *local = [UIImage imageWithContentsOfFile:self.localPath];
        if (local) { [self presentImage:local]; return; }
    }
    __weak typeof(self) weakSelf = self;
    if (self.url.length) {
        [LGMedia imageFor:self.url completion:^(UIImage *image) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (image) { [weakSelf presentImage:image]; }
                else { LGToast(@"图片加载失败"); }
            });
        }];
    }
}

- (void)presentImage:(UIImage *)image {
    [[self.view viewWithTag:7100] removeFromSuperview];
    self.imageView.image = image;
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = width * image.size.height / MAX(image.size.width, 1);
    self.imageView.frame = CGRectMake(0, 0, width, height);
    if (height < self.view.bounds.size.height) {
        self.imageView.center = CGPointMake(width / 2, self.view.bounds.size.height / 2);
    }
    self.scroll.contentSize = self.imageView.bounds.size;
}

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView { return self.imageView; }

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)saveTapped {
    if (!self.imageView.image) { return; }
    UIImageWriteToSavedPhotosAlbum(self.imageView.image, nil, nil, nil);
    LGToast(@"已保存到相册");
}

@end

@interface ChatCell : UITableViewCell
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *textLabel2;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UIImageView *mediaView;
@property (nonatomic, strong) UILabel *avatarInitial;
@property (nonatomic, strong) UILabel *recallLabel;
@property (nonatomic, strong) UILabel *reactionLabel;
@property (nonatomic, strong) UIView *quoteView;
@property (nonatomic, strong) UILabel *quoteLabel;
@property (nonatomic, copy) NSString *quoteMessageId;
@property (nonatomic, strong) UIView *replyBar;
@property (nonatomic, strong) UIButton *replyField;
@property (nonatomic, copy) void (^onReact)(void);
@property (nonatomic, copy) void (^onImageEmoji)(NSString *emoji);
@property (nonatomic, copy) void (^onImageReply)(void);
@property (nonatomic, copy) void (^onPat)(void);
@property (nonatomic, copy) void (^onQuoteTap)(NSString *messageId);
@property (nonatomic, strong) CAShapeLayer *ringLayer;
@property (nonatomic, strong) CAGradientLayer *audioGradient;
@property (nonatomic, strong) UIView *audioBars;
@property (nonatomic, strong) UILabel *audioTime;
@property (nonatomic, strong) UIImageView *audioIcon;
- (void)configureAudio:(BOOL)isAudio message:(NSDictionary *)message mine:(BOOL)mine;
- (void)showUploadRing:(double)progress;
- (void)hideUploadRing;
@end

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

#pragma mark - 聊天页

@implementation ChatViewController

- (instancetype)initWithKey:(NSString *)key {
    self = [super init];
    if (self) { _convKey = [key copy]; }
    return self;
}

- (NSMutableDictionary *)conv {
    return [[LGChatStore shared] convForKey:self.convKey create:YES];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 100)];
    [self.view addSubview:header];

    self.noticeBanner = [[UIView alloc] initWithFrame:CGRectZero];
    self.noticeBanner.backgroundColor = [UIColor colorWithRed:0.95 green:0.93 blue:0.82 alpha:1.0];
    self.noticeBanner.layer.cornerRadius = 10;
    self.noticeBanner.hidden = YES;
    [self.view addSubview:self.noticeBanner];
    [self.noticeBanner addSubview:LBL(CGRectMake(10, 5, 20, 20), @"📌", 12, UIFontWeightRegular, M3OnSurface())];
    self.noticeBannerLabel = LBL(CGRectMake(32, 5, w - 52, 20), @"", 11, UIFontWeightMedium, M3OnSurface());
    self.noticeBannerLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.noticeBanner addSubview:self.noticeBannerLabel];

    UIButton *back = BTN(CGRectMake(10, 52, 40, 40), @"", self, @selector(backTapped));
    [back setImage:LGIconImage(@"chevron.left", 22) forState:UIControlStateNormal];
    back.tintColor = M3Primary();
    [header addSubview:back];

    NSDictionary *conv = [self conv];
    NSString *title = [[LGChatStore shared] nameForConv:conv];
    UILabel *nameLabel = LBL(CGRectMake(54, 54, w - 130, 24), title, 17, UIFontWeightSemibold, M3OnSurface());
    [header addSubview:nameLabel];
    NSString *subtitle = @"";
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) {
        NSDictionary *group = [LGChatStore shared].groups[STR(conv[@"gid"])];
        subtitle = [NSString stringWithFormat:@"%@ 人群聊", STR(group[@"member_count"] ?: group[@"members"])];
    }
    self.title = title;
    self.peerUid = [conv[@"peer"] integerValue];
    self.peerStatus = LBL(CGRectMake(54, 78, w - 200, 18), subtitle, 11, UIFontWeightRegular, M3Variant());
    [header addSubview:self.peerStatus];

    BOOL isDirect = [STR(conv[@"type"]) isEqualToString:@"u"] && self.peerUid > 0;
    CGFloat moreX = isDirect ? (w - 142) : (w - 54);
    UIButton *more = BTN(CGRectMake(moreX, 52, 42, 40), @"", self, @selector(moreTapped));
    [more setImage:LGIconImage(@"ellipsis", 20) forState:UIControlStateNormal];
    more.tintColor = M3Primary();
    [header addSubview:more];

    if (isDirect) {
        UIButton *video = BTN(CGRectMake(w - 100, 52, 42, 40), @"", self, @selector(videoCallTapped));
        [video setImage:LGIconImage(@"video.fill", 20) forState:UIControlStateNormal];
        video.tintColor = M3Primary();
        [header addSubview:video];

        UIButton *phone = BTN(CGRectMake(w - 58, 52, 42, 40), @"", self, @selector(callTapped));
        [phone setImage:[UIImage systemImageNamed:@"phone.fill"] forState:UIControlStateNormal];
        phone.tintColor = M3Primary();
        [header addSubview:phone];

        [self refreshPeerStatus];
    }

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.table];

    UIView *composer = [[UIView alloc] initWithFrame:CGRectZero];
    composer.tag = 900;
    composer.backgroundColor = M3Container();
    composer.layer.cornerRadius = 24;
    composer.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:composer];

    self.quoteBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.quoteBar.backgroundColor = M3High();
    self.quoteBar.layer.cornerRadius = 12;
    self.quoteBar.hidden = YES;
    [self.view addSubview:self.quoteBar];
    UIView *qAccent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 3, 26)];
    qAccent.backgroundColor = M3Primary();
    qAccent.tag = 8900;
    [self.quoteBar addSubview:qAccent];
    self.quoteBarLabel = LBL(CGRectMake(9, 2, 0, 22), @"", 11, UIFontWeightRegular, M3Variant());
    self.quoteBarLabel.tag = 8901;
    [self.quoteBar addSubview:self.quoteBarLabel];
    UIButton *quoteClose = BTN(CGRectMake(0, 0, 28, 28), @"✕", self, @selector(clearQuoteTapped));
    quoteClose.tag = 8902;
    quoteClose.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [quoteClose setTitleColor:M3Variant() forState:UIControlStateNormal];
    [self.quoteBar addSubview:quoteClose];

    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { [self checkGroupNotice]; }

    self.stickerTray = [[StickerTray alloc] initWithFrame:CGRectZero];
    self.stickerTray.hidden = YES;
    __weak typeof(self) weakSelf = self;
    self.stickerTray.onDice = ^{
        typeof(self) self_ = weakSelf;
        if (self_) { [self_ diceTapped]; }
    };
    self.stickerTray.onPick = ^(NSDictionary *sticker) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSString *emoji = STR(sticker[@"emoji"]);
        if (emoji.length) {
            NSString *current = self_.input.text ?: @"";
            self_.input.text = [current stringByAppendingString:emoji];
            [self_.input becomeFirstResponder];
            return;
        }
        NSString *sid = STR(sticker[@"sid"]);
        if (!sid.length) { sid = STR(sticker[@"id"]); }
        NSMutableDictionary *extra = [NSMutableDictionary dictionary];
        if (sid.length) { extra[@"sticker_sid"] = sid; }
        if (AbsoluteURL(sticker[@"url"]).length) { extra[@"sticker_url"] = AbsoluteURL(sticker[@"url"]); }
        [self_ sendContent:@"" type:@"sticker" extra:extra];
    };
    [self.view addSubview:self.stickerTray];

    self.stickerButton = BTN(CGRectMake(6, 6, 36, 36), @"", self, @selector(stickerTapped));
    [self.stickerButton setImage:LGIconImage(@"face.smiling.fill", 20) forState:UIControlStateNormal];
    self.stickerButton.tintColor = M3Primary();
    [composer addSubview:self.stickerButton];

    self.imageButton = BTN(CGRectMake(46, 6, 36, 36), @"", self, @selector(imageTapped));
    [self.imageButton setImage:LGIconImage(@"photo.fill", 20) forState:UIControlStateNormal];
    self.imageButton.tintColor = M3Primary();
    [composer addSubview:self.imageButton];

    self.voiceToggleButton = BTN(CGRectMake(86, 6, 36, 36), @"", self, @selector(voiceModeTapped));
    [self.voiceToggleButton setImage:LGIconImage(@"mic.fill", 20) forState:UIControlStateNormal];
    self.voiceToggleButton.tintColor = M3Primary();
    [composer addSubview:self.voiceToggleButton];

    self.input = FIELD(CGRectMake(126, 6, w - 126 - 76, 36), @"发消息…", NO);
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeySend;
    self.input.backgroundColor = [UIColor clearColor];
    [self.input addTarget:self action:@selector(inputChanged:) forControlEvents:UIControlEventEditingChanged];
    NSString *draft = STR(conv[@"draft"]);
    if (draft.length) { self.input.text = draft; }
    [composer addSubview:self.input];

    self.sendButton = FILLED(CGRectMake(w - 72, 6, 60, 36), @"发送", self, @selector(sendTapped));
    self.sendButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [composer addSubview:self.sendButton];

    CGFloat cw = w - 24;
    UIView *voiceBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cw, 48)];
    voiceBar.tag = 901;
    voiceBar.hidden = YES;
    [composer addSubview:voiceBar];
    self.voiceBar = voiceBar;

    self.voiceHoldButton = BTN(CGRectMake(6, 6, cw - 54, 36), @"按住 说话 · 上滑取消", self, nil);
    self.voiceHoldButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.voiceHoldButton.backgroundColor = M3High();
    self.voiceHoldButton.layer.cornerRadius = 18;
    self.voiceHoldButton.layer.cornerCurve = kCACornerCurveContinuous;
    [self.voiceHoldButton setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(voiceHold:)];
    hold.minimumPressDuration = 0.08;
    [self.voiceHoldButton addGestureRecognizer:hold];
    [voiceBar addSubview:self.voiceHoldButton];

    self.voiceCloseButton = BTN(CGRectMake(cw - 42, 6, 36, 36), @"", self, @selector(voiceCloseTapped));
    [self.voiceCloseButton setImage:LGIconImage(@"xmark", 18) forState:UIControlStateNormal];
    self.voiceCloseButton.tintColor = M3Variant();
    [voiceBar addSubview:self.voiceCloseButton];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tableTapped:)];
    [self.table addGestureRecognizer:tap];
    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(messageLongPress:)];
    longPress.minimumPressDuration = 0.45;
    [self.table addGestureRecognizer:longPress];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(storeChanged)
                                                 name:@"LGChatDidChange" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(typingEvent:)
                                                 name:@"LGChatTyping" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(mentionEvent:)
                                                 name:@"LGChatMention" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(patEvent:)
                                                 name:@"LGChatPat" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
    [self reloadMessages];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (![[NSUserDefaults standardUserDefaults] boolForKey:@"lg.voiceTutorial"]) {
        [self showVoiceTutorial];
    }
}

- (void)showVoiceTutorial {
    UIView *mask = [[UIView alloc] initWithFrame:self.view.bounds];
    mask.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.45];
    mask.tag = 9300;
    CGFloat w = self.view.bounds.size.width;
    CGFloat cardW = MIN(320, w - 48);
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((w - cardW) / 2, self.view.bounds.size.height / 2 - 140, cardW, 250)];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [mask addSubview:card];

    [card addSubview:LBL(CGRectMake(22, 20, cardW - 44, 26), @"语音消息可以这样发", 17, UIFontWeightBold, M3OnSurface())];
    NSArray *steps = @[@"① 点输入栏右侧的麦克风图标，整条输入栏会切换成语音模式。",
                       @"② 按住中间的「按住说话」按钮开始录音，上方会显示计时。",
                       @"③ 松手自动发送；想取消就手指向上滑，看到红色「松开取消」再松手；右侧叉号退出语音模式。"];
    CGFloat y = 56;
    for (NSString *step in steps) {
        UILabel *label = LBL(CGRectMake(22, y, cardW - 44, 46), step, 13, UIFontWeightRegular, M3Variant());
        label.numberOfLines = 0;
        [card addSubview:label];
        y += 52;
    }
    UIButton *ok = FILLED(CGRectMake(22, 206, cardW - 44, 36), @"知道了", self, @selector(dismissVoiceTutorial));
    [card addSubview:ok];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissVoiceTutorial)];
    [mask addGestureRecognizer:tap];
    [self.view addSubview:mask];
}

- (void)dismissVoiceTutorial {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"lg.voiceTutorial"];
    UIView *mask = [self.view viewWithTag:9300];
    [UIView animateWithDuration:0.2 animations:^{ mask.alpha = 0; } completion:^(BOOL finished) { [mask removeFromSuperview]; }];
}

- (void)startPeerTimer {
    [self.peerTimer invalidate];
    if (self.peerUid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    self.peerTimer = [NSTimer scheduledTimerWithTimeInterval:15.0 repeats:YES block:^(NSTimer *timer) {
        [weakSelf refreshPeerStatus];
    }];
}

- (void)stopPeerTimer {
    [self.peerTimer invalidate];
    self.peerTimer = nil;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self startPeerTimer];
    [LGChatStore shared].activeKey = self.convKey;
    [[LGChatStore shared] markRead:self.convKey];
    [self reportReadReceipts];
    [self reloadMessages];
    [self scrollToBottomAnimated:NO];
    [self scrollToHighlightIfNeeded];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopPeerTimer];
    if (self.input.text.length && ![self.convKey isEqualToString:kLGPreviewKey]) {
        NSMutableDictionary *conv0 = [self conv];
        conv0[@"draft"] = self.input.text;
        [[LGChatStore shared] save];
    } else if (!self.input.text.length) {
        NSMutableDictionary *conv0 = [self conv];
        [conv0 removeObjectForKey:@"draft"];
        [[LGChatStore shared] save];
    }

    if ([[LGChatStore shared].activeKey isEqualToString:self.convKey]) {
        [LGChatStore shared].activeKey = nil;
    }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutChrome];
}

- (void)layoutChrome {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat bottom = self.view.safeAreaInsets.bottom;
    CGFloat overlap = MAX(0, self.keyboardOverlap);
    UIView *composer = [self.view viewWithTag:900];
    CGFloat trayH = self.trayOpen ? 208 : 0;
    CGFloat trayGap = self.trayOpen ? 8 : 0;
    composer.frame = CGRectMake(12, h - 60 - bottom - overlap - trayH - trayGap, w - 24, 48);
    self.stickerTray.frame = CGRectMake(8, CGRectGetMaxY(composer.frame) + 8, w - 16,
                                        trayH + MAX(0, bottom - 8));
    self.stickerButton.frame = CGRectMake(6, 6, 36, 36);
    self.imageButton.frame = CGRectMake(46, 6, 36, 36);
    self.voiceToggleButton.frame = CGRectMake(86, 6, 36, 36);
    self.input.frame = CGRectMake(126, 6, w - 24 - 126 - 72, 36);
    self.sendButton.frame = CGRectMake(w - 24 - 66, 6, 60, 36);
    CGFloat cw = w - 24;
    self.voiceBar.frame = CGRectMake(0, 0, cw, 48);
    self.voiceHoldButton.frame = CGRectMake(6, 6, cw - 54, 36);
    self.voiceCloseButton.frame = CGRectMake(cw - 42, 6, 36, 36);
    CGFloat composerTop = composer.frame.origin.y;
    if (self.quoteMessage) {
        self.quoteBar.hidden = NO;
        self.quoteBar.frame = CGRectMake(12, composerTop - 36, w - 24, 30);
        UIView *qAccent = [self.quoteBar viewWithTag:8900];
        qAccent.frame = CGRectMake(0, 0, 3, 26);
        UIButton *qClose = [self.quoteBar viewWithTag:8902];
        qClose.frame = CGRectMake(w - 24 - 32, 1, 28, 28);
        self.quoteBarLabel.frame = CGRectMake(9, 3, w - 24 - 44, 24);
        composerTop = self.quoteBar.frame.origin.y;
    } else {
        self.quoteBar.hidden = YES;
    }
    CGFloat tableTop = self.noticeBanner.hidden ? 100 : 136;
    self.noticeBanner.frame = CGRectMake(12, 100, w - 24, 30);
    self.noticeBannerLabel.frame = CGRectMake(32, 5, w - 56, 20);
    self.table.frame = CGRectMake(0, tableTop, w, MAX(60, composerTop - tableTop - 8));
}

- (void)keyboardWillChange:(NSNotification *)note {
    if (self.trayOpen) {
        self.trayOpen = NO;
        self.stickerTray.hidden = YES;
    }
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat overlap = MAX(0, self.view.bounds.size.height - CGRectGetMinY(frame));
    self.keyboardOverlap = MAX(0, overlap - self.view.safeAreaInsets.bottom);
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{ [weakSelf layoutChrome]; }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf scrollToBottomAnimated:YES];
    });
}

- (void)keyboardWillHide:(NSNotification *)note {
    self.keyboardOverlap = 0;
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{ [weakSelf layoutChrome]; }];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)jumpToMessageId:(NSString *)mid {
    if (!mid.length) { return; }
    NSInteger row = NSNotFound;
    for (NSUInteger i = 0; i < self.messages.count; i++) {
        if ([STR(self.messages[i][@"id"]) isEqualToString:mid]) { row = i; break; }
    }
    if (row == NSNotFound) { LGToast(@"引用内容已不存在"); return; }
    NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:0];
    [self.table scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UITableViewCell *cell = [self.table cellForRowAtIndexPath:path];
        cell.contentView.backgroundColor = M3PrimaryContainer();
        [UIView animateWithDuration:1.2 animations:^{ cell.contentView.backgroundColor = [UIColor clearColor]; }];
    });
}

- (void)scrollToHighlightIfNeeded {
    if (!self.highlightMessageId.length) { return; }
    NSString *mid = self.highlightMessageId;
    self.highlightMessageId = nil;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self jumpToMessageId:mid];
    });
}

- (void)reloadMessages {
    NSMutableDictionary *conv = [self conv];
    self.messages = conv[@"messages"] ?: @[];
    [self.table reloadData];
}

- (void)tableTapped:(UITapGestureRecognizer *)gesture {
    CGPoint point = [gesture locationInView:self.table];
    NSIndexPath *path = [self.table indexPathForRowAtPoint:point];
    if (!path || path.row >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[path.row];
    NSString *type = STR(message[@"type"]);
    if ([type isEqualToString:@"video"]) {
        NSString *url = AbsoluteURL(LGMediaURLField(message[@"video"]));
        NSString *localMedia = STR(message[@"local_media_path"]);
        UIViewController *player = [[NSClassFromString(@"MomentPlayerViewController") alloc] init];
        player.modalPresentationStyle = UIModalPresentationFullScreen;
        if (localMedia.length && [[NSFileManager defaultManager] fileExistsAtPath:localMedia]) {
            [player setValue:localMedia forKey:@"localPath"];
        } else if (url.length) {
            [player setValue:url forKey:@"videoURLString"];
        } else { return; }
        [self presentViewController:player animated:YES completion:nil];
        return;
    }
    if ([type isEqualToString:@"image"] || [type isEqualToString:@"sticker"]) {
        LGPhotoBrowser *browser = [[LGPhotoBrowser alloc] init];
        browser.modalPresentationStyle = UIModalPresentationFullScreen;
        NSString *local = STR(message[@"upload_path"]);
        if (local.length && [[NSFileManager defaultManager] fileExistsAtPath:local]) {
            browser.localPath = local;
        } else {
            browser.url = AbsoluteURL(STR(message[@"image"]) ?: STR(message[@"sticker_url"]));
        }
        NSString *url = AbsoluteURL(STR(message[@"image"]) ?: STR(message[@"sticker_url"]));
        if (!browser.localPath.length && !url.length) { return; }
        [self presentViewController:browser animated:YES completion:nil];
        return;
    }
    if (![type isEqualToString:@"audio"]) { return; }
    NSDictionary *audio = [message[@"audio"] isKindOfClass:[NSDictionary class]] ? message[@"audio"] : nil;
    NSString *localPath = STR(audio[@"local_path"] ?: message[@"local_path"]);
    if (localPath.length && [[NSFileManager defaultManager] fileExistsAtPath:localPath]) {
        [[LGPlayer shared] playFile:localPath];
        return;
    }
    NSString *url = AbsoluteURL(audio[@"url"] ?: message[@"url"]);
    if (!url.length) { return; }
    [[LGPlayer shared] playURL:url];
}

- (void)storeChanged {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self reloadMessages];
        if ([LGChatStore shared].activeKey.length) { [[LGChatStore shared] markRead:self.convKey]; [self reportReadReceipts]; }
        [self scrollToBottomAnimated:YES];
    });
}

- (void)scrollToBottomAnimated:(BOOL)animated {
    if (!self.messages.count) { return; }
    NSIndexPath *last = [NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0];
    [self.table scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:animated];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self sendTapped];
    return YES;
}

- (void)inputChanged:(UITextField *)field {
    NSString *text = field.text ?: @"";
    if (!text.length) { return; }
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (now - self.lastTypingSent < 2.0) { return; }
    self.lastTypingSent = now;
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    [LGAPI post:@"/typing" body:body completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)typingEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    if (![event isKindOfClass:[NSDictionary class]]) { return; }
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) {
        if ([event[@"gid"] integerValue] != [conv[@"gid"] integerValue]) { return; }
    } else {
        if ([event[@"from"] integerValue] != self.peerUid) { return; }
    }
    NSString *name = STR(event[@"name"]);
    self.peerStatus.text = [NSString stringWithFormat:@"%@ 正在输入…", name.length ? name : @"对方"];
    self.peerStatus.textColor = M3Primary();
    [self.typingResetTimer invalidate];
    __weak typeof(self) weakSelf = self;
    self.typingResetTimer = [NSTimer scheduledTimerWithTimeInterval:3.0 repeats:NO block:^(NSTimer *timer) {
        [weakSelf refreshPeerStatus];
    }];
}

- (void)mentionEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    NSDictionary *conv = [self conv];
    if ([event[@"gid"] integerValue] != [conv[@"gid"] integerValue]) { return; }
    if ([event[@"from"] integerValue] == [LGMeId() integerValue]) { return; }
    NSString *name = STR(event[@"name"]);
    LGToast([NSString stringWithFormat:@"%@ 在群里提到了你", name.length ? name : @"有人"]);
}

- (void)patAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSInteger from = [message[@"from"] integerValue];
    if (from == [LGMeId() integerValue]) { return; }
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    NSDictionary *conv = [self conv];
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = @(from); }
    [LGAPI post:@"/pat" body:body completion:^(NSDictionary *json, NSError *error) { }];
    UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
    LGToast(@"拍了拍");
}

- (void)patEvent:(NSNotification *)note {
    NSDictionary *event = note.object;
    NSString *name = STR(event[@"name"]);
    LGToast([NSString stringWithFormat:@"%@ 拍了拍你", name.length ? name : @"有人"]);
}

- (void)reportReadReceipts {
    NSMutableArray *ids = [NSMutableArray array];
    for (NSDictionary *m in [self.messages reverseObjectEnumerator]) {
        if (ids.count >= 80) { break; }
        if ([m[@"from"] integerValue] == [LGMeId() integerValue]) { continue; }
        if ([m[@"recalled"] boolValue]) { continue; }
        NSString *mid = STR(m[@"id"]);
        if (mid.length && ![mid hasPrefix:@"local-"]) { [ids addObject:mid]; }
    }
    if (!ids.count) { return; }
    [LGAPI post:@"/read" body:@{@"ids": ids} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)diceTapped {
    NSInteger value = arc4random_uniform(6) + 1;
    [self sendContent:@"🎲" type:@"dice" extra:@{@"dice": @(value)}];
}

- (void)messageLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) { return; }
    CGPoint point = [gesture locationInView:self.table];
    NSIndexPath *ip = [self.table indexPathForRowAtPoint:point];
    if (!ip) { return; }
    NSDictionary *message = self.messages[ip.row];
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    NSString *type = STR(message[@"type"]);
    NSMutableArray *actions = [NSMutableArray array];
    double age = [[NSDate date] timeIntervalSince1970] - [message[@"ts"] doubleValue];
    if (![message[@"recalled"] boolValue]) {
        [actions addObject:@"引用"];
        [actions addObject:@"回复表情"];
        if ([type isEqualToString:@"text"] || [type isEqualToString:@"chain"]) { [actions addObject:@"复制"]; }
        if ([type isEqualToString:@"audio"]) { [actions addObject:@"转文字"]; }
        if (mine && [type isEqualToString:@"text"] && !STR(message[@"pending"]).length) {
            if (age <= 86400) { [actions addObject:@"修改"]; }
            if (age <= 120) { [actions addObject:@"撤回"]; }
        } else if (mine && age <= 120) { [actions addObject:@"撤回"]; }
    }
    if (!actions.count) { return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (NSString *title in actions) {
        UIAlertActionStyle style = [title isEqualToString:@"撤回"] ? UIAlertActionStyleDestructive : UIAlertActionStyleDefault;
        [sheet addAction:[UIAlertAction actionWithTitle:title style:style handler:^(UIAlertAction *a) {
            if ([title isEqualToString:@"引用"]) { [weakSelf quoteMessage:message]; }
            else if ([title isEqualToString:@"复制"]) { [UIPasteboard generalPasteboard].string = STR(message[@"content"]); LGToast(@"已复制"); }
            else if ([title isEqualToString:@"修改"]) { [weakSelf editMessage:message]; }
            else if ([title isEqualToString:@"撤回"]) { [weakSelf recallMessage:message]; }
            else if ([title isEqualToString:@"回复表情"]) { [weakSelf reactToMessageAtIndex:ip.row]; }
            else if ([title isEqualToString:@"转文字"]) { [weakSelf transcribeAudioMessage:message]; }
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.table;
    sheet.popoverPresentationController.sourceRect = CGRectMake(point.x, point.y, 1, 1);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)transcribeAudioMessage:(NSDictionary *)message {
    NSString *local = STR(message[@"upload_path"]);
    NSString *remote = AbsoluteURL(STR(message[@"audio"]));
    if (!local.length && !remote.length) { LGToast(@"没有可识别的语音"); return; }
    [SFSpeechRecognizer requestAuthorization:^(SFSpeechRecognizerAuthorizationStatus status) {
        if (status != SFSpeechRecognizerAuthorizationStatusAuthorized) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"请在设置中允许语音识别"); });
            return;
        }
        NSURL *url = local.length ? [NSURL fileURLWithPath:local] : nil;
        void (^run)(NSURL *) = ^(NSURL *fileURL) {
            if (!fileURL) { return; }
            SFSpeechRecognizer *recognizer = [[SFSpeechRecognizer alloc] initWithLocale:[NSLocale localeWithLocaleIdentifier:@"zh-CN"]];
            SFSpeechURLRecognitionRequest *request = [[SFSpeechURLRecognitionRequest alloc] initWithURL:fileURL];
            request.shouldReportPartialResults = NO;
            [recognizer recognitionTaskWithRequest:request resultHandler:^(SFSpeechRecognitionResult *result, NSError *error) {
                NSString *text = result.bestTranscription.formattedString;
                if (!text.length) { return; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"语音转文字" message:text preferredStyle:UIAlertControllerStyleAlert];
                    [alert addAction:[UIAlertAction actionWithTitle:@"复制" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [UIPasteboard generalPasteboard].string = text; }]];
                    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
                    [self presentViewController:alert animated:YES completion:nil];
                });
            }];
        };
        if (url) { run(url); return; }
        NSURLSessionDownloadTask *task = [[NSURLSession sharedSession] downloadTaskWithURL:[NSURL URLWithString:remote] completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
            if (!location) { return; }
            NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:@"lg-asr.m4a"];
            [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
            [[NSFileManager defaultManager] copyItemAtURL:location toURL:[NSURL fileURLWithPath:tmp] error:nil];
            run([NSURL fileURLWithPath:tmp]);
        }];
        [task resume];
    }];
}

- (void)quoteMessage:(NSDictionary *)message {
    NSString *name = STR(message[@"from_name"]);
    if (!name.length) {
        BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
        name = mine ? @"我" : ([[LGChatStore shared] nameForConv:[self conv]] ?: @"对方");
    }
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }
    self.quoteMessage = @{@"id": STR(message[@"id"]), @"name": name, @"text": text};
    self.input.placeholder = [NSString stringWithFormat:@"回复 %@…", name];
    self.quoteBarLabel.text = [NSString stringWithFormat:@"引用 %@：%@", name, text];
    self.quoteBar.hidden = NO;
    [self layoutChrome];
    [self.input becomeFirstResponder];
}

- (void)editMessage:(NSDictionary *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"修改消息" message:@"修改后对方会看到「已修改」标记" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.text = STR(message[@"content"]); }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *content = alert.textFields.firstObject.text ?: @"";
        if (!content.length) { return; }
        NSMutableDictionary *conv = [weakSelf conv];
        NSMutableArray *list = conv[@"messages"];
        NSString *mid = STR(message[@"id"]);
        for (NSUInteger i = 0; i < list.count; i++) {
            if ([STR(list[i][@"id"]) isEqualToString:mid]) {
                list[i][@"content"] = content; list[i][@"edited"] = @YES; break;
            }
        }
        [[LGChatStore shared] save];
        [weakSelf reloadMessages];
        [LGAPI post:@"/msg_edit" body:@{@"id": mid, @"content": content} completion:^(NSDictionary *json, NSError *error) {
            if (error || [json[@"ok"] isEqual:@NO]) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"修改失败，可能已超过可修改时间"); }); }
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)recallMessage:(NSDictionary *)message {
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *list = conv[@"messages"];
    for (NSUInteger i = 0; i < list.count; i++) {
        if ([STR(list[i][@"id"]) isEqualToString:mid]) { list[i][@"recalled"] = @YES; break; }
    }
    [[LGChatStore shared] save];
    [self reloadMessages];
    [LGAPI post:@"/recall" body:@{@"id": mid} completion:^(NSDictionary *json, NSError *error) {
        if (error || [json[@"ok"] isEqual:@NO]) { dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"撤回失败，可能超过 2 分钟"); }); }
    }];
}

- (void)reactToMessageAtIndex:(NSInteger)index emoji:(NSString *)emoji {
    if (index < 0 || index >= (NSInteger)self.messages.count || !emoji.length) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *list = conv[@"messages"];
    for (NSUInteger i = 0; i < list.count; i++) {
        if (![STR(list[i][@"id"]) isEqualToString:mid]) { continue; }
        NSMutableArray *rs = [list[i][@"reactions"] isKindOfClass:[NSArray class]] ? [list[i][@"reactions"] mutableCopy] : [NSMutableArray array];
        [rs addObject:@{@"from": LGMeId(), @"emoji": emoji}];
        list[i][@"reactions"] = rs;
        break;
    }
    [[LGChatStore shared] save];
    [self reloadMessages];
    [LGAPI post:@"/react" body:@{@"id": mid, @"emoji": emoji} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)replyToImageAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"回复图片" message:@"回复会带上这张图片的引用" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"说点什么…"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *text = alert.textFields.firstObject.text ?: @"";
        text = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!text.length) { return; }
        NSString *name = STR(message[@"from_name"]);
        if (!name.length) { name = [[LGChatStore shared] nameForConv:[weakSelf conv]] ?: @"对方"; }
        [weakSelf sendContent:text type:@"text" extra:@{@"quote": @{@"id": mid, @"name": name, @"text": @"[图片]"}}];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)reactToMessageAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.messages.count) { return; }
    NSDictionary *message = self.messages[index];
    NSString *mid = STR(message[@"id"]);
    if (!mid.length) { return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"选择一个表情回应" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray *emojis = @[@"❤️", @"😂", @"👍", @"😮", @"😢", @"🔥"];
    __weak typeof(self) weakSelf = self;
    for (NSString *emoji in emojis) {
        [sheet addAction:[UIAlertAction actionWithTitle:emoji style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            NSMutableDictionary *conv = [weakSelf conv];
            NSMutableArray *list = conv[@"messages"];
            for (NSUInteger i = 0; i < list.count; i++) {
                if (![STR(list[i][@"id"]) isEqualToString:mid]) { continue; }
                NSMutableArray *rs = [list[i][@"reactions"] isKindOfClass:[NSArray class]] ? [list[i][@"reactions"] mutableCopy] : [NSMutableArray array];
                [rs addObject:@{@"from": LGMeId(), @"emoji": emoji}];
                list[i][@"reactions"] = rs; break;
            }
            [[LGChatStore shared] save];
            [weakSelf reloadMessages];
            [LGAPI post:@"/react" body:@{@"id": mid, @"emoji": emoji} completion:^(NSDictionary *json, NSError *error) { }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)sendTapped {
    NSString *text = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) { return; }
    self.input.text = @"";
    self.input.placeholder = @"发消息…";
    NSMutableDictionary *extra = [NSMutableDictionary dictionary];
    if (self.quoteMessage) { extra[@"quote"] = self.quoteMessage; }
    self.quoteMessage = nil;
    self.quoteBar.hidden = YES;
    [self sendContent:text type:@"text" extra:extra];
    [self layoutChrome];
}

- (void)clearQuoteTapped {
    self.quoteMessage = nil;
    self.quoteBar.hidden = YES;
    self.input.placeholder = @"发消息…";
    [self layoutChrome];
}

- (void)moreTapped {
    ChatSettingsViewController *page = [[ChatSettingsViewController alloc] initWithKey:self.convKey];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)checkGroupNotice {
    NSInteger gid = [[self conv][@"gid"] integerValue];
    if (gid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)gid]
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
        if (!group) { return; }
        NSString *notice = STR(group[@"notice"]);
        self_.noticeBanner.hidden = !notice.length;
        self_.noticeBannerLabel.text = notice;
        [self_ layoutChrome];
        if (notice.length) {
            NSInteger ver = [group[@"notice_ver"] integerValue];
            NSDictionary *acks = [group[@"notice_acks"] isKindOfClass:[NSDictionary class]] ? group[@"notice_acks"] : @{};
            if ([acks[LGMeId()] integerValue] < ver) { [self_ ackGroupNotice:gid]; }
        }
    }];
}

- (void)ackGroupNotice:(NSInteger)gid {
    [LGAPI post:@"/group_notice_ack" body:@{@"gid": @(gid)} completion:^(NSDictionary *json, NSError *error) { }];
}

- (void)refreshPeerStatus {
    if (self.peerUid <= 0) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%ld", (long)self.peerUid]
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (!user) { return; }
        BOOL online = [user[@"online"] boolValue];
        self_.peerStatus.text = online ? @"● 在线" : @"○ 离线";
        self_.peerStatus.textColor = online ? [UIColor colorWithRed:0.09 green:0.64 blue:0.32 alpha:1.0] : M3Variant();
    }];
}

- (void)callTapped { [self startCall:@"voice"]; }
- (void)videoCallTapped { [self startCall:@"video"]; }

- (void)startCall:(NSString *)kind {
    if (self.peerUid <= 0) { return; }
    NSString *name = [[LGChatStore shared] nameForConv:[self conv]];
    __weak typeof(self) weakSelf = self;
    void (^open)(void) = ^{
        CallViewController *call = [[CallViewController alloc] initWithPeer:weakSelf.peerUid name:name kind:kind room:@"" incoming:NO];
        call.modalPresentationStyle = UIModalPresentationFullScreen;
        [weakSelf presentViewController:call animated:YES completion:nil];
    };
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL grantedAudio) {
        if (!grantedAudio) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"没有麦克风权限，请到设置里允许"); });
            return;
        }
        if ([kind isEqualToString:@"video"]) {
            [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL grantedVideo) {
                if (!grantedVideo) {
                    dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"没有摄像头权限，请到设置里允许"); });
                    return;
                }
                dispatch_async(dispatch_get_main_queue(), open);
            }];
            return;
        }
        dispatch_async(dispatch_get_main_queue(), open);
    }];
}

- (void)imageTapped {
    if (@available(iOS 14.0, *)) {
        PHPickerConfiguration *config = [[PHPickerConfiguration alloc] init];
        config.selectionLimit = 9;
        if (@available(iOS 14.0, *)) {
            config.filter = [PHPickerFilter anyFilterMatchingSubfilters:@[[PHPickerFilter imagesFilter], [PHPickerFilter videosFilter]]];
        } else {
            config.filter = [PHPickerFilter imagesFilter];
        }
        PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
        return;
    }
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[LGPhotoPicker alloc] init]];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    LGPhotoPicker *picker = (LGPhotoPicker *)nav.topViewController;
    __weak typeof(self) weakSelf = self;
    picker.onPickMedia = ^(NSDictionary *media) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        [self_ sendPickedMedia:media];
    };
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!results.count) { return; }
    __weak typeof(self) weakSelf = self;
    for (PHPickerResult *result in results) {
        NSItemProvider *provider = result.itemProvider;
        if ([provider hasItemConformingToTypeIdentifier:@"public.image"]) {
            [provider loadObjectOfClass:[UIImage class] completionHandler:^(id<NSItemProviderReading> object, NSError *error) {
                if (![object isKindOfClass:[UIImage class]]) { return; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (self_) { [self_ sendPickedMedia:@{@"kind": @"image", @"image": object}]; }
                });
            }];
            continue;
        }
        if ([provider hasItemConformingToTypeIdentifier:@"public.movie"]) {
            [provider loadFileRepresentationForTypeIdentifier:@"public.movie" completionHandler:^(NSURL *url, NSError *error) {
                if (!url || error) { return; }
                NSString *ext = url.pathExtension.lowercaseString;
                if (!ext.length) { ext = @"mp4"; }
                NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:
                                 [NSString stringWithFormat:@"lg-video-%@.%@", [[NSUUID UUID] UUIDString], ext]];
                [[NSFileManager defaultManager] removeItemAtPath:tmp error:nil];
                if (![[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:tmp] error:nil]) { return; }
                NSData *data = [NSData dataWithContentsOfFile:tmp];
                if (!data.length) { return; }
                AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:tmp] options:nil];
                double duration = CMTimeGetSeconds(asset.duration);
                if (isnan(duration) || duration < 0) { duration = 0; }
                AVAssetImageGenerator *generator = [[AVAssetImageGenerator alloc] initWithAsset:asset];
                generator.appliesPreferredTrackTransform = YES;
                generator.maximumSize = CGSizeMake(720, 720);
                CGImageRef cg = [generator copyCGImageAtTime:CMTimeMakeWithSeconds(0.2, 600) actualTime:NULL error:nil];
                UIImage *poster = cg ? [UIImage imageWithCGImage:cg] : nil;
                if (cg) { CGImageRelease(cg); }
                NSString *mime = [ext isEqualToString:@"mov"] ? @"video/quicktime" : @"video/mp4";
                NSDictionary *media = @{@"kind": @"video", @"data": data, @"ext": ext,
                                        @"mime": mime, @"duration": @(duration)};
                if (poster) { media = [media mutableCopy]; ((NSMutableDictionary *)media)[@"poster"] = poster; }
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_ = weakSelf;
                    if (self_) { [self_ sendPickedMedia:media]; }
                });
            }];
            continue;
        }
    }
}

- (void)sendPickedMedia:(NSDictionary *)media {
    NSString *kind = STR(media[@"kind"]);
    UIImage *signPoster = [media[@"poster"] isKindOfClass:[UIImage class]] ? media[@"poster"]
                        : ([media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil);
    NSString *signature = [NSString stringWithFormat:@"%@-%.0f-%.0f-%@", kind, signPoster.size.width,
                           signPoster.size.height, [[NSUUID UUID] UUIDString]];
    if (self.lastMediaSignature.length && [self.lastMediaSignature isEqualToString:signature]) { return; }
    self.lastMediaSignature = signature;
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *local = [NSMutableDictionary dictionary];
    NSString *uuid = [[NSUUID UUID] UUIDString];
    local[@"id"] = [NSString stringWithFormat:@"local-%@", uuid];
    local[@"type"] = [kind isEqualToString:@"video"] ? @"video" : @"image";
    local[@"content"] = @"";
    local[@"from"] = @([LGMeId() integerValue]);
    local[@"to"] = conv[@"peer"] ?: @0;
    local[@"gid"] = conv[@"gid"] ?: @0;
    local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
    local[@"pending"] = @YES;
    local[@"uploading"] = @YES;
    local[@"upload_progress"] = @0;

    UIImage *poster = [media[@"poster"] isKindOfClass:[UIImage class]] ? media[@"poster"] : nil;
    if ([kind isEqualToString:@"video"]) {
        if (!poster) { poster = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil; }
        local[@"vdur"] = media[@"duration"] ?: @0;
        local[@"lastTextHint"] = @YES;
    } else {
        poster = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil;
    }
    NSString *posterPath = nil;
    if (poster) {
        posterPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
                      [NSString stringWithFormat:@"lg-upload-%@.jpg", uuid]];
        [UIImageJPEGRepresentation(poster, 0.85) writeToFile:posterPath atomically:YES];
        if (posterPath.length) { local[@"upload_path"] = posterPath; }
    }
    [(NSMutableArray *)conv[@"messages"] addObject:local];
    conv[@"lastTs"] = local[@"ts"];
    conv[@"lastText"] = [kind isEqualToString:@"video"] ? @"[视频]" : @"[图片]";
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];

    if (LGIsGuest()) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            local[@"uploading"] = @NO;
            local[@"pending"] = @NO;
            local[@"upload_progress"] = @1;
            if (posterPath.length) { local[@"local_media_path"] = posterPath; }
            [[LGChatStore shared] save];
            [self reloadMessages];
        });
        return;
    }

    __weak typeof(self) weakSelf = self;
    if ([kind isEqualToString:@"video"]) {
        NSData *data = [media[@"data"] isKindOfClass:[NSData class]] ? media[@"data"] : nil;
        if (!data.length) {
            local[@"uploading"] = @NO;
            local[@"pending"] = @NO;
            local[@"failed"] = @YES;
            local[@"metatext"] = @"视频读取失败";
            [self reloadMessages];
            return;
        }
        LGUploadHUD *hud = [LGUploadHUD showInView:self.view totalBytes:data.length];
        LGUploadFileProgress(data, [NSString stringWithFormat:@"video.%@", STR(media[@"ext"])],
                             STR(media[@"mime"]) ?: @"video/mp4", ^(double value) {
            local[@"upload_progress"] = @(value);
            [hud updateProgress:value];
            [weakSelf reloadMessages];
        }, ^(NSString *url) {
            local[@"uploading"] = @NO;
            [hud finishSuccess:url.length > 0 message:(url.length ? @"视频已上传，正在发送" : @"视频上传失败，请检查网络")];
            if (!url.length) {
                local[@"pending"] = @NO;
                local[@"failed"] = @YES;
                local[@"metatext"] = @"视频上传失败";
                [[LGChatStore shared] save];
                [weakSelf reloadMessages];
                return;
            }
            local[@"video"] = url;
            local[@"vdur"] = media[@"duration"] ?: @0;
            [weakSelf dispatchLocal:local];
        });
        return;
    }
    UIImage *image = [media[@"image"] isKindOfClass:[UIImage class]] ? media[@"image"] : nil;
    if (!image) { return; }
    LGUploadImageProgress(image, ^(double progress) {
        local[@"upload_progress"] = @(progress);
        [weakSelf reloadMessages];
    }, ^(NSString *url) {
        local[@"uploading"] = @NO;
        if (!url.length) {
            local[@"pending"] = @NO;
            local[@"failed"] = @YES;
            local[@"metatext"] = @"图片上传失败";
            [[LGChatStore shared] save];
            [weakSelf reloadMessages];
            return;
        }
        local[@"image"] = url;
        [weakSelf dispatchLocal:local];
    });
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (videoURL) {
            NSData *data = [NSData dataWithContentsOfURL:videoURL];
            LGToast(@"视频上传中…");
            LGUploadFile(data, @"video.mp4", @"video/mp4", ^(NSString *url) {
                [self_ sendContent:@"" type:@"video" extra:@{@"video": url}];
            });
            return;
        }
        if (!image) { return; }
        NSMutableDictionary *conv = [self_ conv];
        NSMutableDictionary *local = [NSMutableDictionary dictionary];
        NSString *uuid = [[NSUUID UUID] UUIDString];
        local[@"id"] = [NSString stringWithFormat:@"local-%@", uuid];
        local[@"type"] = @"image";
        local[@"content"] = @"";
        local[@"from"] = @([LGMeId() integerValue]);
        local[@"to"] = conv[@"peer"] ?: @0;
        local[@"gid"] = conv[@"gid"] ?: @0;
        local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
        local[@"pending"] = @YES;
        local[@"uploading"] = @YES;
        local[@"upload_progress"] = @0;
        NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
                          [NSString stringWithFormat:@"lg-upload-%@.jpg", uuid]];
        [UIImageJPEGRepresentation(image, 0.85) writeToFile:path atomically:YES];
        local[@"upload_path"] = path;
        [(NSMutableArray *)conv[@"messages"] addObject:local];
        conv[@"lastTs"] = local[@"ts"];
        conv[@"lastText"] = @"[图片]";
        [[LGChatStore shared] save];
        [self_ reloadMessages];
        [self_ scrollToBottomAnimated:YES];

        LGUploadImageProgress(image, ^(double progress) {
            local[@"upload_progress"] = @(progress);
            [self_ reloadMessages];
        }, ^(NSString *url) {
            local[@"uploading"] = @NO;
            if (!url.length) {
                local[@"pending"] = @NO;
                local[@"failed"] = @YES;
                local[@"metatext"] = @"图片上传失败";
                [[LGChatStore shared] save];
                [self_ reloadMessages];
                return;
            }
            local[@"image"] = url;
            [self_ dispatchLocal:local];
        });
    }];
}

- (void)dispatchLocal:(NSMutableDictionary *)local {
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = STR(local[@"type"]);
    body[@"content"] = STR(local[@"content"]);
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    for (NSString *key in @[@"image", @"video", @"audio", @"sid", @"sticker_sid", @"sticker_type", @"sticker_url"]) {
        if (local[key]) { body[key] = local[key]; }
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            local[@"pending"] = @NO;
            if (error || [json[@"ok"] isEqual:@NO]) {
                local[@"failed"] = @YES;
                local[@"metatext"] = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发送失败");
            } else {
                NSString *sid = STR(json[@"id"]);
                if (sid.length) { local[@"id"] = sid; }
            }
            [[LGChatStore shared] save];
            if (self_) { [self_ reloadMessages]; [self_ scrollToBottomAnimated:YES]; }
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)videoTapped {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)voiceModeTapped {
    self.voiceMode = !self.voiceMode;
    [self.view endEditing:YES];
    if (self.voiceMode) {
        self.trayOpen = NO;
        self.stickerTray.hidden = YES;
    }
    [self applyVoiceModeUI];
    UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
}

- (void)applyVoiceModeUI {
    BOOL v = self.voiceMode;
    self.stickerButton.hidden = v;
    self.imageButton.hidden = v;
    self.input.hidden = v;
    self.sendButton.hidden = v;
    self.voiceToggleButton.hidden = v;
    self.voiceBar.hidden = !v;
    self.voiceToggleButton.backgroundColor = v ? M3PrimaryContainer() : [UIColor clearColor];
    self.voiceToggleButton.tintColor = M3Primary();
    [UIView animateWithDuration:0.2 animations:^{ [self layoutChrome]; }];
}

- (void)voiceCloseTapped {
    if (self.recordTimer) {
        [self.recordTimer invalidate];
        self.recordTimer = nil;
    }
    if (self.recordHUD.hidden == NO) {
        [[LGRecorder shared] cancel];
        self.recordHUD.hidden = YES;
    }
    self.voiceCancelPending = NO;
    self.voiceMode = NO;
    [self applyVoiceModeUI];
}

- (void)showRecordHUD {
    if (!self.recordHUD) {
        CGFloat w = self.view.bounds.size.width;
        UIView *hud = [[UIView alloc] initWithFrame:CGRectMake((w - 190) / 2, self.view.bounds.size.height * 0.28, 190, 96)];
        hud.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.72];
        hud.layer.cornerRadius = 18;
        hud.layer.cornerCurve = kCACornerCurveContinuous;
        UIImageView *mic = [[UIImageView alloc] initWithFrame:CGRectMake(85, 12, 20, 20)];
        mic.image = LGIconImage(@"mic.fill", 18);
        mic.tintColor = [UIColor whiteColor];
        [hud addSubview:mic];
        UILabel *time = LBL(CGRectMake(0, 34, 190, 24), @"0.0″", 17, UIFontWeightSemibold, [UIColor whiteColor]);
        time.textAlignment = NSTextAlignmentCenter;
        time.tag = 9201;
        [hud addSubview:time];
        UILabel *tip = LBL(CGRectMake(0, 62, 190, 20), @"松手发送 · 上滑取消", 11, UIFontWeightRegular,
                           [[UIColor whiteColor] colorWithAlphaComponent:0.72]);
        tip.textAlignment = NSTextAlignmentCenter;
        tip.tag = 9202;
        [hud addSubview:tip];
        self.recordHUD = hud;
        self.recordLabel = time;
        [self.view addSubview:hud];
    }
    self.recordHUD.hidden = NO;
    self.recordLabel.text = @"0.0″";
    [(UILabel *)[self.recordHUD viewWithTag:9202] setText:@"松手发送 · 上滑取消"];
}

- (void)voiceHold:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        self.voiceCancelPending = NO;
        if (![[LGRecorder shared] start]) { return; }
        [self showRecordHUD];
        self.recordTimer = [NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
            [self.recordLabel setText:[NSString stringWithFormat:@"%.1f″", [[LGRecorder shared] currentSeconds]]];
        }];
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        CGPoint point = [gesture locationInView:(gesture.view ?: self.voiceHoldButton)];
        BOOL cancelling = point.y < -40;
        if (cancelling != self.voiceCancelPending) {
            self.voiceCancelPending = cancelling;
            [(UILabel *)[self.recordHUD viewWithTag:9202] setText:cancelling ? @"松开取消" : @"松手发送 · 上滑取消"];
            self.recordHUD.backgroundColor = cancelling
                ? [[UIColor colorWithRed:0.72 green:0.16 blue:0.20 alpha:1.0] colorWithAlphaComponent:0.85]
                : [[UIColor blackColor] colorWithAlphaComponent:0.72];
        }
    } else if (gesture.state == UIGestureRecognizerStateEnded ||
               gesture.state == UIGestureRecognizerStateCancelled ||
               gesture.state == UIGestureRecognizerStateFailed) {
        [self.recordTimer invalidate];
        self.recordTimer = nil;
        self.recordHUD.hidden = YES;
        if (self.voiceCancelPending || gesture.state == UIGestureRecognizerStateCancelled) {
            [[LGRecorder shared] cancel];
            self.voiceCancelPending = NO;
            return;
        }
        double duration = 0;
        NSData *data = [[LGRecorder shared] stopWithDuration:&duration];
        if (duration < 1.0) {
            LGToast(@"说话时间太短");
            return;
        }
        if (!data.length) { LGToast(@"录音为空"); return; }
        if (LGIsGuest()) {
            NSString *dir = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
            NSString *name = [NSString stringWithFormat:@"/lg_voice_%@.m4a", [[NSUUID UUID] UUIDString]];
            NSString *path = [dir stringByAppendingString:name];
            [data writeToFile:path atomically:YES];
            NSDictionary *audio = @{@"duration": @(round(duration)), @"local_path": path, @"preview": @YES};
            [self sendContent:@"" type:@"audio" extra:@{@"audio": audio}];
            return;
        }
        __weak typeof(self) weakSelf = self;
        LGToast(@"语音上传中…");
        LGUploadFile(data, @"voice.m4a", @"audio/m4a", ^(NSString *url) {
            typeof(self) self_ = weakSelf;
            if (!self_ || !url.length) { LGToast(@"语音上传失败"); return; }
            NSDictionary *audio = @{@"url": url, @"size": @(data.length), @"duration": @(round(duration)), @"mime": @"audio/m4a"};
            [self_ sendContent:@"" type:@"audio" extra:@{@"audio": audio}];
        });
    }
}

- (void)stickerTapped {
    self.trayOpen = !self.trayOpen;
    self.stickerTray.hidden = !self.trayOpen;
    if (self.trayOpen) {
        [self.view endEditing:YES];
        self.stickerButton.tintColor = M3Primary();
        [self.stickerTray reload];
    }
    [UIView animateWithDuration:0.24 animations:^{ [self layoutChrome]; }];
}

- (void)appendPreviewMessageWithContent:(NSString *)content type:(NSString *)type extra:(NSDictionary *)extra {
    NSMutableDictionary *conv = [self conv];
    NSMutableArray *messages = conv[@"messages"];
    if (![messages isKindOfClass:[NSMutableArray class]]) {
        messages = [NSMutableArray array];
        conv[@"messages"] = messages;
    }
    NSString *text = content.length ? content : (STR(extra[@"sticker_emoji"]).length ? STR(extra[@"sticker_emoji"]) : @"");
    if ([type isEqualToString:@"audio"]) { text = @""; }
    NSString *localType = ([type isEqualToString:@"sticker"] && !STR(extra[@"sticker_url"]).length) ? @"text" : (type.length ? type : @"text");
    NSMutableDictionary *previewMessage = [@{
        @"id": [NSString stringWithFormat:@"preview-%lu", (unsigned long)(messages.count + 100)],
        @"type": localType,
        @"content": text,
        @"ts": @([[NSDate date] timeIntervalSince1970]),
        @"mine": @YES,
        @"from": @"me",
        @"preview": @YES
    } mutableCopy];
    if ([extra isKindOfClass:[NSDictionary class]]) {
        for (NSString *key in extra) {
            if ([key isEqualToString:@"audio"] || [key isEqualToString:@"sticker_url"] || [key isEqualToString:@"sticker_sid"]) {
                previewMessage[key] = extra[key];
            }
        }
    }
    [messages addObject:previewMessage];
    conv[@"lastText"] = LGPreviewText(previewMessage);
    conv[@"lastTs"] = @([[NSDate date] timeIntervalSince1970]);
    conv[@"preview"] = @YES;
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];
}

- (void)sendContent:(NSString *)content type:(NSString *)type extra:(NSDictionary *)extra {
    if (LGIsGuest()) {
        if (![self.convKey isEqualToString:kLGPreviewKey]) {
            LGToast(@"游客模式：登录账号后才能发送消息");
            return;
        }
        [self appendPreviewMessageWithContent:content type:type extra:extra];
        return;
    }
    NSMutableDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = type;
    body[@"content"] = content ?: @"";
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    [body addEntriesFromDictionary:extra];

    NSMutableDictionary *local = [body mutableCopy];
    local[@"id"] = [NSString stringWithFormat:@"local-%@", [[NSUUID UUID] UUIDString]];
    local[@"from"] = @([LGMeId() integerValue]);
    local[@"to"] = conv[@"peer"] ?: @0;
    local[@"gid"] = conv[@"gid"] ?: @0;
    local[@"ts"] = @([[NSDate date] timeIntervalSince1970]);
    local[@"pending"] = @YES;
    [(NSMutableArray *)conv[@"messages"] addObject:local];
    conv[@"lastTs"] = local[@"ts"];
    conv[@"lastText"] = LGPreviewText(local);
    [[LGChatStore shared] save];
    [self reloadMessages];
    [self scrollToBottomAnimated:YES];

    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSMutableDictionary *conv2 = [self_ conv];
            NSString *localId = local[@"id"];
            for (NSMutableDictionary *message in conv2[@"messages"]) {
                if (![STR(message[@"id"]) isEqualToString:localId]) { continue; }
                if (error || [json[@"ok"] isEqual:@NO]) {
                    message[@"pending"] = @NO;
                    message[@"failed"] = @YES;
                    NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                    BOOL timeout = [reason rangeOfString:@"超时"].location != NSNotFound;
                    message[@"metatext"] = timeout ? @"发送超时，点一下重发" : (reason.length ? reason : @"发送失败，点一下重发");
                } else {
                    message[@"pending"] = @NO;
                    NSString *sid = STR(json[@"id"]);
                    if (sid.length) { message[@"id"] = sid; }
                }
                break;
            }
            [[LGChatStore shared] save];
            [self_ reloadMessages];
            [self_ scrollToBottomAnimated:YES];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.messages.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *message = self.messages[indexPath.row];
    return [ChatViewController heightForMessage:message width:tableView.bounds.size.width group:[self isGroup]];
}

+ (CGFloat)heightForMessage:(NSDictionary *)message width:(CGFloat)width group:(BOOL)group {
    NSString *type = STR(message[@"type"]);
    CGFloat top = group ? 30 : 22;
    if ([message[@"recalled"] boolValue]) { return 34; }
    NSArray *reactions = [message[@"reactions"] isKindOfClass:[NSArray class]] ? message[@"reactions"] : @[];
    CGFloat extra = reactions.count ? 22 : 0;
    id quoteValue = message[@"quote"];
    CGFloat quoteH = [quoteValue isKindOfClass:[NSDictionary class]] ? 34 : 0;
    if ([type isEqualToString:@"dice"]) { return 118 + extra + quoteH; }
    if ([type isEqualToString:@"sticker"]) { return 118 + extra + quoteH; }
    if ([type isEqualToString:@"image"] || [type isEqualToString:@"video"]) { return 168 + extra + quoteH + ([type isEqualToString:@"image"] ? 38 : 0); }
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }
    CGFloat maxWidth = width * 0.68;
    CGRect rect = [text boundingRectWithSize:CGSizeMake(maxWidth - 26, CGFLOAT_MAX)
                                     options:NSStringDrawingUsesLineFragmentOrigin
                                  attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]}
                                     context:nil];
    return MAX(46, top + ceil(rect.size.height) + 20 + 14);
}

- (BOOL)isGroup {
    return [STR([self conv][@"type"]) isEqualToString:@"g"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    ChatCell *cell = [tableView dequeueReusableCellWithIdentifier:@"msg"];
    if (!cell) { cell = [[ChatCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"msg"]; }
    NSDictionary *message = self.messages[indexPath.row];
    NSString *type = STR(message[@"type"]);
    BOOL mine = ([message[@"from"] integerValue] == [LGMeId() integerValue]);
    BOOL grouped = [self isGroup];
    CGFloat width = tableView.bounds.size.width;
    NSString *text = STR(message[@"content"]);
    if (!text.length) { text = LGPreviewText(message); }
    cell.bubble.hidden = NO;
    cell.textLabel2.hidden = NO;
    cell.textLabel2.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    cell.textLabel2.textAlignment = NSTextAlignmentLeft;
    cell.reactionLabel.hidden = YES;
    cell.quoteView.hidden = YES;
    cell.replyBar.hidden = YES;
    cell.mediaView.hidden = YES;
    cell.mediaView.image = nil;
    cell.avatarView.hidden = mine;
    cell.nameLabel.hidden = !(grouped && !mine);
    cell.metaLabel.text = LGTimeText([message[@"ts"] doubleValue]);

    cell.recallLabel.hidden = YES;
    if ([message[@"recalled"] boolValue]) {
        cell.bubble.hidden = YES;
        cell.textLabel2.hidden = YES;
        cell.mediaView.hidden = YES;
        cell.nameLabel.hidden = YES;
        cell.avatarView.hidden = YES;
        cell.metaLabel.text = @"";
        cell.recallLabel.hidden = NO;
        cell.recallLabel.text = mine ? @"你撤回了一条消息" : @"对方撤回了一条消息";
        cell.recallLabel.frame = CGRectMake(0, 8, width, 20);
        return cell;
    }

    CGFloat quoteX = grouped && !mine ? 56 : 16;
    if (!mine) {
        cell.avatarView.frame = CGRectMake(16, 24, 32, 32);
        cell.avatarView.hidden = NO;
        NSDictionary *peer = [LGChatStore shared].people[STR(message[@"from"])];
        NSString *peerName = STR(peer[@"name"]);
        cell.avatarInitial.text = peerName.length ? [peerName substringToIndex:1] : @"?";
        NSString *avatarURL = AbsoluteURL(peer[@"avatar"]);
        cell.avatarView.image = nil;
        if (avatarURL.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:avatarURL completion:^(UIImage *image) {
                if (image) { weakCell.avatarView.image = image; weakCell.avatarInitial.text = @""; }
            }];
        }
        cell.nameLabel.frame = CGRectMake(quoteX, 8, width - 80, 16);
        cell.nameLabel.text = peerName.length ? peerName : @"";
    }

    CGFloat bubbleWidth = 0, bubbleHeight = 0;
    BOOL audioBubble = [type isEqualToString:@"audio"];
    if (audioBubble) {
        bubbleWidth = 118; bubbleHeight = 42;
    } else if ([type isEqualToString:@"dice"]) {
        bubbleWidth = 90; bubbleHeight = 90;
    } else if ([type isEqualToString:@"sticker"]) {
        bubbleWidth = 96; bubbleHeight = 96;
    } else if ([type isEqualToString:@"image"] || [type isEqualToString:@"video"]) {
        bubbleWidth = 150; bubbleHeight = 128;
    } else {
        CGFloat maxWidth = width * 0.68;
        CGRect rect = [text boundingRectWithSize:CGSizeMake(maxWidth - 26, CGFLOAT_MAX)
                                         options:NSStringDrawingUsesLineFragmentOrigin
                                      attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]}
                                         context:nil];
        bubbleWidth = MIN(maxWidth, MAX(44, ceil(rect.size.width) + 26));
        bubbleHeight = ceil(rect.size.height) + 20;
    }

    CGFloat top = cell.nameLabel.hidden ? 22 : 26;
    CGFloat x = mine ? (width - 16 - bubbleWidth) : (grouped ? 56 : 56);
    id quoteValue = message[@"quote"];
    NSDictionary *quote = [quoteValue isKindOfClass:[NSDictionary class]] ? quoteValue : nil;
    CGFloat quoteH = quote ? 34 : 0;
    CGFloat bubbleY = top + quoteH;
    cell.bubble.frame = CGRectMake(x, bubbleY, bubbleWidth, bubbleHeight);
    if (quote) {
        CGFloat qw = MIN(width - x - 16, MAX(150, bubbleWidth + 40));
        cell.quoteView.hidden = NO;
        cell.quoteView.frame = CGRectMake(x, top, qw, 28);
        UIView *accent = [cell.quoteView viewWithTag:8800];
        accent.frame = CGRectMake(0, 0, 3, 28);
        UILabel *ql = [cell.quoteView viewWithTag:8801];
        NSString *qname = STR(quote[@"name"]);
        NSString *qtext = STR(quote[@"text"]);
        if (!qtext.length) { qtext = @"[消息]"; }
        ql.text = qname.length ? [NSString stringWithFormat:@"%@：%@", qname, qtext] : qtext;
        ql.frame = CGRectMake(10, 2, qw - 16, 24);
        cell.quoteMessageId = STR(quote[@"id"]);
        __weak typeof(self) weakSelfQ = self;
        cell.onQuoteTap = ^(NSString *qid) { [weakSelfQ jumpToMessageId:qid]; };
    } else {
        cell.onQuoteTap = nil;
        cell.quoteMessageId = nil;
    }
    cell.bubble.backgroundColor = mine ? M3PrimaryContainer() : M3High();
    [cell configureAudio:audioBubble message:message mine:mine];

    if ([type isEqualToString:@"dice"]) {
        cell.textLabel2.hidden = NO;
        cell.textLabel2.text = [NSString stringWithFormat:@"%@", @[@"⚀", @"⚁", @"⚂", @"⚃", @"⚄", @"⚅"][MAX(0, MIN(5, [message[@"dice"] integerValue] - 1))]];
        cell.textLabel2.font = [UIFont systemFontOfSize:54 weight:UIFontWeightRegular];
        cell.textLabel2.textAlignment = NSTextAlignmentCenter;
        cell.textLabel2.frame = CGRectMake(0, 4, bubbleWidth, bubbleHeight - 8);
    } else if ([type isEqualToString:@"sticker"] || [type isEqualToString:@"image"] || [type isEqualToString:@"video"]) {
        cell.textLabel2.hidden = YES;
        cell.mediaView.hidden = NO;
        cell.mediaView.frame = CGRectMake(2, 2, bubbleWidth - 4, bubbleHeight - 4);
        UILabel *play = [cell.contentView viewWithTag:7600];
        if ([type isEqualToString:@"video"]) {
            if (!play) {
                play = LBL(CGRectMake(0, 0, 34, 34), @"▶", 15, UIFontWeightSemibold, [UIColor whiteColor]);
                play.tag = 7600;
                play.textAlignment = NSTextAlignmentCenter;
                play.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.55];
                play.layer.cornerRadius = 17;
                play.clipsToBounds = YES;
            }
            [cell.contentView addSubview:play];
            play.frame = CGRectMake(CGRectGetMidX(cell.bubble.frame) - 17, CGRectGetMidY(cell.bubble.frame) - 17, 34, 34);
            play.hidden = NO;
            [cell.contentView bringSubviewToFront:play];
        } else if (play) {
            play.hidden = YES;
        }
        NSString *raw = [type isEqualToString:@"sticker"] ? STR(message[@"sticker_url"]) : STR(message[@"image"]);
        if ([type isEqualToString:@"video"]) {
            id videoValue = message[@"video"];
            NSString *poster = LGMediaURLField(message[@"poster"]);
            if (!poster.length && [videoValue isKindOfClass:[NSDictionary class]]) {
                poster = LGMediaURLField(videoValue[@"thumb"] ?: videoValue[@"poster"] ?: videoValue[@"cover"]);
            }
            raw = poster;
        }
        if (!raw.length && [type isEqualToString:@"sticker"]) {
            raw = LGStickerURLForSid(STR(message[@"sticker_sid"] ?: message[@"sid"]));
        }
        [cell hideUploadRing];
        NSString *localPath = STR(message[@"upload_path"]);
        if (localPath.length) {
            UIImage *local = [UIImage imageWithContentsOfFile:localPath];
            if (local) { cell.mediaView.image = local; }
        }
        NSString *url = AbsoluteURL(raw);
        if (url.length) {
            __weak ChatCell *weakCell = cell;
            [LGMedia imageFor:url completion:^(UIImage *image) {
                if (image) { weakCell.mediaView.image = image; }
            }];
        }
        if ([message[@"uploading"] boolValue]) {
            [cell showUploadRing:[message[@"upload_progress"] doubleValue]];
        }
    } else {
        [cell hideUploadRing];
        cell.textLabel2.hidden = NO;
        cell.textLabel2.text = text;
        cell.textLabel2.frame = CGRectMake(13, 10, bubbleWidth - 26, bubbleHeight - 20);
    }

    NSString *meta = LGTimeText([message[@"ts"] doubleValue]);
    if ([STR(message[@"pinned_local"]) isEqualToString:@"1"]) { meta = @"刚刚"; }
    if ([message[@"pending"] boolValue]) {
        double age = [[NSDate date] timeIntervalSince1970] - [message[@"ts"] doubleValue];
        meta = age > 8 ? @"已发送 · 等待服务器确认" : @"发送中…";
    }
    if ([message[@"failed"] boolValue]) { meta = STR(message[@"metatext"]).length ? STR(message[@"metatext"]) : @"发送失败"; }
    if ([message[@"edited"] boolValue]) { meta = [meta stringByAppendingString:@" · 已修改"]; }
    if (mine) {
        if ([message[@"read"] boolValue]) { meta = [meta stringByAppendingString:@" · 已读"]; }
        else if ([message[@"read_count"] integerValue] > 0) {
            meta = [meta stringByAppendingString:[NSString stringWithFormat:@" · %ld人已读", (long)[message[@"read_count"] integerValue]]];
        }
    }
    CGFloat metaWidth = 190;
    cell.metaLabel.text = meta;
    cell.metaLabel.textAlignment = mine ? NSTextAlignmentRight : NSTextAlignmentLeft;
    cell.metaLabel.frame = CGRectMake(mine ? (width - 16 - metaWidth) : x, bubbleY + bubbleHeight + 3, metaWidth, 12);
    __weak typeof(self) weakSelfPat = self;
    cell.onPat = ^{ [weakSelfPat patAtIndex:indexPath.row]; };
    BOOL imageMsg = [type isEqualToString:@"image"];
    if (imageMsg) {
        cell.replyBar.hidden = NO;
        cell.replyBar.frame = CGRectMake(x, bubbleY + bubbleHeight + 17, MIN(260, width - x - 16), 32);
        __weak typeof(self) weakSelf = self;
        cell.onImageEmoji = ^(NSString *emoji) { [weakSelf reactToMessageAtIndex:indexPath.row emoji:emoji]; };
        cell.onImageReply = ^{ [weakSelf replyToImageAtIndex:indexPath.row]; };
    } else {
        cell.onImageEmoji = nil;
        cell.onImageReply = nil;
    }
    NSArray *reactions = [message[@"reactions"] isKindOfClass:[NSArray class]] ? message[@"reactions"] : @[];
    cell.reactionLabel.hidden = (!reactions.count || imageMsg);
    if (reactions.count) {
        NSMutableDictionary *counts = [NSMutableDictionary dictionary];
        for (NSDictionary *r in reactions) { NSString *e = STR(r[@"emoji"]); if (e.length) { counts[e] = @([counts[e] integerValue] + 1); } }
        NSMutableArray *parts = [NSMutableArray array];
        for (NSString *e in counts) { [parts addObject:[NSString stringWithFormat:@"%@ %@", e, counts[e]]]; }
        cell.reactionLabel.text = [parts componentsJoinedByString:@"  "];
        cell.reactionLabel.frame = CGRectMake(mine ? (width - 16 - 160) : x, bubbleY + bubbleHeight + 17, 160, 16);
        cell.reactionLabel.textAlignment = mine ? NSTextAlignmentRight : NSTextAlignmentLeft;
        cell.reactionLabel.tag = indexPath.row;
        __weak typeof(self) weakSelf = self;
        cell.onReact = ^{ [weakSelf reactToMessageAtIndex:indexPath.row]; };
    } else {
        cell.onReact = nil;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *message = self.messages[indexPath.row];
    if ([message[@"failed"] boolValue]) { [self resendMessage:message]; return; }
    if ([STR(message[@"type"]) isEqualToString:@"image"] || [STR(message[@"type"]) isEqualToString:@"sticker"]) {
        NSString *url = AbsoluteURL([STR(message[@"type"]) isEqualToString:@"image"] ? STR(message[@"image"]) : STR(message[@"sticker_url"]));
        if (!url.length) { return; }
        UIViewController *viewer = [[UIViewController alloc] init];
        viewer.view.backgroundColor = [UIColor blackColor];
        UIImageView *image = [[UIImageView alloc] initWithFrame:viewer.view.bounds];
        image.contentMode = UIViewContentModeScaleAspectFit;
        image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [viewer.view addSubview:image];
        [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissViewer)];
        [viewer.view addGestureRecognizer:tap];
        viewer.modalPresentationStyle = UIModalPresentationFullScreen;
        [self presentViewController:viewer animated:YES completion:nil];
    }
}

- (void)resendMessage:(NSDictionary *)rawMessage {
    NSMutableDictionary *message = [rawMessage mutableCopy];
    message[@"failed"] = @NO;
    message[@"pending"] = @YES;
    message[@"metatext"] = @"发送中…";
    NSMutableDictionary *conv0 = [self conv];
    NSMutableArray *list0 = conv0[@"messages"];
    for (NSUInteger i = 0; i < list0.count; i++) {
        if ([STR(list0[i][@"id"]) isEqualToString:STR(message[@"id"])]) { list0[i] = message; break; }
    }
    [self reloadMessages];
    NSDictionary *conv = [self conv];
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"type"] = STR(message[@"type"]);
    body[@"content"] = STR(message[@"content"]);
    if ([STR(conv[@"type"]) isEqualToString:@"g"]) { body[@"gid"] = conv[@"gid"] ?: @0; }
    else { body[@"to"] = conv[@"peer"] ?: @0; }
    for (NSString *key in @[@"image", @"video", @"audio", @"sid", @"sticker_sid", @"sticker_type", @"sticker_url"]) {
        if (message[key]) { body[key] = message[key]; }
    }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            message[@"pending"] = @NO;
            if (error || [json[@"ok"] isEqual:@NO]) {
                message[@"failed"] = @YES;
                NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                message[@"metatext"] = [reason rangeOfString:@"超时"].location != NSNotFound ? @"发送超时，点一下重发" : @"发送失败，点一下重发";
            } else {
                NSString *sid = STR(json[@"id"]);
                if (sid.length) { message[@"id"] = sid; }
                message[@"metatext"] = LGTimeText([message[@"ts"] doubleValue]);
            }
            [[LGChatStore shared] save];
            [self_ reloadMessages];
            [self_ scrollToBottomAnimated:YES];
        });
    }];
}

- (void)dismissViewer {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

static void LGToast(NSString *text) {
    if (!text.length) { return; }
    UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
    UILabel *label = LBL(CGRectMake(24, window.bounds.size.height - 160, window.bounds.size.width - 48, 40), text, 13, UIFontWeightMedium, [UIColor whiteColor]);
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 2;
    label.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.95];
    label.layer.cornerRadius = 14;
    label.layer.cornerCurve = kCACornerCurveContinuous;
    label.clipsToBounds = YES;
    label.alpha = 0;
    [window addSubview:label];
    [UIView animateWithDuration:0.2 animations:^{ label.alpha = 1; } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.25 delay:2.0 options:UIViewAnimationOptionCurveEaseIn animations:^{ label.alpha = 0; }
                         completion:^(BOOL finished) { [label removeFromSuperview]; }];
    }];
}

#pragma mark - 接口中心

@implementation APICenterViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 90, 34), @"接口中心", 24, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:LBL(CGRectMake(16, 88, w - 32, 20),
                             [NSString stringWithFormat:@"后端 0.php 全部 %lu 个接口，点进去填参数即可真实调用", (unsigned long)APICatalog().count],
                             11, UIFontWeightRegular, M3Variant())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 112, w, self.view.bounds.size.height - 112) style:UITableViewStylePlain];
    table.backgroundColor = [UIColor clearColor];
    table.separatorStyle = UITableViewCellSeparatorStyleNone;
    table.dataSource = self;
    table.delegate = self;
    table.rowHeight = 56;
    table.tag = 800;
    [self.view addSubview:table];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (NSArray *)groups {
    NSMutableArray *groups = [NSMutableArray array];
    for (NSString *name in @[@"消息", @"好友", @"群聊", @"视频与动态", @"表情", @"账号与系统", @"插件", @"素材与管理"]) {
        NSMutableArray *rows = [NSMutableArray array];
        for (NSDictionary *entry in APICatalog()) {
            if ([STR(entry[@"group"]) isEqualToString:name]) { [rows addObject:entry]; }
        }
        if (rows.count) { [groups addObject:@{@"name": name, @"rows": rows}]; }
    }
    return groups;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return [self groups].count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [[self groups][section][@"rows"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    NSDictionary *group = [self groups][section];
    return [NSString stringWithFormat:@"%@（%lu）", STR(group[@"name"]), (unsigned long)[group[@"rows"] count]];
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    UITableViewHeaderFooterView *header = (UITableViewHeaderFooterView *)view;
    header.textLabel.textColor = M3Primary();
    header.textLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"api"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"api"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *entry = [self groups][indexPath.section][@"rows"][indexPath.row];
    cell.textLabel.text = STR(entry[@"path"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSArray *fields = entry[@"fields"];
    cell.detailTextLabel.text = fields.count ? [NSString stringWithFormat:@"参数：%@", [fields componentsJoinedByString:@", "]] : @"无参数";
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *entry = [self groups][indexPath.section][@"rows"][indexPath.row];
    APIRequestViewController *page = [[APIRequestViewController alloc] initWithEntry:entry];
    [self.navigationController pushViewController:page animated:YES];
}

@end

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

#pragma mark - 加好友页

@implementation FriendRequestViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 200, 34), @"添加好友", 24, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped))];

    [self.view addSubview:LBL(CGRectMake(16, 116, w - 32, 16), @"对方 UID", 11, UIFontWeightSemibold, M3Primary())];
    self.uidField = FIELD(CGRectMake(16, 136, w - 32, 46), @"例如 42", NO);
    self.uidField.keyboardType = UIKeyboardTypeNumberPad;
    [self.view addSubview:self.uidField];

    [self.view addSubview:LBL(CGRectMake(16, 194, w - 32, 16), @"验证消息", 11, UIFontWeightSemibold, M3Primary())];
    self.msgField = FIELD(CGRectMake(16, 214, w - 32, 46), @"我是…", NO);
    [self.view addSubview:self.msgField];

    self.sendButton = FILLED(CGRectMake(16, 282, w - 32, 46), @"发送好友请求", self, @selector(sendTapped));
    [self.view addSubview:self.sendButton];
    self.keeper = [LGKeyboardKeeper keep:self.sendButton gap:12];
    self.hint = LBL(CGRectMake(16, 344, w - 32, 40), @"", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.hint];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)sendTapped {
    NSString *uid = [self.uidField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (uid.length < 1) { self.hint.text = @"请填写对方 UID"; return; }
    if ([uid isEqualToString:LGMeId()]) { self.hint.text = @"不能添加自己"; return; }
    self.hint.text = @"正在发送…";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": self.msgField.text ?: @""}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.hint.text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发送失败");
            return;
        }
        self_.hint.text = @"请求已发送，等待对方同意";
        [[LGChatStore shared] refreshMeta];
    }];
}

@end

@implementation AddFriendViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 220, 34), @"好友", 24, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    [self.view addSubview:FILLED(CGRectMake(16, 104, w - 32, 46), @"添加好友", self, @selector(addFriendTapped))];

    [self.view addSubview:LBL(CGRectMake(16, 168, w - 32, 18), @"好友房", 13, UIFontWeightSemibold, M3Variant())];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 194, w, self.view.bounds.size.height - 194) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 56;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
    self.candidates = @[];
    [self loadCandidates];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 194, w, self.view.bounds.size.height - 194);
}

- (void)addFriendTapped {
    FriendRequestViewController *page = [[FriendRequestViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)loadCandidates {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSArray *users = [json[@"friends"] isKindOfClass:[NSArray class]] ? json[@"friends"] : @[];
        NSMutableArray *list = [NSMutableArray array];
        for (NSDictionary *user in users) {
            if (![user isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *uid = STR(user[@"id"]);
            if (!uid.length) { continue; }
            [list addObject:user];
        }
        self_.candidates = list;
        [self_.table reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.candidates.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cand"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"cand"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *user = self.candidates[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *user = self.candidates[indexPath.row];
    self.uidField.text = STR(user[@"id"]);
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)sendTapped {
    NSString *uid = self.uidField.text;
    if (!uid.length) { LGToast(@"先填对方 UID"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": self.msgField.text ?: @""}
      completion:^(NSDictionary *json, NSError *error) {
        NSString *text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送");
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(text);
            if (!error && [json[@"ok"] isEqual:@YES]) {
                [weakSelf.navigationController popViewControllerAnimated:YES];
                if (weakSelf.onDone) { weakSelf.onDone(); }
            }
        });
    }];
}

@end

#pragma mark - 建群页

@implementation CreateGroupViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 120, 34), @"新建群聊", 24, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    [self.view addSubview:LBL(CGRectMake(16, 100, w - 32, 16), @"群名称", 11, UIFontWeightSemibold, M3Primary())];
    self.nameField = FIELD(CGRectMake(16, 118, w - 32, 44), @"给群取个名字", NO);
    [self.view addSubview:self.nameField];

    [self.view addSubview:LBL(CGRectMake(16, 172, w - 32, 16), @"选择成员", 11, UIFontWeightSemibold, M3Primary())];
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 196, w, self.view.bounds.size.height - 268) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 56;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];

    self.createButton = FILLED(CGRectMake(16, self.view.bounds.size.height - 64, w - 32, 48), @"创建群聊", self, @selector(createTapped));
    [self.view addSubview:self.createButton];
    self.keeper = [LGKeyboardKeeper keep:self.createButton gap:10];
    self.selected = [NSMutableSet set];
    self.friends = [LGChatStore shared].people.allValues ?: @[];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    self.table.frame = CGRectMake(0, 196, w, self.view.bounds.size.height - 268);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.friends.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"member"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"member"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.tintColor = M3Primary();
    }
    NSDictionary *user = self.friends[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    cell.accessoryType = [self.selected containsObject:STR(user[@"id"])] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = STR(self.friends[indexPath.row][@"id"]);
    if ([self.selected containsObject:uid]) { [self.selected removeObject:uid]; }
    else { [self.selected addObject:uid]; }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)createTapped {
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!name.length) { LGToast(@"先填群名称"); return; }
    NSMutableArray *members = [NSMutableArray array];
    for (NSString *uid in self.selected) { [members addObject:@([uid integerValue])]; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_create" body:@{@"name": name, @"members": members} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(error ? error.localizedDescription : STR(json[@"error"]));
                return;
            }
            NSDictionary *group = [json[@"group"] isKindOfClass:[NSDictionary class]] ? json[@"group"] : nil;
            NSString *gid = STR(group[@"gid"] ?: group[@"id"]);
            if (!gid.length) { gid = STR(json[@"gid"] ?: json[@"id"]); }
            [[LGChatStore shared] refreshMeta];
            if (self_.onDone) { self_.onDone(gid); }
            [self_.navigationController popViewControllerAnimated:YES];
            if (gid.length) {
                ChatViewController *chat = [[ChatViewController alloc] initWithKey:[NSString stringWithFormat:@"g:%@", gid]];
                [self_.navigationController pushViewController:chat animated:YES];
            }
        });
    }];
}

@end

#pragma mark - 好友页

@implementation FriendsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 54, 120, 34), @"好友", 24, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(w - 60, 50, 46, 34), @"返回", self, @selector(backTapped));
    [self.view addSubview:back];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 100, w, self.view.bounds.size.height - 100) style:UITableViewStylePlain];
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 64;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.view addSubview:self.table];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reload)
                                                 name:@"LGChatDidChange" object:nil];
    [self reload];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)reload {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/friends" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!error && [json[@"friends"] isKindOfClass:[NSArray class]]) {
            self_.friends = json[@"friends"];
        }
        [self_.table reloadData];
    }];
}

- (void)backTapped {
    [self.navigationController popViewControllerAnimated:YES];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"新的朋友" : @"我的好友";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    LGChatStore *store = [LGChatStore shared];
    return section == 0 ? store.requests.count : (self.friends ? self.friends.count : store.people.count);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"friend"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"friend"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    LGChatStore *store = [LGChatStore shared];
    if (indexPath.section == 0) {
        NSDictionary *request = store.requests[indexPath.row];
        NSDictionary *user = [request[@"user"] isKindOfClass:[NSDictionary class]] ? request[@"user"] : @{};
        cell.textLabel.text = STR(user[@"name"]).length ? STR(user[@"name"]) : @"新朋友";
        cell.detailTextLabel.text = STR(request[@"msg"]);
        NSString *from = STR(request[@"from"]);
        UIButton *accept = FILLED(CGRectMake(0, 0, 44, 30), @"接受", self, @selector(acceptTapped:));
        accept.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        accept.tag = [from integerValue];
        accept.frame = CGRectMake(tableView.bounds.size.width - 104, 16, 44, 30);
        [cell.contentView addSubview:accept];
        UIButton *reject = BTN(CGRectMake(tableView.bounds.size.width - 56, 16, 44, 30), @"拒绝", self, @selector(rejectTapped:));
        reject.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        reject.tag = [from integerValue];
        [cell.contentView addSubview:reject];
        return cell;
    }
    NSArray *people = self.friends.count ? self.friends : store.people.allValues;
    NSDictionary *user = people[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    for (UIView *v in cell.contentView.subviews) {
        if ([v.accessibilityIdentifier isEqualToString:@"friendMore"]) { [v removeFromSuperview]; }
    }
    UIButton *more = BTN(CGRectMake(tableView.bounds.size.width - 52, 14, 40, 34), @"⋯", self, @selector(friendMoreTapped:));
    more.accessibilityIdentifier = @"friendMore";
    more.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightSemibold];
    more.tag = [STR(user[@"id"]) integerValue];
    [cell.contentView addSubview:more];
    return cell;
}

- (void)friendMoreTapped:(UIButton *)sender {
    NSInteger uid = sender.tag;
    if (!uid) { return; }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"拉入黑名单" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [LGAPI post:@"/block" body:@{@"uid": @(uid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                LGToast(error ? error.localizedDescription : @"已拉入黑名单");
                [weakSelf reload];
            });
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"删除好友" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [LGAPI post:@"/friend_delete" body:@{@"uid": @(uid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[LGChatStore shared] refreshMeta];
                [weakSelf reload];
            });
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)acceptTapped:(UIButton *)sender {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_accept" body:@{@"from": @(sender.tag)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            [weakSelf reload];
        });
    }];
}

- (void)rejectTapped:(UIButton *)sender {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_reject" body:@{@"from": @(sender.tag)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            [weakSelf reload];
        });
    }];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) { return nil; }
    NSArray *people = self.friends.count ? self.friends : [LGChatStore shared].people.allValues;
    NSString *uid = STR(people[indexPath.row][@"id"]);
    UIContextualAction *action = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"删除好友"
        handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) {
        [LGAPI post:@"/friend_delete" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[LGChatStore shared] refreshMeta];
                [self reload];
            });
        }];
        done(YES);
    }];
    return [UISwipeActionsConfiguration configurationWithActions:@[action]];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) { return; }
    NSArray *people = self.friends.count ? self.friends : [LGChatStore shared].people.allValues;
    NSDictionary *user = people[indexPath.row];
    UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 用户资料页

@implementation UserProfileViewController

- (instancetype)initWithUser:(NSDictionary *)user {
    self = [super init];
    if (self) { _user = [user copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    UIButton *back = BTN(CGRectMake(8, 50, 44, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [self.view addSubview:back];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake((w - 96) / 2, 96, 96, 96)];
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 24;
    avatar.layer.cornerCurve = kCACornerCurveContinuous;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.tag = 870;
    [self.view addSubview:avatar];

    UILabel *initial = LBL(avatar.bounds, @"", 30, UIFontWeightBold, M3Primary());
    initial.textAlignment = NSTextAlignmentCenter;
    initial.tag = 871;
    [avatar addSubview:initial];

    self.nameLabel = LBL(CGRectMake(24, 204, w - 48, 30), @"", 22, UIFontWeightBold, M3OnSurface());
    self.nameLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.nameLabel];

    self.signLabel = LBL(CGRectMake(24, 236, w - 48, 40), @"", 13, UIFontWeightRegular, M3Variant());
    self.signLabel.textAlignment = NSTextAlignmentCenter;
    self.signLabel.numberOfLines = 2;
    [self.view addSubview:self.signLabel];

    self.idLabel = LBL(CGRectMake(24, 280, w - 48, 18), @"", 12, UIFontWeightRegular, M3Variant());
    self.idLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.idLabel];

    [self.view addSubview:FILLED(CGRectMake(24, 320, w - 48, 48), @"发消息", self, @selector(messageTapped))];
    [self.view addSubview:BTN(CGRectMake(24, 380, (w - 60) / 2, 44), @"添加好友", self, @selector(addTapped))];
    [self.view addSubview:BTN(CGRectMake(36 + (w - 60) / 2, 380, (w - 60) / 2, 44), @"拉黑", self, @selector(blockTapped))];
    [self.view addSubview:BTN(CGRectMake(24, 436, w - 48, 44), @"删除好友", self, @selector(deleteTapped))];

    [self applyUser:self.user];
    [self reloadProfile];
}

- (void)applyUser:(NSDictionary *)user {
    NSString *name = STR(user[@"name"]);
    NSString *uid = STR(user[@"id"]);
    self.nameLabel.text = name.length ? name : @"未命名";
    self.signLabel.text = STR(user[@"signature"]);
    self.idLabel.text = [NSString stringWithFormat:@"UID %@", uid];
    UIImageView *avatar = (UIImageView *)[self.view viewWithTag:870];
    UILabel *initial = (UILabel *)[self.view viewWithTag:871];
    initial.text = name.length ? [name substringToIndex:1] : @"?";
    NSString *url = AbsoluteURL(user[@"avatar"]);
    if (url.length) {
        [LGMedia imageFor:url completion:^(UIImage *image) {
            if (image) { avatar.image = image; initial.text = @""; }
        }];
    }
}

- (void)reloadProfile {
    NSString *uid = STR(self.user[@"id"]);
    if (!uid.length) { return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        if (row) { self_.user = row; [self_ applyUser:row]; }
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)messageTapped {
    NSString *key = [NSString stringWithFormat:@"u:%@", STR(self.user[@"id"])];
    ChatViewController *chat = [[ChatViewController alloc] initWithKey:key];
    [self.navigationController pushViewController:chat animated:YES];
}

- (void)addTapped {
    NSString *uid = STR(self.user[@"id"]);
    [LGAPI post:@"/friend_req" body:@{@"to": @([uid integerValue]), @"msg": @"你好"} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"请求已发送"));
        });
    }];
}

- (void)blockTapped {
    NSString *uid = STR(self.user[@"id"]);
    [LGAPI post:@"/block" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已加入黑名单"); });
    }];
}

- (void)deleteTapped {
    NSString *uid = STR(self.user[@"id"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/friend_delete" body:@{@"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[LGChatStore shared] refreshMeta];
            LGToast(@"已删除好友");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

static void LGAddHeader(id target, UIViewController *vc, NSString *title) {
    CGFloat w = vc.view.bounds.size.width;
    CGFloat size = LGIsM3() ? 22 : 24;
    [vc.view addSubview:LBL(CGRectMake(56, LGIsM3() ? 52 : 54, w - 76, 34), LGT(title), size, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(8, 48, 40, 34), @"‹", target, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [vc.view addSubview:back];
}

static UITableView *LGAddTable(UIViewController *vc, id source, CGRect frame) {
    UITableView *table = [[UITableView alloc] initWithFrame:frame style:UITableViewStylePlain];
    table.backgroundColor = [UIColor clearColor];
    table.separatorStyle = UITableViewCellSeparatorStyleNone;
    if (LGIsM3()) {
        table.backgroundColor = M3Surface();
        table.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
        table.separatorColor = M3High();
        table.separatorInset = UIEdgeInsetsMake(0, 18, 0, 18);
    }
    table.rowHeight = 64;
    table.dataSource = source;
    table.delegate = source;
    [vc.view addSubview:table];
    return table;
}

@interface LGUploadHUD ()
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *percentLabel;
@property (nonatomic, strong) UILabel *detailLabel;
@property (nonatomic, strong) UIView *track;
@property (nonatomic, strong) UIView *fill;
@property (nonatomic, assign) NSUInteger totalBytes;
@property (nonatomic, assign) CFAbsoluteTime startTime;
@property (nonatomic, assign) double lastProgress;
@property (nonatomic, assign) BOOL finished;
@end

@implementation LGUploadHUD

+ (instancetype)showInView:(UIView *)view totalBytes:(NSUInteger)total {
    if (!view) { return nil; }
    LGUploadHUD *hud = [[LGUploadHUD alloc] initWithFrame:view.bounds];
    hud.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    hud.totalBytes = total;
    hud.startTime = CFAbsoluteTimeGetCurrent();
    [view addSubview:hud];
    return hud;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.18];
        CGFloat w = MIN(300, frame.size.width - 44);
        self.card = [[UIView alloc] initWithFrame:CGRectMake((frame.size.width - w) / 2, frame.size.height / 2 - 82, w, 164)];
        self.card.backgroundColor = M3Container();
        self.card.layer.cornerRadius = 20;
        self.card.layer.cornerCurve = kCACornerCurveContinuous;
        self.card.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
        [self addSubview:self.card];
        self.titleLabel = LBL(CGRectMake(18, 16, w - 36, 24), @"上传视频", 15, UIFontWeightSemibold, M3OnSurface());
        [self.card addSubview:self.titleLabel];
        self.percentLabel = LBL(CGRectMake(18, 42, w - 36, 34), @"0%", 26, UIFontWeightBold, M3Primary());
        [self.card addSubview:self.percentLabel];
        self.track = [[UIView alloc] initWithFrame:CGRectMake(18, 88, w - 36, 6)];
        self.track.backgroundColor = M3High();
        self.track.layer.cornerRadius = 3;
        self.track.clipsToBounds = YES;
        [self.card addSubview:self.track];
        self.fill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, 6)];
        self.fill.backgroundColor = M3Primary();
        self.fill.layer.cornerRadius = 3;
        [self.track addSubview:self.fill];
        self.detailLabel = LBL(CGRectMake(18, 104, w - 36, 34), @"0 MB / 0 MB", 11, UIFontWeightRegular, M3Variant());
        self.detailLabel.numberOfLines = 2;
        [self.card addSubview:self.detailLabel];
    }
    return self;
}

- (void)updateProgress:(double)progress {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.finished) { return; }
        double p = MAX(0, MIN(1, progress));
        self.lastProgress = p;
        CGFloat w = self.track.bounds.size.width;
        self.fill.frame = CGRectMake(0, 0, w * p, 6);
        self.percentLabel.text = [NSString stringWithFormat:@"%.0f%%", p * 100];
        unsigned long long sent = (unsigned long long)(self.totalBytes * p);
        double elapsed = CFAbsoluteTimeGetCurrent() - self.startTime;
        double speed = (elapsed > 0.35) ? (sent / elapsed) : 0;
        NSString *eta = @"计算中";
        if (speed > 1 && p < 0.99) {
            double remain = (self.totalBytes - sent) / speed;
            if (remain < 1) { eta = @"即将完成"; }
            else if (remain < 60) { eta = [NSString stringWithFormat:@"约 %.0f 秒", remain]; }
            else { eta = [NSString stringWithFormat:@"约 %.0f 分", remain / 60]; }
        } else if (p >= 0.99) {
            eta = @"正在处理";
        }
        NSString *size = [NSString stringWithFormat:@"%.1f MB / %.1f MB", sent / 1048576.0, self.totalBytes / 1048576.0];
        self.detailLabel.text = [NSString stringWithFormat:@"%@ · 剩余 %@", size, eta];
    });
}

- (void)finishSuccess:(BOOL)success message:(NSString *)message {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.finished) { return; }
        self.finished = YES;
        self.titleLabel.text = success ? @"上传完成" : @"上传失败";
        self.percentLabel.text = success ? @"100%" : [NSString stringWithFormat:@"%.0f%%", self.lastProgress * 100];
        self.detailLabel.text = message.length ? message : (success ? @"视频已上传" : @"请检查网络后重试");
        if (success) {
            self.fill.frame = CGRectMake(0, 0, self.track.bounds.size.width, 6);
        } else {
            self.fill.backgroundColor = [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1];
        }
        [UIView animateWithDuration:1.2 delay:0.6 options:UIViewAnimationOptionCurveEaseIn animations:^{
            self.alpha = 0;
        } completion:^(BOOL finished) {
            [self removeFromSuperview];
        }];
    });
}

@end

static unsigned long long LGFileBytes(NSString *path) {
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    return attrs ? [attrs[NSFileSize] unsignedLongLongValue] : 0;
}

static void LGExportVideoToSize(NSURL *url, NSString *preset, void (^done)(NSData *data, NSString *error)) {
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
    AVAssetExportSession *exporter = [AVAssetExportSession exportSessionWithAsset:asset presetName:preset];
    if (!exporter) { if (done) { done(nil, @"视频压缩器不可用"); } return; }
    NSString *outPath = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"lg_upload_%@.mp4", [[NSUUID UUID] UUIDString]]];
    [[NSFileManager defaultManager] removeItemAtPath:outPath error:nil];
    exporter.outputURL = [NSURL fileURLWithPath:outPath];
    exporter.outputFileType = AVFileTypeMPEG4;
    exporter.shouldOptimizeForNetworkUse = YES;
    [exporter exportAsynchronouslyWithCompletionHandler:^{
        NSData *data = nil;
        NSString *error = nil;
        if (exporter.status == AVAssetExportSessionStatusCompleted && LGFileBytes(outPath) > 0) {
            data = [NSData dataWithContentsOfFile:outPath];
        } else {
            error = exporter.error.localizedDescription ?: @"视频压缩失败";
        }
        [[NSFileManager defaultManager] removeItemAtPath:outPath error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (done) { done(data, error); }
        });
    }];
}

static void LGNormalizeVideoForUpload(NSURL *url, void (^done)(NSData *data, NSString *error)) {
    if (!url) { if (done) { done(nil, @"视频读取失败"); } return; }
    NSNumber *size = nil;
    [url getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
    unsigned long long bytes = size.unsignedLongLongValue;
    if (!bytes) { bytes = LGFileBytes(url.path); }
    if (bytes <= 95ULL * 1024 * 1024) {
        NSData *data = [NSData dataWithContentsOfURL:url];
        if (done) { done(data, data.length ? nil : @"视频读取失败"); }
        return;
    }
    LGExportVideoToSize(url, AVAssetExportPresetMediumQuality, ^(NSData *medium, NSString *mediumError) {
        if (medium.length && medium.length <= 100ULL * 1024 * 1024) {
            if (done) { done(medium, nil); }
            return;
        }
        LGExportVideoToSize(url, AVAssetExportPresetLowQuality, ^(NSData *low, NSString *lowError) {
            if (low.length && low.length <= 100ULL * 1024 * 1024) {
                if (done) { done(low, nil); }
            } else {
                if (done) { done(nil, @"视频压缩后仍超过 100MB，请选择更短的视频"); }
            }
        });
    });
}

static NSString *gLastUploadError = nil;
static NSString *LGUploadLastError(void) { return gLastUploadError ?: @""; }

static void LGUploadFileProgress(NSData *data, NSString *filename, NSString *mime,
                                 void (^progress)(double value), void (^done)(NSString *url)) {
    if (!data.length) { if (done) { done(@""); } return; }
    NSData *body = data;
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:[kAPIBase stringByAppendingString:@"/upload"]]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 600;
    [request setValue:(mime.length ? mime : @"application/octet-stream") forHTTPHeaderField:@"Content-Type"];
    [request setValue:filename forHTTPHeaderField:@"X-File-Name"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }

    NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
    config.timeoutIntervalForRequest = 600;
    config.timeoutIntervalForResource = 600;
    config.waitsForConnectivity = YES;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    NSURLSessionUploadTask *task = [session uploadTaskWithRequest:request fromData:body
        completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
            id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
            NSString *url = [json isKindOfClass:[NSDictionary class]] ? STR(json[@"url"]) : @"";
            NSHTTPURLResponse *http = [response isKindOfClass:[NSHTTPURLResponse class]] ? (NSHTTPURLResponse *)response : nil;
            NSString *errorText = @"";
            if (!url.length) {
                if ([json isKindOfClass:[NSDictionary class]] && STR(json[@"error"]).length) { errorText = STR(json[@"error"]); }
                else if (http && http.statusCode > 0) { errorText = [NSString stringWithFormat:@"服务器 HTTP %ld，视频处理失败", (long)http.statusCode]; }
                else if (error) { errorText = error.localizedDescription; }
                else { errorText = @"服务器没有返回视频地址"; }
            }
            gLastUploadError = errorText;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (done) { done(url); }
            });
            [session finishTasksAndInvalidate];
        }];
    __block NSTimer *timer = nil;
    if (progress) {
        __block double last = -1;
        timer = [NSTimer scheduledTimerWithTimeInterval:0.15 repeats:YES block:^(NSTimer *t) {
            double value = body.length ? (double)task.countOfBytesSent / (double)body.length : 0;
            if (value > 1.0) { value = 1.0; }
            if (value != last) { last = value; progress(value); }
        }];
    }
    (void)timer;
    [task resume];
}

static void LGUploadFile(NSData *data, NSString *filename, NSString *mime, void (^done)(NSString *url)) {
    if (!data.length) { return; }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:[kAPIBase stringByAppendingString:@"/upload"]]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 600;
    [request setValue:(mime.length ? mime : @"application/octet-stream") forHTTPHeaderField:@"Content-Type"];
    [request setValue:filename forHTTPHeaderField:@"X-File-Name"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    request.HTTPBody = data;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
            id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
            NSString *url = [json isKindOfClass:[NSDictionary class]] ? STR(json[@"url"]) : @"";
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!url.length) { LGToast(error ? error.localizedDescription : @"上传失败"); return; }
                if (done) { done(url); }
            });
        }];
    [task resume];
}

static UIImage *LGDownscaleImage(UIImage *image, CGFloat maxSide) {
    if (!image || maxSide <= 0) { return image; }
    CGFloat w = image.size.width, h = image.size.height;
    if (MAX(w, h) <= maxSide) { return image; }
    CGFloat scale = maxSide / MAX(w, h);
    CGSize size = CGSizeMake(floor(w * scale), floor(h * scale));
    UIGraphicsBeginImageContextWithOptions(size, NO, 1.0);
    [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
    UIImage *out = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return out ?: image;
}

static void LGUploadAvatarImage(UIImage *image, void (^done)(NSString *url)) {
    LGUploadImage(LGDownscaleImage(image, 512), done);
}

static NSMutableDictionary *gForumReplyCache = nil;
static NSMutableDictionary *LGForumReplyCache(void) {
    if (!gForumReplyCache) { gForumReplyCache = [NSMutableDictionary dictionary]; }
    return gForumReplyCache;
}
static void LGForumReplyCacheReset(void) {
    [gForumReplyCache removeAllObjects];
}

static NSMutableDictionary *gFollowOverride = nil;
static void LGSetFollowOverride(NSInteger uid, BOOL following) {
    if (uid <= 0) { return; }
    if (!gFollowOverride) { gFollowOverride = [NSMutableDictionary dictionary]; }
    gFollowOverride[[NSString stringWithFormat:@"%ld", (long)uid]] = @(following);
}
static NSNumber *LGFollowOverride(NSInteger uid) {
    if (uid <= 0 || !gFollowOverride) { return nil; }
    return gFollowOverride[[NSString stringWithFormat:@"%ld", (long)uid]];
}

static void LGUploadImage(UIImage *image, void (^done)(NSString *url)) {
    if (!image) { return; }
    UIImage *scaled = LGDownscaleImage(image, 1600);
    NSData *data = UIImageJPEGRepresentation(scaled, 0.78);
    NSString *boundary = @"----LGBoundaryLuma";
    NSMutableData *body = [NSMutableData data];
    [body appendData:[[NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"file\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [body appendData:data];
    [body appendData:[[NSString stringWithFormat:@"\r\n--%@--\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:[kAPIBase stringByAppendingString:@"/upload"]]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 30;
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    request.HTTPBody = body;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
            id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
            NSString *url = [json isKindOfClass:[NSDictionary class]] ? STR(json[@"url"]) : @"";
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!url.length) { LGToast(error ? error.localizedDescription : @"上传失败"); return; }
                if (done) { done(url); }
            });
        }];
    [task resume];
}

#pragma mark - 带进度的图片上传

@interface LGUploadDelegate : NSObject <NSURLSessionTaskDelegate>
@property (nonatomic, copy) void (^progress)(double);
@property (nonatomic, copy) void (^done)(NSString *url, NSError *error);
@end

@implementation LGUploadDelegate

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
   didSendBodyData:(int64_t)bytesSent totalBytesSent:(int64_t)totalBytesSent
totalBytesExpectedToSend:(int64_t)totalBytesExpectedToSend {
    if (totalBytesExpectedToSend > 0 && self.progress) {
        self.progress(MIN(1.0, (double)totalBytesSent / (double)totalBytesExpectedToSend));
    }
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
didCompleteWithError:(NSError *)error {
    if (!error && self.done) { self.done(nil, nil); }
}

@end

static void LGUploadImageProgress(UIImage *image, void (^progress)(double), void (^done)(NSString *url)) {
    if (!image) { return; }
    NSData *data = UIImageJPEGRepresentation(image, 0.85);
    NSString *boundary = @"----LGBoundaryLuma";
    NSMutableData *body = [NSMutableData data];
    [body appendData:[[NSString stringWithFormat:@"--%@\r\nContent-Disposition: form-data; name=\"file\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [body appendData:data];
    [body appendData:[[NSString stringWithFormat:@"\r\n--%@--\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:[kAPIBase stringByAppendingString:@"/upload"]]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 60;
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    if ([LGSession token].length) { [request setValue:[LGSession token] forHTTPHeaderField:@"X-Token"]; }
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"1" forHTTPHeaderField:@"X-Crypto"];
    if (kChallengeCookie.length) { [request setValue:kChallengeCookie forHTTPHeaderField:@"Cookie"]; }
    request.HTTPBody = body;

    LGUploadDelegate *delegate = [[LGUploadDelegate alloc] init];
    delegate.progress = progress;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:[NSURLSessionConfiguration defaultSessionConfiguration]
                                                         delegate:delegate delegateQueue:[NSOperationQueue mainQueue]];
    NSURLSessionUploadTask *task = [session uploadTaskWithRequest:request fromData:body
                                                completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
        id json = responseData.length ? [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil] : nil;
        NSString *url = [json isKindOfClass:[NSDictionary class]] ? STR(json[@"url"]) : @"";
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!url.length) {
                LGToast(error ? error.localizedDescription : @"上传失败");
                if (done) { done(@""); }
                return;
            }
            if (done) { done(url); }
        });
        [session finishTasksAndInvalidate];
    }];
    [task resume];
}

#pragma mark - 功能中心

@implementation FeatureHubViewController

- (NSArray *)entries {
    return @[
        @{@"title": @"表情商店", @"desc": @"表情包浏览 / 下载 / 上传", @"cls": @"StickerStoreViewController"},
        @{@"title": @"发布动态和视频", @"desc": @"/moments 发布，含图片、视频、可见范围", @"cls": @"PublishViewController"},
        @{@"title": @"我的资料", @"desc": @"昵称、头像、签名（/profile）", @"cls": @"ProfileEditViewController"},
        @{@"title": @"公告", @"desc": @"/announcement，管理员可发布", @"cls": @"AnnouncementViewController"},
        @{@"title": @"每日签到", @"desc": @"签到、连续天数、排行榜", @"cls": @"CheckinViewController"},
        @{@"title": @"黑名单", @"desc": @"/blocks /block /unblock", @"cls": @"BlockListViewController"},
        @{@"title": @"修改密码", @"desc": @"/change_password", @"cls": @"ChangePasswordViewController"},
        @{@"title": @"插件广场", @"desc": @"列表 / 我的 / 上传 / 审核", @"cls": @"PluginsViewController"},

        @{@"title": @"二维码登录", @"desc": @"/qr_new /qr_poll /qr_cancel", @"cls": @"QRLoginViewController"},
        @{@"title": @"更换字体", @"desc": @"上传字体文件并全局切换", @"cls": @"FontSettingsViewController"},
        @{@"title": @"关于", @"desc": @"版本信息与官方 QQ 群 1125435355", @"cls": @"AboutViewController"},
        @{@"title": @"贡献者", @"desc": @"/contributors", @"cls": @"ContributorsViewController"},
        @{@"title": @"管理员", @"desc": @"封禁 / 下架 / 备份", @"cls": @"AdminViewController"}
    ];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"功能中心");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self entries].count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"hub"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"hub"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *entry = [self entries][indexPath.row];
    cell.textLabel.text = STR(entry[@"title"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = STR(entry[@"desc"]);
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *cls = STR([self entries][indexPath.row][@"cls"]);
    Class klass = NSClassFromString(cls);
    if (!klass) { LGToast(@"页面不存在"); return; }
    UIViewController *page = [[klass alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 群资料

@implementation GroupInfoViewController

- (instancetype)initWithGid:(NSInteger)gid {
    self = [super init];
    if (self) { _gid = gid; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"群资料");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    [self loadGroup];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadGroup {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_info?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || ![json[@"group"] isKindOfClass:[NSDictionary class]]) {
            LGToast(error ? error.localizedDescription : STR(json[@"error"]));
            return;
        }
        self_.group = json[@"group"];
        self_.title = STR(self_.group[@"name"]);
        [self_.table reloadData];
    }];
}

- (NSArray *)members { return [self.group[@"members"] isKindOfClass:[NSArray class]] ? self.group[@"members"] : @[]; }
- (BOOL)isOwner { return [STR(self.group[@"my_role"]) isEqualToString:@"owner"]; }
- (BOOL)canManage { return [self isOwner] || [STR(self.group[@"my_role"]) isEqualToString:@"admin"]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) { return @"群公告"; }
    if (section == 1) {
        NSString *role = STR(self.group[@"my_role"]);
        NSString *roleText = [role isEqualToString:@"owner"] ? @"我：群主" : ([role isEqualToString:@"admin"] ? @"我：管理员" : @"我：成员");
        return [NSString stringWithFormat:@"成员（%lu）· %@", (unsigned long)[self members].count, roleText];
    }
    return @"群设置";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) { return 1; }
    if (section == 1) { return [self members].count; }
    return 5;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return indexPath.section == 0 ? 90 : 64;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"gi"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"gi"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    for (UIView *sub in cell.contentView.subviews) { if (sub.tag == 950 || sub.tag == 951) { [sub removeFromSuperview]; } }

    if (indexPath.section == 0) {
        NSString *notice = STR(self.group[@"notice"]);
        UILabel *label = LBL(CGRectMake(16, 8, tableView.bounds.size.width - 120, 64), notice.length ? notice : @"还没有群公告", 13, UIFontWeightRegular, M3OnSurface());
        label.numberOfLines = 3;
        label.tag = 950;
        [cell.contentView addSubview:label];
        if (notice.length && [self.group[@"notice_acked"] boolValue] == NO) {
            UIButton *ack = FILLED(CGRectMake(tableView.bounds.size.width - 96, 28, 68, 30), @"收到", self, @selector(ackNotice));
            ack.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
            ack.tag = 951;
            [cell.contentView addSubview:ack];
        }
        return cell;
    }
    if (indexPath.section == 1) {
        NSDictionary *member = [self members][indexPath.row];
        NSString *role = STR(member[@"role"]);
        cell.textLabel.text = STR(member[@"name"]);
        cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        NSString *roleText = [role isEqualToString:@"owner"] ? @"群主" : ([role isEqualToString:@"admin"] ? @"管理员" : @"");
        cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@  %@", STR(member[@"id"]), roleText];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
        cell.accessoryType = UITableViewCellAccessoryNone;
        return cell;
    }
    NSArray *actions = @[@"邀请好友入群", @"修改群公告", @"设置群头像", @"群二维码", @"群待办", @"群投票", @"发起接龙", @"退出群聊", @"解散群聊"];
    cell.textLabel.text = actions[indexPath.row];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = @"";
    cell.textLabel.textColor = (indexPath.row >= 7) ? [UIColor colorWithRed:1 green:0.45 blue:0.45 alpha:1] : M3OnSurface();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1) {
        NSDictionary *member = [self members][indexPath.row];
        NSString *uid = STR(member[@"id"]);
        if (![uid isEqualToString:LGMeId()] && [self canManage]) {
            [self memberActionFor:uid name:STR(member[@"name"]) role:STR(member[@"role"])];
        }
        return;
    }
    if (indexPath.section != 2) { return; }
    if (indexPath.row == 0) { [self inviteTapped]; }
    else if (indexPath.row == 1) {
        if (![self canManage]) { LGToast(@"仅群主/管理员可改公告"); return; }
        GroupNoticeViewController *page = [[GroupNoticeViewController alloc] initWithGid:self.gid notice:STR(self.group[@"notice"])];
        __weak typeof(self) weakSelf = self;
        page.onDone = ^{ [weakSelf loadGroup]; };
        [self.navigationController pushViewController:page animated:YES];
    } else if (indexPath.row == 2) {
        [self avatarTapped];
    } else if (indexPath.row == 3) {
        GroupQRCodeViewController *page = [[GroupQRCodeViewController alloc] init];
        page.gid = self.gid;
        [self.navigationController pushViewController:page animated:YES];
    } else if (indexPath.row == 4) {
        GroupTodoViewController *page = [[GroupTodoViewController alloc] initWithGid:self.gid];
        [self.navigationController pushViewController:page animated:YES];
    } else if (indexPath.row == 5) {
        GroupPollViewController *page = [[GroupPollViewController alloc] initWithGid:self.gid];
        [self.navigationController pushViewController:page animated:YES];
    } else if (indexPath.row == 6) {
        [self startChainTapped];
    } else if (indexPath.row == 7) {
        __weak typeof(self) weakSelf = self;
        [LGAPI post:@"/group_quit" body:@{@"gid": @(self.gid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[LGChatStore shared] refreshMeta];
                [weakSelf.navigationController popToRootViewControllerAnimated:YES];
            });
        }];
    } else {
        if (![self isOwner]) { LGToast(@"仅群主可解散"); return; }
        __weak typeof(self) weakSelf = self;
        [LGAPI post:@"/group_delete" body:@{@"gid": @(self.gid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[LGChatStore shared] refreshMeta];
                [weakSelf.navigationController popToRootViewControllerAnimated:YES];
            });
        }];
    }
}

- (void)startChainTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发起接龙" message:@"会 @ 全群成员" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"接龙主题，例如：周末聚餐报名"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"发起" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        if (!title.length) { return; }
        NSMutableDictionary *body = [NSMutableDictionary dictionary];
        body[@"gid"] = @(weakSelf.gid);
        body[@"type"] = @"chain";
        body[@"content"] = [NSString stringWithFormat:@"接龙：%@", title];
        body[@"chain"] = @{@"title": title, @"items": @[]};
        body[@"mentions"] = @[@"all"];
        [LGAPI post:@"/send" body:body completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"发起失败"); }
                else { LGToast(@"已发起接龙"); }
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)ackNotice {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_notice_ack" body:@{@"gid": @(self.gid)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadGroup]; });
    }];
}

- (void)memberActionFor:(NSString *)uid name:(NSString *)name role:(NSString *)role {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:name message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    if ([role isEqualToString:@"member"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"设为管理员" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_set_admin" uid:uid]; }]];
    } else if ([role isEqualToString:@"admin"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"取消管理员" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_unset_admin" uid:uid]; }]];
    }
    if ([self isOwner]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"转让群主" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_transfer" uid:uid]; }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"移出群聊" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) { [weakSelf groupOp:@"/group_remove" uid:uid]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)groupOp:(NSString *)path uid:(NSString *)uid {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:path body:@{@"gid": @(self.gid), @"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            [[LGChatStore shared] refreshMeta];
            [weakSelf loadGroup];
        });
    }];
}

- (void)inviteTapped {
    MemberPickerViewController *page = [[MemberPickerViewController alloc] init];
    page.gid = self.gid;
    [self.navigationController pushViewController:page animated:YES];
}

- (void)avatarTapped {
    if (![self canManage]) { LGToast(@"仅群主/管理员可改头像"); return; }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadAvatarImage(image, ^(NSString *url) {
            [LGAPI post:@"/group_avatar" body:@{@"gid": @(weakSelf.gid), @"avatar": url} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [[LGChatStore shared] refreshMeta];
                    [weakSelf loadGroup];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - 群公告编辑

@implementation GroupNoticeViewController

- (instancetype)initWithGid:(NSInteger)gid notice:(NSString *)notice {
    self = [super init];
    if (self) { _gid = gid; _notice = [notice copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"群公告");
    CGFloat w = self.view.bounds.size.width;
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(16, 110, w - 32, 220)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont systemFontOfSize:14];
    text.text = self.notice ?: @"";
    text.layer.cornerRadius = 16;
    text.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:text];
    self.textView = text;
    [self.view addSubview:FILLED(CGRectMake(16, 348, w - 32, 48), @"保存公告", self, @selector(saveTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)saveTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_notice" body:@{@"gid": @(self.gid), @"notice": self.textView.text ?: @""} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            LGToast(@"公告已更新");
            if (weakSelf.onDone) { weakSelf.onDone(); }
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

#pragma mark - 邀请入群

@implementation MemberPickerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"邀请好友");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.friends = [LGChatStore shared].people.allValues ?: @[];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.friends.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pickm"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"pickm"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *user = self.friends[indexPath.row];
    cell.textLabel.text = STR(user[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(user[@"id"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = STR(self.friends[indexPath.row][@"id"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_add" body:@{@"gid": @(self.gid), @"uid": @([uid integerValue])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : @"已邀请");
            [[LGChatStore shared] refreshMeta];
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

#pragma mark - 聊天设置

@implementation GroupPollViewController

- (instancetype)initWithGid:(NSInteger)gid { self = [super init]; if (self) { _gid = gid; _polls = @[]; } return self; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"群投票";
    self.view.backgroundColor = M3Surface();
    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self; self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(createTapped)];
    [self loadPolls];
}

- (void)loadPolls {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_poll?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!error && [json[@"polls"] isKindOfClass:[NSArray class]]) weakSelf.polls = json[@"polls"];
            [weakSelf.table reloadData];
        });
    }];
}

- (void)createTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"发起群投票" message:@"第一行主题，第二行选项用逗号分隔" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"投票主题"; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"选项1,选项2,选项3"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"创建" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        NSString *raw = alert.textFields.lastObject.text ?: @"";
        NSArray *opts = [raw componentsSeparatedByString:@","];
        if (!title.length || opts.count < 2) { LGToast(@"标题和至少两个选项都要填"); return; }
        [LGAPI post:@"/group_poll" body:@{@"gid": @(weakSelf.gid), @"action": @"create", @"title": title, @"options": opts} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadPolls]; });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.polls.count; }
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 86; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"poll"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"poll"]; }
    NSDictionary *poll = self.polls[indexPath.row];
    cell.textLabel.text = STR(poll[@"title"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSMutableArray *parts = [NSMutableArray array];
    for (NSDictionary *o in poll[@"options"]) {
        NSInteger count = [o[@"votes"] isKindOfClass:[NSArray class]] ? [o[@"votes"] count] : 0;
        [parts addObject:[NSString stringWithFormat:@"%@ %ld票", STR(o[@"text"]), (long)count]];
    }
    cell.detailTextLabel.text = [parts componentsJoinedByString:@"  ·  "];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    cell.detailTextLabel.numberOfLines = 2;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *poll = self.polls[indexPath.row];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:STR(poll[@"title"]) message:@"选择一项投票" preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (NSDictionary *opt in poll[@"options"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:STR(opt[@"text"]) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [LGAPI post:@"/group_poll" body:@{@"gid": @(weakSelf.gid), @"action": @"vote", @"id": STR(poll[@"id"]), @"options": @[STR(opt[@"id"])]} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadPolls]; });
            }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

@end

@implementation GroupTodoViewController

- (instancetype)initWithGid:(NSInteger)gid {
    self = [super init];
    if (self) { _gid = gid; _todos = @[]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"群待办";
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, self.view.bounds.size.height) style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.table];
    UIBarButtonItem *add = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addTapped)];
    self.navigationItem.rightBarButtonItem = add;
    [self loadTodos];
}

- (void)loadTodos {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:[NSString stringWithFormat:@"/group_todo?gid=%ld", (long)self.gid] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!error && [json[@"todos"] isKindOfClass:[NSArray class]]) { weakSelf.todos = json[@"todos"]; }
            [weakSelf.table reloadData];
        });
    }];
}

- (void)addTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新增群待办" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = @"待办内容"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"添加" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *title = alert.textFields.firstObject.text ?: @"";
        if (!title.length) { return; }
        [LGAPI post:@"/group_todo" body:@{@"gid": @(weakSelf.gid), @"action": @"add", @"title": title} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.todos.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"todo"];
    if (!cell) { cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"todo"]; }
    NSDictionary *todo = self.todos[indexPath.row];
    BOOL done = [todo[@"done"] boolValue];
    cell.textLabel.text = STR(todo[@"title"]);
    cell.textLabel.textColor = done ? M3Variant() : M3OnSurface();
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.text = done ? @"已完成" : @"待完成";
    cell.detailTextLabel.textColor = done ? M3Primary() : M3Variant();
    cell.imageView.image = [UIImage systemImageNamed:done ? @"checkmark.circle.fill" : @"circle"];
    cell.imageView.tintColor = done ? M3Primary() : M3Variant();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *todo = self.todos[indexPath.row];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_todo" body:@{@"gid": @(self.gid), @"action": @"toggle", @"id": STR(todo[@"id"])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
    }];
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle != UITableViewCellEditingStyleDelete) { return; }
    NSDictionary *todo = self.todos[indexPath.row];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/group_todo" body:@{@"gid": @(self.gid), @"action": @"delete", @"id": STR(todo[@"id"])} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf loadTodos]; });
    }];
}

@end

@implementation ChatSettingsViewController

- (instancetype)initWithKey:(NSString *)key {
    self = [super init];
    if (self) { _convKey = [key copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"聊天设置");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    [self loadSettings];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (BOOL)isGroup { return [self.convKey hasPrefix:@"g:"]; }
- (NSInteger)gid { return [[self.convKey substringFromIndex:2] integerValue]; }

- (void)loadSettings {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/settings" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *settings = [json[@"settings"] isKindOfClass:[NSDictionary class]] ? json[@"settings"] : @{};
        self_.muteList = [settings[@"mute"] isKindOfClass:[NSArray class]] ? [settings[@"mute"] mutableCopy] : [NSMutableArray array];
        self_.pinList = [settings[@"pinned"] isKindOfClass:[NSArray class]] ? [settings[@"pinned"] mutableCopy] : [NSMutableArray array];
        [self_.table reloadData];
    }];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.isGroup ? 3 : 5; }

- (NSInteger)peerUid { return self.isGroup ? 0 : [[self.convKey substringFromIndex:2] integerValue]; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"set"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"set"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    NSArray *titles = self.isGroup ? @[@"群资料", @"消息免打扰", @"置顶会话"]
                                   : @[@"查看对方资料", @"消息免打扰", @"置顶会话", @"拉入黑名单", @"删除好友"];
    NSInteger index = indexPath.row;
    cell.textLabel.text = titles[index];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    if (self.isGroup && index == 0) { cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator; return cell; }
    if (!self.isGroup && (index == 0 || index >= 3)) {
        cell.textLabel.textColor = index >= 3 ? [UIColor colorWithRed:0.85 green:0.20 blue:0.25 alpha:1.0] : M3OnSurface();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    NSInteger toggleIndex = self.isGroup ? index - 1 : index - 1;
    NSMutableArray *list = toggleIndex == 0 ? self.muteList : self.pinList;
    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.onTintColor = M3PrimaryContainer();
    toggle.on = [list containsObject:self.convKey];
    toggle.tag = toggleIndex;
    [toggle addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = toggle;
    return cell;
}

- (void)toggleChanged:(UISwitch *)sender {
    NSMutableArray *list = sender.tag == 0 ? self.muteList : self.pinList;
    if (sender.on) { if (![list containsObject:self.convKey]) { [list addObject:self.convKey]; } }
    else { [list removeObject:self.convKey]; }
    NSDictionary *body = @{@"mute": self.muteList ?: @[], @"pinned": self.pinList ?: @[]};
    [LGAPI post:@"/settings" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ if (error) { LGToast(@"保存失败"); } });
    }];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.isGroup) {
        if (indexPath.row == 0) {
            GroupInfoViewController *page = [[GroupInfoViewController alloc] initWithGid:self.gid];
            [self.navigationController pushViewController:page animated:YES];
        }
        return;
    }
    NSInteger uid = [self peerUid];
    if (uid <= 0) { return; }
    if (indexPath.row == 0) {
        NSDictionary *person = [LGChatStore shared].people[@(uid)];
        NSDictionary *user = person ?: @{@"id": @(uid)};
        UserProfileViewController *page = [[UserProfileViewController alloc] initWithUser:user];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    if (indexPath.row == 3) {
        __weak typeof(self) weakSelf = self;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"拉入黑名单"
                                                                       message:@"拉黑后对方无法再给你发消息，可在「黑名单」里解除。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"确定拉黑" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [LGAPI post:@"/block" body:@{@"uid": @(uid)} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    LGToast(error ? error.localizedDescription : @"已拉入黑名单");
                    if (!error) { [weakSelf.navigationController popViewControllerAnimated:YES]; }
                });
            }];
        }]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    if (indexPath.row == 4) {
        __weak typeof(self) weakSelf = self;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"删除好友"
                                                                       message:@"删除后聊天记录会保留，对方将从好友列表移除。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [LGAPI post:@"/friend_delete" body:@{@"uid": @(uid)} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    LGToast(error ? error.localizedDescription : @"已删除好友");
                    [[LGChatStore shared] refreshMeta];
                    if (!error) { [weakSelf.navigationController popViewControllerAnimated:YES]; }
                });
            }];
        }]];
        [self presentViewController:alert animated:YES completion:nil];
    }
}

@end

#pragma mark - 表情商店

@implementation StickerStoreViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"表情商店");
    CGFloat w = self.view.bounds.size.width;
    self.segment = [[UISegmentedControl alloc] initWithItems:@[@"表情包", @"我的"]];
    self.segment.frame = CGRectMake(16, 100, 170, 32);
    self.segment.selectedSegmentIndex = 0;
    [self.segment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.segment];
    UIButton *upload = BTN(CGRectMake(w - 110, 100, 94, 32), @"上传表情", self, @selector(uploadTapped));
    upload.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:upload];
    self.table = LGAddTable(self, self, CGRectMake(0, 144, w, self.view.bounds.size.height - 144));
    [self loadPacks];
    [self loadMine];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)segmentChanged { [self.table reloadData]; }

- (void)loadPacks {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_pack_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        self_.packs = [json[@"packs"] isKindOfClass:[NSArray class]] ? json[@"packs"] : @[];
        NSMutableArray *covers = [NSMutableArray array];
        for (NSDictionary *pack in self_.packs) { if ([pack isKindOfClass:[NSDictionary class]]) { NSString *u = AbsoluteURL(pack[@"cover"] ?: pack[@"url"]); if (u.length) { [covers addObject:u]; } } }
        [LGMedia prefetch:covers limit:16];
        [self_.table reloadData];
    }];
}

- (void)loadMine {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/sticker_mine" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSArray *packs = [json[@"packs"] isKindOfClass:[NSArray class]] ? json[@"packs"] : @[];
        NSArray *stickers = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        self_.mine = packs.count ? packs : stickers;
        [self_.table reloadData];
    }];
}

- (NSArray *)current {
    return self.segment.selectedSegmentIndex == 0 ? (self.packs ?: @[]) : (self.mine ?: @[]);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return [self current].count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"pack"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"pack"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *item = [self current][indexPath.row];
    NSString *name = STR(item[@"name"]);
    cell.textLabel.text = name.length ? name : STR(item[@"sid"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · 下载 %@ · %@ 张",
                                 STR(item[@"authorName"] ?: item[@"author"]), STR(item[@"downloads"]), STR(item[@"count"] ?: item[@"total"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    {
        NSString *url = AbsoluteURL(item[@"cover"] ?: item[@"url"]);
        if (url.length) {
            [LGMedia imageFor:url completion:^(UIImage *image) {
                if (image) { cell.imageView.image = image; [cell setNeedsLayout]; }
            }];
        }
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *item = [self current][indexPath.row];
    if (self.segment.selectedSegmentIndex == 0) {
        StickerPackViewController *page = [[StickerPackViewController alloc] initWithPack:item];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    NSString *sid = STR(item[@"sid"] ?: item[@"id"]);
    NSString *url = AbsoluteURL(item[@"url"]);
    if (sid.length && url.length) { LGStickerURLForSid(sid); gStickerURLs[sid] = url; LGToast(@"已加入可用表情"); }
}

- (void)uploadTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"上传表情" message:@"输入表情名，确定后从相册选图上传" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"表情名"; }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"去选图" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *name = alert.textFields.firstObject.text.length ? alert.textFields.firstObject.text : @"我的表情";
        weakSelf.pendingStickerName = name;
        UIImagePickerController *picker = [[UIImagePickerController alloc] init];
        picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        picker.delegate = self;
        [weakSelf presentViewController:picker animated:YES completion:nil];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        NSString *name = weakSelf.pendingStickerName.length ? weakSelf.pendingStickerName : @"我的表情";
        LGUploadImage(image, ^(NSString *url) {
            [LGAPI post:@"/sticker_upload" body:@{@"name": name, @"type": @"image", @"url": url} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    LGToast(error ? error.localizedDescription : @"已提交，等待审核");
                    [weakSelf loadMine];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - 表情包详情

@implementation StickerPackViewController

- (instancetype)initWithPack:(NSDictionary *)pack {
    self = [super init];
    if (self) { _pack = [pack copy]; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, STR(self.pack[@"name"]).length ? STR(self.pack[@"name"]) : @"表情包");
    CGFloat w = self.view.bounds.size.width;
    self.info = LBL(CGRectMake(16, 100, w - 32, 40),
                    [NSString stringWithFormat:@"作者 %@ · 下载 %@", STR(self.pack[@"authorName"]), STR(self.pack[@"downloads"])],
                    12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.info];
    self.grid = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 140, w, self.view.bounds.size.height - 210)];
    [self.view addSubview:self.grid];
    [self.view addSubview:FILLED(CGRectMake(16, self.view.bounds.size.height - 64, w - 32, 48), @"下载并添加", self, @selector(downloadTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)downloadTapped {
    NSString *sid = STR(self.pack[@"id"] ?: self.pack[@"sid"]);
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/sticker_download" body:@{@"sid": sid} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            NSArray *urls = [json[@"urls"] isKindOfClass:[NSArray class]] ? json[@"urls"] : @[];
            [self_ renderURLs:urls];
            LGToast([NSString stringWithFormat:@"已添加 %lu 张表情", (unsigned long)urls.count]);
        });
    }];
}

- (void)renderURLs:(NSArray *)urls {
    [LGMedia prefetch:urls limit:30];
    for (UIView *sub in self.grid.subviews) { [sub removeFromSuperview]; }
    CGFloat size = (self.view.bounds.size.width - 64) / 3;
    for (NSUInteger i = 0; i < urls.count; i++) {
        UIImageView *image = [[UIImageView alloc] initWithFrame:CGRectMake(16 + (i % 3) * (size + 8), 8 + (i / 3) * (size + 8), size, size)];
        image.backgroundColor = M3High();
        image.layer.cornerRadius = 14;
        image.layer.cornerCurve = kCACornerCurveContinuous;
        image.clipsToBounds = YES;
        image.contentMode = UIViewContentModeScaleAspectFill;
        [self.grid addSubview:image];
        NSString *url = AbsoluteURL(urls[i]);
        [LGMedia imageFor:url completion:^(UIImage *img) { image.image = img; }];
    }
    self.grid.contentSize = CGSizeMake(self.view.bounds.size.width, 8 + ((urls.count + 2) / 3) * (size + 8));
}

@end

#pragma mark - 发布动态/视频

@implementation PublishViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    LGAddHeader(self, self, @"投稿视频");

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 96, w, h - 96 - 96)];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    [self.view addSubview:scroll];

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 10, w - 32, 72)];
    hero.backgroundColor = M3PrimaryContainer();
    hero.layer.cornerRadius = 20;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:hero];
    [hero addSubview:LBL(CGRectMake(18, 12, w - 70, 24), @"发布视频", 18, UIFontWeightBold, M3OnSurface())];
    [hero addSubview:LBL(CGRectMake(18, 38, w - 70, 18), @"先选视频，再写简介和 #标签", 11, UIFontWeightRegular, M3Variant())];

    UIView *videoCard = [[UIView alloc] initWithFrame:CGRectMake(16, 94, w - 32, 200)];
    videoCard.backgroundColor = [UIColor blackColor];
    videoCard.layer.cornerRadius = 24;
    videoCard.layer.cornerCurve = kCACornerCurveContinuous;
    videoCard.clipsToBounds = YES;
    [scroll addSubview:videoCard];
    self.videoPreview = [[UIImageView alloc] initWithFrame:videoCard.bounds];
    self.videoPreview.contentMode = UIViewContentModeScaleAspectFill;
    self.videoPreview.clipsToBounds = YES;
    [videoCard addSubview:self.videoPreview];
    self.videoPlayIcon = [[UIImageView alloc] initWithFrame:CGRectMake((w - 32 - 60) / 2, 64, 60, 60)];
    self.videoPlayIcon.image = [UIImage systemImageNamed:@"play.circle.fill"];
    self.videoPlayIcon.tintColor = [UIColor colorWithWhite:1 alpha:0.92];
    [videoCard addSubview:self.videoPlayIcon];
    self.videoHint = LBL(CGRectMake(16, 142, w - 64, 22), @"点击选择视频", 14, UIFontWeightSemibold, [UIColor whiteColor]);
    self.videoHint.textAlignment = NSTextAlignmentCenter;
    [videoCard addSubview:self.videoHint];
    [videoCard addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(videoCardTapped)]];

    self.videoMeta = LBL(CGRectMake(18, 302, w - 36, 18), @"未选择视频", 11, UIFontWeightRegular, M3Variant());
    [scroll addSubview:self.videoMeta];

    self.uploadTrack = [[UIView alloc] initWithFrame:CGRectMake(18, 328, w - 36, 6)];
    self.uploadTrack.backgroundColor = M3High();
    self.uploadTrack.layer.cornerRadius = 3;
    self.uploadTrack.clipsToBounds = YES;
    self.uploadTrack.hidden = YES;
    [scroll addSubview:self.uploadTrack];
    self.uploadFill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, 6)];
    self.uploadFill.backgroundColor = M3Primary();
    [self.uploadTrack addSubview:self.uploadFill];
    self.uploadLabel = LBL(CGRectMake(18, 338, w - 36, 18), @"", 11, UIFontWeightMedium, M3Variant());
    [scroll addSubview:self.uploadLabel];

    UIView *captionCard = [[UIView alloc] initWithFrame:CGRectMake(16, 366, w - 32, 172)];
    captionCard.backgroundColor = M3Container();
    captionCard.layer.cornerRadius = 24;
    captionCard.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:captionCard];
    [captionCard addSubview:LBL(CGRectMake(18, 14, w - 70, 20), @"视频简介", 15, UIFontWeightSemibold, M3OnSurface())];
    self.contentView = [[UITextView alloc] initWithFrame:CGRectMake(16, 40, w - 64, 100)];
    self.contentView.backgroundColor = M3High();
    self.contentView.textColor = M3OnSurface();
    self.contentView.font = [UIFont systemFontOfSize:14];
    self.contentView.layer.cornerRadius = 16;
    self.contentView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    self.contentView.delegate = self;
    [captionCard addSubview:self.contentView];
    self.captionPlaceholder = LBL(CGRectMake(30, 52, w - 92, 20), @"写简介，带 #标签…", 13, UIFontWeightRegular, M3Variant());
    [captionCard addSubview:self.captionPlaceholder];
    self.captionCount = LBL(CGRectMake(w - 100, 146, 66, 16), @"0 / 200", 10, UIFontWeightMedium, M3Variant());
    self.captionCount.textAlignment = NSTextAlignmentRight;
    [captionCard addSubview:self.captionCount];

    UIView *visCard = [[UIView alloc] initWithFrame:CGRectMake(16, 550, w - 32, 68)];
    visCard.backgroundColor = M3Container();
    visCard.layer.cornerRadius = 24;
    visCard.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:visCard];
    [visCard addSubview:LBL(CGRectMake(18, 12, 100, 40), @"谁可以看", 14, UIFontWeightSemibold, M3OnSurface())];
    self.visibility = [[UISegmentedControl alloc] initWithItems:@[@"公开", @"仅好友"]];
    self.visibility.frame = CGRectMake(120, 14, w - 168, 38);
    self.visibility.selectedSegmentIndex = 0;
    self.visibility.selectedSegmentTintColor = M3Primary();
    [self.visibility setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor whiteColor]} forState:UIControlStateSelected];
    [visCard addSubview:self.visibility];

    self.imageField = FIELD(CGRectZero, @"", NO);
    self.imageField.hidden = YES;
    [self.view addSubview:self.imageField];
    self.videoField = FIELD(CGRectZero, @"", NO);
    self.videoField.hidden = YES;
    [self.view addSubview:self.videoField];
    UIButton *pickImage = BTN(CGRectMake(16, 630, 92, 30), @"加一张配图", self, @selector(pickImage));
    pickImage.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    [pickImage setTitleColor:M3Primary() forState:UIControlStateNormal];
    [scroll addSubview:pickImage];
    scroll.contentSize = CGSizeMake(w, 672);

    self.publishButton = FILLED(CGRectMake(16, h - 86, w - 32, 52), @"发布视频", self, @selector(publishTapped));
    [self.view addSubview:self.publishButton];
    self.scroll = scroll;

    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    bar.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
                  [[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(dismissKeyboard)]];
    [bar sizeToFit];
    self.contentView.inputAccessoryView = bar;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:)
                                                 name:UIKeyboardWillHideNotification object:nil];
}

- (void)dismissKeyboard { [self.view endEditing:YES]; }

- (void)keyboardWillChange:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat top = MIN([self.view convertRect:frame fromView:nil].origin.y, h);
    self.publishButton.frame = CGRectMake(16, top - 12 - 52, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 96, w, MAX(140, CGRectGetMinY(self.publishButton.frame) - 10 - 96));
    if (top < 560) { [self.scroll setContentOffset:CGPointMake(0, 250) animated:YES]; }
}

- (void)keyboardWillHide:(NSNotification *)note {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.publishButton.frame = CGRectMake(16, h - 86, w - 32, 52);
    self.scroll.frame = CGRectMake(0, 96, w, h - 96 - 96);
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)textViewDidChange:(UITextView *)textView {
    self.captionPlaceholder.hidden = textView.text.length > 0;
    NSUInteger count = textView.text.length;
    self.captionCount.text = [NSString stringWithFormat:@"%lu / 200", (unsigned long)count];
    self.captionCount.textColor = count > 200 ? [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1] : M3Variant();
}

- (void)videoCardTapped {
    if (self.selectedVideoData.length && !self.videoField.text.length && !self.uploadingVideo) {
        [self uploadSelectedVideo];
        return;
    }
    [self pickVideo];
}

- (void)uploadSelectedVideo {
    if (!self.selectedVideoData.length || self.uploadingVideo) { return; }
    self.uploadingVideo = YES;
    self.uploadTrack.hidden = NO;
    self.uploadFill.frame = CGRectMake(0, 0, 0, 6);
    self.uploadLabel.text = @"上传中 0%";
    __weak typeof(self) weakSelf = self;
    CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
    LGUploadFileProgress(self.selectedVideoData, @"video.mp4", @"video/mp4", ^(double value) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        CGFloat width = self_.uploadTrack.bounds.size.width;
        self_.uploadFill.frame = CGRectMake(0, 0, width * value, 6);
        double elapsed = CFAbsoluteTimeGetCurrent() - start;
        double speed = elapsed > 0.3 ? (self_.selectedVideoData.length * value / elapsed) : 0;
        double remain = speed > 1 ? (self_.selectedVideoData.length * (1 - value) / speed) : 0;
        if (value >= 0.99) {
            self_.uploadLabel.text = @"已上传，等待服务器处理…";
            return;
        }
        NSString *eta = @"";
        if (remain > 0 && remain < 60) { eta = [NSString stringWithFormat:@" · 剩余 %.0f 秒", remain]; }
        else if (remain >= 60) { eta = [NSString stringWithFormat:@" · 剩余 %.0f 分", remain / 60]; }
        self_.uploadLabel.text = [NSString stringWithFormat:@"上传中 %.0f%%%@", value * 100, eta];
    }, ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.uploadingVideo = NO;
        if (!url.length) {
            NSString *reason = LGUploadLastError();
            self_.uploadLabel.text = reason.length ? reason : @"上传失败，点视频重新上传";
            self_.videoField.text = @"";
            return;
        }
        self_.videoField.text = url;
        self_.uploadFill.frame = CGRectMake(0, 0, self_.uploadTrack.bounds.size.width, 6);
        self_.uploadLabel.text = @"视频已上传到服务器";
    });
}
- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)pickImage {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)pickVideo {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        if (videoURL) {
            typeof(self) self_ = weakSelf;
            self_.videoField.text = @"";
            self_.videoPreview.image = nil;
            self_.videoHint.text = @"已选择视频 · 点击更换";
            self_.videoMeta.text = @"正在读取视频…";
            self_.uploadTrack.hidden = YES;
            self_.uploadLabel.text = @"";
            LGNormalizeVideoForUpload(videoURL, ^(NSData *data, NSString *error) {
                typeof(self) self2 = weakSelf;
                if (!self2) { return; }
                if (!data.length) {
                    self2.videoMeta.text = error.length ? error : @"视频读取失败";
                    self2.uploadLabel.text = self2.videoMeta.text;
                    return;
                }
                self2.selectedVideoData = data;
                self2.videoMeta.text = [NSString stringWithFormat:@"视频 %.1f MB · 正在读取封面", data.length / 1048576.0];
                dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:videoURL options:nil];
                    AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
                    gen.appliesPreferredTrackTransform = YES;
                    NSError *err = nil;
                    CGImageRef cg = [gen copyCGImageAtTime:kCMTimeZero actualTime:nil error:&err];
                    UIImage *thumb = cg ? [UIImage imageWithCGImage:cg] : nil;
                    if (cg) { CGImageRelease(cg); }
                    double duration = CMTimeGetSeconds(asset.duration);
                    dispatch_async(dispatch_get_main_queue(), ^{
                        typeof(self) self3 = weakSelf;
                        if (!self3) { return; }
                        self3.videoPreview.image = thumb;
                        self3.selectedDuration = duration > 0 ? duration : 0;
                        self3.videoMeta.text = [NSString stringWithFormat:@"视频 %.1f MB · %.0f 秒", data.length / 1048576.0, duration > 0 ? duration : 0];
                        [self3 uploadSelectedVideo];
                    });
                });
            });
            return;
        }
        if (image) {
            LGUploadImage(image, ^(NSString *url) {
                weakSelf.imageField.text = url;
                LGToast(@"配图已上传");
            });
        }
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)publishTapped {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"content"] = self.contentView.text ?: @"";
    body[@"visibility"] = self.visibility.selectedSegmentIndex == 0 ? @"public" : @"friends";
    NSString *image = [self.imageField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *video = [self.videoField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (self.uploadingVideo) { LGToast(@"视频还在上传，等进度条走完再发布"); return; }
    if (self.selectedVideoData.length && !video.length) { LGToast(@"视频还没上传成功，点视频区域重试"); return; }
    if (image.length) { body[@"image"] = image; }
    if (video.length) { body[@"video"] = @{@"url": video}; body[@"vdur"] = @(self.selectedDuration); }
    if (!image.length && !video.length && ![(NSString *)body[@"content"] length]) { LGToast(@"至少写点内容"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/moments" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || [json[@"ok"] isEqual:@NO]) {
                LGToast(error ? error.localizedDescription : STR(json[@"error"]));
                return;
            }
            LGToast(@"已发布");
            [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFeedLoaded" object:nil];
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

#pragma mark - 我的资料

@implementation ProfileEditViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"我的资料");
    CGFloat w = self.view.bounds.size.width;
    NSDictionary *user = [LGSession user];
    self.nameField = FIELD(CGRectMake(16, 110, w - 32, 44), @"昵称", NO);
    self.nameField.text = STR(user[@"name"]);
    [self.view addSubview:self.nameField];
    self.signField = FIELD(CGRectMake(16, 166, w - 32, 44), @"签名", NO);
    [self.view addSubview:self.signField];
    self.avatarField = FIELD(CGRectMake(16, 222, w - 132, 44), @"未选择头像（点右侧选头像）", NO);
    self.avatarField.enabled = NO;
    [self.view addSubview:self.avatarField];
    UIButton *pick = BTN(CGRectMake(w - 108, 222, 92, 44), @"选头像", self, @selector(pickAvatar));
    pick.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:pick];
    [self.view addSubview:FILLED(CGRectMake(16, 286, w - 32, 48), @"保存", self, @selector(saveTapped))];
    [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", LGMeId()] completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.signField.text = STR(row[@"signature"]);
            self.avatarField.text = STR(row[@"avatar"]);
            if (!self.nameField.text.length) { self.nameField.text = STR(row[@"name"]); }
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)pickAvatar {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *image = info[UIImagePickerControllerOriginalImage];
    __weak typeof(self) weakSelf = self;
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadImage(image, ^(NSString *url) { weakSelf.avatarField.text = url; LGToast(@"头像已上传"); });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = self.nameField.text ?: @"";
    body[@"signature"] = self.signField.text ?: @"";
    if (self.avatarField.text.length) { body[@"avatar"] = self.avatarField.text; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/profile" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) { LGToast(error.localizedDescription); return; }
            NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            if (user) { [LGSession saveToken:[LGSession token] user:user]; }
            LGToast(@"已保存");
            [weakSelf.navigationController popViewControllerAnimated:YES];
        });
    }];
}

@end

#pragma mark - 修改密码

@implementation ChangePasswordViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"修改密码");
    CGFloat w = self.view.bounds.size.width;
    self.oldField = FIELD(CGRectMake(16, 110, w - 32, 44), @"原密码", YES);
    [self.view addSubview:self.oldField];
    self.freshField = FIELD(CGRectMake(16, 166, w - 32, 44), @"新密码", YES);
    [self.view addSubview:self.freshField];
    [self.view addSubview:FILLED(CGRectMake(16, 230, w - 32, 48), @"保存", self, @selector(saveTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)saveTapped {
    if (self.freshField.text.length < 3) { LGToast(@"新密码至少 3 位"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/change_password" body:@{@"old_password": self.oldField.text ?: @"", @"new_password": self.freshField.text}
      completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"密码已修改"));
            if (!error && [json[@"ok"] isEqual:@YES]) { [weakSelf.navigationController popViewControllerAnimated:YES]; }
        });
    }];
}

@end

#pragma mark - 黑名单

@implementation BlockListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"黑名单");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 200));
    self.emptyLabel = LBL(CGRectMake(24, 140, w - 48, 40), @"黑名单是空的（在好友列表点「⋯」拉黑）", 13, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];
    [self loadBlocks];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)loadBlocks {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/blocks" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.blocks = [json[@"blocks"] isKindOfClass:[NSArray class]] ? json[@"blocks"] : @[];
        self_.emptyLabel.hidden = self_.blocks.count > 0;
        [self_.table reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.blocks.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"block"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"block"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSString *uid = STR(self.blocks[indexPath.row]);
    NSDictionary *user = [LGChatStore shared].people[uid];
    cell.textLabel.text = [NSString stringWithFormat:@"%@（UID %@）", STR(user[@"name"]).length ? STR(user[@"name"]) : @"用户", uid];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    UIButton *unblock = BTN(CGRectMake(tableView.bounds.size.width - 86, 14, 70, 34), @"解除", self, @selector(unblockTapped:));
    unblock.tag = [uid integerValue];
    unblock.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [cell.contentView addSubview:unblock];
    return cell;
}

- (void)unblockTapped:(UIButton *)sender {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/unblock" body:@{@"uid": @(sender.tag)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : @"已解除");
            [weakSelf loadBlocks];
        });
    }];
}

@end

#pragma mark - 签到

@implementation CheckinViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"每日签到");
    CGFloat w = self.view.bounds.size.width;
    self.statLabel = LBL(CGRectMake(16, 100, w - 32, 60), @"加载中…", 14, UIFontWeightRegular, M3OnSurface());
    self.statLabel.numberOfLines = 3;
    [self.view addSubview:self.statLabel];
    [self.view addSubview:FILLED(CGRectMake(16, 168, w - 32, 46), @"签到", self, @selector(checkinTapped))];
    [self.view addSubview:LBL(CGRectMake(16, 224, w - 32, 18), @"连续签到榜", 12, UIFontWeightSemibold, M3Variant())];
    self.table = LGAddTable(self, self, CGRectMake(0, 248, w, self.view.bounds.size.height - 248));
    self.table.rowHeight = 52;
    NSDictionary *cached = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"lg.checkin.cache"];
    if (cached) { [self renderCheckin:cached]; }
    [self loadData];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)renderCheckin:(NSDictionary *)checkin {
    self.statLabel.text = [NSString stringWithFormat:@"当前连续 %@ 天 · 最长 %@ 天 · 累计 %@ 次\n今天%@签到",
                           STR(checkin[@"streak"]), STR(checkin[@"best"]), STR(checkin[@"total"]),
                           [checkin[@"today"] boolValue] ? @"已" : @"还没"];
}

- (void)loadData {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/checkin_my" completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *checkin = [json[@"checkin"] isKindOfClass:[NSDictionary class]] ? json[@"checkin"] : @{};
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.statLabel.text = [NSString stringWithFormat:@"当前连续 %@ 天 · 最长 %@ 天 · 累计 %@ 次\n今天%@签到",
                                    STR(checkin[@"streak"]), STR(checkin[@"best"]), STR(checkin[@"total"]),
                                    [checkin[@"today"] boolValue] ? @"已" : @"还没"];
        });
    }];
    [LGAPI get:@"/checkin_rank" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            NSArray *rank = [json[@"rank"] isKindOfClass:[NSArray class]] ? json[@"rank"] : @[];
            self_.rank = rank;
            [self_.table reloadData];
        });
    }];
}

- (void)checkinTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/checkin" body:@{} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast([json[@"already"] boolValue] ? @"今天已经签过了" : @"签到成功");
            [weakSelf loadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rank.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"rank"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"rank"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.rank[indexPath.row];
    cell.textLabel.text = [NSString stringWithFormat:@"%ld. %@", (long)(indexPath.row + 1), STR(row[@"name"])];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"连续 %@ 天 · 累计 %@ 次", STR(row[@"streak"]), STR(row[@"total"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

@end

#pragma mark - 公告

@implementation AnnouncementViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"公告");
    CGFloat w = self.view.bounds.size.width;
    self.textView = [[UITextView alloc] initWithFrame:CGRectMake(16, 104, w - 32, 160)];
    self.textView.backgroundColor = M3Container();
    self.textView.textColor = M3OnSurface();
    self.textView.font = [UIFont systemFontOfSize:14];
    self.textView.editable = NO;
    self.textView.layer.cornerRadius = 16;
    self.textView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:self.textView];
    [LGAPI get:@"/announcement" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSDictionary *notice = [json[@"notice"] isKindOfClass:[NSDictionary class]] ? json[@"notice"] : @{};
            NSString *text = STR(notice[@"text"]);
            self.textView.text = text.length ? text : @"暂无公告";
        });
    }];

    self.editField = FIELD(CGRectMake(16, 282, w - 32, 44), @"管理员可在此发布公告", NO);
    [self.view addSubview:self.editField];
    [self.view addSubview:FILLED(CGRectMake(16, 340, w - 32, 46), @"发布公告（管理员）", self, @selector(setTapped))];
    [self.view addSubview:BTN(CGRectMake(16, 400, w - 32, 44), @"刷新", self, @selector(refreshTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)refreshTapped {
    [LGAPI get:@"/announcement" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSDictionary *notice = [json[@"notice"] isKindOfClass:[NSDictionary class]] ? json[@"notice"] : @{};
            NSString *text = STR(notice[@"text"]);
            self.textView.text = text.length ? text : @"暂无公告";
        });
    }];
}

- (void)setTapped {
    if (!self.editField.text.length) { LGToast(@"先写公告内容"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/announcement_set" body:@{@"text": self.editField.text, @"force": @NO} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : ([json[@"ok"] isEqual:@NO] ? STR(json[@"error"]) : @"已发布"));
            [weakSelf refreshTapped];
        });
    }];
}

@end

#pragma mark - 贡献者

static void LGRequestReload(void);
static void LGRefreshSeedFromAvatar(void);
static void LGFontRegisterAll(void);
static void LGViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated);
static IMP gOrigViewDidAppear;

#pragma mark - 液态玻璃诊断

@implementation GlassDiagnoseViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"液态玻璃诊断");
    CGFloat w = self.view.bounds.size.width;
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(12, 104, w - 24, self.view.bounds.size.height - 180)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont systemFontOfSize:11];
    text.editable = NO;
    text.layer.cornerRadius = 14;
    [self.view addSubview:text];
    text.text = [self buildReport];

    UIButton *copy = FILLED(CGRectMake(12, self.view.bounds.size.height - 66, (w - 36) / 2, 44), @"复制报告", self, @selector(copyTapped));
    [self.view addSubview:copy];
    UIButton *retry = BTN(CGRectMake(24 + (w - 36) / 2, self.view.bounds.size.height - 66, (w - 36) / 2, 44), @"重新扫描", self, @selector(rescan));
    retry.tag = 9601;
    [self.view addSubview:retry];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)rescan {
    UITextView *text = (UITextView *)[self.view.subviews firstObject];
    for (UIView *v in self.view.subviews) { if ([v isKindOfClass:[UITextView class]]) { text = (UITextView *)v; } }
    text.text = [self buildReport];
}

- (void)copyTapped {
    NSString *report = [self buildReport];
    [UIPasteboard generalPasteboard].string = report;
    LGToast(@"诊断报告已复制，发给开发者即可");
}

- (NSString *)buildReport {
    NSMutableString *out = [NSMutableString string];
    [out appendFormat:@"系统版本：%@\n", [[NSProcessInfo processInfo] operatingSystemVersionString]];
    [out appendFormat:@"探测结果：%@\n\n", LGGlassStatusText()];

    int count = objc_getClassList(NULL, 0);
    if (count <= 0) { [out appendString:@"无法枚举类\n"]; return out; }
    Class *classes = (__unsafe_unretained Class *)malloc(sizeof(Class) * count);
    if (!classes) { return out; }
    count = objc_getClassList(classes, count);
    NSMutableArray *hits = [NSMutableArray array];
    for (int i = 0; i < count; i++) {
        NSString *name = NSStringFromClass(classes[i]);
        if ([name rangeOfString:@"Glass" options:NSCaseInsensitiveSearch].location == NSNotFound &&
            [name rangeOfString:@"Liquid" options:NSCaseInsensitiveSearch].location == NSNotFound) { continue; }
        NSMutableString *line = [NSMutableString stringWithFormat:@"• %@", name];
        Class cls = classes[i];
        if ([cls respondsToSelector:NSSelectorFromString(@"effect")]) { [line appendString:@" [+effect]"]; }
        if ([cls respondsToSelector:NSSelectorFromString(@"effectWithStyle:")]) { [line appendString:@" [+effectWithStyle:]"]; }
        if ([NSStringFromClass(cls) rangeOfString:@"UIVisualEffect"].location != NSNotFound ||
            [cls isSubclassOfClass:[UIVisualEffect class]]) {
            @try {
                id obj = [[cls alloc] init];
                if (obj) { [line appendString:@" =可实例化"]; }
            } @catch (__unused NSException *e) { [line appendString:@" =init异常"]; }
        }
        [hits addObject:line];
    }
    free(classes);
    [out appendFormat:@"相关类共 %lu 个：\n", (unsigned long)hits.count];
    if (!hits.count) { [out appendString:@"（一个都没枚举到，说明系统里没有 Glass 相关类）\n"]; }
    for (NSString *line in hits) { [out appendFormat:@"%@\n", line]; }
    [out appendString:@"\n提示：把这段报告复制发给开发者，就能确定该用哪个类。"];
    return out;
}

@end

static void LGRefreshSeedFromAvatar(void) {
    if (!LGDynamicColor()) { return; }
    id sessionClass = NSClassFromString(@"LGSession");
    NSDictionary *user = (NSDictionary *)[sessionClass performSelector:@selector(user)];
    NSString *avatar = AbsoluteURL([user[@"avatar"] description]);
    if (!avatar.length) { return; }
    NSURL *url = [NSURL URLWithString:avatar];
    if (!url) { return; }
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.timeoutInterval = 10;
    [req setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
    [[[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (!data.length) { return; }
            UIImage *img = [UIImage imageWithData:data];
            if (!img) { return; }
            CGImageRef cg = img.CGImage;
            if (!cg) { return; }
            size_t w = 8, h = 8;
            unsigned char *pixels = calloc(w * h * 4, 1);
            CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
            CGContextRef ctx = CGBitmapContextCreate(pixels, w, h, 8, w * 4, space,
                                                     kCGImageAlphaPremultipliedLast);
            CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), cg);
            double rr = 0, gg = 0, bb = 0, count = 0;
            for (size_t i = 0; i < w * h; i++) {
                unsigned char a = pixels[i * 4 + 3];
                if (a < 200) { continue; }
                rr += pixels[i * 4]; gg += pixels[i * 4 + 1]; bb += pixels[i * 4 + 2]; count++;
            }
            CGContextRelease(ctx); CGColorSpaceRelease(space); free(pixels);
            if (count < 1) { return; }
            rr /= count; gg /= count; bb /= count;
            NSString *hex = [NSString stringWithFormat:@"#%02X%02X%02X",
                             (int)rr, (int)gg, (int)bb];
            dispatch_async(dispatch_get_main_queue(), ^{
                [[NSUserDefaults standardUserDefaults] setObject:hex forKey:@"lg.seed"];
                [[NSUserDefaults standardUserDefaults] synchronize];
                LGRequestReload();
            });
        }] resume];
}

static void LGRequestReload(void) {
    UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
    if (!window) { return; }
    window.semanticContentAttribute = [LGLanguage() isEqualToString:@"ar"]
        ? UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
    NSString *rootName = [LGSession token].length ? @"MainTabController" : @"AccountViewController";
    Class rootClass = NSClassFromString(rootName);
    UIViewController *root = rootClass ? [[rootClass alloc] init] : nil;
    if (!root) { return; }
    window.rootViewController = root;
    [UIView transitionWithView:window duration:0.28 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [window makeKeyAndVisible]; } completion:nil];
}

#pragma mark - 界面美化（底栏样式）

@implementation AppearanceViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"界面美化");
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 108, w - 32, 40),
                              @"主题、语言与底部导航栏样式，点击立即生效。",
                              12, UIFontWeightRegular, M3Variant())];
    UITableView *table = LGAddTable(self, self, CGRectMake(0, 152, w, self.view.bounds.size.height - 152));
    table.rowHeight = 66;
    self.table = table;
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)materialIconsToggle:(UISwitch *)sender {
    if (!sender.on) {
        [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"lg.matIcons"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self.table reloadData];
        LGRequestReload();
        return;
    }
    LGToast(@"正在下载 Material 图标库…");
    __weak typeof(self) weakSelf = self;
    LGDownloadMaterialIcons(^(BOOL ok) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!ok) {
            if (!LGMaterialIconsRegister()) {
                sender.on = NO;
                [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"lg.matIcons"];
                LGToast(@"图标库下载失败，请检查网络后重试");
                return;
            }
            LGToast(@"下载失败，已改用内置图标库");
        } else {
            LGToast(@"图标库已应用");
        }
        [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:@"lg.matIcons"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self_.table reloadData];
        LGRequestReload();
    });
}

- (void)dynamicToggle:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setInteger:sender.on ? 1 : 0 forKey:@"lg.dynamicColor"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    if (sender.on) { LGRefreshSeedFromAvatar(); }
    LGRequestReload();
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 5; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) { return LGT(@"主题"); }
    if (section == 1) { return LGT(@"语言"); }
    if (section == 2) { return @"设计语言"; }
    if (section == 3) { return @"图标风格"; }
    return @"底部导航栏";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) { return 4; }
    if (section == 1) { return 1; }
    if (section == 2) { return 2; }
    if (section == 3) { return 1; }
    return 10;
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    if ([view isKindOfClass:[UITableViewHeaderFooterView class]]) {
        UITableViewHeaderFooterView *header = (UITableViewHeaderFooterView *)view;
        header.textLabel.textColor = M3Variant();
        header.textLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        header.contentView.backgroundColor = [UIColor clearColor];
    }
}

- (NSArray *)barNames {
    return @[@"悬浮底栏", @"Flexible navigation bar", @"玻璃胶囊", @"极简下划线", @"圆角宽条",
             @"通栏下划线", @"极窄胶囊", @"高光玻璃条", @"卡片式", @"圆形按钮"];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"appearance"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"appearance"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        [UISwitch appearance].onTintColor = M3Primary();
        cell.detailTextLabel.textColor = M3Variant();
        cell.detailTextLabel.numberOfLines = 2;
    }
    NSInteger theme = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.theme"];
    if (indexPath.section == 0) {
        if (indexPath.row == 3) {
            cell.textLabel.text = @"动态取色（跟头像）";
            cell.detailTextLabel.text = @"从头像提取主色，重算整套 Material 配色";
            UISwitch *toggle = [[UISwitch alloc] init];
            toggle.onTintColor = M3Primary();
            toggle.on = LGDynamicColor();
            toggle.tag = 9100;
            [toggle addTarget:self action:@selector(dynamicToggle:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = toggle;
            cell.accessoryType = UITableViewCellAccessoryNone;
            return cell;
        }
        NSArray *names = @[LGT(@"跟随系统"), LGT(@"浅色"), LGT(@"深色")];
        cell.textLabel.text = names[indexPath.row];
        cell.detailTextLabel.text = @[@"自动跟随系统外观", @"始终使用浅色界面", @"始终使用深色界面"][indexPath.row];
        cell.accessoryType = (indexPath.row == theme) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        return cell;
    }
    if (indexPath.section == 1) {
        NSString *code = LGLanguage();
        NSDictionary *labels = @{@"zh-Hans": @"简体中文", @"zh-Hant": @"繁體中文", @"en": @"English",
                                 @"ja": @"日本語", @"ko": @"한국어", @"fr": @"Français",
                                 @"de": @"Deutsch", @"es": @"Español", @"ru": @"Русский", @"ar": @"العربية"};
        cell.textLabel.text = LGT(@"语言");
        cell.detailTextLabel.text = labels[code] ?: code;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    if (indexPath.section == 2) {
        NSInteger design = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.designM3"];
        cell.textLabel.text = indexPath.row == 0 ? @"系统原生（iOS）" : @"Material 3（全局）";
        cell.detailTextLabel.text = indexPath.row == 0
            ? @"胶囊按钮、圆角输入框、原生列表"
            : @"方块按钮、描边输入框、扁平大标题，整站切到 M3";
        cell.accessoryType = (indexPath.row == design) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        return cell;
    }
    if (indexPath.section == 3) {
        cell.textLabel.text = @"Material 3 图标";
        cell.detailTextLabel.text = LGMatIconsEnabled()
            ? @"已启用 · 使用的是 Material Icons 字体"
            : @"开启后自动下载图标库并替换全站图标";
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.onTintColor = M3Primary();
        toggle.on = LGMatIconsEnabled() && gMaterialIconsReady;
        [toggle addTarget:self action:@selector(materialIconsToggle:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        cell.accessoryType = UITableViewCellAccessoryNone;
        return cell;
    }
    NSInteger style = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.barStyle"];
    NSArray *descs = @[@"圆角胶囊、两侧留白、投影明显（默认）",
                       @"贴底通栏、毛玻璃背景、上圆角",
                       @"半透明磨砂胶囊、细描边、轻投影",
                       @"透明底只显图标，选中项底部一条短线",
                       @"加宽圆角条，选中项用方块高亮",
                       @"整条贴底、无圆角，选中项整格下划线",
                       @"更矮更窄的细胶囊，图标与文字都变小",
                       @"毛玻璃加顶部渐变高光，像一层薄玻璃",
                       @"透明底，每个 Tab 是独立小卡片",
                       @"只留圆形图标按钮，选中项套一个圆环"];
    cell.textLabel.text = ([self barNames])[indexPath.row];
    cell.detailTextLabel.text = descs[indexPath.row];
    cell.accessoryType = (indexPath.row == style) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (void)applyTheme:(NSInteger)theme {
    [[NSUserDefaults standardUserDefaults] setInteger:theme forKey:@"lg.theme"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    UIUserInterfaceStyle style = UIUserInterfaceStyleUnspecified;
    if (theme == 1) { style = UIUserInterfaceStyleLight; }
    else if (theme == 2) { style = UIUserInterfaceStyleDark; }
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        window.overrideUserInterfaceStyle = style;
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) {
        [self applyTheme:indexPath.row];
        [tableView reloadData];
        LGToast(@[LGT(@"跟随系统"), LGT(@"浅色"), LGT(@"深色")][indexPath.row]);
        return;
    }
    if (indexPath.section == 1) {
        LanguageViewController *page = [[LanguageViewController alloc] init];
        [self.navigationController pushViewController:page animated:YES];
        return;
    }
    if (indexPath.section == 0 && indexPath.row == 3) { return; }
    if (indexPath.section == 2) {
        [[NSUserDefaults standardUserDefaults] setInteger:indexPath.row forKey:@"lg.designM3"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [tableView reloadData];
        LGRequestReload();
        return;
    }
    if (indexPath.section == 3) { return; }
    if (indexPath.section != 4) { return; }
    [[NSUserDefaults standardUserDefaults] setInteger:indexPath.row forKey:@"lg.barStyle"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LGBarStyleChanged" object:nil];
    [tableView reloadData];
    LGToast([NSString stringWithFormat:@"已切换为 %@", ([self barNames])[indexPath.row]]);
}

@end

#pragma mark - 语言选择

@implementation LanguageViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"语言");
    CGFloat w = self.view.bounds.size.width;
    UITableView *table = LGAddTable(self, self, CGRectMake(0, 104, w, self.view.bounds.size.height - 104));
    table.rowHeight = 64;
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSArray *)languageCodes {
    return @[@"zh-Hans", @"zh-Hant", @"en", @"ja", @"ko", @"fr", @"de", @"es", @"ru", @"ar"];
}

- (NSArray *)languageNames {
    return @[@"简体中文", @"繁體中文", @"English", @"日本語", @"한국어",
             @"Français", @"Deutsch", @"Español", @"Русский", @"العربية"];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return 10; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"lang"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"lang"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSArray *codes = self.languageCodes;
    NSArray *names = self.languageNames;
    NSString *code = LGLanguage();
    cell.textLabel.text = names[indexPath.row];
    cell.detailTextLabel.text = codes[indexPath.row];
    cell.accessoryType = [code isEqualToString:codes[indexPath.row]] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray *codes = self.languageCodes;
    NSString *code = codes[indexPath.row];
    [[NSUserDefaults standardUserDefaults] setObject:code forKey:@"lg.lang"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [tableView reloadData];
    LGRequestReload();
}

@end

#pragma mark - 字体（上传 / 全局切换）

static NSString *LGSelectedFont(void) { return [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.fontName"] ?: @""; }

static void LGFontRegisterAll(void) {
    NSArray *files = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFiles"] ?: @[];
    for (NSString *path in files) {
        if (![[NSFileManager defaultManager] fileExistsAtPath:path]) { continue; }
        CTFontManagerRegisterFontsForURL((__bridge CFURLRef)[NSURL fileURLWithPath:path], kCTFontManagerScopeProcess, NULL);
    }
}

static NSString *LGResolveFontName(NSString *family) {
    if (!family.length) { return @""; }
    if ([UIFont fontWithName:family size:12]) { return family; }
    for (NSString *name in [UIFont fontNamesForFamilyName:family]) {
        if ([UIFont fontWithName:name size:12]) { return name; }
    }
    return @"";
}

static UIFont *LGStyledFont(UIFont *base) {
    NSString *family = LGSelectedFont();
    if (!family.length || !base) { return base; }
    NSString *resolved = LGResolveFontName(family);
    if (!resolved.length) { return base; }
    return [UIFont fontWithName:resolved size:base.pointSize] ?: base;
}

static void LGApplyFontToView(UIView *view) {
    if (!LGSelectedFont().length) { return; }
    if ([view isKindOfClass:[UILabel class]]) { ((UILabel *)view).font = LGStyledFont(((UILabel *)view).font); }
    else if ([view isKindOfClass:[UITextField class]]) { ((UITextField *)view).font = LGStyledFont(((UITextField *)view).font); }
    else if ([view isKindOfClass:[UITextView class]]) { ((UITextView *)view).font = LGStyledFont(((UITextView *)view).font); }
    else if ([view isKindOfClass:[UIButton class]]) { ((UIButton *)view).titleLabel.font = LGStyledFont(((UIButton *)view).titleLabel.font); }
    for (UIView *sub in view.subviews) { LGApplyFontToView(sub); }
}

static IMP gOrigViewDidAppear = NULL;
static void LGViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated) {
    ((void (*)(id, SEL, BOOL))gOrigViewDidAppear)(self, _cmd, animated);
    LGApplyFontToView(self.view);
}

@implementation FontSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"更换字体");
    CGFloat w = self.view.bounds.size.width;
    [self.view addSubview:LBL(CGRectMake(16, 104, w - 32, 40),
                              @"上传 .ttf / .otf 字体文件后即可全 App 切换；随时可恢复系统字体。",
                              12, UIFontWeightRegular, M3Variant())];
    self.preview = LBL(CGRectMake(16, 148, w - 32, 44), @"预览：Luma 聊天 字体效果 0123 ABCabc",
                       20, UIFontWeightRegular, M3OnSurface());
    self.preview.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.preview];
    self.table = LGAddTable(self, self, CGRectMake(0, 200, w, self.view.bounds.size.height - 200));
    self.table.rowHeight = 56;
    [self.view addSubview:FILLED(CGRectMake(16, self.view.bounds.size.height - 62, (w - 44) / 2, 46), @"上传字体", self, @selector(uploadTapped))];
    [self.view addSubview:BTN(CGRectMake(36 + (w - 44) / 2, self.view.bounds.size.height - 62, (w - 44) / 2, 46), @"恢复系统字体", self, @selector(resetTapped))];
    [self reloadFonts];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)reloadFonts {
    NSArray *installed = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFamilies"] ?: @[];
    BOOL hasCustom = LGSelectedFont().length > 0;
    NSMutableArray *rows = [NSMutableArray array];
    [rows addObject:@{@"title": @"系统默认", @"value": @"", @"checked": @(!hasCustom)}];
    for (NSString *family in installed) {
        [rows addObject:@{@"title": family, @"value": family, @"checked": @([LGSelectedFont() isEqualToString:family])}];
    }
    self.fonts = rows;
    [self.table reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.fonts.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"font"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"font"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
    }
    NSDictionary *row = self.fonts[indexPath.row];
    cell.textLabel.text = STR(row[@"title"]);
    cell.accessoryType = [row[@"checked"] boolValue] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    NSString *resolved = LGResolveFontName(STR(row[@"value"]));
    cell.textLabel.font = resolved.length ? ([UIFont fontWithName:resolved size:15] ?: [UIFont systemFontOfSize:15])
                                         : [UIFont systemFontOfSize:15];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *family = STR(self.fonts[indexPath.row][@"value"]);
    if (family.length && !LGResolveFontName(family).length) {
        LGToast(@"这个字体没有注册成功，请重新上传字体文件");
        return;
    }
    if (family.length) { [[NSUserDefaults standardUserDefaults] setObject:family forKey:@"lg.fontName"]; }
    else { [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"lg.fontName"]; }
    [[NSUserDefaults standardUserDefaults] synchronize];
    NSString *resolved = LGResolveFontName(family);
    self.preview.font = resolved.length ? ([UIFont fontWithName:resolved size:20] ?: [UIFont systemFontOfSize:20])
                                       : [UIFont systemFontOfSize:20];
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        LGApplyFontToView(window);
        [window setNeedsLayout];
        [window layoutIfNeeded];
    }
    [self.table reloadData];
    LGToast(family.length ? [NSString stringWithFormat:@"已切换到 %@", family] : @"已恢复系统字体");
}

- (void)uploadTapped {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[@"public.data"] inMode:UIDocumentPickerModeImport];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) { return; }
    NSString *ext = url.pathExtension.lowercaseString;
    if (!([ext isEqualToString:@"ttf"] || [ext isEqualToString:@"otf"] || [ext isEqualToString:@"ttc"])) {
        LGToast(@"只支持 ttf / otf / ttc 字体文件");
        return;
    }
    NSString *dir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dst = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"font-%@.%@", [[NSUUID UUID] UUIDString], ext]];
    NSError *copyError = nil;
    [[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:dst] error:&copyError];
    if (copyError) { LGToast(@"复制失败，请重试"); return; }
    NSArray *before = [UIFont familyNames];
    CFErrorRef cfError = NULL;
    BOOL ok = CTFontManagerRegisterFontsForURL((__bridge CFURLRef)[NSURL fileURLWithPath:dst], kCTFontManagerScopeProcess, &cfError);
    if (!ok) { LGToast(@"字体注册失败，文件可能损坏"); return; }
    NSMutableArray *newFamilies = [NSMutableArray array];
    for (NSString *family in [UIFont familyNames]) { if (![before containsObject:family]) { [newFamilies addObject:family]; } }
    NSMutableArray *stored = [[[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFamilies"] mutableCopy] ?: [NSMutableArray array];
    for (NSString *family in newFamilies) { if (![stored containsObject:family]) { [stored addObject:family]; } }
    [[NSUserDefaults standardUserDefaults] setObject:stored forKey:@"lg.fontFamilies"];
    NSMutableArray *files = [[[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFiles"] mutableCopy] ?: [NSMutableArray array];
    if (![files containsObject:dst]) { [files addObject:dst]; }
    [[NSUserDefaults standardUserDefaults] setObject:files forKey:@"lg.fontFiles"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self reloadFonts];
    LGToast(newFamilies.count ? [NSString stringWithFormat:@"已安装：%@", newFamilies.firstObject] : @"字体已安装");
}

@end

@interface SpeedTestViewController : UIViewController <UITableViewDataSource>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) UIButton *runButton;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) NSUInteger downloadBytes;
@property (nonatomic, assign) NSInteger downloadRequests;
@property (nonatomic, assign) CFAbsoluteTime downloadStart;
@end

@implementation SpeedTestViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"网络诊断");
    self.rows = [@[
        @{@"name": @"服务器可达", @"value": @"未测试"},
        @{@"name": @"HTTP 状态", @"value": @"—"},
        @{@"name": @"平均延迟", @"value": @"—"},
        @{@"name": @"最低 / 最高", @"value": @"—"},
        @{@"name": @"抖动", @"value": @"—"},
        @{@"name": @"下载速度", @"value": @"—"},
        @{@"name": @"本次样本", @"value": @"—"}
    ] mutableCopy];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.runButton = FILLED(CGRectMake(20, h - 74 - self.view.safeAreaInsets.bottom, w - 40, 50),
                            @"开始测试", self, @selector(runTapped));
    [self.view addSubview:self.runButton];
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, h - 100 - 90 - self.view.safeAreaInsets.bottom));
    self.table.rowHeight = 60;
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rows.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"speed"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"speed"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Primary();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    NSDictionary *row = self.rows[indexPath.row];
    cell.textLabel.text = row[@"name"];
    cell.detailTextLabel.text = row[@"value"];
    return cell;
}

- (void)setValue:(NSString *)value at:(NSInteger)index {
    NSMutableDictionary *row = [self.rows[index] mutableCopy];
    row[@"value"] = value ?: @"—";
    self.rows[index] = row;
    [self.table reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:index inSection:0]]
                       withRowAnimation:UITableViewRowAnimationNone];
}

- (void)runTapped {
    if (self.running) { return; }
    self.running = YES;
    [self.runButton setTitle:@"测试中…" forState:UIControlStateNormal];
    [self setValue:@"连接中" at:0];
    [self setValue:@"—" at:1];
    [self setValue:@"测量中" at:2];
    [self setValue:@"—" at:3];
    [self setValue:@"—" at:4];
    [self setValue:@"测量中" at:5];
    [self setValue:@"—" at:6];

    NSMutableArray *samples = [NSMutableArray array];
    __weak typeof(self) weakSelf = self;
    [self pingRound:0 samples:samples finish:^(double minMs, double maxMs, double avgMs) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (avgMs <= 0) {
            [self_ setValue:@"不可达" at:0];
            [self_ setValue:@"—" at:2];
            [self_ finishTest];
            return;
        }
        [self_ setValue:[NSString stringWithFormat:@"正常（%d 次响应）", (int)samples.count] at:0];
        [self_ setValue:[NSString stringWithFormat:@"%.0f ms", avgMs] at:2];
        [self_ setValue:[NSString stringWithFormat:@"%.0f / %.0f ms", minMs, maxMs] at:3];
        double jitter = 0;
        if (samples.count > 1) {
            for (NSNumber *value in samples) { jitter += fabs([value doubleValue] - avgMs); }
            jitter /= samples.count;
        }
        [self_ setValue:[NSString stringWithFormat:@"%.0f ms", jitter] at:4];
        [self_ downloadTest];
    }];
}

- (void)pingRound:(NSInteger)round samples:(NSMutableArray *)samples finish:(void (^)(double, double, double))finish {
    if (round >= 5) {
        if (!samples.count) { finish(0, 0, 0); return; }
        double minV = [[samples valueForKeyPath:@"@min.doubleValue"] doubleValue];
        double maxV = [[samples valueForKeyPath:@"@max.doubleValue"] doubleValue];
        double avgV = [[samples valueForKeyPath:@"@avg.doubleValue"] doubleValue];
        finish(minV, maxV, avgV);
        return;
    }
    NSString *url = [kAPIBase stringByAppendingString:@"/announcement"];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    request.timeoutInterval = 8;
    request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    [request setValue:LGClientKey forHTTPHeaderField:@"X-OVO-Client"];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
    [request setValue:@"close" forHTTPHeaderField:@"Connection"];
    CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
    __weak typeof(self) weakSelf = self;
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    config.URLCache = nil;
    config.HTTPShouldUsePipelining = NO;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    NSURLSessionDataTask *task = [session dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            double cost = (CFAbsoluteTimeGetCurrent() - start) * 1000;
            typeof(self) self_ = weakSelf;
            NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]]
                ? ((NSHTTPURLResponse *)response).statusCode : 0;
            NSString *host = [(NSHTTPURLResponse *)response URL].host;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!error && status > 0) {
                    [samples addObject:@(cost)];
                    [self_ setValue:[NSString stringWithFormat:@"HTTP %ld · %@", (long)status, host.length ? host : @"chatluo.rf.gd"] at:1];
                }
                [self_ pingRound:round + 1 samples:samples finish:finish];
            });
            [session finishTasksAndInvalidate];
        }];
    [task resume];
}

- (void)downloadTest {
    self.downloadBytes = 0;
    self.downloadRequests = 0;
    self.downloadStart = 0;
    [self downloadStep:0];
}

- (void)downloadStep:(NSInteger)step {
    if (step >= 12 || self.downloadBytes >= 400 * 1024 ||
        (self.downloadStart > 0 && CFAbsoluteTimeGetCurrent() - self.downloadStart > 7)) {
        [self finishDownload];
        return;
    }
    NSString *path = (step % 2 == 0) ? @"/announcement" : @"/sticker_list";
    NSString *url = [NSString stringWithFormat:@"%@%@%@cb=%ld", kAPIBase, path,
                     [path rangeOfString:@"?"].location == NSNotFound ? @"?" : @"&",
                     (long)([[NSDate date] timeIntervalSince1970] * 1000) + step];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    request.timeoutInterval = 12;
    request.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://chatluo.rf.gd/" forHTTPHeaderField:@"Referer"];
    __weak typeof(self) weakSelf = self;
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    config.URLCache = nil;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    NSURLSessionDataTask *task = [session dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!error && data.length) {
                    if (self_.downloadStart <= 0) { self_.downloadStart = CFAbsoluteTimeGetCurrent(); }
                    self_.downloadBytes += data.length;
                    self_.downloadRequests += 1;
                    double elapsed = CFAbsoluteTimeGetCurrent() - self_.downloadStart;
                    if (elapsed > 0.15) {
                        double kbps = (self_.downloadBytes / 1024.0) / elapsed;
                        [self_ setValue:[NSString stringWithFormat:@"%.0f KB/s", kbps] at:5];
                        [self_ setValue:[NSString stringWithFormat:@"%lu 次请求 · %.0f KB · %.1f 秒",
                                      (unsigned long)self_.downloadRequests,
                                      self_.downloadBytes / 1024.0, elapsed] at:6];
                    }
                }
                [session finishTasksAndInvalidate];
                [self_ downloadStep:step + 1];
            });
        }];
    [task resume];
}

- (void)finishDownload {
    if (self.downloadBytes < 1024 || self.downloadStart <= 0) {
        [self setValue:@"未能测出（样本不足或超时）" at:5];
        [self setValue:@"0 KB" at:6];
    } else {
        double elapsed = CFAbsoluteTimeGetCurrent() - self.downloadStart;
        double kbps = (self.downloadBytes / 1024.0) / MAX(elapsed, 0.2);
        [self setValue:[NSString stringWithFormat:@"%.0f KB/s", kbps] at:5];
        NSString *note = self.downloadBytes < 60000 ? @"（站点接口较小，仅供参考）" : @"";
        [self setValue:[NSString stringWithFormat:@"%lu 次请求 · %.0f KB%@",
                      (unsigned long)self.downloadRequests, self.downloadBytes / 1024.0, note] at:6];
    }
    [self finishTest];
}

- (void)finishTest {
    self.running = NO;
    [self.runButton setTitle:@"重新测试" forState:UIControlStateNormal];
}

@end

static unsigned long long LGDirectorySize(NSString *path) {
    NSFileManager *manager = [NSFileManager defaultManager];
    if (![manager fileExistsAtPath:path]) { return 0; }
    unsigned long long total = 0;
    NSDirectoryEnumerator *enumerator = [manager enumeratorAtPath:path];
    for (NSString *file in enumerator) {
        NSString *full = [path stringByAppendingPathComponent:file];
        NSDictionary *attrs = [manager attributesOfItemAtPath:full error:nil];
        if ([[attrs fileType] isEqualToString:NSFileTypeRegular]) {
            total += [attrs fileSize];
        }
    }
    return total;
}

static NSString *LGSizeText(unsigned long long bytes) {
    if (bytes >= 1024ULL * 1024ULL * 1024ULL) {
        return [NSString stringWithFormat:@"%.2f GB", bytes / 1024.0 / 1024.0 / 1024.0];
    }
    if (bytes >= 1024ULL * 1024ULL) {
        return [NSString stringWithFormat:@"%.1f MB", bytes / 1024.0 / 1024.0];
    }
    if (bytes >= 1024ULL) { return [NSString stringWithFormat:@"%.0f KB", bytes / 1024.0]; }
    return [NSString stringWithFormat:@"%llu B", bytes];
}

static NSString *LGChatMediaDir(void) {
    NSString *base = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
    return [base stringByAppendingPathComponent:@"LGMedia"];
}

@interface StorageViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, assign) unsigned long long cacheSize;
@property (nonatomic, assign) unsigned long long mediaSize;
@property (nonatomic, assign) unsigned long long dbSize;
@end

@implementation StorageViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"相册与存储空间");
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.rows = [@[
        @{@"name": @"临时缓存", @"value": @"计算中…"},
        @{@"name": @"聊天媒体（图片/视频/语音）", @"value": @"计算中…"},
        @{@"name": @"聊天记录", @"value": @"计算中…"},
        @{@"name": @"合计占用", @"value": @"计算中…"}
    ] mutableCopy];
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, 220));
    self.table.rowHeight = 58;
    self.table.scrollEnabled = NO;

    UIButton *clearCache = FILLED(CGRectMake(20, 336, w - 40, 48), @"清理缓存", self, @selector(clearCacheTapped));
    [self.view addSubview:clearCache];
    UIButton *clearChat = BTN(CGRectMake(20, 396, w - 40, 48), @"清理全部聊天记录", self, @selector(clearChatTapped));
    clearChat.backgroundColor = [UIColor colorWithRed:0.96 green:0.26 blue:0.30 alpha:1.0];
    [clearChat setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.view addSubview:clearChat];
    [self.view addSubview:LBL(CGRectMake(20, 456, w - 40, 60),
                              @"清理缓存只删除图片、视频、表情的临时缓存，聊天文字不会丢失；清理聊天记录会删除本机的全部会话与媒体，服务器上的消息不受影响。",
                              12, UIFontWeightRegular, M3Variant())];
    (void)h;
    [self refreshSizes];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rows.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"storage"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"storage"];
        cell.backgroundColor = M3Container();
        cell.textLabel.textColor = M3OnSurface();
        cell.textLabel.font = [UIFont systemFontOfSize:14];
        cell.detailTextLabel.textColor = M3Primary();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    NSDictionary *row = self.rows[indexPath.row];
    cell.textLabel.text = row[@"name"];
    cell.detailTextLabel.text = row[@"value"];
    return cell;
}

- (void)refreshSizes {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        unsigned long long cache = LGDirectorySize(NSTemporaryDirectory());
        NSString *base = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
        cache += LGDirectorySize([base stringByAppendingPathComponent:@"com.hackemist.SDWebImageCache.default"]);
        unsigned long long media = LGDirectorySize(LGChatMediaDir());
        NSData *chatData = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.chat.convs"];
        unsigned long long db = chatData.length;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.cacheSize = cache;
            self.mediaSize = media;
            self.dbSize = db;
            [self applyRows];
        });
    });
}

- (void)applyRows {
    NSArray *values = @[LGSizeText(self.cacheSize), LGSizeText(self.mediaSize), LGSizeText(self.dbSize),
                        LGSizeText(self.cacheSize + self.mediaSize + self.dbSize)];
    NSMutableArray *fresh = [NSMutableArray array];
    for (NSInteger i = 0; i < values.count; i++) {
        NSMutableDictionary *row = [self.rows[i] mutableCopy];
        row[@"value"] = values[i];
        [fresh addObject:row];
    }
    self.rows = fresh;
    [self.table reloadData];
}

- (void)clearCacheTapped {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"清理缓存"
                                                                  message:@"只删除图片、视频、表情的临时缓存，聊天记录不会受影响。清理后媒体需要重新下载。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"清理" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSFileManager *manager = [NSFileManager defaultManager];
        NSString *base = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
        NSString *tmp = NSTemporaryDirectory();
        for (NSString *file in [manager contentsOfDirectoryAtPath:tmp error:nil]) {
            if ([file hasPrefix:@"lg-upload"] || [file hasPrefix:@"lg_voice"]) {
                [manager removeItemAtPath:[tmp stringByAppendingPathComponent:file] error:nil];
            }
        }
        NSString *webCache = [base stringByAppendingPathComponent:@"com.hackemist.SDWebImageCache.default"];
        [manager removeItemAtPath:webCache error:nil];
        [LGMedia cancelFor:@""];
        LGToast(@"缓存已清理");
        [self refreshSizes];
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)clearChatTapped {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"清理全部聊天记录"
                                                                  message:@"将删除本机的所有会话、文字、图片、视频与语音。服务器上的消息不会被删除，重新登录后仍可拉取。此操作不可撤销。"
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"全部删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        LGChatStore *store = [LGChatStore shared];
        [store.conversations removeAllObjects];
        store.requests = @[];
        [store save];
        [[NSFileManager defaultManager] removeItemAtPath:LGChatMediaDir() error:nil];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LGChatDidChange" object:nil];
        LGToast(@"聊天记录已清理");
        [self refreshSizes];
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}

@end

@interface LGBiliView : UIView
@end

@implementation LGBiliView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.984 green:0.447 blue:0.600 alpha:1.0];
        self.layer.cornerRadius = 9;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.opaque = NO;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextSetLineWidth(ctx, 2.0);
    
    CGRect tv = CGRectInset(rect, 6.5, 12.0);
    tv.size.height = rect.size.height - 19.0;
    UIBezierPath *box = [UIBezierPath bezierPathWithRoundedRect:tv cornerRadius:3.5];
    CGContextAddPath(ctx, box.CGPath);
    CGContextStrokePath(ctx);
    
    CGPoint top = CGPointMake(CGRectGetMidX(tv), CGRectGetMinY(tv));
    CGContextMoveToPoint(ctx, top.x, top.y);
    CGContextAddLineToPoint(ctx, top.x - 6, top.y - 6);
    CGContextMoveToPoint(ctx, top.x, top.y);
    CGContextAddLineToPoint(ctx, top.x + 6, top.y - 6);
    CGContextStrokePath(ctx);
    
    CGContextSetFillColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(CGRectGetMidX(tv) - 6.5, CGRectGetMidY(tv) - 1.6, 3.4, 3.4));
    CGContextFillEllipseInRect(ctx, CGRectMake(CGRectGetMidX(tv) + 3.0, CGRectGetMidY(tv) - 1.6, 3.4, 3.4));
    
    CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextSetLineWidth(ctx, 1.4);
    CGContextAddArc(ctx, CGRectGetMidX(tv), CGRectGetMidY(tv) + 1.5, 4.2, 0.25, M_PI - 0.25, NO);
    CGContextStrokePath(ctx);
}

@end

@implementation AboutViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"关于");
    CGFloat w = self.view.bounds.size.width;

    UILabel *logo = LBL(CGRectMake(0, 120, w, 40), @"ovo-chatslo", 28, UIFontWeightBold, M3Primary());
    logo.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:logo];

    NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    UILabel *sub = LBL(CGRectMake(0, 166, w, 22), [NSString stringWithFormat:@"版本 %@", version.length ? version : @"1.0"], 13, UIFontWeightRegular, M3Variant());
    sub.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:sub];

    UILabel *desc = LBL(CGRectMake(24, 220, w - 48, 60),
                        @"聊天、视频号与动态一体的客户端。\n使用中遇到问题，欢迎进官方 QQ 群反馈。",
                        13, UIFontWeightRegular, M3OnSurface());
    desc.numberOfLines = 0;
    [self.view addSubview:desc];

    UIButton *qq = FILLED(CGRectMake(24, 320, w - 48, 50), @"进入 QQ 群（1125435355）", self, @selector(qqTapped));
    [self.view addSubview:qq];

    UILabel *tip = LBL(CGRectMake(24, 382, w - 48, 40), @"点上方按钮会拉起 QQ 并打开群 1125435355；未安装 QQ 时会提示你先安装。", 12, UIFontWeightRegular, M3Variant());
    tip.numberOfLines = 0;
    [self.view addSubview:tip];

    UILabel *authorCaption = LBL(CGRectMake(24, 438, w - 48, 18), @"作者", 12, UIFontWeightSemibold, M3Variant());
    [self.view addSubview:authorCaption];

    UIButton *author = [UIButton buttonWithType:UIButtonTypeCustom];
    author.frame = CGRectMake(24, 462, w - 48, 64);
    author.backgroundColor = M3Container();
    author.layer.cornerRadius = 18;
    author.layer.cornerCurve = kCACornerCurveContinuous;
    author.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [author addTarget:self action:@selector(biliTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:author];

    UIImageView *biliBadge = [[UIImageView alloc] initWithFrame:CGRectMake(14, 15, 34, 34)];
    biliBadge.backgroundColor = [UIColor colorWithRed:0.984 green:0.447 blue:0.600 alpha:1.0];
    biliBadge.layer.cornerRadius = 9;
    biliBadge.layer.cornerCurve = kCACornerCurveContinuous;
    biliBadge.clipsToBounds = YES;
    biliBadge.contentMode = UIViewContentModeScaleAspectFill;
    biliBadge.userInteractionEnabled = NO;
    NSString *biliAvatar = @"https://i0.hdslb.com/bfs/face/7e8808f3f3b4282f60c9b83c77ceae3eeb9d235f.jpg@168w_168h_1c.webp";
    UIImage *biliLocal = [UIImage imageNamed:@"BiliAvatar.png"];
    if (!biliLocal) {
        NSString *path = [[NSBundle mainBundle] pathForResource:@"BiliAvatar" ofType:@"png"];
        if (path.length) { biliLocal = [UIImage imageWithContentsOfFile:path]; }
    }
    biliBadge.image = biliLocal;
    [LGMedia imageFor:biliAvatar completion:^(UIImage *img) {
        if (img) { biliBadge.image = img; }
    }];
    [author addSubview:biliBadge];

    UILabel *authorName = LBL(CGRectMake(60, 12, w - 130, 24), @"活在空气里的小鱼", 16, UIFontWeightSemibold, M3OnSurface());
    authorName.userInteractionEnabled = NO;
    [author addSubview:authorName];
    UILabel *authorDesc = LBL(CGRectMake(60, 34, w - 130, 18), @"B 站主页 · 点击打开", 12, UIFontWeightRegular, M3Variant());
    authorDesc.userInteractionEnabled = NO;
    [author addSubview:authorDesc];
    UIImageView *chev = [[UIImageView alloc] initWithFrame:CGRectMake(w - 48 - 30, 23, 18, 18)];
    chev.image = LGIconImage(@"chevron.right", 16);
    chev.tintColor = M3Variant();
    chev.userInteractionEnabled = NO;
    [author addSubview:chev];

    UIButton *afdian = [UIButton buttonWithType:UIButtonTypeCustom];
    afdian.frame = CGRectMake(24, 540, w - 48, 50);
    afdian.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    afdian.layer.cornerRadius = 16;
    afdian.layer.cornerCurve = kCACornerCurveContinuous;
    [afdian setTitle:@"⚡ 发电支持作者" forState:UIControlStateNormal];
    [afdian setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    afdian.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [afdian addTarget:self action:@selector(afdianTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:afdian];
    UILabel *afdianTip = LBL(CGRectMake(24, 598, w - 48, 20), @"爱发电 · afdian.com/a/rswmovo", 12, UIFontWeightRegular, M3Variant());
    afdianTip.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:afdianTip];
}

- (void)afdianTapped {
    NSURL *url = [NSURL URLWithString:@"https://afdian.com/a/rswmovo"];
    if (url) { [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil]; }
}

- (void)biliTapped {
    NSURL *url = [NSURL URLWithString:@"https://bili2233.cn/CZLAUxH"];
    if (!url) { return; }
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)qqTapped {
    NSString *group = @"1125435355";
    
    NSArray *candidates = @[
        [NSString stringWithFormat:@"mqqapi://card/show_pslcard?src_type=internal&version=1&uin=%@&card_type=group&source=qrcode", group],
        [NSString stringWithFormat:@"mqqapi://card/show_pslcard?src_type=internal&version=1&uin=%@&card_type=group", group],
        [NSString stringWithFormat:@"mqq://card/show_pslcard?uin=%@&card_type=group", group],
        [NSString stringWithFormat:@"mqqwpa://im/chat?uin=%@", group]
    ];
    __weak typeof(self) weakSelf = self;
    for (NSString *text in candidates) {
        NSURL *url = [NSURL URLWithString:text];
        BOOL can = [[UIApplication sharedApplication] canOpenURL:url];
        if (!can) { continue; }
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:^(BOOL success) {
            if (success) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf showQQFallback:group]; });
        }];
        return;
    }
    
    NSURL *url = [NSURL URLWithString:candidates.firstObject];
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:^(BOOL success) {
        if (!success) { dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf showQQFallback:group]; }); }
    }];
}

- (void)showQQFallback:(NSString *)group {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"打开 QQ 加入群"
                                                                   message:[NSString stringWithFormat:@"没能在 QQ 里自动打开群卡片。请在 QQ 里搜索群号 %@ 加入，或复制群号后粘贴到 QQ 搜索框。", group]
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"复制群号" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [UIPasteboard generalPasteboard].string = group;
        LGToast(@"群号已复制");
    }]];
    UIAlertAction *open = [UIAlertAction actionWithTitle:@"打开 QQ" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSURL *qq = [NSURL URLWithString:@"mqq://"];
        [[UIApplication sharedApplication] openURL:qq options:@{} completionHandler:nil];
    }];
    [alert addAction:open];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

@implementation ContributorsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"贡献者");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.status = LBL(CGRectMake(16, 160, self.view.bounds.size.width - 32, 60), @"加载中…", 13, UIFontWeightRegular, M3Variant());
    self.status.textAlignment = NSTextAlignmentCenter;
    self.status.numberOfLines = 0;
    self.status.userInteractionEnabled = YES;
    [self.status addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(retryTapped)]];
    [self.view addSubview:self.status];
    [self loadContributors];
}

- (void)loadContributors {
    self.status.text = @"加载中…";
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/contributors" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
                self_.items = @[];
                self_.status.text = [NSString stringWithFormat:@"加载失败：%@\n点这里重试", reason.length ? reason : @"网络异常"];
                [self_.table reloadData];
                return;
            }
            self_.items = [json[@"list"] isKindOfClass:[NSArray class]] ? json[@"list"] : @[];
            self_.status.text = self_.items.count ? @"" : @"还没有贡献者";
            [self_.table reloadData];
        });
    }];
}

- (void)retryTapped { [self loadContributors]; }

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"contrib"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"contrib"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(row[@"tag"]), STR(row[@"bio"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    NSString *avatar = AbsoluteURL(row[@"avatar"]);
    if (avatar.length) { [LGMedia imageFor:avatar completion:^(UIImage *img) { if (img) { cell.imageView.image = img; [cell setNeedsLayout]; } }]; }
    return cell;
}

@end

#pragma mark - 插件

@implementation PluginsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"插件广场");
    CGFloat w = self.view.bounds.size.width;
    self.mode = 0;
    UISegmentedControl *segment = [[UISegmentedControl alloc] initWithItems:@[@"广场", @"我的"]];
    segment.frame = CGRectMake(16, 100, 160, 32);
    segment.selectedSegmentIndex = 0;
    [segment addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:segment];
    UIButton *upload = BTN(CGRectMake(w - 100, 100, 84, 32), @"上传插件", self, @selector(uploadTapped));
    upload.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.view addSubview:upload];
    self.table = LGAddTable(self, self, CGRectMake(0, 144, w, self.view.bounds.size.height - 144));
    [self loadMode];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)segmentChanged:(UISegmentedControl *)sender {
    self.mode = sender.selectedSegmentIndex;
    [self loadMode];
}

- (void)loadMode {
    NSString *path = self.mode == 0 ? @"/plugin_list" : @"/plugin_mine";
    __weak typeof(self) weakSelf = self;
    [LGAPI get:path completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.items = [json[@"plugins"] isKindOfClass:[NSArray class]] ? json[@"plugins"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"plugin"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"plugin"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · v%@ · %@", STR(row[@"author"]), STR(row[@"version"]), STR(row[@"desc"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = self.items[indexPath.row];
    NSString *pid = STR(row[@"pid"] ?: row[@"id"]);
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:STR(row[@"name"]) message:STR(row[@"desc"]) preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"下载代码" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [LGAPI get:[NSString stringWithFormat:@"/plugin_download?pid=%@", pid] completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已获取插件代码"); [weakSelf showJSON:json]; });
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"反馈" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        UIAlertController *tip = [UIAlertController alertControllerWithTitle:@"反馈" message:nil preferredStyle:UIAlertControllerStyleAlert];
        [tip addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"问题或建议"; }];
        [tip addAction:[UIAlertAction actionWithTitle:@"发送" style:UIAlertActionStyleDefault handler:^(UIAlertAction *b) {
            [LGAPI post:@"/plugin_feedback" body:@{@"pid": pid, @"content": tip.textFields.firstObject.text ?: @""} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"反馈已发送"); });
            }];
        }]];
        [weakSelf presentViewController:tip animated:YES completion:nil];
    }]];
    if (self.mode == 1) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"删除插件" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [LGAPI post:@"/plugin_delete" body:@{@"pid": pid, @"id": pid} completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已删除"); [weakSelf loadMode]; });
            }];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)showJSON:(NSDictionary *)json {
    UIViewController *page = [[UIViewController alloc] init];
    page.view.backgroundColor = M3Surface();
    UITextView *text = [[UITextView alloc] initWithFrame:CGRectMake(16, 80, self.view.bounds.size.width - 32, 400)];
    text.backgroundColor = M3Container();
    text.textColor = M3OnSurface();
    text.font = [UIFont fontWithName:@"Menlo" size:11];
    NSData *data = [NSJSONSerialization dataWithJSONObject:json ?: @{} options:NSJSONWritingPrettyPrinted error:nil];
    text.text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    text.editable = NO;
    text.layer.cornerRadius = 16;
    [page.view addSubview:text];
    [self presentViewController:page animated:YES completion:nil];
}

- (void)uploadTapped {
    PluginUploadViewController *page = [[PluginUploadViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^{ [weakSelf loadMode]; };
    [self.navigationController pushViewController:page animated:YES];
}

@end

#pragma mark - 上传插件

@implementation PluginUploadViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"上传插件");
    CGFloat w = self.view.bounds.size.width;
    self.nameField = FIELD(CGRectMake(16, 100, w - 32, 44), @"插件名", NO);
    [self.view addSubview:self.nameField];
    self.versionField = FIELD(CGRectMake(16, 156, w - 32, 44), @"版本，如 1.0.0", NO);
    [self.view addSubview:self.versionField];
    self.codeView = [[UITextView alloc] initWithFrame:CGRectMake(16, 214, w - 32, 260)];
    self.codeView.backgroundColor = M3Container();
    self.codeView.textColor = M3OnSurface();
    self.codeView.font = [UIFont fontWithName:@"Menlo" size:11];
    self.codeView.layer.cornerRadius = 16;
    self.codeView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    [self.view addSubview:self.codeView];
    [self.view addSubview:FILLED(CGRectMake(16, 486, w - 32, 48), @"提交审核", self, @selector(submitTapped))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)submitTapped {
    if (!self.nameField.text.length || !self.codeView.text.length) { LGToast(@"名字和代码都要填"); return; }
    NSMutableDictionary *body = [NSMutableDictionary dictionary];
    body[@"name"] = self.nameField.text;
    body[@"version"] = self.versionField.text.length ? self.versionField.text : @"1.0.0";
    body[@"lang"] = @"cpl";
    body[@"code"] = self.codeView.text;
    body[@"desc"] = @"";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/plugin_upload" body:body completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LGToast(error ? error.localizedDescription : @"已提交审核");
            if (!error && weakSelf.onDone) { weakSelf.onDone(); [weakSelf.navigationController popViewControllerAnimated:YES]; }
        });
    }];
}

@end

#pragma mark - 投稿

@implementation BuddyFormViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    LGAddHeader(self, self, @"投稿");

    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 96, w, h - 96 - 96)];
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.alwaysBounceVertical = YES;
    self.scroll.contentInset = UIEdgeInsetsMake(0, 0, 24, 0);
    [self.view addSubview:self.scroll];

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 14, w - 32, 104)];
    hero.backgroundColor = M3Container();
    hero.layer.cornerRadius = 24;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [self.scroll addSubview:hero];

    UIView *icon = [[UIView alloc] initWithFrame:CGRectMake(18, 20, 48, 48)];
    icon.backgroundColor = M3PrimaryContainer();
    icon.layer.cornerRadius = 16;
    icon.layer.cornerCurve = kCACornerCurveContinuous;
    [hero addSubview:icon];
    UILabel *iconLabel = LBL(CGRectMake(0, 0, 48, 48), @"搭", 24, UIFontWeightBold, M3Primary());
    iconLabel.textAlignment = NSTextAlignmentCenter;
    [icon addSubview:iconLabel];
    [hero addSubview:LBL(CGRectMake(82, 22, w - 130, 26), @"找搭子，写投稿", 20, UIFontWeightBold, M3OnSurface())];
    UILabel *sub = LBL(CGRectMake(82, 50, w - 130, 34), @"一句宣言 + 几个标签\n让同频的人先看到你", 12, UIFontWeightRegular, M3Variant());
    sub.numberOfLines = 2;
    [hero addSubview:sub];

    UIView *card1 = [[UIView alloc] initWithFrame:CGRectMake(16, 136, w - 32, 146)];
    card1.backgroundColor = M3Container();
    card1.layer.cornerRadius = 24;
    card1.layer.cornerCurve = kCACornerCurveContinuous;
    [self.scroll addSubview:card1];
    [card1 addSubview:LBL(CGRectMake(18, 18, w - 70, 22), @"搭子宣言", 15, UIFontWeightSemibold, M3OnSurface())];
    self.taglineCount = LBL(CGRectMake(w - 94, 18, 60, 20), @"0 / 60", 11, UIFontWeightMedium, M3Variant());
    self.taglineCount.textAlignment = NSTextAlignmentRight;
    [card1 addSubview:self.taglineCount];
    self.taglineField = FIELD(CGRectMake(16, 48, w - 64, 52), @"例如：周末一起去爬山", NO);
    self.taglineField.layer.cornerRadius = 16;
    self.taglineField.layer.borderWidth = 0;
    self.taglineField.backgroundColor = M3High();
    [card1 addSubview:self.taglineField];
    [card1 addSubview:LBL(CGRectMake(18, 112, w - 70, 18), @"必填，尽量写清楚时间和想做的事", 11, UIFontWeightRegular, M3Variant())];
    [self.taglineField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];

    UIView *card2 = [[UIView alloc] initWithFrame:CGRectMake(16, 300, w - 32, 152)];
    card2.backgroundColor = M3Container();
    card2.layer.cornerRadius = 24;
    card2.layer.cornerCurve = kCACornerCurveContinuous;
    [self.scroll addSubview:card2];
    [card2 addSubview:LBL(CGRectMake(18, 18, w - 70, 22), @"兴趣标签", 15, UIFontWeightSemibold, M3OnSurface())];
    [card2 addSubview:LBL(CGRectMake(18, 42, w - 70, 18), @"用逗号分隔，最多 6 个", 11, UIFontWeightRegular, M3Variant())];
    self.tagsField = FIELD(CGRectMake(16, 68, w - 64, 48), @"爬山，摄影，咖啡", NO);
    self.tagsField.layer.cornerRadius = 16;
    self.tagsField.layer.borderWidth = 0;
    self.tagsField.backgroundColor = M3High();
    [card2 addSubview:self.tagsField];
    self.tagPreview = LBL(CGRectMake(18, 124, w - 70, 20), @"", 11, UIFontWeightMedium, M3Primary());
    [card2 addSubview:self.tagPreview];
    [self.tagsField addTarget:self action:@selector(textChanged) forControlEvents:UIControlEventEditingChanged];

    self.hint = LBL(CGRectMake(18, 466, w - 36, 40), @"", 12, UIFontWeightRegular, M3Variant());
    self.hint.numberOfLines = 2;
    [self.scroll addSubview:self.hint];
    self.scroll.contentSize = CGSizeMake(w, 526);

    self.submitButton = FILLED(CGRectMake(16, h - 86, w - 32, 52), @"发布投稿", self, @selector(submitTapped));
    [self.view addSubview:self.submitButton];
    self.keeper = [LGKeyboardKeeper keep:self.submitButton gap:12];
    [self loadMine];
    [self textChanged];
}

- (void)textChanged {
    NSString *tagline = self.taglineField.text ?: @"";
    NSUInteger count = tagline.length;
    self.taglineCount.text = [NSString stringWithFormat:@"%lu / 60", (unsigned long)count];
    self.taglineCount.textColor = count > 60 ? [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1] : M3Variant();
    NSMutableArray *tags = [NSMutableArray array];
    for (NSString *raw in [self.tagsField.text componentsSeparatedByString:@","]) {
        NSString *tag = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (tag.length && tags.count < 6) { [tags addObject:[NSString stringWithFormat:@"#%@", tag]]; }
    }
    self.tagPreview.text = tags.count ? [tags componentsJoinedByString:@"  "] : @"";
}

- (void)loadMine {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/buddy_mine" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *buddy = [json[@"buddy"] isKindOfClass:[NSDictionary class]] ? json[@"buddy"] : nil;
        if (!buddy) { return; }
        self_.taglineField.text = STR(buddy[@"tagline"]);
        NSMutableArray *tags = [NSMutableArray array];
        if ([buddy[@"tags"] isKindOfClass:[NSArray class]]) {
            for (id tag in buddy[@"tags"]) { if (STR(tag).length) { [tags addObject:STR(tag)]; } }
        }
        self_.tagsField.text = [tags componentsJoinedByString:@","];
        self_.hint.text = @"已有投稿，提交会覆盖";
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)submitTapped {
    NSString *tagline = [self.taglineField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!tagline.length) { self.hint.text = @"先写一句搭子宣言"; return; }
    if (tagline.length > 60) { self.hint.text = @"搭子宣言最多 60 字"; return; }
    NSMutableArray *tags = [NSMutableArray array];
    for (NSString *raw in [self.tagsField.text componentsSeparatedByString:@","]) {
        NSString *tag = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (tag.length) { [tags addObject:tag]; }
    }
    self.hint.text = @"正在提交…";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/buddy_upload" body:@{@"tagline": tagline, @"tags": tags}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.hint.text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"提交失败");
            return;
        }
        LGToast(@"投稿已提交");
        if (self_.onDone) { self_.onDone(); }
        [self_.navigationController popViewControllerAnimated:YES];
    }];
}

@end

@implementation BuddyViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"搭子投稿");
    CGFloat w = self.view.bounds.size.width;
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 200));
    self.table.rowHeight = 74;

    self.submitButton = FILLED(CGRectMake(16, self.view.bounds.size.height - 92, w - 32, 46), @"写一条投稿", self, @selector(formTapped));
    [self.view addSubview:self.submitButton];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/buddy_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.items = [json[@"buddies"] isKindOfClass:[NSArray class]] ? json[@"buddies"] : @[];
        [self_.table reloadData];
    }];
}

- (void)formTapped {
    BuddyFormViewController *page = [[BuddyFormViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onDone = ^{ [weakSelf load]; };
    [self.navigationController pushViewController:page animated:YES];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count ? self.items.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.items.count) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"empty"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.text = @"还没有人投稿";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    }
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"buddy"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"buddy"];
    }
    cell.backgroundColor = M3Container();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSDictionary *row = self.items[indexPath.row];
    NSString *name = STR(row[@"name"]);
    NSString *tagline = STR(row[@"tagline"]);
    cell.textLabel.text = tagline.length ? tagline : (name.length ? name : @"未命名投稿");
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.textLabel.textColor = M3OnSurface();

    NSMutableArray *tags = [NSMutableArray array];
    if ([row[@"tags"] isKindOfClass:[NSArray class]]) {
        for (id tag in row[@"tags"]) { if (STR(tag).length) { [tags addObject:STR(tag)]; } }
    }
    NSMutableString *detail = [NSMutableString string];
    if (name.length) { [detail appendFormat:@"%@  ", name]; }
    if (tags.count) { [detail appendFormat:@"#%@", [tags componentsJoinedByString:@" #"]]; }
    if ([row[@"online"] boolValue]) { [detail appendString:@"  ● 在线"]; }
    cell.detailTextLabel.text = detail.length ? detail : @"";
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = M3Variant();
    return cell;
}

@end

#pragma mark - 字体

@implementation FontViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"字体");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/font_list" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            self_.items = [json[@"fonts"] isKindOfClass:[NSArray class]] ? json[@"fonts"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"font"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"font"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = M3OnSurface();
        cell.detailTextLabel.textColor = M3Variant();
    }
    NSDictionary *row = self.items[indexPath.row];
    cell.textLabel.text = STR(row[@"name"]);
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(row[@"family"]), STR(row[@"author"])];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
    return cell;
}

@end

#pragma mark - 二维码登录

@implementation QRLoginViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"二维码登录");
    CGFloat w = self.view.bounds.size.width;
    self.codeLabel = LBL(CGRectMake(16, 130, w - 32, 60), @"", 28, UIFontWeightBold, M3Primary());
    self.codeLabel.textAlignment = NSTextAlignmentCenter;
    self.codeLabel.numberOfLines = 2;
    [self.view addSubview:self.codeLabel];
    self.statusLabel = LBL(CGRectMake(16, 200, w - 32, 22), @"", 13, UIFontWeightRegular, M3Variant());
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];
    [self.view addSubview:FILLED(CGRectMake(16, 250, w - 32, 48), @"生成登录码", self, @selector(newCode))];
    [self.view addSubview:BTN(CGRectMake(16, 310, w - 32, 44), @"查询状态", self, @selector(pollStatus))];
    [self.view addSubview:BTN(CGRectMake(16, 368, w - 32, 44), @"取消登录", self, @selector(cancelCode))];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)newCode {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/qr_new" body:@{} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.code = STR(json[@"qr"]);
            self_.codeLabel.text = STR(json[@"qr"]);
            self_.statusLabel.text = @"等待扫码…";
        });
    }];
}

- (void)pollStatus {
    __weak typeof(self) weakSelf = self;
    if (!self.code.length) { LGToast(@"先生成登录码"); return; }
    [LGAPI get:[NSString stringWithFormat:@"/qr_poll?qr=%@", self.code] completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) weakSelf_ = weakSelf;
            if (!weakSelf_) { return; }
            weakSelf_.statusLabel.text = [NSString stringWithFormat:@"状态：%@", STR(json[@"status"])];
        });
    }];
}

- (void)cancelCode {
    [LGAPI post:@"/qr_cancel" body:@{@"qr": self.code ?: @""} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ LGToast(@"已取消"); });
    }];
}

@end

#pragma mark - 管理员

@implementation AdminViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"内容管理");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.table.rowHeight = 72;
    self.videos = @[]; self.comments = @[]; self.stickers = @[]; self.banned = @[]; self.admins = @[];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/admin_list" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.videos = [json[@"videos"] isKindOfClass:[NSArray class]] ? json[@"videos"] : @[];
        self_.comments = [json[@"comments"] isKindOfClass:[NSArray class]] ? json[@"comments"] : @[];
        self_.stickers = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        [self_.table reloadData];
    }];
    [LGAPI get:@"/admin_banned" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.banned = [json[@"banned"] isKindOfClass:[NSArray class]] ? json[@"banned"] : @[];
        [self_.table reloadData];
    }];
}

- (NSArray *)rowsForSection:(NSInteger)section {
    if (section == 0) { return self.videos; }
    if (section == 1) { return self.comments; }
    if (section == 2) { return self.stickers; }
    if (section == 3) { return self.banned; }
    return @[];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 5; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 4) { return 2; }
    return MAX(1, (NSInteger)[self rowsForSection:section].count);
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) { return [NSString stringWithFormat:@"视频（%lu）", (unsigned long)self.videos.count]; }
    if (section == 1) { return [NSString stringWithFormat:@"评论（%lu）", (unsigned long)self.comments.count]; }
    if (section == 2) { return [NSString stringWithFormat:@"表情（%lu）", (unsigned long)self.stickers.count]; }
    if (section == 3) { return [NSString stringWithFormat:@"已封禁用户（%lu）", (unsigned long)self.banned.count]; }
    return @"其他操作";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"admin"];
    cell.backgroundColor = M3Container();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.textColor = M3OnSurface();
    cell.detailTextLabel.textColor = M3Variant();

    if (indexPath.section == 4) {
        cell.textLabel.text = indexPath.row == 0 ? @"执行备份" : @"封禁用户（按 UID）";
        cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        cell.detailTextLabel.text = indexPath.row == 0 ? @"把当前数据打包备份" : @"输入对方 UID 进行封禁";
        cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
        return cell;
    }

    NSArray *rows = [self rowsForSection:indexPath.section];
    if (!rows.count) {
        cell.textLabel.text = @"暂无内容";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
        return cell;
    }
    NSDictionary *row = rows[indexPath.row];
    if (indexPath.section == 0) {
        NSString *content = STR(row[@"content"]);
        cell.textLabel.text = content.length ? content : [NSString stringWithFormat:@"视频 #%@", STR(row[@"id"])];
        cell.detailTextLabel.text = [NSString stringWithFormat:@"作者：%@ · ID %@", STR(row[@"author"]), STR(row[@"id"])];
    } else if (indexPath.section == 1) {
        cell.textLabel.text = STR(row[@"content"]);
        cell.detailTextLabel.text = [NSString stringWithFormat:@"作者：%@ · 所属动态 %@", STR(row[@"author"]), STR(row[@"moment_id"])];
    } else if (indexPath.section == 2) {
        cell.textLabel.text = STR(row[@"name"]);
        cell.detailTextLabel.text = [NSString stringWithFormat:@"作者：%@ · SID %@", STR(row[@"author"]), STR(row[@"sid"])];
    } else {
        cell.textLabel.text = STR(row[@"name"]);
        cell.detailTextLabel.text = [NSString stringWithFormat:@"UID %@", STR(row[@"id"])];
    }
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];

    UIButton *action = [UIButton buttonWithType:UIButtonTypeSystem];
    action.frame = CGRectMake(0, 0, 64, 32);
    action.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [action setTitle:(indexPath.section == 3 ? @"解封" : @"下架") forState:UIControlStateNormal];
    [action setTitleColor:[UIColor colorWithRed:0.92 green:0.28 blue:0.32 alpha:1] forState:UIControlStateNormal];
    action.layer.borderColor = [UIColor colorWithRed:0.92 green:0.28 blue:0.32 alpha:0.5].CGColor;
    action.layer.borderWidth = 1;
    action.layer.cornerRadius = 16;
    action.tag = indexPath.section * 1000 + indexPath.row;
    [action addTarget:self action:(indexPath.section == 3 ? @selector(unbanTapped:) : @selector(takedownTapped:))
      forControlEvents:UIControlEventTouchUpInside];
    cell.accessoryView = action;
    return cell;
}

- (void)takedownTapped:(UIButton *)sender {
    NSInteger section = sender.tag / 1000;
    NSInteger row = sender.tag % 1000;
    NSArray *rows = [self rowsForSection:section];
    if (row < 0 || row >= (NSInteger)rows.count) { return; }
    NSDictionary *item = rows[row];
    NSString *kind = section == 0 ? @"video" : (section == 1 ? @"comment" : @"sticker");
    NSString *ident = section == 2 ? STR(item[@"sid"]) : STR(item[@"id"]);
    if (!ident.length) { LGToast(@"这条内容没有可用的 ID"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/admin_takedown" body:@{@"kind": kind, @"id": ident, @"reason": @"违规"}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            LGToast(error ? error.localizedDescription : STR(json[@"error"]));
            return;
        }
        LGToast(@"已下架");
        [self_ load];
    }];
}

- (void)unbanTapped:(UIButton *)sender {
    NSInteger row = sender.tag % 1000;
    if (row < 0 || row >= (NSInteger)self.banned.count) { return; }
    NSDictionary *user = self.banned[row];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/admin_ban" body:@{@"uid": STR(user[@"id"]), @"on": @NO}
      completion:^(NSDictionary *json, NSError *error) {
        if (error) { LGToast(error.localizedDescription); return; }
        LGToast(@"已解封");
        [weakSelf load];
    }];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != 4) { return; }
    __weak typeof(self) weakSelf = self;
    if (indexPath.row == 0) {
        [LGAPI post:@"/backup" body:@{} completion:^(NSDictionary *json, NSError *error) {
            LGToast(error ? error.localizedDescription : @"备份完成");
        }];
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"封禁用户" message:@"输入要封禁的用户 UID"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"UID";
        field.keyboardType = UIKeyboardTypeNumberPad;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"封禁" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSString *uid = alert.textFields.firstObject.text;
        if (!uid.length) { return; }
        [LGAPI post:@"/admin_ban" body:@{@"uid": uid, @"on": @YES} completion:^(NSDictionary *json, NSError *error) {
            if (error) { LGToast(error.localizedDescription); return; }
            LGToast(@"已封禁");
            [weakSelf load];
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

#pragma mark - 主容器

@interface VaccViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *bioField;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, copy) void (^onDone)(void);
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *actionButton;
@property (nonatomic, assign) BOOL existing;
@end

@interface VaccFavViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *list;
@property (nonatomic, copy) NSString *vaccName;
@end

@interface VaccNotifViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *list;
@property (nonatomic, strong) UILabel *emptyLabel;
@end

@interface AccountViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UIButton *primary;
@property (nonatomic, strong) UIButton *switchMode;
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, assign) BOOL registerMode;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, strong) UIButton *legalCheck;
@property (nonatomic, assign) BOOL legalChecked;
@end

@interface OnboardingViewController : UIViewController <UITextFieldDelegate, UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, copy) NSDictionary *seedUser;
@property (nonatomic, copy) void (^onFinished)(BOOL completed);
- (instancetype)initWithUser:(NSDictionary *)user;
@end

@interface MainTabController : UIViewController <UINavigationControllerDelegate>
@property (nonatomic, strong) UIView *container;
@property (nonatomic, strong) LGBar *bar;
@property (nonatomic, strong) UINavigationController *chatNav;
@property (nonatomic, strong) ChatListViewController *chat;
@property (nonatomic, strong) FeedViewController *feed;
@property (nonatomic, strong) SearchViewController *search;
@property (nonatomic, strong) UINavigationController *videoSearchNav;
@property (nonatomic, strong) AIChatViewController *ai;
@property (nonatomic, strong) UINavigationController *aiNav;
@property (nonatomic, strong) ForumViewController *forum;
@property (nonatomic, strong) NotifViewController *notif;
@property (nonatomic, strong) MeViewController *me;
@property (nonatomic, strong) UINavigationController *meNav;
@property (nonatomic, strong) UIViewController *current;
@property (nonatomic, assign) NSInteger chatUnread;
@property (nonatomic, assign) NSInteger notifUnread;
@property (nonatomic, assign) BOOL vaccChecked;
@end

@implementation SplashViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.07 green:0.06 blue:0.09 alpha:1.0];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;

    UIImage *appIcon = [UIImage imageNamed:@"Icon-60@3x.png"];
    if (!appIcon) { appIcon = [UIImage imageNamed:@"Icon-60@2x.png"]; }
    if (!appIcon) {
        appIcon = [UIImage imageWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"Icon-60@3x" ofType:@"png"]];
    }
    if (appIcon) {
        UIImageView *logo = [[UIImageView alloc] initWithFrame:CGRectMake(w / 2 - 44, h / 2 - 120, 88, 88)];
        logo.image = appIcon;
        logo.contentMode = UIViewContentModeScaleAspectFill;
        logo.clipsToBounds = YES;
        logo.layer.cornerRadius = 22;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
    } else {
        UIView *logo = [[UIView alloc] initWithFrame:CGRectMake(w / 2 - 44, h / 2 - 120, 88, 88)];
        logo.backgroundColor = [UIColor colorWithRed:0.31 green:0.22 blue:0.55 alpha:1.0];
        logo.layer.cornerRadius = 24;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
        UILabel *mark = LBL(logo.bounds, @"L", 44, UIFontWeightBold, [UIColor whiteColor]);
        mark.textAlignment = NSTextAlignmentCenter;
        [logo addSubview:mark];
    }

    UILabel *title = LBL(CGRectMake(24, h / 2 - 20, w - 48, 34), @"ovo-chatslo", 24, UIFontWeightBold, [UIColor whiteColor]);
    title.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:title];

    UILabel *status = LBL(CGRectMake(24, h / 2 + 14, w - 48, 20), @"正在检查登录状态…", 13, UIFontWeightRegular,
                          [UIColor colorWithWhite:1 alpha:0.6]);
    status.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:status];

    if (LGIsM3()) {
        NSArray *tones = @[M3Primary(), M3PrimaryContainer(), M3Variant()];
        for (NSInteger i = 0; i < 3; i++) {
            UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
            dot.center = CGPointMake(w / 2 + (i - 1) * 20, h / 2 + 70);
            dot.backgroundColor = tones[i % tones.count];
            dot.layer.cornerRadius = 5;
            dot.tag = 8800 + i;
            [self.view addSubview:dot];
            CABasicAnimation *scale = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
            scale.fromValue = @0.6; scale.toValue = @1.15;
            scale.duration = 0.55; scale.autoreverses = YES; scale.repeatCount = HUGE_VALF;
            scale.beginTime = CACurrentMediaTime() + i * 0.16;
            [dot.layer addAnimation:scale forKey:@"pulse"];
        }
    } else {
        UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
        spinner.center = CGPointMake(w / 2, h / 2 + 70);
        spinner.color = [UIColor colorWithWhite:1 alpha:0.7];
        [spinner startAnimating];
        [self.view addSubview:spinner];
    }

    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.onReady) { self.onReady(); }
    });
}

@end

#pragma mark - 朋友圈

@interface MomentsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *moments;
@end

@implementation MomentsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"朋友圈");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.estimatedRowHeight = 120;

    CGFloat w = self.view.bounds.size.width;
    UIView *head = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 78)];
    head.backgroundColor = [UIColor clearColor];
    UIButton *entry = [UIButton buttonWithType:UIButtonTypeCustom];
    entry.frame = CGRectMake(16, 12, w - 32, 58);
    entry.backgroundColor = M3Container();
    entry.layer.cornerRadius = 18;
    entry.layer.cornerCurve = kCACornerCurveContinuous;
    entry.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [entry setTitle:@"  LU 视频 · 我的视频号" forState:UIControlStateNormal];
    [entry setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    entry.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [entry setImage:LGIconImage(@"play.rectangle.fill", 22) forState:UIControlStateNormal];
    entry.tintColor = M3Primary();
    entry.imageEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 10);
    [entry addTarget:self action:@selector(luEntryTapped) forControlEvents:UIControlEventTouchUpInside];
    [head addSubview:entry];
    self.table.tableHeaderView = head;

    [self load];
}

- (void)luEntryTapped {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_ || error) { if (error) { LGToast(error.localizedDescription); } return; }
            NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
            if (account && STR(account[@"name"]).length) {
                VaccHomeViewController *home = [[VaccHomeViewController alloc] initWithUid:[LGMeId() integerValue]];
                [self_.navigationController pushViewController:home animated:YES];
            } else {
                Class cls = NSClassFromString(@"VaccViewController");
                if (!cls) { return; }
                UIViewController *page = [[cls alloc] init];
                page.modalPresentationStyle = UIModalPresentationFullScreen;
                __weak UIViewController *weakPage = page;
                NSString *oldUid = LGMeId();
                void (^done)(void) = ^{
                    [weakPage dismissViewControllerAnimated:YES completion:^{
                        VaccHomeViewController *home = [[VaccHomeViewController alloc] initWithUid:[oldUid integerValue]];
                        [weakSelf.navigationController pushViewController:home animated:YES];
                    }];
                };
                [page setValue:[done copy] forKey:@"onDone"];
                [self_ presentViewController:page animated:YES completion:nil];
            }
        });
    }];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/moments" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error) { LGToast(error.localizedDescription); return; }
        self_.moments = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
        [self_.table reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.moments.count ? self.moments.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.moments.count) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"empty"];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.text = @"还没有动态";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    }
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"moment"];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSDictionary *moment = self.moments[indexPath.row];

    NSDictionary *author = [moment[@"author"] isKindOfClass:[NSDictionary class]] ? moment[@"author"] : nil;
    NSDictionary *vacc = [moment[@"vacc"] isKindOfClass:[NSDictionary class]] ? moment[@"vacc"] : nil;
    NSString *name = STR(vacc[@"name"]);
    if (!name.length) { name = STR(author[@"name"]); }
    if (!name.length) { name = @"匿名用户"; }

    UIView *card = [[UIView alloc] initWithFrame:CGRectZero];
    card.backgroundColor = M3Container();
    card.layer.cornerRadius = 18;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.tag = 100;
    [cell.contentView addSubview:card];

    UILabel *title = LBL(CGRectZero, name, 16, UIFontWeightSemibold, M3OnSurface());
    title.tag = 101;
    [card addSubview:title];

    UILabel *time = LBL(CGRectZero, LGTimeText([moment[@"ts"] doubleValue]), 11, UIFontWeightRegular, M3Variant());
    time.tag = 102;
    time.textAlignment = NSTextAlignmentRight;
    [card addSubview:time];

    UILabel *text = LBL(CGRectZero, STR(moment[@"content"]), 14, UIFontWeightRegular, M3OnSurface());
    text.numberOfLines = 0;
    text.tag = 103;
    [card addSubview:text];

    UIImageView *image = [[UIImageView alloc] initWithFrame:CGRectZero];
    image.contentMode = UIViewContentModeScaleAspectFill;
    image.clipsToBounds = YES;
    image.layer.cornerRadius = 12;
    image.tag = 104;
    image.hidden = YES;
    [card addSubview:image];

    UILabel *meta = LBL(CGRectZero, [NSString stringWithFormat:@"%lu 赞 · %lu 评论",
                                    (unsigned long)([moment[@"likes"] isKindOfClass:[NSArray class]] ? [moment[@"likes"] count] : 0),
                                    (unsigned long)([moment[@"comments"] isKindOfClass:[NSArray class]] ? [moment[@"comments"] count] : 0)],
                      12, UIFontWeightMedium, M3Variant());
    meta.tag = 105;
    [card addSubview:meta];

    UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
    [like setImage:[UIImage systemImageNamed:@"heart"] forState:UIControlStateNormal];
    like.tintColor = M3Primary();
    like.tag = 300 + indexPath.row;
    [like addTarget:self action:@selector(likeTapped:) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:like];

    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.moments.count) { return; }
    NSDictionary *moment = self.moments[indexPath.row];
    CGFloat w = tableView.bounds.size.width;
    CGFloat cardWidth = w - 32;
    UIView *card = [cell.contentView viewWithTag:100];
    card.frame = CGRectMake(16, 8, cardWidth, 0);

    UIView *title = [card viewWithTag:101];
    title.frame = CGRectMake(16, 12, cardWidth - 90, 22);
    UIView *time = [card viewWithTag:102];
    time.frame = CGRectMake(cardWidth - 100, 16, 84, 16);

    UILabel *text = [card viewWithTag:103];
    NSString *content = STR(moment[@"content"]);
    CGFloat textHeight = content.length ? [content boundingRectWithSize:CGSizeMake(cardWidth - 32, CGFLOAT_MAX)
                                                                options:NSStringDrawingUsesLineFragmentOrigin
                                                             attributes:@{NSFontAttributeName: text.font}
                                                                context:nil].size.height : 0;
    text.frame = CGRectMake(16, 40, cardWidth - 32, textHeight);

    UIImageView *image = [card viewWithTag:104];
    NSString *raw = STR(moment[@"image"]);
    if (!raw.length && [moment[@"images"] isKindOfClass:[NSArray class]] && [moment[@"images"] count]) {
        raw = STR(moment[@"images"][0]);
    }
    CGFloat imageHeight = raw.length ? 180 : 0;
    image.frame = CGRectMake(16, 44 + textHeight, cardWidth - 32, imageHeight);
    image.hidden = !raw.length;
    if (raw.length) {
        NSString *url = AbsoluteURL(raw);
        __weak UIImageView *weakImage = image;
        [LGMedia imageFor:url completion:^(UIImage *img) { if (img) { weakImage.image = img; } }];
    }

    CGFloat bottom = 44 + textHeight + imageHeight;
    UILabel *meta = [card viewWithTag:105];
    meta.frame = CGRectMake(16, bottom + 8, cardWidth - 90, 18);
    UIButton *like = nil;
    for (UIView *v in card.subviews) { if ([v isKindOfClass:[UIButton class]]) { like = (UIButton *)v; break; } }
    like.frame = CGRectMake(cardWidth - 52, bottom + 4, 36, 30);

    card.frame = CGRectMake(16, 8, cardWidth, bottom + 36);
}

- (void)likeTapped:(UIButton *)sender {
    NSInteger index = sender.tag - 300;
    if (index < 0 || index >= (NSInteger)self.moments.count) { return; }
    NSDictionary *moment = self.moments[index];
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/like" body:@{@"moment_id": STR(moment[@"id"])} completion:^(NSDictionary *json, NSError *error) {
        if (!error) { [weakSelf load]; }
    }];
}

@end

#pragma mark - 语音 / 视频通话

@interface CallViewController () <AVCaptureVideoDataOutputSampleBufferDelegate>
@property (nonatomic, assign) NSInteger peer;
@property (nonatomic, copy) NSString *peerName;
@property (nonatomic, copy) NSString *kind;
@property (nonatomic, copy) NSString *room;
@property (nonatomic, assign) BOOL incoming;
@property (nonatomic, assign) BOOL active;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *timerLabel;
@property (nonatomic, strong) NSMutableArray *actionButtons;
@property (nonatomic, strong) NSTimer *tickTimer;
@property (nonatomic, strong) NSTimer *ringTimer;
@property (nonatomic, assign) NSInteger seconds;
@property (nonatomic, strong) AVCaptureSession *capture;
@property (nonatomic, strong) AVCaptureVideoPreviewLayer *preview;
@end

static __weak CallViewController *gCurrentCall = nil;

@implementation CallViewController

+ (CallViewController *)current { return gCurrentCall; }

- (instancetype)initWithPeer:(NSInteger)peer name:(NSString *)name kind:(NSString *)kind
                        room:(NSString *)room incoming:(BOOL)incoming {
    self = [super init];
    if (!self) { return nil; }
    _peer = peer;
    _peerName = [name copy];
    _kind = [kind isEqualToString:@"video"] ? @"video" : @"voice";
    _room = [room copy];
    _incoming = incoming;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    gCurrentCall = self;
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    self.view.backgroundColor = [UIColor colorWithRed:0.06 green:0.05 blue:0.08 alpha:1.0];

    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake(w / 2 - 48, 110, 96, 96)];
    avatar.backgroundColor = M3PrimaryContainer();
    avatar.layer.cornerRadius = 48;
    avatar.clipsToBounds = YES;
    [self.view addSubview:avatar];
    UILabel *initial = LBL(avatar.bounds, self.peerName.length ? [self.peerName substringToIndex:1] : @"?",
                           34, UIFontWeightBold, [UIColor whiteColor]);
    initial.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:initial];

    UILabel *name = LBL(CGRectMake(24, 220, w - 48, 32), self.peerName ?: @"对方", 24, UIFontWeightSemibold, [UIColor whiteColor]);
    name.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:name];

    self.statusLabel = LBL(CGRectMake(24, 258, w - 48, 22), @"", 14, UIFontWeightRegular,
                           [UIColor colorWithWhite:1 alpha:0.7]);
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];

    self.timerLabel = LBL(CGRectMake(24, 282, w - 48, 20), @"", 13, UIFontWeightMedium,
                          [UIColor colorWithWhite:1 alpha:0.55]);
    self.timerLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.timerLabel];

    self.actionButtons = [NSMutableArray array];
    CGFloat baseY = h - 170;
    if (self.incoming) {
        self.statusLabel.text = self.kind.length && [self.kind isEqualToString:@"video"] ? @"邀请你视频通话" : @"邀请你语音通话";
        [self buttonAt:CGPointMake(w / 2 - 110, baseY) color:[UIColor colorWithRed:0.86 green:0.20 blue:0.24 alpha:1]
                  image:@"phone.down.fill" action:@selector(rejectTapped) title:@"拒绝"];
        [self buttonAt:CGPointMake(w / 2 + 110, baseY) color:[UIColor colorWithRed:0.09 green:0.66 blue:0.34 alpha:1]
                  image:@"phone.fill" action:@selector(acceptTapped) title:@"接听"];
        [self startRinging];
    } else {
        self.statusLabel.text = @"正在呼叫…";
        [self buttonAt:CGPointMake(w / 2, baseY) color:[UIColor colorWithRed:0.86 green:0.20 blue:0.24 alpha:1]
                  image:@"phone.down.fill" action:@selector(cancelTapped) title:@"取消"];
        [self placeOutgoingCall];
    }

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(signal:) name:@"LGCallSignal" object:nil];
}

- (void)buttonAt:(CGPoint)center color:(UIColor *)color image:(NSString *)image action:(SEL)action title:(NSString *)title {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = CGRectMake(center.x - 38, center.y - 38, 76, 76);
    button.backgroundColor = color;
    button.layer.cornerRadius = 38;
    [button setImage:[UIImage systemImageNamed:image] forState:UIControlStateNormal];
    button.tintColor = [UIColor whiteColor];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    button.accessibilityLabel = title;
    [self.view addSubview:button];
    [self.actionButtons addObject:button];
    return;

}

- (void)startRinging {
    [UIImpactFeedbackGenerator new];
    self.ringTimer = [NSTimer scheduledTimerWithTimeInterval:1.4 repeats:YES block:^(NSTimer *timer) {
        UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
        [gen impactOccurred];
        [gen prepare];
    }];
}

- (void)stopRinging {
    [self.ringTimer invalidate];
    self.ringTimer = nil;
}

- (void)placeOutgoingCall {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/call" body:@{@"to": @(self.peer), @"kind": self.kind}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            self_.statusLabel.text = error ? @"服务器未连接，暂时无法呼叫" : @"呼叫失败";
            self_.timerLabel.text = @"请检查后端服务";
            [self_ finishAfter:2.2];
            return;
        }
        NSString *room = STR(json[@"room"]);
        if (room.length) { self_.room = room; }
        [self_ startCallTimer:60 countdown:YES];
    }];
}

- (void)startCallTimer:(NSInteger)limit countdown:(BOOL)countdown {
    [self.tickTimer invalidate];
    self.seconds = countdown ? limit : 0;
    __weak typeof(self) weakSelf = self;
    self.tickTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *timer) {
        typeof(self) self_ = weakSelf;
        if (!self_ || self_.finished) { return; }
        if (countdown) {
            self_.seconds -= 1;
            self_.timerLabel.text = [NSString stringWithFormat:@"%ld 秒后自动取消", (long)MAX(0, self_.seconds)];
            if (self_.seconds <= 0) {
                [self_ cancelWithReason:@"no_answer"];
            }
        } else {
            self_.seconds += 1;
            self_.timerLabel.text = [NSString stringWithFormat:@"%02ld:%02ld", (long)(self_.seconds / 60), (long)(self_.seconds % 60)];
        }
    }];
}

- (void)acceptTapped {
    [self stopRinging];
    [LGAPI post:@"/call_reply" body:@{@"to": @(self.peer), @"room": self.room ?: @"",
                                      @"action": @"accept", @"kind": self.kind}
      completion:^(NSDictionary *json, NSError *error) { }];
    [self becomeActive];
}

- (void)rejectTapped {
    [self stopRinging];
    [LGAPI post:@"/call_reply" body:@{@"to": @(self.peer), @"room": self.room ?: @"",
                                      @"action": @"reject", @"kind": self.kind}
      completion:^(NSDictionary *json, NSError *error) { }];
    [self finishAfter:0];
}

- (void)cancelTapped { [self cancelWithReason:nil]; }

- (void)cancelWithReason:(NSString *)reason {
    NSMutableDictionary *body = [@{@"to": @(self.peer), @"room": self.room ?: @""} mutableCopy];
    if (reason.length) { body[@"reason"] = reason; body[@"kind"] = self.kind; }
    [LGAPI post:@"/call_cancel" body:body completion:^(NSDictionary *json, NSError *error) { }];
    [self finishAfter:0];
}

- (void)hangupTapped {
    [LGAPI post:@"/call_end" body:@{@"to": @(self.peer), @"room": self.room ?: @""}
      completion:^(NSDictionary *json, NSError *error) { }];
    [self finishAfter:0];
}

- (void)becomeActive {
    if (self.active) { return; }
    self.active = YES;
    self.statusLabel.text = @"通话中";
    [self.actionButtons makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [self.actionButtons removeAllObjects];
    [self startCallTimer:0 countdown:NO];

    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    CGFloat y = h - 170;
    [self buttonAt:CGPointMake(w / 2 - 110, y) color:[UIColor colorWithWhite:1 alpha:0.16]
              image:@"mic.slash.fill" action:@selector(muteTapped) title:@"静音"];
    [self buttonAt:CGPointMake(w / 2, y) color:[UIColor colorWithRed:0.86 green:0.20 blue:0.24 alpha:1]
              image:@"phone.down.fill" action:@selector(hangupTapped) title:@"挂断"];
    [self buttonAt:CGPointMake(w / 2 + 110, y) color:[UIColor colorWithWhite:1 alpha:0.16]
              image:@"speaker.wave.2.fill" action:@selector(speakerTapped) title:@"扬声器"];

    if ([self.kind isEqualToString:@"video"]) { [self startCameraPreview]; }
}

- (void)muteTapped {
    LGToast(@"已静音（本端）");
}

- (void)speakerTapped {
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayAndRecord mode:AVAudioSessionModeVoiceChat
                options:AVAudioSessionCategoryOptionDefaultToSpeaker error:nil];
    [session setActive:YES error:nil];
    LGToast(@"已切换到扬声器");
}

- (void)startCameraPreview {
    AVCaptureSession *session = [[AVCaptureSession alloc] init];
    session.sessionPreset = AVCaptureSessionPresetMedium;
    AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithDeviceType:AVCaptureDeviceTypeBuiltInWideAngleCamera
                                                                 mediaType:AVMediaTypeVideo position:AVCaptureDevicePositionFront];
    if (!device) { return; }
    AVCaptureDeviceInput *input = [AVCaptureDeviceInput deviceInputWithDevice:device error:nil];
    if (input && [session canAddInput:input]) { [session addInput:input]; }
    self.capture = session;
    self.preview = [AVCaptureVideoPreviewLayer layerWithSession:session];
    self.preview.frame = CGRectMake(16, 320, self.view.bounds.size.width - 32, 260);
    self.preview.videoGravity = AVLayerVideoGravityResizeAspectFill;
    self.preview.cornerRadius = 20;
    self.preview.masksToBounds = YES;
    [self.view.layer insertSublayer:self.preview atIndex:0];
    [session startRunning];
}

- (void)finishAfter:(double)delay {
    if (self.finished) { return; }
    self.finished = YES;
    [self stopRinging];
    [self.tickTimer invalidate];
    [self.capture stopRunning];
    
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback
                                     withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (gCurrentCall == self) { gCurrentCall = nil; }
        [self dismissViewControllerAnimated:YES completion:^{
            if (self.onFinish) { self.onFinish(); }
        }];
    });
}

- (void)signal:(NSNotification *)note {
    NSDictionary *event = note.object;
    if (![event isKindOfClass:[NSDictionary class]]) { return; }
    NSString *action = STR(event[@"action"]);
    NSString *room = STR(event[@"room"]);
    if (room.length && self.room.length && ![room isEqualToString:self.room]) { return; }
    if ([action isEqualToString:@"accept"]) {
        [self stopRinging];
        [self becomeActive];
    } else if ([action isEqualToString:@"reject"]) {
        self.statusLabel.text = @"对方已拒绝";
        [self finishAfter:1.4];
    } else if ([action isEqualToString:@"busy"]) {
        self.statusLabel.text = @"对方正在通话中";
        [self finishAfter:1.4];
    } else if ([action isEqualToString:@"end"]) {
        self.statusLabel.text = self.active ? @"通话已结束" : @"对方已挂断";
        [self finishAfter:1.2];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopRinging];
    [self.tickTimer invalidate];
    [self.capture stopRunning];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end

@implementation MainTabController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();

    self.container = [[UIView alloc] initWithFrame:self.view.bounds];
    [self.view addSubview:self.container];

    self.chat = [[ChatListViewController alloc] init];
    self.chatNav = [[UINavigationController alloc] initWithRootViewController:self.chat];
    self.chatNav.navigationBarHidden = YES;

    self.feed = [[FeedViewController alloc] init];
    
    self.search = [[SearchViewController alloc] initWithMoments:@[]];
    UINavigationController *videoNav = [[UINavigationController alloc] initWithRootViewController:self.search];
    videoNav.navigationBarHidden = YES;
    self.videoSearchNav = videoNav;
    self.ai = [[AIChatViewController alloc] init];
    self.aiNav = [[UINavigationController alloc] initWithRootViewController:self.ai];
    self.aiNav.navigationBarHidden = YES;
    self.forum = [[ForumViewController alloc] init];
    self.notif = [[NotifViewController alloc] init];
    self.me = [[MeViewController alloc] init];
    self.meNav = [[UINavigationController alloc] initWithRootViewController:self.me];
    self.meNav.navigationBarHidden = YES;

    __weak typeof(self) weakSelf = self;
    self.chat.onUnread = ^(NSInteger unread) {
        weakSelf.chatUnread = unread;
        [weakSelf refreshBadge];
    };
    self.notif.onLoaded = ^(NSInteger unread) {
        weakSelf.notifUnread = unread;
        [weakSelf refreshBadge];
    };
    
    __weak typeof(self) weakAI = self;
    self.ai.onMessages = ^{
        MainTabController *strong = weakAI;
        if (!strong) { return; }
        [strong.aiNav pushViewController:strong.notif animated:YES];
    };
    
    __weak typeof(self) weakForum = self;
    self.forum.onSearch = ^{
        MainTabController *strong = weakForum;
        if (!strong) { return; }
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:strong.search];
        nav.navigationBarHidden = YES;
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        strong.search.onBack = ^{ [nav dismissViewControllerAnimated:YES completion:nil]; };
        [strong presentViewController:nav animated:YES completion:nil];
    };
    self.me.onLogout = ^{
        MainTabController *strong = weakSelf;
        if (!strong) { return; }
        [[LGPoller shared] stop];
        UIWindow *window = strong.view.window;
        window.rootViewController = [[AccountViewController alloc] init];
        [UIView transitionWithView:window duration:0.3 options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{ [window makeKeyAndVisible]; } completion:nil];
    };

    self.bar = [[LGBar alloc] initWithTitles:@[LGT(@"聊天"), LGT(@"视频"), LGT(@"AI"), LGT(@"论坛"), LGT(@"我的")]
                                    symbols:@[@"bubble.left.and.bubble.right.fill", @"play.rectangle.fill",
                                              @"sparkles", @"text.bubble.fill", @"person.crop.circle.fill"]];
    self.bar.badgeIndex = 0;
    self.bar.onSelect = ^(NSInteger index) { [weakSelf switchTo:index]; };
    self.chatNav.delegate = self;
    self.aiNav.delegate = self;
    self.meNav.delegate = self;
    [self.view addSubview:self.bar];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(barStyleChanged)
                                                 name:@"LGBarStyleChanged" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(feedLoaded:)
                                                 name:@"LGFeedLoaded" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(callEvent:)
                                                 name:@"LGCallSignal" object:nil];

    if (LGIsGuest()) {
        UILabel *banner = LBL(CGRectMake(0, 0, self.view.bounds.size.width, 30),
                              @"游客模式 · 仅可浏览界面，联网功能需登录后使用", 11, UIFontWeightSemibold, [UIColor whiteColor]);
        banner.textAlignment = NSTextAlignmentCenter;
        banner.backgroundColor = [UIColor colorWithRed:0.85 green:0.45 blue:0.15 alpha:1.0];
        banner.tag = 910;
        banner.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [self.view addSubview:banner];
    }
    [self switchTo:0];
    [self.notif loadNotifs];
    if (!LGIsGuest()) { LGPreloadStickers(); [[LGPoller shared] start]; }
}

- (void)navigationController:(UINavigationController *)navigationController willShowViewController:(UIViewController *)viewController animated:(BOOL)animated {
    BOOL isRoot = (navigationController == self.chatNav && viewController == self.chat) ||
                  (navigationController == self.meNav && viewController == self.me) ||
                  (navigationController == self.aiNav && viewController == self.ai);
    self.bar.hidden = !isRoot;
    if (!isRoot) {
        self.chatNav.view.frame = self.container.bounds;
        self.meNav.view.frame = self.container.bounds;
    }
}

- (void)refreshBadge {
    [self.bar setBadgeHidden:(self.chatUnread + self.notifUnread) == 0];
}

- (void)callEvent:(NSNotification *)note {
    NSDictionary *event = [note.object isKindOfClass:[NSDictionary class]] ? note.object : nil;
    if (!event) { return; }
    if (![STR(event[@"action"]) isEqualToString:@"ring"]) { return; }
    NSInteger from = [event[@"from"] integerValue];
    if (from <= 0 || from == [LGMeId() integerValue]) { return; }
    if ([CallViewController current]) { return; }
    NSString *name = STR(event[@"fromName"]);
    if (!name.length) { name = @"对方"; }
    CallViewController *call = [[CallViewController alloc] initWithPeer:from name:name
                                                                   kind:STR(event[@"kind"])
                                                                   room:STR(event[@"room"]) incoming:YES];
    call.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:call animated:YES completion:nil];
}

- (void)barStyleChanged {
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
    [self.bar setNeedsLayout];
}

- (void)feedLoaded:(NSNotification *)note {
    if (self.feed.moments) { [self.search updateMoments:self.feed.moments]; }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat h = self.view.bounds.size.height;
    CGFloat w = self.view.bounds.size.width;
    self.container.frame = self.view.bounds;
    NSInteger barStyle = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.barStyle"];
    if (barStyle < 0 || barStyle > 9) {
        barStyle = 0;
        [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"lg.barStyle"];
    }
    if (barStyle == 1) {
        self.bar.frame = CGRectMake(0, h - self.view.safeAreaInsets.bottom - 64, w, 64 + self.view.safeAreaInsets.bottom);
    } else if (barStyle == 3) {
        self.bar.frame = CGRectMake(0, h - self.view.safeAreaInsets.bottom - 58, w, 58 + self.view.safeAreaInsets.bottom);
    } else if (barStyle == 4) {
        self.bar.frame = CGRectMake(10, h - self.view.safeAreaInsets.bottom - 74, w - 20, 70);
    } else if (barStyle == 5) {
        self.bar.frame = CGRectMake(0, h - self.view.safeAreaInsets.bottom - 62, w, 62 + self.view.safeAreaInsets.bottom);
    } else if (barStyle == 6) {
        self.bar.frame = CGRectMake((w - 280) / 2, h - self.view.safeAreaInsets.bottom - 64, 280, 54);
    } else if (barStyle == 7) {
        self.bar.frame = CGRectMake(14, h - self.view.safeAreaInsets.bottom - 80, w - 28, 68);
    } else if (barStyle == 8) {
        self.bar.frame = CGRectMake(8, h - self.view.safeAreaInsets.bottom - 76, w - 16, 68);
    } else if (barStyle == 9) {
        self.bar.frame = CGRectMake(12, h - self.view.safeAreaInsets.bottom - 70, w - 24, 56);
    } else {
        self.bar.frame = CGRectMake(16, h - self.view.safeAreaInsets.bottom - 78, w - 32, 66);
    }
    [self.bar lgApplyStyle:barStyle];
    
    self.ai.bottomInset = MAX(0, h - self.bar.frame.origin.y);
    if (self.ai.viewIfLoaded) { [self.ai.view setNeedsLayout]; }
    if (self.current == (UIViewController *)self.chatNav || self.current == (UIViewController *)self.meNav ||
        self.current == (UIViewController *)self.aiNav) {
        self.current.view.frame = self.container.bounds;
    }
}

- (void)switchTo:(NSInteger)index {
    NSArray *pages = @[self.chatNav, self.feed, self.aiNav, self.forum, self.meNav];
    
    for (UIViewController *page in pages) {
        if (page.view.superview != self.container || !page.parentViewController) {
            if (!page.parentViewController) [self addChildViewController:page];
            page.view.frame = self.container.bounds;
            if (page.view.superview != self.container) [self.container addSubview:page.view];
            [page didMoveToParentViewController:self];
        }
        page.view.hidden = (page != pages[index]);
    }
    UIViewController *target = pages[index];
    self.current = target;
    self.feed.onScreen = (index == 1);
    if (index == 1) { [self.feed resumePlayback]; } else { [self.feed pausePlayback]; }
    [self.bar setSelectedIndex:index animated:YES];
    
    UINavigationController *nav = [target isKindOfClass:[UINavigationController class]] ? (UINavigationController *)target : nil;
    self.bar.hidden = (nav && nav.viewControllers.count > 1);
    if (nav) { nav.view.frame = self.container.bounds; }
    if (index == 3) { [self.forum reloadPosts]; }
    if (index == 1) { [self checkVacc]; }
}

- (void)checkVacc {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) { return; }   
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (account && STR(account[@"name"]).length) { return; }
        VaccViewController *vacc = [[VaccViewController alloc] init];
        vacc.modalPresentationStyle = UIModalPresentationFullScreen;
        vacc.onDone = ^{
            self_.vaccChecked = NO;
            [vacc dismissViewControllerAnimated:YES completion:^{
                [self_.feed loadFeed];
            }];
        };
        [self_ presentViewController:vacc animated:YES completion:nil];
    }];
}

@end

#pragma mark - 视频号注册

@implementation VaccViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    self.titleLabel = LBL(CGRectMake(24, 76, w - 48, 34), @"开通视频号", 26, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:self.titleLabel];
    [self.view addSubview:LBL(CGRectMake(24, 116, w - 48, 44),
                             @"发布视频和评论前，需要先注册一个视频号名字（全局唯一）。",
                             13, UIFontWeightRegular, M3Variant())];

    self.nameField = FIELD(CGRectMake(20, 180, w - 40, 50), @"视频号名字", NO);
    self.nameField.delegate = self;
    [self.view addSubview:self.nameField];

    self.bioField = FIELD(CGRectMake(20, 244, w - 40, 50), @"一句话简介（可留空）", NO);
    [self.view addSubview:self.bioField];

    self.actionButton = FILLED(CGRectMake(20, 316, w - 40, 50), @"创建视频号", self, @selector(createTapped));
    [self.view addSubview:self.actionButton];
    [self loadExisting];

    self.hint = LBL(CGRectMake(20, 380, w - 40, 60), @"", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:self.hint];

    UIButton *close = BTN(CGRectMake(w - 64, 44, 48, 36), @"关闭", self, @selector(closeTapped));
    [self.view addSubview:close];
    UIButton *refresh = BTN(CGRectMake(20, 446, w - 40, 40), @"我已经注册过视频号 · 刷新状态", self, @selector(refreshStatus));
    refresh.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:refresh];
    UIButton *home = BTN(CGRectMake(20, 496, w - 40, 40), @"进入我的视频号主页", self, @selector(openHome));
    home.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:home];
}

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)openHome {
    VaccHomeViewController *page = [[VaccHomeViewController alloc] initWithUid:[LGMeId() integerValue]];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)refreshStatus {
    self.hint.text = @"正在向服务端确认…";
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (error || [json[@"ok"] isEqual:@NO]) {
            NSString *reason = error ? error.localizedDescription : STR(json[@"error"]);
            self_.hint.text = reason.length ? reason : @"查询失败";
            return;
        }
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (account && STR(account[@"name"]).length) {
            self_.existing = YES;
            self_.titleLabel.text = @"视频号资料";
            [self_.actionButton setTitle:@"保存资料" forState:UIControlStateNormal];
            self_.nameField.text = STR(account[@"name"]);
            self_.bioField.text = STR(account[@"bio"]);
            self_.hint.text = [NSString stringWithFormat:@"已确认：%@", STR(account[@"name"])];
            if (self_.onDone) { self_.onDone(); }
        } else {
            self_.hint.text = @"服务端没有查到你的视频号（账号存在但名字为空时也算未开通），请在上方填写名字完成开通。";
        }
    }];
}

- (void)createTapped {
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!self.existing && name.length < 2) { self.hint.text = @"名字至少 2 个字"; return; }
    __weak typeof(self) weakSelf = self;
    void (^submit)(void) = ^{
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        NSDictionary *payload = self_.existing
            ? @{@"bio": self_.bioField.text ?: @""}
            : @{@"name": name, @"bio": self_.bioField.text ?: @""};
        [LGAPI post:@"/vacc" body:payload
          completion:^(NSDictionary *json, NSError *error) {
            typeof(self) self_2 = weakSelf;
            if (!self_2) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                NSString *msg = error ? error.localizedDescription : STR(json[@"error"]);
                if ([msg rangeOfString:@"占用"].location != NSNotFound) { msg = @"这个名字已被占用，换一个试试"; }
                self_2.hint.text = msg.length ? msg : @"保存失败，请重试";
                return;
            }
            BOOL wasNew = !self_2.existing;
            self_2.hint.text = wasNew ? @"视频号创建成功" : @"已保存";
            self_2.existing = YES;
            [self_2.titleLabel setText:@"视频号资料"];
            [self_2.actionButton setTitle:@"保存资料" forState:UIControlStateNormal];
            if (self_2.onDone) { self_2.onDone(); }
            if (wasNew) {
                VaccHomeViewController *home = [[VaccHomeViewController alloc] initWithUid:[LGMeId() integerValue]];
                UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:home];
                nav.navigationBarHidden = YES;
                nav.modalPresentationStyle = UIModalPresentationFullScreen;
                [self_2 presentViewController:nav animated:YES completion:nil];
            }
        }];
    };
    if (self.existing) { submit(); return; }
    
    self.hint.text = @"正在创建视频号…";
    submit();
}

- (void)loadExisting {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vacc" completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_ || error) { return; }
        NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
        if (!account || !STR(account[@"name"]).length) { return; }
        self_.existing = YES;
        self_.titleLabel.text = @"视频号资料";
        [self_.actionButton setTitle:@"保存资料" forState:UIControlStateNormal];
        self_.nameField.text = STR(account[@"name"]);
        self_.nameField.userInteractionEnabled = NO;
        self_.nameField.alpha = 0.55;
        self_.nameField.placeholder = @"视频号名字（注册后不可修改）";
        self_.bioField.text = STR(account[@"bio"]);
        self_.hint.text = [NSString stringWithFormat:@"已开通：%@ · 名字不可修改，只保存简介", STR(account[@"name"])];
    }];
}

@end

@implementation LGKeyboardKeeper

+ (instancetype)keep:(UIView *)target gap:(CGFloat)gap {
    LGKeyboardKeeper *keeper = [[LGKeyboardKeeper alloc] init];
    keeper.target = target;
    keeper.gap = gap;
    [[NSNotificationCenter defaultCenter] addObserver:keeper selector:@selector(keyboard:)
                                                 name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:keeper selector:@selector(keyboard:)
                                                 name:UIKeyboardWillHideNotification object:nil];
    return keeper;
}

- (void)keyboard:(NSNotification *)note {
    UIView *target = self.target;
    if (!target) { return; }
    UIWindow *window = target.window;
    if (!window) { return; }
    CGRect frame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGFloat keyboardTop = [note.name isEqualToString:UIKeyboardWillHideNotification]
        ? window.bounds.size.height
        : [window convertRect:frame fromWindow:nil].origin.y;
    CGFloat height = target.bounds.size.height;
    CGFloat y = keyboardTop - height - self.gap;
    if (y < 0) { y = 0; }
    double duration = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    [UIView animateWithDuration:(duration > 0 ? duration : 0.25) animations:^{
        CGRect rect = target.frame;
        rect.origin.y = y;
        target.frame = rect;
    }];
}

@end

#pragma mark - 账号页

#pragma mark - 视频播放（下载后本地播放 + 保存相册）

#pragma mark - 视频投稿页

@interface VideoComposeViewController : UIViewController <UITextViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, copy) NSString *vaccName;
@property (nonatomic, copy) void (^onPublished)(void);
@property (nonatomic, strong) NSData *videoData;
@property (nonatomic, assign) double videoDuration;
@property (nonatomic, strong) UIImageView *preview;
@property (nonatomic, strong) UILabel *previewHint;
@property (nonatomic, strong) UIImageView *playIcon;
@property (nonatomic, strong) UITextView *captionView;
@property (nonatomic, strong) UILabel *placeholder;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UISegmentedControl *visibility;
@property (nonatomic, strong) UIButton *publishButton;
@property (nonatomic, strong) id keeper;
@end

@implementation VideoComposeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    UIButton *close = BTN(CGRectMake(10, 52, 44, 36), @"✕", self, @selector(closeTapped));
    close.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightSemibold];
    [close setTitleColor:M3Primary() forState:UIControlStateNormal];
    [self.view addSubview:close];
    [self.view addSubview:LBL(CGRectMake(58, 54, w - 80, 30), @"投稿视频", 18, UIFontWeightBold, M3OnSurface())];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 96, w, h - 96 - 96)];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    [self.view addSubview:scroll];

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 10, w - 32, 94)];
    hero.backgroundColor = M3PrimaryContainer();
    hero.layer.cornerRadius = 24;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:hero];
    [hero addSubview:LBL(CGRectMake(18, 16, w - 70, 26), @"发布一条视频", 20, UIFontWeightBold, M3OnSurface())];
    NSString *name = self.vaccName.length ? self.vaccName : @"我的";
    UILabel *sub = LBL(CGRectMake(18, 46, w - 70, 32), [NSString stringWithFormat:@"投稿到「%@」视频号\n视频会出现在推荐流里", name], 11, UIFontWeightRegular, M3Variant());
    sub.numberOfLines = 2;
    [hero addSubview:sub];

    UIView *videoCard = [[UIView alloc] initWithFrame:CGRectMake(16, 118, w - 32, 220)];
    videoCard.backgroundColor = [UIColor blackColor];
    videoCard.layer.cornerRadius = 24;
    videoCard.layer.cornerCurve = kCACornerCurveContinuous;
    videoCard.clipsToBounds = YES;
    [scroll addSubview:videoCard];
    self.preview = [[UIImageView alloc] initWithFrame:videoCard.bounds];
    self.preview.contentMode = UIViewContentModeScaleAspectFill;
    self.preview.clipsToBounds = YES;
    [videoCard addSubview:self.preview];
    self.playIcon = [[UIImageView alloc] initWithFrame:CGRectMake((w - 64) / 2, 84, 64, 64)];
    self.playIcon.image = [UIImage systemImageNamed:@"play.circle.fill"];
    self.playIcon.tintColor = [UIColor colorWithWhite:1 alpha:0.92];
    [videoCard addSubview:self.playIcon];
    self.previewHint = LBL(CGRectMake(20, 156, w - 72, 22), @"点击选择视频", 14, UIFontWeightSemibold, [UIColor whiteColor]);
    self.previewHint.textAlignment = NSTextAlignmentCenter;
    [videoCard addSubview:self.previewHint];
    [videoCard addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(chooseVideo)]];

    UIView *captionCard = [[UIView alloc] initWithFrame:CGRectMake(16, 352, w - 32, 184)];
    captionCard.backgroundColor = M3Container();
    captionCard.layer.cornerRadius = 24;
    captionCard.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:captionCard];
    [captionCard addSubview:LBL(CGRectMake(18, 16, w - 70, 20), @"视频简介", 15, UIFontWeightSemibold, M3OnSurface())];
    [captionCard addSubview:LBL(CGRectMake(18, 40, w - 70, 18), @"简介里写 #标签，发布后标签会变蓝", 11, UIFontWeightRegular, M3Variant())];
    self.captionView = [[UITextView alloc] initWithFrame:CGRectMake(16, 64, w - 64, 94)];
    self.captionView.backgroundColor = M3High();
    self.captionView.textColor = M3OnSurface();
    self.captionView.font = [UIFont systemFontOfSize:14];
    self.captionView.layer.cornerRadius = 16;
    self.captionView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);
    self.captionView.delegate = self;
    [captionCard addSubview:self.captionView];
    self.placeholder = LBL(CGRectMake(30, 76, w - 92, 20), @"例如：今天的日落 #旅行 #日常", 13, UIFontWeightRegular, M3Variant());
    [captionCard addSubview:self.placeholder];
    self.countLabel = LBL(CGRectMake(w - 100, 164, 66, 16), @"0 / 200", 10, UIFontWeightMedium, M3Variant());
    self.countLabel.textAlignment = NSTextAlignmentRight;
    [captionCard addSubview:self.countLabel];

    UIView *visCard = [[UIView alloc] initWithFrame:CGRectMake(16, 548, w - 32, 68)];
    visCard.backgroundColor = M3Container();
    visCard.layer.cornerRadius = 24;
    visCard.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:visCard];
    [visCard addSubview:LBL(CGRectMake(18, 12, 100, 40), @"谁可以看", 14, UIFontWeightSemibold, M3OnSurface())];
    self.visibility = [[UISegmentedControl alloc] initWithItems:@[@"公开", @"仅好友"]];
    self.visibility.frame = CGRectMake(120, 14, w - 168, 38);
    self.visibility.selectedSegmentIndex = 0;
    self.visibility.selectedSegmentTintColor = M3Primary();
    [self.visibility setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor whiteColor]} forState:UIControlStateSelected];
    [visCard addSubview:self.visibility];

    self.statusLabel = LBL(CGRectMake(18, 626, w - 36, 20), @"", 12, UIFontWeightRegular, M3Variant());
    [scroll addSubview:self.statusLabel];
    scroll.contentSize = CGSizeMake(w, 664);

    self.publishButton = FILLED(CGRectMake(16, h - 86, w - 32, 52), @"发布视频", self, @selector(publishTapped));
    [self.view addSubview:self.publishButton];

    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.keeper = [LGKeyboardKeeper keep:self.publishButton gap:12];
    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    bar.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
                  [[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(dismissKeyboard)]];
    [bar sizeToFit];
    self.captionView.inputAccessoryView = bar;
}

- (void)dismissKeyboard { [self.view endEditing:YES]; }

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)chooseVideo {
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)textViewDidChange:(UITextView *)textView {
    self.placeholder.hidden = textView.text.length > 0;
    NSUInteger count = textView.text.length;
    self.countLabel.text = [NSString stringWithFormat:@"%lu / 200", (unsigned long)count];
    self.countLabel.textColor = count > 200 ? [UIColor colorWithRed:1 green:0.2 blue:0.3 alpha:1] : M3Variant();
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSURL *url = info[UIImagePickerControllerMediaURL];
    if (!url) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
    NSData *data = [NSData dataWithContentsOfURL:url];
    [picker dismissViewControllerAnimated:YES completion:^{
        self.videoData = data;
        self.previewHint.text = @"已选择视频 · 点击更换";
        self.preview.image = nil;
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
            AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
            gen.appliesPreferredTrackTransform = YES;
            NSError *err = nil;
            CGImageRef cg = [gen copyCGImageAtTime:kCMTimeZero actualTime:nil error:&err];
            UIImage *thumb = cg ? [UIImage imageWithCGImage:cg] : nil;
            if (cg) { CGImageRelease(cg); }
            double duration = CMTimeGetSeconds(asset.duration);
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                self_.preview.image = thumb;
                self_.videoDuration = duration > 0 ? duration : 0;
                self_.previewHint.text = [NSString stringWithFormat:@"已选择视频 · %.0f 秒 · 点击更换", duration > 0 ? duration : 0];
                self_.statusLabel.text = [NSString stringWithFormat:@"视频大小 %.1f MB", data.length / 1048576.0];
            });
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)publishTapped {
    if (!self.videoData.length) { self.statusLabel.text = @"先选择一个视频"; return; }
    NSString *caption = self.captionView.text ?: @"";
    self.publishButton.enabled = NO;
    self.statusLabel.text = @"上传中…";
    LGUploadHUD *hud = [LGUploadHUD showInView:self.view totalBytes:self.videoData.length];
    __weak typeof(self) weakSelf = self;
    LGUploadFileProgress(self.videoData, @"video.mp4", @"video/mp4", ^(double value) {
        [hud updateProgress:value];
    }, ^(NSString *url) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!url.length) {
            [hud finishSuccess:NO message:@"视频上传失败，请检查网络"];
            self_.publishButton.enabled = YES;
            self_.statusLabel.text = @"视频上传失败";
            return;
        }
        [hud finishSuccess:YES message:@"视频已上传，正在发布"];
        self_.statusLabel.text = @"正在发布…";
        NSDictionary *video = @{@"url": url};
        NSString *vis = self_.visibility.selectedSegmentIndex == 0 ? @"public" : @"friends";
        NSString *clientId = [[NSUUID UUID] UUIDString];
        [LGAPI post:@"/moments" body:@{@"content": caption, @"visibility": vis, @"video": video, @"vdur": @(self_.videoDuration), @"client_id": clientId}
          completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_2 = weakSelf;
                if (!self_2) { return; }
                if (error || [json[@"ok"] isEqual:@NO]) {
                    self_2.publishButton.enabled = YES;
                    self_2.statusLabel.text = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"发布失败");
                    return;
                }
                self_2.statusLabel.text = @"已发布";
                if (self_2.onPublished) { self_2.onPublished(); }
                [self_2 dismissViewControllerAnimated:YES completion:nil];
            });
        }];
    });
}

@end

@interface MomentPlayerViewController : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, copy) NSString *videoURLString;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, copy) NSString *localPath;
@property (nonatomic, strong) NSDictionary *moment;
@property (nonatomic, copy) NSString *vaccName;
@property (nonatomic, copy) NSString *pendingCaption;
@property (nonatomic, copy) NSString *pendingClientId;
@property (nonatomic, copy) void (^onChanged)(void);
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) UILabel *likeCountLabel;
@property (nonatomic, assign) BOOL liked;
@end

@implementation MomentPlayerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.player = [AVPlayer playerWithPlayerItem:nil];
    AVPlayerLayer *layer = [AVPlayerLayer playerLayerWithPlayer:self.player];
    layer.frame = self.view.bounds;
    layer.videoGravity = AVLayerVideoGravityResizeAspect;
    [self.view.layer addSublayer:layer];

    UIButton *close = BTN(CGRectMake(14, 50, 48, 34), @"关闭", self, @selector(closeTapped));
    [close setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.view addSubview:close];
    UIButton *save = BTN(CGRectMake(self.view.bounds.size.width - 110, 50, 96, 34), @"保存相册", self, @selector(saveTapped));
    [save setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    save.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:save];

    UIButton *publish = BTN(CGRectMake(self.view.bounds.size.width - 154, 46, 38, 38), @"", self, @selector(publishTapped));
    [publish setImage:LGIconImage(@"plus", 20) forState:UIControlStateNormal];
    publish.tintColor = [UIColor whiteColor];
    publish.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.16];
    publish.layer.cornerRadius = 19;
    publish.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:publish];

    CGFloat ph = self.view.bounds.size.height;
    self.likeButton = BTN(CGRectMake(self.view.bounds.size.width - 62, ph - 118, 44, 44), @"", self, @selector(likeTapped));
    [self.likeButton setImage:[UIImage systemImageNamed:@"heart"] forState:UIControlStateNormal];
    self.likeButton.tintColor = [UIColor whiteColor];
    [self.view addSubview:self.likeButton];
    self.likeCountLabel = LBL(CGRectMake(self.view.bounds.size.width - 100, ph - 72, 78, 20), @"", 12, UIFontWeightMedium, [UIColor whiteColor]);
    self.likeCountLabel.textAlignment = NSTextAlignmentCenter;
    self.likeCountLabel.tag = 9501;
    [self.view addSubview:self.likeCountLabel];
    [self updateLikeUI];

    self.status = LBL(CGRectMake(24, self.view.bounds.size.height / 2 - 10, self.view.bounds.size.width - 48, 22),
                      @"正在下载视频…", 14, UIFontWeightRegular, [UIColor whiteColor]);
    self.status.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.status];
    [self download];
}

- (void)download {
    if (!self.videoURLString.length) { self.status.text = @"这条动态没有视频"; return; }
    __weak typeof(self) weakSelf = self;
    [LGMedia videoFor:self.videoURLString progress:^(double value) {
        weakSelf.status.text = [NSString stringWithFormat:@"下载中 %.0f%%", value * 100];
    } completion:^(NSString *path, NSString *errorText) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        if (!path.length) {
            self_.status.text = [NSString stringWithFormat:@"下载失败：%@", errorText.length ? errorText : @"未知错误"];
            return;
        }
        self_.localPath = path;
        self_.status.text = @"";
        AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL fileURLWithPath:path]];
        [self_.player replaceCurrentItemWithPlayerItem:item];
        [self_.player play];
    }];
}

- (void)updateLikeUI {
    NSArray *likes = [self.moment[@"likes"] isKindOfClass:[NSArray class]] ? self.moment[@"likes"] : @[];
    NSInteger count = likes.count;
    NSString *me = LGMeId();
    self.liked = NO;
    for (id who in likes) {
        if ([STR(who) isEqualToString:me]) { self.liked = YES; break; }
    }
    UIImage *icon = [UIImage systemImageNamed:(self.liked ? @"heart.fill" : @"heart")];
    [self.likeButton setImage:icon forState:UIControlStateNormal];
    self.likeButton.tintColor = self.liked ? [UIColor colorWithRed:1.0 green:0.18 blue:0.33 alpha:1.0] : [UIColor whiteColor];
    self.likeCountLabel.text = [NSString stringWithFormat:@"%ld", (long)count];
}

- (void)likeTapped {
    NSDictionary *moment = self.moment;
    NSString *mid = STR(moment[@"id"]);
    if (!mid.length) { LGToast(@"这条视频不能点赞"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/like" body:@{@"moment_id": mid} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) { LGToast(error ? error.localizedDescription : @"点赞失败"); return; }
            BOOL liked = [json[@"liked"] boolValue];
            NSInteger count = [json[@"likes"] integerValue];
            self_.liked = liked;
            [self_.likeButton setImage:[UIImage systemImageNamed:(liked ? @"heart.fill" : @"heart")] forState:UIControlStateNormal];
            self_.likeButton.tintColor = liked ? [UIColor colorWithRed:1.0 green:0.18 blue:0.33 alpha:1.0] : [UIColor whiteColor];
            self_.likeCountLabel.text = [NSString stringWithFormat:@"%ld", (long)count];
            if (self_.onChanged) { self_.onChanged(); }
        });
    }];
}

- (void)publishTapped {
    VideoComposeViewController *page = [[VideoComposeViewController alloc] init];
    page.vaccName = self.vaccName;
    page.onPublished = self.onChanged;
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    if (!videoURL) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
    NSData *data = [NSData dataWithContentsOfURL:videoURL];
    [picker dismissViewControllerAnimated:YES completion:^{
        self.status.text = @"视频上传中…";
        __weak typeof(self) weakSelf = self;
        LGUploadHUD *hud = [LGUploadHUD showInView:self.view totalBytes:data.length];
        LGUploadFileProgress(data, @"video.mp4", @"video/mp4", ^(double value) {
            [hud updateProgress:value];
        }, ^(NSString *url) {
            typeof(self) self_ = weakSelf;
            if (!self_ || !url.length) {
                [hud finishSuccess:NO message:@"视频上传失败，请检查网络"];
                self_.status.text = @"视频上传失败";
                return;
            }
            [hud finishSuccess:YES message:@"视频已上传，正在发布"];
            self_.status.text = @"正在发布…";
            NSDictionary *video = @{@"url": url};
            NSString *clientId = self.pendingClientId.length ? self.pendingClientId : [[NSUUID UUID] UUIDString];
            self.pendingClientId = clientId;
            [LGAPI post:@"/moments" body:@{@"content": self.pendingCaption ?: @"", @"visibility": @"public", @"video": video, @"vdur": @0, @"client_id": clientId}
              completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_2 = weakSelf;
                    if (!self_2) { return; }
                    if (error || [json[@"ok"] isEqual:@NO]) { self_2.status.text = error ? error.localizedDescription : STR(json[@"error"]); return; }
                    self_2.status.text = @"已发布";
                    if (self_2.onChanged) { self_2.onChanged(); }
                    [self_2 dismissViewControllerAnimated:YES completion:nil];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)closeTapped {
    [self.player pause];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    if (!self.localPath.length) { LGToast(@"视频还没下载完成"); return; }
    UISaveVideoAtPathToSavedPhotosAlbum(self.localPath, self, @selector(videoSaved:error:), nil);
}

- (void)videoSaved:(NSString *)path error:(NSError *)error {
    dispatch_async(dispatch_get_main_queue(), ^{
        LGToast(error ? @"保存失败，请在设置里允许相册权限" : @"已保存到相册");
    });
}

@end

@implementation VaccFavViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"我的收藏");
    self.table = LGAddTable(self, self, CGRectMake(0, 100, self.view.bounds.size.width, self.view.bounds.size.height - 100));
    self.table.rowHeight = 92;
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vfav_list" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.list = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
            [self_.table reloadData];
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.list.count ? self.list.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"fav"];
    if (!self.list.count) {
        cell.textLabel.text = @"还没有收藏的视频";
        cell.textLabel.textColor = M3Variant();
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        return cell;
    }
    NSDictionary *m = self.list[indexPath.row];
    NSString *content = STR(m[@"content"]);
    cell.textLabel.text = content.length ? content : @"收藏的视频";
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    NSDictionary *author = [m[@"author"] isKindOfClass:[NSDictionary class]] ? m[@"author"] : nil;
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", STR(author[@"name"]).length ? STR(author[@"name"]) : @"视频号", LGTimeText([m[@"ts"] doubleValue])];
    cell.detailTextLabel.textColor = M3Variant();
    cell.backgroundColor = M3Container();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (!self.list.count) { return; }
    NSDictionary *m = self.list[indexPath.row];
    NSDictionary *video = [m[@"video"] isKindOfClass:[NSDictionary class]] ? m[@"video"] : ([m[@"video"] isKindOfClass:[NSString class]] ? @{@"url": m[@"video"]} : nil);
    if (!STR(video[@"url"]).length) { LGToast(@"这条收藏没有视频地址"); return; }
    MomentPlayerViewController *page = [[MomentPlayerViewController alloc] init];
    page.videoURLString = AbsoluteURL(video[@"url"]);
    page.moment = m;
    page.vaccName = self.vaccName;
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

@end

@implementation VaccNotifViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    LGAddHeader(self, self, @"视频号通知");
    CGFloat w = self.view.bounds.size.width;
    UIButton *all = BTN(CGRectMake(w - 104, 54, 92, 32), @"全部已读", self, @selector(readAll));
    all.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.view addSubview:all];
    self.table = LGAddTable(self, self, CGRectMake(0, 100, w, self.view.bounds.size.height - 100));
    self.table.rowHeight = 76;
    self.emptyLabel = LBL(CGRectMake(20, 200, w - 40, 30), @"", 14, UIFontWeightRegular, M3Variant());
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.emptyLabel];
    [self load];
}

- (void)backTapped { [self.navigationController popViewControllerAnimated:YES]; }

- (void)load {
    __weak typeof(self) weakSelf = self;
    [LGAPI get:@"/vnotif" completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            self_.list = [json[@"notifs"] isKindOfClass:[NSArray class]] ? json[@"notifs"] : @[];
            self_.emptyLabel.text = self_.list.count ? @"" : @"暂时没有通知";
            [self_.table reloadData];
        });
    }];
}

- (void)readAll {
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/vnotif" body:@{@"all": @YES} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            [self_ load];
            LGToast(@"已全部标为已读");
        });
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.list.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"notif"];
    NSDictionary *n = self.list[indexPath.row];
    NSString *text = STR(n[@"text"]);
    NSString *fromName = STR(n[@"from_name"]);
    cell.textLabel.text = fromName.length ? [NSString stringWithFormat:@"%@ %@", fromName, text] : text;
    cell.textLabel.font = [UIFont systemFontOfSize:14 weight:([n[@"read"] boolValue] ? UIFontWeightRegular : UIFontWeightSemibold)];
    cell.detailTextLabel.text = LGTimeText([n[@"ts"] doubleValue]);
    cell.detailTextLabel.textColor = M3Variant();
    cell.backgroundColor = M3Container();
    cell.accessoryView = [n[@"read"] boolValue] ? nil : [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 8)];
    if (![n[@"read"] boolValue]) {
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 8)];
        dot.backgroundColor = [UIColor colorWithRed:1 green:0.18 blue:0.33 alpha:1];
        dot.layer.cornerRadius = 4;
        cell.accessoryView = dot;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *n = self.list[indexPath.row];
    NSString *nid = STR(n[@"id"]);
    if (nid.length) {
        [LGAPI post:@"/vnotif" body:@{@"id": nid} completion:^(NSDictionary *json, NSError *error) { }];
    }
    [self load];
}

@end

@implementation VaccHomeViewController

- (instancetype)initWithUid:(NSInteger)uid {
    self = [super init];
    if (self) { _uid = uid; }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    if (self.uid <= 0) { self.uid = [LGMeId() integerValue]; }
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, w, self.view.bounds.size.height)];
    self.scroll.alwaysBounceVertical = YES;
    [self.view addSubview:self.scroll];

    UIButton *back = BTN(CGRectMake(10, 52, 40, 34), @"‹", self, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    back.tintColor = [UIColor whiteColor];
    [self.view addSubview:back];

    UIImageView *cover = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, w, 220)];
    cover.backgroundColor = M3Primary();
    cover.contentMode = UIViewContentModeScaleAspectFill;
    cover.clipsToBounds = YES;
    cover.tag = 8001;
    [self.scroll addSubview:cover];

    UIView *scrim = [[UIView alloc] initWithFrame:CGRectMake(0, 96, w, 124)];
    scrim.userInteractionEnabled = NO;
    CAGradientLayer *sg = [CAGradientLayer layer];
    sg.frame = scrim.bounds;
    sg.colors = @[(id)[UIColor colorWithWhite:0 alpha:0].CGColor,
                  (id)[UIColor colorWithWhite:0 alpha:0.58].CGColor];
    sg.locations = @[@0.0, @1.0];
    [scrim.layer addSublayer:sg];
    [self.scroll addSubview:scrim];

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(20, 150, 72, 72)];
    avatar.tag = 8002;
    avatar.backgroundColor = M3High();
    avatar.layer.cornerRadius = 36;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [self.scroll addSubview:avatar];

    UILabel *name = LBL(CGRectMake(104, 154, w - 124, 26), @"加载中…", 20, UIFontWeightBold, [UIColor whiteColor]);
    name.tag = 8003;
    [self.scroll addSubview:name];
    UILabel *meta = LBL(CGRectMake(104, 182, w - 124, 20), @"", 12, UIFontWeightRegular, [UIColor whiteColor]);
    meta.tag = 8004;
    meta.alpha = 0.9;
    [self.scroll addSubview:meta];
    UILabel *bio = LBL(CGRectMake(20, 236, w - 40, 40), @"", 13, UIFontWeightRegular, M3Variant());
    bio.tag = 8005;
    bio.numberOfLines = 0;
    [self.scroll addSubview:bio];

    self.followButton = FILLED(CGRectMake(16, 292, 110, 40), @"关注", self, @selector(followTapped));
    [self.scroll addSubview:self.followButton];
    if (self.uid == [LGMeId() integerValue]) { self.followButton.hidden = YES; }

    BOOL isMinePage = (self.uid == [LGMeId() integerValue]);
    UIButton *menu = BTN(CGRectMake(w - 56, 46, 40, 38), @"", self, @selector(menuTapped));
    [menu setImage:LGIconImage(@"ellipsis", 20) forState:UIControlStateNormal];
    menu.tintColor = [UIColor whiteColor];
    menu.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.28];
    menu.layer.cornerRadius = 19;
    menu.layer.cornerCurve = kCACornerCurveContinuous;
    menu.hidden = !isMinePage;
    menu.tag = 8100;
    [self.view addSubview:menu];
    [self.view bringSubviewToFront:back];

    self.statusLabel = LBL(CGRectMake(20, 318, w - 40, 20), @"", 12, UIFontWeightRegular, M3Variant());
    self.statusLabel.tag = 8020;
    [self.scroll addSubview:self.statusLabel];

    [self.scroll addSubview:LBL(CGRectMake(20, 350, w - 40, 20), @"发布的视频", 15, UIFontWeightSemibold, M3OnSurface())];
    self.statusLabel.userInteractionEnabled = YES;
    [self.statusLabel addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(reloadTapped)]];
    [self loadProfile];
    [self loadVideos];
}

- (void)reloadTapped {
    self.statusLabel.text = @"正在重新加载…";
    [self loadProfile];
    [self loadVideos];
}

- (void)backTapped {
    UINavigationController *nav = self.navigationController;
    if (nav && nav.viewControllers.count > 1) {
        [nav popViewControllerAnimated:YES];
        return;
    }
    if (nav && nav.presentingViewController) {
        [nav dismissViewControllerAnimated:YES completion:nil];
        return;
    }
    if (self.presentingViewController) {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (void)openFavorites {
    VaccFavViewController *page = [[VaccFavViewController alloc] init];
    page.vaccName = STR(self.account[@"name"]);
    [self.navigationController pushViewController:page animated:YES];
}

- (void)openNotifications {
    VaccNotifViewController *page = [[VaccNotifViewController alloc] init];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)menuTapped {
    if (self.uid != [LGMeId() integerValue]) { return; }
    NSString *name = STR(self.account[@"name"]);
    if (!name.length) {
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"还没有视频号"
                                                                       message:@"先注册一个视频号名字，之后才能发布视频、换头像和背景。"
                                                                preferredStyle:UIAlertControllerStyleActionSheet];
        [sheet addAction:[UIAlertAction actionWithTitle:@"创建视频号" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self editTapped]; }]];
        [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:sheet animated:YES completion:nil];
        return;
    }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"视频号 · %@", name]
                                                                   message:@"名字注册后不可修改"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"更换背景图" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self pickImageForKind:@"bg"]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"更换头像" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self pickImageForKind:@"avatar"]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"编辑简介" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self editBio]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"删除视频" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) { [self deleteVideoMenu]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"我的收藏" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self openFavorites]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"通知" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) { [self openNotifications]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)pickImageForKind:(NSString *)kind {
    self.pickerKind = kind;
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.image"];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)editBio {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"编辑简介" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"一句话介绍自己";
        field.text = STR(self.account[@"bio"]);
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *bio = alert.textFields.firstObject.text ?: @"";
        [LGAPI post:@"/vacc" body:@{@"bio": bio} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                if (error || [json[@"ok"] isEqual:@NO]) { LGToast(error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"保存失败")); return; }
                LGToast(@"简介已保存");
                [self_ loadProfile];
            });
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)loadProfile {
    __weak typeof(self) weakSelf = self;
    UILabel *loading = (UILabel *)[self.scroll viewWithTag:8020];
    if (!loading.text.length || [loading.text rangeOfString:@"失败"].location != NSNotFound) {
        loading.text = @"正在加载视频号主页…";
    }
    [LGAPI getRetry:[NSString stringWithFormat:@"/vacc_of?id=%ld", (long)self.uid] tries:2 completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                UILabel *status = (UILabel *)[self_.scroll viewWithTag:8020];
                NSString *reason = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"服务端返回异常");
                status.text = [NSString stringWithFormat:@"视频号资料加载失败：%@（点这里重试）", reason];
                return;
            }
            NSDictionary *account = [json[@"account"] isKindOfClass:[NSDictionary class]] ? json[@"account"] : nil;
            self_.account = account ?: @{};
            UILabel *statusChip = (UILabel *)[self_.scroll viewWithTag:8020];
            if (!account) { statusChip.text = @"还没有开通视频号，点右上角三点创建"; } else { statusChip.text = @""; }
            UILabel *name = (UILabel *)[self_.scroll viewWithTag:8003];
            UILabel *meta = (UILabel *)[self_.scroll viewWithTag:8004];
            UILabel *bio = (UILabel *)[self_.scroll viewWithTag:8005];
            UIImageView *avatar = (UIImageView *)[self_.scroll viewWithTag:8002];
            UIImageView *cover = (UIImageView *)[self_.scroll viewWithTag:8001];
            name.text = STR(account[@"name"]).length ? STR(account[@"name"]) : @"未开通视频号";
            bio.text = STR(account[@"bio"]);
            NSString *fans = STR(json[@"followers"]).length ? STR(json[@"followers"]) : @"0";
            NSString *follows = STR(json[@"following"]).length ? STR(json[@"following"]) : @"0";
            meta.text = [NSString stringWithFormat:@"粉丝 %@ · 关注 %@", fans, follows];
            NSString *avatarURL = AbsoluteURL(account[@"avatar"]);
            if (avatarURL.length) { [LGMedia imageFor:avatarURL completion:^(UIImage *img) { if (img) { avatar.image = img; } }]; }
            NSString *bg = AbsoluteURL(account[@"bg"]);
            if (bg.length) { [LGMedia imageFor:bg completion:^(UIImage *img) { if (img) { cover.image = img; } }]; }
            self_.followButton.selected = [json[@"isFollowing"] boolValue];
            [self_.followButton setTitle:[json[@"isFollowing"] boolValue] ? @"已关注" : @"关注" forState:UIControlStateNormal];
            self_.followButton.hidden = (self_.uid == [LGMeId() integerValue]) || !STR(account[@"name"]).length;
        });
    }];
}

- (void)loadVideos {
    __weak typeof(self) weakSelf = self;
    [LGAPI getRetry:[NSString stringWithFormat:@"/videos_of?id=%ld", (long)self.uid] tries:2 completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error || [json[@"ok"] isEqual:@NO]) {
                UILabel *status = (UILabel *)[self_.scroll viewWithTag:8020];
                NSString *reason = error ? error.localizedDescription : (STR(json[@"error"]).length ? STR(json[@"error"]) : @"服务端返回异常");
                status.text = [NSString stringWithFormat:@"作品加载失败：%@（点这里重试）", reason];
                return;
            }
            self_.videos = [json[@"moments"] isKindOfClass:[NSArray class]] ? json[@"moments"] : @[];
            if (!self_.videos.count) {
                UILabel *status = (UILabel *)[self_.scroll viewWithTag:8020];
                status.text = @"还没有发布视频";
            }
            [self_ renderVideos];
        });
    }];
}

- (void)renderVideos {
    CGFloat w = self.view.bounds.size.width;
    for (UIView *v in self.scroll.subviews) { if (v.tag == 8010) { [v removeFromSuperview]; } }
    CGFloat size = (w - 48) / 2;
    for (NSUInteger i = 0; i < self.videos.count; i++) {
        NSDictionary *m = self.videos[i];
        UIImageView *thumb = [[UIImageView alloc] initWithFrame:CGRectMake(16 + (i % 2) * (size + 8), 380 + (i / 2) * (size + 8), size, size)];
        thumb.tag = 8010;
        thumb.backgroundColor = M3High();
        thumb.contentMode = UIViewContentModeScaleAspectFill;
        thumb.clipsToBounds = YES;
        thumb.layer.cornerRadius = 14;
        thumb.layer.cornerCurve = kCACornerCurveContinuous;
        [self.scroll addSubview:thumb];
        id video = m[@"video"];
        NSString *videoURL = nil, *thumbURL = nil;
        if ([video isKindOfClass:[NSDictionary class]]) { videoURL = STR(video[@"url"]); thumbURL = STR(video[@"thumb"]); }
        else if ([video isKindOfClass:[NSString class]]) { videoURL = STR(video); }
        thumbURL = thumbURL.length ? thumbURL : STR(m[@"image"]);
        if (thumbURL.length) { [LGMedia imageFor:AbsoluteURL(thumbURL) completion:^(UIImage *img) { if (img) { thumb.image = img; } }]; }
        UILabel *label = LBL(CGRectMake(8, size - 28, size - 16, 20), STR(m[@"content"]).length ? STR(m[@"content"]) : @"视频", 11, UIFontWeightMedium, [UIColor whiteColor]);
        label.tag = 8010;
        [thumb addSubview:label];
        thumb.userInteractionEnabled = YES;
        thumb.tag = 8010;
        UIButton *hit = [UIButton buttonWithType:UIButtonTypeCustom];
        hit.frame = thumb.bounds;
        objc_setAssociatedObject(hit, @selector(momentTapped:), videoURL, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(hit, @selector(configureMoment:), m, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [hit addTarget:self action:@selector(momentTapped:) forControlEvents:UIControlEventTouchUpInside];
        hit.accessibilityIdentifier = @"momentHit";
        [thumb addSubview:hit];
    }
    self.scroll.contentSize = CGSizeMake(w, 380 + ((self.videos.count + 1) / 2) * (size + 8) + 240);
}

- (void)deleteVideoMenu {
    if (!self.videos.count) { LGToast(@"你还没有发布视频"); return; }
    UIAlertController *list = [UIAlertController alertControllerWithTitle:@"选择要删除的视频" message:@"删除后不可恢复" preferredStyle:UIAlertControllerStyleActionSheet];
    NSInteger limit = MIN((NSInteger)self.videos.count, 12);
    for (NSInteger i = 0; i < limit; i++) {
        NSDictionary *m = self.videos[i];
        NSString *title = STR(m[@"content"]);
        if (!title.length) { title = [NSString stringWithFormat:@"视频 #%d", (int)(i + 1)]; }
        [list addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [self confirmDeleteVideo:m];
        }]];
    }
    [list addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:list animated:YES completion:nil];
}

- (void)confirmDeleteVideo:(NSDictionary *)moment {
    NSInteger mid = [moment[@"id"] integerValue];
    if (mid <= 0) { return; }
    UIAlertController *confirm = [UIAlertController alertControllerWithTitle:@"确定删除这条视频？" message:@"删除后评论、点赞都会一起消失，无法恢复。" preferredStyle:UIAlertControllerStyleAlert];
    [confirm addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [confirm addAction:[UIAlertAction actionWithTitle:@"删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        __weak typeof(self) weakSelf = self;
        [LGAPI post:@"/moment_delete" body:@{@"id": @(mid)} completion:^(NSDictionary *json, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                if (error || [json[@"ok"] isEqual:@NO]) { LGToast(@"删除失败，稍后再试"); return; }
                NSMutableArray *keep = [NSMutableArray array];
                for (NSDictionary *m in self_.videos) { if ([m[@"id"] integerValue] != mid) { [keep addObject:m]; } }
                self_.videos = keep;
                [self_ renderVideos];
                UILabel *status = (UILabel *)[self_.scroll viewWithTag:8020];
                status.text = self_.videos.count ? @"" : @"还没有发布视频";
                LGToast(@"已删除");
                [[NSNotificationCenter defaultCenter] postNotificationName:@"LGFeedRefresh" object:nil];
            });
        }];
    }]];
    [self presentViewController:confirm animated:YES completion:nil];
}

- (void)momentTapped:(UIButton *)sender {
    NSString *url = objc_getAssociatedObject(sender, @selector(momentTapped:));
    if (!url.length) { LGToast(@"这条动态没有视频"); return; }
    NSDictionary *moment = objc_getAssociatedObject(sender, @selector(configureMoment:));
    MomentPlayerViewController *page = [[MomentPlayerViewController alloc] init];
    page.videoURLString = url;
    page.moment = moment;
    page.vaccName = STR(self.account[@"name"]);
    __weak typeof(self) weakSelf = self;
    page.onChanged = ^{ [weakSelf loadProfile]; [weakSelf loadVideos]; };
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:page animated:YES completion:nil];
}

- (void)uploadTapped {
    self.pickerKind = @"video";
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    picker.mediaTypes = @[@"public.movie"];
    picker.videoQuality = UIImagePickerControllerQualityTypeMedium;
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    NSString *kind = self.pickerKind ?: @"";
    if ([kind isEqualToString:@"avatar"] || [kind isEqualToString:@"bg"]) {
        UIImage *image = info[UIImagePickerControllerOriginalImage];
        if (!image) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
        UILabel *statusChip = (UILabel *)[self.scroll viewWithTag:8020];
        statusChip.text = [kind isEqualToString:@"avatar"] ? @"头像上传中…" : @"背景上传中…";
        self.pickerKind = nil;
        __weak typeof(self) weakSelf = self;
        [picker dismissViewControllerAnimated:YES completion:^{
            LGUploadImageProgress(image, ^(double progress) {
                typeof(self) self_ = weakSelf;
                if (!self_) { return; }
                UILabel *chip = (UILabel *)[self_.scroll viewWithTag:8020];
                chip.text = [NSString stringWithFormat:@"上传中 %.0f%%", progress * 100];
            }, ^(NSString *url) {
                typeof(self) self_ = weakSelf;
                if (!self_ || !url.length) { LGToast(@"上传失败，请重试"); return; }
                NSDictionary *body = [kind isEqualToString:@"avatar"] ? @{@"avatar": url} : @{@"bg": url};
                [LGAPI post:@"/vacc" body:body completion:^(NSDictionary *json, NSError *error) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        typeof(self) self_2 = weakSelf;
                        if (!self_2) { return; }
                        if (error || [json[@"ok"] isEqual:@NO]) { LGToast(error ? error.localizedDescription : @"保存失败"); return; }
                        UILabel *chip = (UILabel *)[self_2.scroll viewWithTag:8020];
                        chip.text = @"已保存";
                        [self_2 loadProfile];
                    });
                }];
            });
        }];
        return;
    }
    self.pickerKind = nil;
    NSURL *videoURL = info[UIImagePickerControllerMediaURL];
    if (!videoURL) { [picker dismissViewControllerAnimated:YES completion:nil]; return; }
    UILabel *status = (UILabel *)[self.scroll viewWithTag:8020];
    status.text = @"视频上传中…";
    __weak typeof(self) weakSelf = self;
    NSData *data = [NSData dataWithContentsOfURL:videoURL];
    [picker dismissViewControllerAnimated:YES completion:^{
        LGUploadFile(data, @"video.mp4", @"video/mp4", ^(NSString *url) {
            typeof(self) self_ = weakSelf;
            if (!self_ || !url.length) { status.text = @"视频上传失败，请重试"; return; }
            status.text = @"正在发布…";
            [LGAPI post:@"/moments" body:@{@"content": @"", @"visibility": @"public", @"video": @{@"url": url}}
              completion:^(NSDictionary *json, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    typeof(self) self_2 = weakSelf;
                    if (!self_2) { return; }
                    UILabel *chip = (UILabel *)[self_2.scroll viewWithTag:8020];
                    if (error || [json[@"ok"] isEqual:@NO]) {
                        chip.text = error ? error.localizedDescription : STR(json[@"error"]);
                        return;
                    }
                    chip.text = @"已发布";
                    [self_2 loadVideos];
                });
            }];
        });
    }];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)followTapped {
    if (!STR(self.account[@"name"]).length) { LGToast(@"对方还没开通视频号"); return; }
    __weak typeof(self) weakSelf = self;
    [LGAPI post:@"/vfollow" body:@{@"to": @(self.uid)} completion:^(NSDictionary *json, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self_ = weakSelf;
            if (!self_) { return; }
            if (error) { LGToast(error.localizedDescription); return; }
            BOOL following = [json[@"following"] boolValue];
            LGSetFollowOverride(self_.uid, following);
            self_.followButton.selected = following;
            [self_.followButton setTitle:following ? @"已关注" : @"关注" forState:UIControlStateNormal];
            [self_ loadProfile];
        });
    }];
}

- (void)editTapped {
    VaccViewController *edit = [[VaccViewController alloc] init];
    edit.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    edit.onDone = ^{ [weakSelf loadProfile]; };
    [self presentViewController:edit animated:YES completion:nil];
}

@end

@implementation AccountViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;

    UIImage *appIcon = [UIImage imageNamed:@"Icon-60@3x.png"];
    if (!appIcon) { appIcon = [UIImage imageNamed:@"Icon-60@2x.png"]; }
    if (appIcon) {
        UIImageView *logo = [[UIImageView alloc] initWithFrame:CGRectMake(24, 110, 56, 56)];
        logo.image = appIcon;
        logo.contentMode = UIViewContentModeScaleAspectFill;
        logo.clipsToBounds = YES;
        logo.layer.cornerRadius = 14;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
    } else {
        UIView *logo = [[UIView alloc] initWithFrame:CGRectMake(24, 110, 56, 56)];
        logo.backgroundColor = M3PrimaryContainer();
        logo.layer.cornerRadius = 16;
        logo.layer.cornerCurve = kCACornerCurveContinuous;
        [self.view addSubview:logo];
        UILabel *mark = LBL(logo.bounds, @"▶", 24, UIFontWeightBold, M3Primary());
        mark.textAlignment = NSTextAlignmentCenter;
        [logo addSubview:mark];
    }

    [self.view addSubview:LBL(CGRectMake(90, 118, w - 110, 34), @"ovo-chatslo", 22, UIFontWeightBold, M3OnSurface())];
    [self.view addSubview:LBL(CGRectMake(20, 176, w - 40, 22), LGT(@"更方便、更安全的聊天"), 13, UIFontWeightRegular, M3Variant())];

    self.nameField = FIELD(CGRectMake(20, 220, w - 40, 52), @"账号", NO);
    self.nameField.delegate = self;
    self.nameField.returnKeyType = UIReturnKeyNext;
    [self.view addSubview:self.nameField];

    self.passwordField = FIELD(CGRectMake(20, 284, w - 40, 52), @"密码", YES);
    self.passwordField.delegate = self;
    self.passwordField.returnKeyType = UIReturnKeyGo;
    [self.view addSubview:self.passwordField];

    self.primary = FILLED(CGRectMake(20, 356, w - 40, 52), @"登录", self, @selector(primaryTapped));
    [self.view addSubview:self.primary];

    UIButton *guest = BTN(CGRectMake(w - 116, 46, 96, 34), @"游客模式", self, @selector(guestTapped));
    guest.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    guest.backgroundColor = M3Container();
    guest.layer.cornerRadius = 16;
    guest.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:guest];

    self.legalCheck = BTN(CGRectMake(20, 424, 24, 24), @"", self, @selector(legalToggle));
    self.legalCheck.backgroundColor = M3Container();
    self.legalCheck.layer.cornerRadius = 6;
    self.legalCheck.layer.borderWidth = 1.1;
    self.legalCheck.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.5].CGColor;
    self.legalCheck.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    [self.view addSubview:self.legalCheck];

    UIButton *legalText = BTN(CGRectMake(50, 422, w - 118, 28), @"我已阅读并同意《用户守则》和《隐私政策》", self, @selector(legalToggle));
    legalText.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    legalText.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    [legalText setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [self.view addSubview:legalText];

    UIButton *look = BTN(CGRectMake(w - 66, 422, 46, 28), @"查看", self, @selector(legalOpen));
    look.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    [look setTitleColor:M3Primary() forState:UIControlStateNormal];
    [self.view addSubview:look];
    [self refreshLegalCheck];

    self.switchMode = BTN(CGRectMake(20, 458, w - 40, 44), @"还没有账号？去注册", self, @selector(toggleMode));
    [self.view addSubview:self.switchMode];

    self.status = LBL(CGRectMake(20, 506, w - 40, 60), @"", 12, UIFontWeightRegular, M3Variant());
    self.status.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.status];

    if ([LGSession token].length) {
        self.status.text = @"检测到已登录，正在进入…";
        [self continueAfterAuth];
    }
}

- (void)legalToggle {
    self.legalChecked = !self.legalChecked;
    [self refreshLegalCheck];
}

- (void)refreshLegalCheck {
    [self.legalCheck setTitle:(self.legalChecked ? @"✓" : @"") forState:UIControlStateNormal];
    [self.legalCheck setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.legalCheck.backgroundColor = self.legalChecked ? M3Primary() : M3Container();
    self.legalCheck.layer.borderColor = (self.legalChecked ? M3Primary() : [M3Variant() colorWithAlphaComponent:0.5]).CGColor;
}

- (void)legalOpen {
    [LGLegalTextPresenter presentFrom:self];
}

- (void)legalToggleForHint {
    self.legalChecked = !self.legalChecked;
    [self refreshLegalCheck];
    CABasicAnimation *shake = [CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    shake.duration = 0.07;
    shake.repeatCount = 3;
    shake.autoreverses = YES;
    shake.fromValue = @(-6);
    shake.toValue = @(6);
    [self.legalCheck.layer addAnimation:shake forKey:@"shake"];
}

- (void)guestTapped {
    if (!self.legalChecked) {
        self.status.text = @"请先勾选并同意《用户守则》和《隐私政策》";
        [self legalToggleForHint];
        return;
    }
    gGuestMode = YES;
    LGSeedPreviewData();
    UIWindow *window = self.view.window;
    window.rootViewController = [[MainTabController alloc] init];
    [UIView transitionWithView:window duration:0.3 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [window makeKeyAndVisible]; } completion:nil];
}

- (void)toggleMode {
    if (self.busy) { return; }
    self.registerMode = !self.registerMode;
    [self.primary setTitle:(self.registerMode ? @"注册并登录" : @"登录") forState:UIControlStateNormal];
    [self.switchMode setTitle:(self.registerMode ? @"已有账号？去登录" : @"还没有账号？去注册")
                      forState:UIControlStateNormal];
    self.status.text = @"";
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.nameField) { [self.passwordField becomeFirstResponder]; }
    else { [self primaryTapped]; }
    return YES;
}

- (void)primaryTapped {
    if (self.busy) { return; }
    if (!self.legalChecked) {
        self.status.text = @"请先勾选并同意《用户守则》和《隐私政策》";
        [self legalToggleForHint];
        return;
    }
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *password = self.passwordField.text ?: @"";
    if (name.length < 2) { self.status.text = @"账号至少 2 个字"; return; }
    if (password.length < 3) { self.status.text = @"密码至少 3 位"; return; }
    [self.view endEditing:YES];
    self.busy = YES;
    self.status.text = self.registerMode ? @"正在注册…" : @"正在登录…";

    NSString *path = self.registerMode ? @"/register" : @"/login";
    __weak typeof(self) weakSelf = self;
    [LGAPI post:path body:@{@"name": name, @"password": password}
      completion:^(NSDictionary *json, NSError *error) {
        typeof(self) self_ = weakSelf;
        if (!self_) { return; }
        self_.busy = NO;
        if (error) { self_.status.text = [NSString stringWithFormat:@"网络错误：%@", error.localizedDescription]; return; }
        if ([json[@"ok"] isEqual:@NO]) {
            NSString *message = STR(json[@"error"]);
            self_.status.text = message.length ? message : @"登录失败";
            return;
        }
        NSString *token = STR(json[@"token"]);
        if (!token.length) { self_.status.text = @"登录响应缺少 token"; return; }
        NSDictionary *user = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
        NSString *oldUid = STR([LGSession user][@"id"]);
        BOOL serverTold = json[@"is_new"] != nil;
        BOOL isNew = serverTold ? [json[@"is_new"] boolValue]
                                : (self_.registerMode && oldUid.length == 0);
        if (isNew) { [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"lg.pendingOnboarding"]; }
        if (user) { [LGSession saveToken:token user:user]; }
        else { [LGSession saveToken:token user:@{@"name": name}]; }
        self_.status.text = isNew ? @"正在准备你的个人主页…" : @"登录成功，正在检查视频号…";
        [self_ continueAfterAuth];
    }];
}

- (void)continueAfterAuth {
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"lg.pendingOnboarding"]) {
        [self showOnboarding];
        return;
    }
    [self enterMain];
}

- (void)showOnboarding {
    OnboardingViewController *onboarding = [[OnboardingViewController alloc] initWithUser:[LGSession user]];
    __weak typeof(self) weakSelf = self;
    onboarding.onFinished = ^(BOOL completed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf dismissViewControllerAnimated:NO completion:^{ [weakSelf enterMain]; }];
        });
    };
    onboarding.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:onboarding animated:YES completion:nil];
}

- (void)enterMain {
    UIWindow *window = self.view.window;
    MainTabController *main = [[MainTabController alloc] init];
    id delegate = UIApplication.sharedApplication.delegate;
    if ([delegate respondsToSelector:@selector(showAnnouncementIfNeeded)]) {
        [delegate performSelector:@selector(showAnnouncementIfNeeded) withObject:nil afterDelay:1.0];
    }
    window.rootViewController = main;
    [UIView transitionWithView:window duration:0.35 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ [window makeKeyAndVisible]; } completion:nil];
}

@end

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

#pragma mark - 入口

@interface ToolboxAuthViewController : UIViewController
@property (nonatomic, copy) NSString *userName;
@property (nonatomic, copy) NSString *avatarURL;
@property (nonatomic, assign) BOOL guest;
@property (nonatomic, copy) void (^onDecision)(BOOL allow);
@property (nonatomic, strong) UIView *actions;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *stateLabel;
@end

@implementation ToolboxAuthViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.06 alpha:1.0];
    CGFloat w = self.view.bounds.size.width;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(24, 120, w - 48, 360)];
    card.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    card.layer.cornerRadius = 26;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:card];

    UIView *iconBox = [[UIView alloc] initWithFrame:CGRectMake((w - 48 - 72) / 2, 28, 72, 72)];
    iconBox.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    iconBox.layer.cornerRadius = 20;
    iconBox.layer.cornerCurve = kCACornerCurveContinuous;
    [card addSubview:iconBox];
    UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(18, 18, 36, 36)];
    icon.image = [UIImage systemImageNamed:@"square.grid.2x2.fill"];
    icon.tintColor = [UIColor whiteColor];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    [iconBox addSubview:icon];

    UILabel *title = LBL(CGRectMake(20, 112, w - 88, 26), @"OVO 工具箱", 20, UIFontWeightBold, [UIColor whiteColor]);
    title.textAlignment = NSTextAlignmentCenter;
    [card addSubview:title];
    UILabel *sub = LBL(CGRectMake(20, 140, w - 88, 20), @"申请使用你的 OVO 聊天账号登录", 13, UIFontWeightRegular,
                      [UIColor colorWithWhite:1 alpha:0.65]);
    sub.textAlignment = NSTextAlignmentCenter;
    [card addSubview:sub];

    UIView *userRow = [[UIView alloc] initWithFrame:CGRectMake(20, 182, w - 88, 56)];
    userRow.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    userRow.layer.cornerRadius = 16;
    userRow.layer.cornerCurve = kCACornerCurveContinuous;
    [card addSubview:userRow];
    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(12, 10, 36, 36)];
    avatar.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
    avatar.layer.cornerRadius = 18;
    avatar.clipsToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    [userRow addSubview:avatar];
    if (self.avatarURL.length && !self.guest) {
        [LGMedia imageFor:self.avatarURL completion:^(UIImage *img) { if (img) { avatar.image = img; } }];
    } else if (self.guest) {
        avatar.image = [UIImage systemImageNamed:@"person.fill"];
        avatar.tintColor = [UIColor colorWithWhite:1 alpha:0.5];
    }
    UILabel *name = LBL(CGRectMake(60, 9, w - 160, 20), self.userName.length ? self.userName : @"当前账号",
                        15, UIFontWeightSemibold, [UIColor whiteColor]);
    [userRow addSubview:name];
    UILabel *role = LBL(CGRectMake(60, 29, w - 160, 18), self.guest ? @"游客身份" : @"OVO 聊天账号",
                        11, UIFontWeightRegular, [UIColor colorWithWhite:1 alpha:0.55]);
    [userRow addSubview:role];

    UILabel *perm = LBL(CGRectMake(20, 250, w - 88, 20), @"将提供：昵称 · 头像 · 账号 ID", 11, UIFontWeightRegular,
                        [UIColor colorWithWhite:1 alpha:0.55]);
    perm.textAlignment = NSTextAlignmentCenter;
    [card addSubview:perm];

    self.actions = [[UIView alloc] initWithFrame:CGRectMake(20, 288, w - 88, 48)];
    [card addSubview:self.actions];
    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.frame = CGRectMake(0, 0, (w - 100) / 2, 48);
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    [cancel setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cancel.backgroundColor = [UIColor colorWithWhite:1 alpha:0.12];
    cancel.layer.cornerRadius = 24;
    [cancel addTarget:self action:@selector(cancelTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.actions addSubview:cancel];
    UIButton *allow = [UIButton buttonWithType:UIButtonTypeSystem];
    allow.frame = CGRectMake((w - 92) / 2, 0, (w - 100) / 2, 48);
    [allow setTitle:@"允许" forState:UIControlStateNormal];
    [allow setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    allow.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    allow.backgroundColor = [UIColor colorWithRed:0.58 green:0.42 blue:0.86 alpha:1.0];
    allow.layer.cornerRadius = 24;
    [allow addTarget:self action:@selector(allowTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.actions addSubview:allow];

    self.stateLabel = LBL(CGRectMake(20, 300, w - 88, 24), @"", 15, UIFontWeightSemibold, [UIColor whiteColor]);
    self.stateLabel.textAlignment = NSTextAlignmentCenter;
    self.stateLabel.hidden = YES;
    [card addSubview:self.stateLabel];
    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.color = [UIColor whiteColor];
    self.spinner.center = CGPointMake((w - 48) / 2, 300);
    self.spinner.hidesWhenStopped = YES;
    [card addSubview:self.spinner];
}

- (void)cancelTapped {
    __weak typeof(self) weakSelf = self;
    [self dismissViewControllerAnimated:YES completion:^{
        if (weakSelf.onDecision) { weakSelf.onDecision(NO); }
    }];
}

- (void)allowTapped {
    self.actions.hidden = YES;
    self.stateLabel.hidden = NO;
    self.stateLabel.text = @"正在授权…";
    [self.spinner startAnimating];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf.spinner stopAnimating];
        weakSelf.stateLabel.text = @"登录成功";
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf dismissViewControllerAnimated:YES completion:^{
                if (weakSelf.onDecision) { weakSelf.onDecision(YES); }
            }];
        });
    });
}

@end

#pragma mark - 用户守则与隐私协议

static NSString *const kLGLegalAgreedKey = @"lg.legal.agreed";

static NSString *LGUserRuleText(void) {
    return @"ovo-chatslo 用户守则\n\n"
    @"本守则依据《中华人民共和国网络安全法》《互联网信息服务管理办法》《网络信息内容生态治理规定》"
    @"《中华人民共和国民法典》《中华人民共和国未成年人保护法》等法律法规制定。你注册、登录或使用本应用，"
    @"即表示已阅读并同意本守则全部条款。\n\n"
    @"一、账号与身份\n"
    @"1. 你应使用真实、合法的信息注册账号，不得冒用他人身份、不得批量注册或买卖账号。\n"
    @"2. 账号及密码由你自行保管，因保管不善造成的损失由你自行承担。\n"
    @"3. 发现账号被盗用，应立即修改密码并通过应用内反馈渠道告知我们。\n\n"
    @"二、内容规范\n"
    @"1. 禁止发布、传播含有下列内容的信息：危害国家安全、泄露国家秘密、颠覆国家政权、破坏国家统一、"
    @"损害国家荣誉和利益的；煽动民族仇恨、破坏民族团结的；破坏国家宗教政策、宣扬邪教和封建迷信的；"
    @"散布谣言、扰乱社会秩序、破坏社会稳定的；散布淫秽、色情、赌博、暴力、凶杀、恐怖或者教唆犯罪的；"
    @"侮辱或者诽谤他人、侵害他人合法权益的；法律、行政法规禁止的其他内容。\n"
    @"2. 禁止发布侵犯他人著作权、商标权、肖像权、名誉权、隐私权的内容。转载他人作品须获得授权并注明来源。\n"
    @"3. 禁止发布垃圾广告、诈骗信息、虚假中奖信息、恶意链接、木马病毒以及任何形式的引流欺诈内容。\n"
    @"4. 禁止利用技术手段刷量、刷评论、刷关注、恶意举报，或使用自动化脚本干扰服务正常运行。\n\n"
    @"三、社区行为\n"
    @"1. 尊重他人，理性表达。禁止人身攻击、地域歧视、性别歧视、民族歧视及任何形式的仇恨言论。\n"
    @"2. 禁止骚扰、威胁、恶意曝光他人隐私信息（包括真实姓名、住址、电话、身份证号、工作单位等）。\n"
    @"3. 评论区与私信同样适用本守则。\n\n"
    @"四、未成年人保护\n"
    @"1. 未满十八周岁的用户应在监护人陪同并同意下使用本应用。\n"
    @"2. 禁止发布任何涉及未成年人的色情、暴力、虐待、诱导自残或其他侵害未成年人权益的内容。\n"
    @"3. 监护人发现未成年人权益受到侵害的，可通过应用内渠道联系我们要求删除相关内容。\n\n"
    @"五、知识产权\n"
    @"1. 你在本应用发布的原创内容，著作权归你所有；你授予我们在本应用内展示、存储、传输该内容的非独占许可。\n"
    @"2. 本应用的软件、界面设计、图标、商标等知识产权归开发者所有，未经许可不得复制、反编译或二次分发。\n\n"
    @"六、违规处理\n"
    @"1. 对违反本守则的内容，我们有权采取删除内容、限制功能、暂停或终止账号等措施。\n"
    @"2. 涉嫌违法犯罪的，我们将依法保存记录并向有关主管部门报告。\n"
    @"3. 你对处理结果有异议的，可通过应用内反馈渠道申诉。\n\n"
    @"七、免责与变更\n"
    @"1. 因不可抗力、网络故障、第三方服务中断导致的服务暂停，我们不承担赔偿责任，但会尽力恢复。\n"
    @"2. 本守则可能随法律法规和产品功能调整而更新，更新后在应用内公示，继续使用即视为接受。\n\n"
    @"八、其他\n"
    @"本守则的订立、执行与解释适用中华人民共和国法律。争议协商不成的，提交开发者所在地有管辖权的人民法院处理。";
}

static NSString *LGPrivacyText(void) {
    return @"ovo-chatslo 隐私政策\n\n"
    @"我们依据《中华人民共和国个人信息保护法》《中华人民共和国数据安全法》《中华人民共和国网络安全法》"
    @"《中华人民共和国民法典》《儿童个人信息网络保护规定》等法律法规处理你的个人信息，并遵循合法、正当、必要"
    @"和诚信原则，坚持最小必要收集。\n\n"
    @"一、我们收集的信息\n"
    @"1. 账号信息：你注册时填写的昵称、密码（加密存储，我们无法查看明文）、头像、个性签名。\n"
    @"2. 内容信息：你发布的动态、视频、图片、评论、点赞、关注关系及私信内容。\n"
    @"3. 设备与日志信息：设备型号、操作系统版本、应用版本、网络类型、IP 地址、访问时间与错误日志，用于安全防护和故障排查。\n"
    @"4. 权限信息：相册（选择图片视频）、相机与麦克风（拍摄）、通知（消息提醒）。上述权限均在你主动触发功能时申请，"
    @"你可以随时在系统设置中关闭，关闭后仅影响对应功能。\n\n"
    @"二、收集与使用目的\n"
    @"1. 提供账号注册登录、内容发布、评论互动、消息通知等核心功能。\n"
    @"2. 保障服务安全：识别异常登录、拦截攻击与垃圾信息、防范欺诈。\n"
    @"3. 改进产品体验：统计功能使用情况与崩溃信息，该统计不用于识别你的个人身份。\n"
    @"我们不会将你的个人信息用于本政策未载明的其他目的；如需变更用途，将再次征得你的同意。\n\n"
    @"三、本地存储\n"
    @"为免去重复登录，我们在设备本地保存登录凭证与偏好设置（如主题、语言、是否已同意本政策）。"
    @"这些数据存储在你的设备中，卸载应用即被清除。\n\n"
    @"四、共享、转让与公开披露\n"
    @"1. 我们不会出售你的个人信息。\n"
    @"2. 仅在下列情形共享：取得你的单独同意；为提供必要服务而委托合作方处理（如云存储、内容分发），"
    @"我们会通过协议约束其仅按我们的要求处理并承担保密义务；法律法规规定或司法机关、行政机关依法要求。\n"
    @"3. 发生合并、分立、解散等情形需要转移个人信息的，我们会告知你接收方信息，并要求其继续履行本政策义务。\n\n"
    @"五、存储与安全\n"
    @"1. 你的个人信息存储于中华人民共和国境内。\n"
    @"2. 我们采取传输加密、访问控制、最小权限、日志审计等措施保护信息安全。\n"
    @"3. 发生个人信息泄露、篡改、丢失的，我们将立即采取补救措施，并按法律规定告知你并向主管部门报告。\n\n"
    @"六、你的权利\n"
    @"1. 查阅与复制：你可以在个人主页查看并修改昵称、头像、签名等资料。\n"
    @"2. 更正与补充：发现信息有误的，可自行修改或联系我们协助更正。\n"
    @"3. 删除：你可以删除自己发布的内容；我们违反法律法规或约定处理你的信息时，你有权要求删除。\n"
    @"4. 注销账号：你可以通过应用内反馈渠道申请注销，注销后我们将删除或匿名化你的个人信息，法律法规另有规定的除外。\n"
    @"5. 撤回同意：你可以通过系统设置关闭权限或停止使用本应用来撤回同意，撤回不影响此前基于同意已进行的处理。\n\n"
    @"七、未成年人信息\n"
    @"我们不会主动收集不满十四周岁儿童的个人信息。若你是未成年人，请在监护人指导下使用本应用；"
    @"监护人如发现我们在未获同意的情况下收集了儿童个人信息，可联系我们要求删除。\n\n"
    @"八、政策更新\n"
    @"本政策更新后将在应用内公示，重大变更将以弹窗等显著方式通知你并重新征得同意。\n\n"
    @"九、联系我们\n"
    @"如对本政策有任何疑问、意见或投诉，可通过应用内“反馈”入口联系我们，我们将在十五个工作日内答复。";
}

static BOOL LGLegalAgreed(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kLGLegalAgreedKey];
}

@interface LGLegalViewController : UIViewController
@property (nonatomic, assign) BOOL readOnly;
@property (nonatomic, copy) void (^onAgree)(void);
@property (nonatomic, copy) void (^onDecline)(void);
@end

@implementation LGLegalViewController {
    UITextView *_text;
    UIButton *_check;
    UIButton *_agreeButton;
    BOOL _checked;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = M3Surface();
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    UILabel *title = LBL(CGRectMake(20, 54, w - 40, 30), @"用户守则与隐私政策", 20, UIFontWeightBold, M3OnSurface());
    [self.view addSubview:title];
    UILabel *sub = LBL(CGRectMake(20, 86, w - 40, 18),
                       self.readOnly ? @"请完整阅读以下条款" : @"请阅读并同意以下条款后继续使用", 12, UIFontWeightRegular, M3Variant());
    [self.view addSubview:sub];

    _text = [[UITextView alloc] initWithFrame:CGRectMake(14, 112, w - 28, h - 112 - (self.readOnly ? 96 : 176))];
    _text.editable = NO;
    _text.selectable = YES;
    _text.backgroundColor = M3Container();
    _text.layer.cornerRadius = 16;
    _text.layer.cornerCurve = kCACornerCurveContinuous;
    _text.textContainerInset = UIEdgeInsetsMake(14, 12, 18, 12);
    _text.font = [UIFont systemFontOfSize:12.5];
    _text.textColor = M3OnSurface();
    NSString *all = [NSString stringWithFormat:@"%@\n\n————————————\n\n%@", LGUserRuleText(), LGPrivacyText()];
    NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
    ps.lineSpacing = 3.5;
    _text.attributedText = [[NSAttributedString alloc] initWithString:all attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12.5],
        NSForegroundColorAttributeName: M3OnSurface(),
        NSParagraphStyleAttributeName: ps
    }];
    [self.view addSubview:_text];

    if (self.readOnly) {
        UIButton *back = FILLED(CGRectMake(20, h - 66, w - 40, 48), @"返回", self, @selector(backTapped));
        [self.view addSubview:back];
        return;
    }

    _check = BTN(CGRectMake(20, h - 156, 26, 26), @"", self, @selector(checkTapped));
    _check.backgroundColor = M3Container();
    _check.layer.cornerRadius = 7;
    _check.layer.borderWidth = 1.2;
    _check.layer.borderColor = [M3Variant() colorWithAlphaComponent:0.5].CGColor;
    _check.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
    [self.view addSubview:_check];

    UIButton *txt = BTN(CGRectMake(52, h - 158, w - 72, 30), @"我已阅读并同意《用户守则》和《隐私政策》", self, @selector(checkTapped));
    txt.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    txt.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [txt setTitleColor:M3OnSurface() forState:UIControlStateNormal];
    [self.view addSubview:txt];

    _agreeButton = FILLED(CGRectMake(20, h - 110, w - 40, 48), @"同意并继续", self, @selector(agreeTapped));
    [self.view addSubview:_agreeButton];

    UIButton *no = BTN(CGRectMake(20, h - 54, w - 40, 30), @"不同意", self, @selector(declineTapped));
    no.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [no setTitleColor:M3Variant() forState:UIControlStateNormal];
    [self.view addSubview:no];
    [self refreshCheck];
}

- (void)refreshCheck {
    [_check setTitle:(_checked ? @"✓" : @"") forState:UIControlStateNormal];
    [_check setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _check.backgroundColor = _checked ? M3Primary() : M3Container();
    _check.layer.borderColor = (_checked ? M3Primary() : [M3Variant() colorWithAlphaComponent:0.5]).CGColor;
    _agreeButton.enabled = _checked;
    _agreeButton.alpha = _checked ? 1.0 : 0.45;
}

- (void)checkTapped {
    _checked = !_checked;
    [self refreshCheck];
}

- (void)agreeTapped {
    if (!_checked) { [self checkTapped]; return; }
    if (self.onAgree) { self.onAgree(); }
}

- (void)declineTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"需要同意才能使用"
                                                                   message:@"《用户守则》与《隐私政策》是本应用提供服务的基础，不同意将无法使用。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"再看一遍" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"退出应用" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        if (weakSelf.onDecline) { weakSelf.onDecline(); }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)backTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

@implementation LGLegalTextPresenter

+ (void)presentFrom:(UIViewController *)host {
    if (!host) { return; }
    LGLegalViewController *page = [[LGLegalViewController alloc] init];
    page.readOnly = YES;
    page.modalPresentationStyle = UIModalPresentationPageSheet;
    [host presentViewController:page animated:YES completion:nil];
}

@end

@interface AppDelegate : UIResponder <UIApplicationDelegate, UNUserNotificationCenterDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UIWindow *legalWindow;
@end

@implementation AppDelegate

- (UIInterfaceOrientationMask)application:(UIApplication *)application supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    return gForceLandscape ? UIInterfaceOrientationMaskLandscape : UIInterfaceOrientationMaskPortrait;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback
                                    withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    LGFontRegisterAll();
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    center.delegate = self;
    [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge)
                          completionHandler:^(BOOL granted, NSError *error) {
        if (granted) { dispatch_async(dispatch_get_main_queue(), ^{ [[UIApplication sharedApplication] registerForRemoteNotifications]; }); }
    }];
    if (LGDynamicColor()) { LGRefreshSeedFromAvatar(); }
    if (LGMatIconsEnabled()) { LGMaterialIconsRegister(); }
    Method appear = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
    if (appear) {
        gOrigViewDidAppear = method_getImplementation(appear);
        method_setImplementation(appear, (IMP)LGViewDidAppearHook);
    }
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    NSInteger theme = [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.theme"];
    self.window.overrideUserInterfaceStyle = (theme == 1) ? UIUserInterfaceStyleLight
                                        : (theme == 2) ? UIUserInterfaceStyleDark : UIUserInterfaceStyleUnspecified;
    self.window.semanticContentAttribute = [LGLanguage() isEqualToString:@"ar"]
        ? UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
    SplashViewController *splash = [[SplashViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    splash.onReady = ^{
        BOOL logged = [LGSession token].length > 0;
        if (!logged) {
            weakSelf.window.rootViewController = [[AccountViewController alloc] init];
            return;
        }
        if ([[NSUserDefaults standardUserDefaults] boolForKey:@"lg.pendingOnboarding"]) {
            OnboardingViewController *onboarding = [[OnboardingViewController alloc] initWithUser:[LGSession user]];
            onboarding.onFinished = ^(BOOL completed) {
                weakSelf.window.rootViewController = [[MainTabController alloc] init];
                [weakSelf performSelector:@selector(showAnnouncementIfNeeded) withObject:nil afterDelay:1.0];
            };
            weakSelf.window.rootViewController = onboarding;
            return;
        }
        
        weakSelf.window.rootViewController = [[MainTabController alloc] init];
        [weakSelf performSelector:@selector(showAnnouncementIfNeeded) withObject:nil afterDelay:1.0];

        NSString *uid = STR([LGSession user][@"id"]);
        if (!uid.length) { return; }
        [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
            if (!error) { return; }
            NSString *reason = error.localizedDescription ?: @"";
            if ([reason rangeOfString:@"401"].location == NSNotFound &&
                [reason rangeOfString:@"403"].location == NSNotFound) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (![weakSelf.window.rootViewController isKindOfClass:[MainTabController class]]) { return; }
                [LGSession clear];
                weakSelf.window.rootViewController = [[AccountViewController alloc] init];
            });
        }];
    };
    self.window.rootViewController = splash;
    [self.window makeKeyAndVisible];
    if (!LGLegalAgreed()) { [self showLegalGate]; }
    [LGAPI get:@"/health" completion:^(NSDictionary *json, NSError *error) { }];
    return YES;
}

- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey,id> *)options {
    if (![[url.scheme lowercaseString] isEqualToString:@"ovo-chatslo"]) { return NO; }
    if (![[url.host lowercaseString] isEqualToString:@"auth"]) { return NO; }
    NSString *callback = @"ovotoolbox";
    NSString *state = @"";
    NSURLComponents *comp = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    for (NSURLQueryItem *item in comp.queryItems) {
        if ([item.name isEqualToString:@"callback"] && item.value.length) {
            NSString *safe = [[item.value lowercaseString] stringByTrimmingCharactersInSet:
                              [[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789"] invertedSet]];
            if (safe.length) { callback = safe; }
        }
        if ([item.name isEqualToString:@"state"]) { state = item.value ?: @""; }
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self presentToolboxAuthForCallback:callback state:state attempts:0];
    });
    return YES;
}

- (void)showLegalGate {
    if (self.legalWindow) { return; }
    UIWindow *win = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    win.windowLevel = UIWindowLevelAlert + 1;
    win.backgroundColor = M3Surface();
    LGLegalViewController *page = [[LGLegalViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    page.onAgree = ^{
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kLGLegalAgreedKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [weakSelf closeLegalGate];
    };
    page.onDecline = ^{ [weakSelf closeLegalGate]; exit(0); };
    win.rootViewController = page;
    win.hidden = NO;
    self.legalWindow = win;
}

- (void)closeLegalGate {
    self.legalWindow.hidden = YES;
    self.legalWindow = nil;
}

- (UIViewController *)lgTopViewController {
    UIWindow *win = self.window;
    if (!win || !win.isKeyWindow) {
        for (UIWindow *w in UIApplication.sharedApplication.windows) { if (w.isKeyWindow) { win = w; break; } }
    }
    UIViewController *top = win.rootViewController;
    while (top.presentedViewController) { top = top.presentedViewController; }
    return top;
}

- (void)presentToolboxAuthForCallback:(NSString *)callback state:(NSString *)state attempts:(NSInteger)attempts {
    UIViewController *top = [self lgTopViewController];
    if ((!top || [top isKindOfClass:NSClassFromString(@"SplashViewController")]) && attempts < 20) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self presentToolboxAuthForCallback:callback state:state attempts:attempts + 1];
        });
        return;
    }
    if (!top) { return; }
    BOOL guest = LGIsGuest() || ![LGSession token].length;
    NSDictionary *user = [LGSession user];
    NSString *name = guest ? @"游客" : (STR(user[@"name"]).length ? STR(user[@"name"]) : @"当前账号");
    NSString *avatar = guest ? @"" : AbsoluteURL(STR(user[@"avatar"]));
    ToolboxAuthViewController *page = [[ToolboxAuthViewController alloc] init];
    page.userName = name;
    page.avatarURL = avatar;
    page.guest = guest;
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    page.onDecision = ^(BOOL allow) {
        if (allow) { [weakSelf finishToolboxAuthCallback:callback state:state]; }
        else { [weakSelf cancelToolboxAuthCallback:callback state:state]; }
    };
    [top presentViewController:page animated:YES completion:nil];
}

- (NSString *)lgEncode:(NSString *)value {
    return [value stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]] ?: @"";
}

- (void)finishToolboxAuthCallback:(NSString *)callback state:(NSString *)state {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"lg.toolbox.authorized"];
    BOOL guest = LGIsGuest() || ![LGSession token].length;
    NSDictionary *user = [LGSession user];
    NSString *uid = guest ? @"0" : STR(user[@"id"]);
    NSString *name = guest ? @"游客" : STR(user[@"name"]);
    NSString *avatar = guest ? @"" : AbsoluteURL(STR(user[@"avatar"]));
    [self openToolboxCallback:callback state:state name:name uid:uid avatar:avatar guest:guest];
    if (!guest && uid.length) {
        [LGAPI get:[NSString stringWithFormat:@"/profile?id=%@", uid] completion:^(NSDictionary *json, NSError *error) {
            NSDictionary *row = [json[@"user"] isKindOfClass:[NSDictionary class]] ? json[@"user"] : nil;
            NSString *fresh = row ? AbsoluteURL(STR(row[@"avatar"])) : @"";
            NSString *freshName = row ? STR(row[@"name"]) : @"";
            if (!fresh.length || [fresh isEqualToString:avatar]) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                [self openToolboxCallback:callback state:state
                                      name:(freshName.length ? freshName : name) uid:uid avatar:fresh guest:NO];
            });
        }];
    }
}

- (void)cancelToolboxAuthCallback:(NSString *)callback state:(NSString *)state {
    NSURLComponents *cb = [[NSURLComponents alloc] init];
    cb.scheme = callback;
    cb.host = @"auth";
    cb.queryItems = @[
        [NSURLQueryItem queryItemWithName:@"cancel" value:@"1"],
        [NSURLQueryItem queryItemWithName:@"state" value:state ?: @""]
    ];
    if (cb.URL) { [[UIApplication sharedApplication] openURL:cb.URL options:@{} completionHandler:nil]; }
}

- (void)openToolboxCallback:(NSString *)callback state:(NSString *)state name:(NSString *)name uid:(NSString *)uid avatar:(NSString *)avatar guest:(BOOL)guest {
    NSURLComponents *cb = [[NSURLComponents alloc] init];
    cb.scheme = callback;
    cb.host = @"auth";
    cb.queryItems = @[
        [NSURLQueryItem queryItemWithName:@"name" value:name ?: @""],
        [NSURLQueryItem queryItemWithName:@"avatar" value:avatar ?: @""],
        [NSURLQueryItem queryItemWithName:@"uid" value:uid ?: @""],
        [NSURLQueryItem queryItemWithName:@"guest" value:(guest ? @"1" : @"0")],
        [NSURLQueryItem queryItemWithName:@"state" value:state ?: @""]
    ];
    NSURL *url = cb.URL;
    if (!url) { return; }
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)showAnnouncementIfNeeded {
    [LGAPI get:@"/announcement" completion:^(NSDictionary *json, NSError *error) {
        if (error) { return; }
        NSDictionary *notice = [json[@"notice"] isKindOfClass:[NSDictionary class]] ? json[@"notice"] : nil;
        NSString *text = STR(notice[@"text"]);
        if (!text.length) { text = STR(json[@"text"]); }
        if (!text.length) { return; }
        NSInteger ver = [notice[@"ver"] integerValue];
        BOOL force = [notice[@"force"] boolValue];
        NSString *seenKey = [NSString stringWithFormat:@"lg.ann.seen.%ld", (long)ver];
        BOOL seen = [[NSUserDefaults standardUserDefaults] boolForKey:seenKey];
        if (seen && !force) { return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"公告" message:text
                                                                            preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
            if (!force) {
                [alert addAction:[UIAlertAction actionWithTitle:@"不再提示" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
                    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:seenKey];
                }]];
            }
            UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
            [window.rootViewController presentViewController:alert animated:YES completion:nil];
        });
    }];
}

- (void)application:(UIApplication *)application didRegisterForRemoteNotificationsWithDeviceToken:(NSData *)deviceToken {
    NSMutableString *hex = [NSMutableString string];
    const unsigned char *bytes = deviceToken.bytes;
    for (NSUInteger i = 0; i < deviceToken.length; i++) { [hex appendFormat:@"%02x", bytes[i]]; }
    [[NSUserDefaults standardUserDefaults] setObject:hex forKey:@"lg.push.token"];
    if ([LGSession token].length) {
        [LGAPI post:@"/push_register" body:@{@"token": hex, @"platform": @"ios"} completion:^(NSDictionary *json, NSError *error) { }];
    }
}

- (void)application:(UIApplication *)application didFailToRegisterForRemoteNotificationsWithError:(NSError *)error {
    NSLog(@"APNs register failed: %@", error);
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notification
       withCompletionHandler:(void (^)(UNNotificationPresentationOptions options))completionHandler {
    completionHandler(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionSound | UNNotificationPresentationOptionBadge);
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
