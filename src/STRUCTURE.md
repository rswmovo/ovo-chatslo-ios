<img src="../../Assets/AppIcon/Icon-1024.png" width="88" align="right" alt="ovo-chatslo">

# 工程结构

按主流 iOS 原生工程的「按功能分模块」方式组织：基础设施放 Core，可复用 UI 放 DesignSystem / Shared，业务页面按功能放 Features。

```
src/
├── LGUmbrella.h          伞头，所有 .m 只 import 这一个
├── LGForward.h           所有类的前向声明
├── LGExterns.h           跨文件的 C 函数与全局变量声明
├── App/                  应用骨架
│   ├── main.m                程序入口
│   ├── AppDelegate.h/.m      生命周期、方向、快捷方式
│   ├── LGEntry.m             启动流程、登录态判断
│   ├── LGLaunchOverlay.m     启动加载层
│   ├── LGMainTab.m           底部栏
│   ├── LGMainContainer.m     主容器
│   ├── LGAlertPresenter.m    自绘弹窗（接管 UIAlertController）
│   ├── LGAppLock.m           应用锁
│   └── LGUpdate.m            检查更新、应用内下载
├── Core/                 无 UI 的基础设施
│   ├── LGConfig.m            域名、分享码、公共常量
│   ├── LGGlobals.m           全局变量集中定义（必须唯一）
│   ├── LGSession.m           登录态、账号存储
│   ├── LGAPI.m               网络层、重试、探测
│   ├── LGCrypto.m            通讯加密
│   ├── LGE2E.m               端到端加密
│   ├── LGAntiBot.m           反爬挑战
│   └── LGChatStore.m         会话与消息存储
├── DesignSystem/         外观基元
│   ├── LGColor.m             M3 调色板、动态色
│   ├── LGStrings.m           多语言
│   └── LGTextFactory.m       LBL / BTN / FIELD 等文本工厂
├── Shared/               跨功能复用组件
│   ├── LGMediaCache.m        图片视频缓存
│   ├── LGImageViewer.m       图片查看器
│   ├── LGContactPicker.m     名片选择
│   └── LGShareInbox.m        接收分享
└── Features/             业务页面，一个功能一个目录
    ├── Chat/                 会话列表、聊天页、气泡、表情、文件、备注、转发
    ├── Comment/              评论面板
    ├── Video/                视频流、播放器、弹幕、投稿
    ├── Moments/              朋友圈、发布、视频号
    ├── Forum/                论坛、收藏、播放器
    ├── Friends/              好友、请求、加好友
    ├── Group/                群资料、建群、扫码进群
    ├── Profile/              我的、资料、签到、功能中心
    ├── Settings/             外观、语言、字体、插件、黑名单、管理员
    ├── Auth/                 注册、找回、二维码登录、守则
    ├── Tools/                接口中心
    ├── Search/               搜索
    ├── Call/                 语音视频通话
    ├── AI/                   AI 问答
    ├── Bilibili/             刷 B 站
    └── NewYear/              2027 跨年
```

## 约定

- 一个类一对 `.h/.m`，头文件放在实现所在目录。
- `@implementation` 里原本没写进接口的方法，构建时自动生成 `<类名>+LGPrivate.h`，保证跨文件调用可见。
- C 函数和全局变量原先是 `static`，拆分后去掉 `static`，声明进 `LGExterns.h`，定义集中到 `Core/LGGlobals.m`，保证全工程只有一份。
- 编译：`bash build_ios.sh`，遍历 `App/Core/DesignSystem/Shared/Features` 下所有 `.m`，逐个编 `.o` 再统一链接。

## 历史文件

`main.m.bak` 是拆分前的原始大文件备份，仅作对照，不参与编译。`Tools.m`、`chat_part.m`、`features_impl.m`、`pages_impl.m`、`main_glass_backup.m` 是更早的遗留文件，同样不参与编译。
