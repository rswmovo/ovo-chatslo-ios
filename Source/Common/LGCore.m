#import "LGCore.h"

#import <UIKit/UIKit.h>

#import <UIKit/UIKit.h>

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

void LGAddHeader(id target, UIViewController *vc, NSString *title);

#pragma mark - 常量

NSString *const kAPIBase = @"https://chatluo.rf.gd/0.php/api";
NSString *const kOrigin  = @"https://chatluo.rf.gd";

@class AccountViewController;
@class LGVideoTagViewController;
NSArray *LGTagsFromMoment(NSDictionary *moment);
NSString *LGContentWithoutTags(NSString *content);

@class VaccViewController;
NSString *LGMeId(void);
NSString *LGTimeText(double ts);

NSString *LGCommentAvatarURL(NSString *uid);
void LGToast(NSString *text);
void LGUploadImageProgress(UIImage *image, void (^progress)(double), void (^done)(NSString *url));
void LGUploadFileProgress(NSData *data, NSString *filename, NSString *mime,
                                 void (^progress)(double value), void (^done)(NSString *url));
NSString *LGUploadLastError(void);

#pragma mark - Material 3 调色板

UIColor *LGAdaptive(UIColor *light, UIColor *dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *trait) {
        return trait.userInterfaceStyle == UIUserInterfaceStyleLight ? light : dark;
    }];
}

BOOL LGDynamicColor(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.dynamicColor"] == 1;
}

UIColor *LGSeedColor(void) {
    NSString *hex = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.seed"];
    if (hex.length != 7 || ![hex hasPrefix:@"#"]) { hex = @"#6D4CC8"; }
    unsigned int value = 0;
    [[NSScanner scannerWithString:[hex substringFromIndex:1]] scanHexInt:&value];
    return [UIColor colorWithRed:((value >> 16) & 0xFF) / 255.0
                            green:((value >> 8) & 0xFF) / 255.0
                             blue:(value & 0xFF) / 255.0 alpha:1.0];
}

void LGRGB2HSL(CGFloat r, CGFloat g, CGFloat b, CGFloat *h, CGFloat *sat, CGFloat *l) {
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

UIColor *LGHSL(CGFloat h, CGFloat s, CGFloat l) {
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

UIColor *LGTone(CGFloat satFactor, CGFloat lightL, CGFloat darkL) {
    if (!LGDynamicColor()) { return nil; }
    CGFloat h = 0.72, sat = 0.5, l = 0.54;
    LGRGB2HSL(0, 0, 0, &h, &sat, &l);
    CGColorRef cg = LGSeedColor().CGColor;
    const CGFloat *comps = CGColorGetComponents(cg);
    LGRGB2HSL(comps[0], comps[1], comps[2], &h, &sat, &l);
    CGFloat sat2 = MIN(MAX(sat * satFactor, satFactor * 0.12), 0.62);
    return LGAdaptive(LGHSL(h, sat2, lightL), LGHSL(h, MIN(sat2, 0.42), darkL));
}

UIColor *M3Surface(void) {
    UIColor *d = LGTone(0.16, 0.975, 0.075);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.976 green:0.965 blue:0.996 alpha:1.0],
                      [UIColor colorWithRed:0.071 green:0.067 blue:0.082 alpha:1.0]);
}
UIColor *M3Container(void) {
    UIColor *d = LGTone(0.22, 0.945, 0.135);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.945 green:0.933 blue:0.976 alpha:1.0],
                      [UIColor colorWithRed:0.129 green:0.125 blue:0.149 alpha:1.0]);
}
UIColor *M3High(void) {
    UIColor *d = LGTone(0.28, 0.905, 0.180);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.910 green:0.894 blue:0.953 alpha:1.0],
                      [UIColor colorWithRed:0.169 green:0.165 blue:0.192 alpha:1.0]);
}
UIColor *M3Primary(void) {
    UIColor *d = LGTone(1.0, 0.42, 0.76);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.427 green:0.298 blue:0.784 alpha:1.0],
                      [UIColor colorWithRed:0.796 green:0.737 blue:1.000 alpha:1.0]);
}
UIColor *M3PrimaryContainer(void) {
    UIColor *d = LGTone(0.55, 0.885, 0.300);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.882 green:0.843 blue:1.000 alpha:1.0],
                      [UIColor colorWithRed:0.310 green:0.216 blue:0.545 alpha:1.0]);
}
UIColor *M3OnSurface(void) {
    UIColor *d = LGTone(0.18, 0.110, 0.905);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.106 green:0.090 blue:0.157 alpha:1.0],
                      [UIColor colorWithRed:0.902 green:0.882 blue:0.914 alpha:1.0]);
}
UIColor *M3Variant(void) {
    UIColor *d = LGTone(0.14, 0.400, 0.770);
    if (d) { return d; }
    return LGAdaptive([UIColor colorWithRed:0.373 green:0.345 blue:0.424 alpha:1.0],
                      [UIColor colorWithRed:0.792 green:0.769 blue:0.816 alpha:1.0]);
}

#pragma mark - 多语言

NSString *LGLanguage(void) {
    NSString *code = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.lang"];
    return code.length ? code : @"zh-Hans";
}

NSString *LGT(NSString *zh) {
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

UILabel *LBL(CGRect frame, NSString *text, CGFloat size, UIFontWeight weight, UIColor *color) {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

BOOL LGIsM3(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.designM3"] == 1;
}

UIButton *BTN(CGRect frame, NSString *title, id target, SEL action) {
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

UIButton *FILLED(CGRect frame, NSString *title, id target, SEL action) {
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

UITextField *FIELD(CGRect frame, NSString *placeholder, BOOL secure) {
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

NSString *STR(id obj) {
    if (!obj || [obj isKindOfClass:[NSNull class]]) { return @""; }
    return [NSString stringWithFormat:@"%@", obj];
}
NSString *LGMediaURLField(id value) {
    if ([value isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = value;
        NSString *url = STR(dict[@"url"]);
        if (url.length) { return url; }
        return STR(dict[@"src"]);
    }
    return STR(value);
}

NSString *AbsoluteURL(id raw) {
    NSString *url = STR(raw);
    if (!url.length) { return @""; }
    if ([url hasPrefix:@"http"]) { return url; }
    if ([url hasPrefix:@"/"]) { return [kOrigin stringByAppendingString:url]; }
    return [kOrigin stringByAppendingFormat:@"/%@", url];
}

void LGToast(NSString *text);
void LGUploadImage(UIImage *image, void (^done)(NSString *url));
void LGSetFollowOverride(NSInteger uid, BOOL following);
NSNumber *LGFollowOverride(NSInteger uid);
NSMutableDictionary *LGForumReplyCache(void);
void LGForumReplyCacheReset(void);
void LGUploadAvatarImage(UIImage *image, void (^done)(NSString *url));
void LGUploadFile(NSData *data, NSString *filename, NSString *mime, void (^done)(NSString *url));

void LGChatResetAll(void);

#pragma mark - 会话

#pragma mark - 反爬挑战桥（/aes.js · 加速乐 __jsl_clearance）

NSString *kChallengeCookie = nil;

NSData *LGHexToData(NSString *hex) {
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

NSString *LGDataToHex(NSData *data) {
    NSMutableString *hex = [NSMutableString stringWithCapacity:data.length * 2];
    const unsigned char *bytes = data.bytes;
    for (NSUInteger i = 0; i < data.length; i++) {
        [hex appendFormat:@"%02x", bytes[i]];
    }
    return hex;
}

void LGSeedPreviewData(void);
static BOOL gGuestMode = NO;
static BOOL gForceLandscape = NO;
void LGSetDeviceOrientation(UIInterfaceOrientation orientation) {
    @try {
        [[UIDevice currentDevice] setValue:@(orientation) forKey:@"orientation"];
        [UIViewController attemptRotationToDeviceOrientation];
    } @catch (__unused NSException *exception) { }
}
BOOL LGIsGuest(void) { return gGuestMode; }

BOOL LGSolveChallenge(NSString *text) {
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

#pragma mark - 通讯加密

NSString *const LGCryptoSecret = @"ovo-chatslo-e2e-v1-2026-1204-9f3a7c";

NSString *const LGClientKey = @"OVO-CLIENT-9f3a7c1e5b284d06a7c3e1f0b95d4821";
NSString *const LGCryptoTag = @"ENC1:";

NSData *LGCryptoKeyData(void) {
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

NSString *LGEncryptText(NSString *plain) {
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

NSString *LGDecryptText(NSString *cipher) {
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

id LGCryptoWalk(id node, BOOL enc) {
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

void LGEncryptBody(NSMutableURLRequest *request, NSDictionary *body) {
    if (!body) { return; }
    id payload = LGCryptoWalk(body, YES);
    NSData *data = [NSJSONSerialization dataWithJSONObject:payload ?: @{} options:0 error:nil];
    if (data) { request.HTTPBody = data; }
}

NSDictionary *LGDecryptJSON(NSDictionary *json) {
    if (![json isKindOfClass:[NSDictionary class]]) { return json; }
    id walked = LGCryptoWalk(json, NO);
    return [walked isKindOfClass:[NSDictionary class]] ? walked : json;
}

#pragma mark - 网络

static NSMutableDictionary *gStickerURLs = nil;

NSString *LGStickerURLForSid(NSString *sid) {
    if (!sid.length) { return @""; }
    if (!gStickerURLs) { gStickerURLs = [NSMutableDictionary dictionary]; }
    return gStickerURLs[sid] ?: @"";
}

void LGPreloadStickers(void) {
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

#pragma mark - 底部栏

id LGMakeGlassEffectLegacy(void);

id LGMakeGlassEffect(void) {
    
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

id LGMakeGlassEffectLegacy(void) {
    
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

UIVisualEffectView *LGMakeGlassHost(UIView *bar) {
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

NSString *LGGlassStatusText(void) {
    id glass = LGMakeGlassEffect();
    if (glass) {
        NSString *cls = NSStringFromClass([glass class]);
        return [NSString stringWithFormat:@"系统液态玻璃已启用（%@）", cls];
    }
    BOOL hasClass = NSClassFromString(@"UIGlassEffect") != nil || NSClassFromString(@"_UIGlassEffect") != nil;
    return hasClass ? @"检测到 UIGlassEffect 但构造失败，已降级为磨砂" : @"系统没有 UIGlassEffect，已降级为磨砂";
}

static BOOL gMaterialIconsReady = NO;

BOOL LGMatIconsEnabled(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"lg.matIcons"] == 1;
}

NSString *LGMaterialIconFont(void) {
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

BOOL LGMaterialIconsRegister(void) {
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

void LGDownloadMaterialIcons(void (^done)(BOOL ok)) {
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

UIImage *LGIconImage(NSString *symbol, CGFloat size) {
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

#pragma mark - 媒体缓存

#import <CommonCrypto/CommonDigest.h>

#pragma mark - 弹幕

UIColor *LGDamakuColor(NSString *hex) {
    if (![hex isKindOfClass:[NSString class]] || hex.length < 7) { return [UIColor whiteColor]; }
    unsigned int v = 0;
    if (![[NSScanner scannerWithString:[hex substringFromIndex:1]] scanHexInt:&v]) { return [UIColor whiteColor]; }
    return [UIColor colorWithRed:((v >> 16) & 0xFF) / 255.0 green:((v >> 8) & 0xFF) / 255.0 blue:(v & 0xFF) / 255.0 alpha:1];
}

#pragma mark - 视频单元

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

#pragma mark - 评论面板

NSString *LGCommentCID(NSDictionary *comment) {
    NSString *cid = STR(comment[@"cid"]);
    if (!cid.length) { cid = STR(comment[@"id"]); }
    return cid;
}

NSString *LGCommentParentCID(NSDictionary *comment) {
    NSString *parent = STR(comment[@"reply_to"]);
    if (!parent.length) { parent = STR(comment[@"comment_id"]); }
    return parent;
}

UIColor *LGCommentAvatarColor(NSString *key) {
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

NSArray *LGTagsFromMoment(NSDictionary *moment) {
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

NSString *LGContentWithoutTags(NSString *content) {
    if (!content.length) { return @""; }
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"#[^\\s#，。,.!?！？、:：;；]+" options:0 error:nil];
    NSString *clean = [re stringByReplacingMatchesInString:content options:0 range:NSMakeRange(0, content.length) withTemplate:@""];
    return [clean stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

#pragma mark - 首页视频流

#pragma mark - 视频标签页

#pragma mark - 搜索

#pragma mark - 我的

#pragma mark - AI 问答

CGFloat LGAITextHeight(NSString *text, CGFloat maxW, CGFloat fontSize) {
    if (!text.length) { return 20; }
    CGRect r = [text boundingRectWithSize:CGSizeMake(maxW, 9999)
                                  options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                               attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:fontSize]}
                                  context:nil];
    return ceil(r.size.height);
}

#pragma mark - 论坛

CGFloat LGForumTextH(NSString *text, CGFloat width, UIFont *font, NSInteger maxLines) {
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

NSString *LGForumTimeText(id raw) {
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

NSString *LGForumTagsText(NSDictionary *post) {
    NSArray *tags = [post[@"tags"] isKindOfClass:[NSArray class]] ? post[@"tags"] : @[];
    if (!tags.count) { return @""; }
    NSMutableArray *parts = [NSMutableArray array];
    for (id t in tags) {
        NSString *tag = STR(t);
        if (tag.length) { [parts addObject:[@"#" stringByAppendingString:tag]]; }
    }
    return [parts componentsJoinedByString:@"  "];
}

#pragma mark - 消息

NSArray *APICatalog(void) {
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

NSString *LGMeId(void) {
    return STR([LGSession user][@"id"]);
}

NSString *LGConvKeyForMessage(NSDictionary *m) {
    NSInteger gid = [m[@"gid"] integerValue];
    if (gid > 0) { return [NSString stringWithFormat:@"g:%ld", (long)gid]; }
    NSInteger from = [m[@"from"] integerValue];
    NSInteger to = [m[@"to"] integerValue];
    NSInteger me = [LGMeId() integerValue];
    NSInteger peer = (from == me) ? to : from;
    return [NSString stringWithFormat:@"u:%ld", (long)peer];
}

NSString *LGPreviewText(NSDictionary *m) {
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

NSString *LGTimeText(NSTimeInterval ts) {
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

#pragma mark - 消息通道

NSString *kLGPreviewKey = @"u:0";

void LGSeedPreviewData(void) {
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

#pragma mark - 聊天列表

#pragma mark - 选好友建群

#pragma mark - 聊天页单元

#pragma mark - 聊天页

void LGToast(NSString *text) {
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

#pragma mark - 单个接口调用页

#pragma mark - 加好友页

#pragma mark - 建群页

#pragma mark - 好友页

#pragma mark - 用户资料页

void LGAddHeader(id target, UIViewController *vc, NSString *title) {
    CGFloat w = vc.view.bounds.size.width;
    CGFloat size = LGIsM3() ? 22 : 24;
    [vc.view addSubview:LBL(CGRectMake(56, LGIsM3() ? 52 : 54, w - 76, 34), LGT(title), size, UIFontWeightBold, M3OnSurface())];
    UIButton *back = BTN(CGRectMake(8, 48, 40, 34), @"‹", target, @selector(backTapped));
    back.titleLabel.font = [UIFont systemFontOfSize:24 weight:UIFontWeightSemibold];
    [vc.view addSubview:back];
}

UITableView *LGAddTable(UIViewController *vc, id source, CGRect frame) {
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

unsigned long long LGFileBytes(NSString *path) {
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    return attrs ? [attrs[NSFileSize] unsignedLongLongValue] : 0;
}

void LGExportVideoToSize(NSURL *url, NSString *preset, void (^done)(NSData *data, NSString *error)) {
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

void LGNormalizeVideoForUpload(NSURL *url, void (^done)(NSData *data, NSString *error)) {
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

NSString *gLastUploadError = nil;
NSString *LGUploadLastError(void) { return gLastUploadError ?: @""; }

void LGUploadFileProgress(NSData *data, NSString *filename, NSString *mime,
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

void LGUploadFile(NSData *data, NSString *filename, NSString *mime, void (^done)(NSString *url)) {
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

UIImage *LGDownscaleImage(UIImage *image, CGFloat maxSide) {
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

void LGUploadAvatarImage(UIImage *image, void (^done)(NSString *url)) {
    LGUploadImage(LGDownscaleImage(image, 512), done);
}

static NSMutableDictionary *gForumReplyCache = nil;
NSMutableDictionary *LGForumReplyCache(void) {
    if (!gForumReplyCache) { gForumReplyCache = [NSMutableDictionary dictionary]; }
    return gForumReplyCache;
}
void LGForumReplyCacheReset(void) {
    [gForumReplyCache removeAllObjects];
}

static NSMutableDictionary *gFollowOverride = nil;
void LGSetFollowOverride(NSInteger uid, BOOL following) {
    if (uid <= 0) { return; }
    if (!gFollowOverride) { gFollowOverride = [NSMutableDictionary dictionary]; }
    gFollowOverride[[NSString stringWithFormat:@"%ld", (long)uid]] = @(following);
}
NSNumber *LGFollowOverride(NSInteger uid) {
    if (uid <= 0 || !gFollowOverride) { return nil; }
    return gFollowOverride[[NSString stringWithFormat:@"%ld", (long)uid]];
}

void LGUploadImage(UIImage *image, void (^done)(NSString *url)) {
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

void LGUploadImageProgress(UIImage *image, void (^progress)(double), void (^done)(NSString *url)) {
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

#pragma mark - 群资料

#pragma mark - 群公告编辑

#pragma mark - 邀请入群

#pragma mark - 聊天设置

#pragma mark - 表情商店

#pragma mark - 表情包详情

#pragma mark - 发布动态/视频

#pragma mark - 我的资料

#pragma mark - 修改密码

#pragma mark - 黑名单

#pragma mark - 签到

#pragma mark - 公告

#pragma mark - 贡献者

void LGRequestReload(void);
void LGRefreshSeedFromAvatar(void);
void LGFontRegisterAll(void);
void LGViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated);
static IMP gOrigViewDidAppear;

#pragma mark - 液态玻璃诊断

void LGRefreshSeedFromAvatar(void) {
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

void LGRequestReload(void) {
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

#pragma mark - 语言选择

#pragma mark - 字体（上传 / 全局切换）

NSString *LGSelectedFont(void) { return [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.fontName"] ?: @""; }

void LGFontRegisterAll(void) {
    NSArray *files = [[NSUserDefaults standardUserDefaults] arrayForKey:@"lg.fontFiles"] ?: @[];
    for (NSString *path in files) {
        if (![[NSFileManager defaultManager] fileExistsAtPath:path]) { continue; }
        CTFontManagerRegisterFontsForURL((__bridge CFURLRef)[NSURL fileURLWithPath:path], kCTFontManagerScopeProcess, NULL);
    }
}

NSString *LGResolveFontName(NSString *family) {
    if (!family.length) { return @""; }
    if ([UIFont fontWithName:family size:12]) { return family; }
    for (NSString *name in [UIFont fontNamesForFamilyName:family]) {
        if ([UIFont fontWithName:name size:12]) { return name; }
    }
    return @"";
}

UIFont *LGStyledFont(UIFont *base) {
    NSString *family = LGSelectedFont();
    if (!family.length || !base) { return base; }
    NSString *resolved = LGResolveFontName(family);
    if (!resolved.length) { return base; }
    return [UIFont fontWithName:resolved size:base.pointSize] ?: base;
}

void LGApplyFontToView(UIView *view) {
    if (!LGSelectedFont().length) { return; }
    if ([view isKindOfClass:[UILabel class]]) { ((UILabel *)view).font = LGStyledFont(((UILabel *)view).font); }
    else if ([view isKindOfClass:[UITextField class]]) { ((UITextField *)view).font = LGStyledFont(((UITextField *)view).font); }
    else if ([view isKindOfClass:[UITextView class]]) { ((UITextView *)view).font = LGStyledFont(((UITextView *)view).font); }
    else if ([view isKindOfClass:[UIButton class]]) { ((UIButton *)view).titleLabel.font = LGStyledFont(((UIButton *)view).titleLabel.font); }
    for (UIView *sub in view.subviews) { LGApplyFontToView(sub); }
}

static IMP gOrigViewDidAppear = NULL;
void LGViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated) {
    ((void (*)(id, SEL, BOOL))gOrigViewDidAppear)(self, _cmd, animated);
    LGApplyFontToView(self.view);
}

unsigned long long LGDirectorySize(NSString *path) {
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

NSString *LGSizeText(unsigned long long bytes) {
    if (bytes >= 1024ULL * 1024ULL * 1024ULL) {
        return [NSString stringWithFormat:@"%.2f GB", bytes / 1024.0 / 1024.0 / 1024.0];
    }
    if (bytes >= 1024ULL * 1024ULL) {
        return [NSString stringWithFormat:@"%.1f MB", bytes / 1024.0 / 1024.0];
    }
    if (bytes >= 1024ULL) { return [NSString stringWithFormat:@"%.0f KB", bytes / 1024.0]; }
    return [NSString stringWithFormat:@"%llu B", bytes];
}

NSString *LGChatMediaDir(void) {
    NSString *base = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
    return [base stringByAppendingPathComponent:@"LGMedia"];
}

#pragma mark - 插件

#pragma mark - 上传插件

#pragma mark - 投稿

#pragma mark - 字体

#pragma mark - 二维码登录

#pragma mark - 管理员

#pragma mark - 主容器

#pragma mark - 朋友圈

#pragma mark - 语音 / 视频通话

static __weak CallViewController *gCurrentCall = nil;

#pragma mark - 视频号注册

#pragma mark - 账号页

#pragma mark - 视频播放（下载后本地播放 + 保存相册）

#pragma mark - 视频投稿页

#pragma mark - 新用户资料引导

#pragma mark - 入口

#pragma mark - 用户守则与隐私协议

NSString *const kLGLegalAgreedKey = @"lg.legal.agreed";

NSString *LGUserRuleText(void) {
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

NSString *LGPrivacyText(void) {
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

BOOL LGLegalAgreed(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kLGLegalAgreedKey];
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
