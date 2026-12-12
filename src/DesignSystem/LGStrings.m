#import "LGUmbrella.h"

#pragma mark - 多语言

NSString *LGLanguage(void) {
    NSString *code = [[NSUserDefaults standardUserDefaults] stringForKey:@"lg.lang"];
    return code.length ? code : @"zh-Hans";
}

/* 以简体中文原文为 key 的对照表：zh-Hant / en / ja / ar */
NSString *LGT(NSString *zh) {
    NSString *code = LGLanguage();
    if (!zh.length || [code isEqualToString:@"zh-Hans"]) { return zh; }
    /* 列顺序：zh-Hant, zh-Hans, en, ja, ar, ko, fr, de, es, ru */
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
