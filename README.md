<p align="center">
  <img src="Assets/Brand/banner-v2.png" alt="ovo-chatslo，原生 iOS 聊天客户端" width="100%">
</p>

<h1 align="center">ovo-chatslo</h1>

<p align="center">
  原生 iOS 聊天客户端 · Objective-C + UIKit · 不用 SwiftUI，不用 Storyboard
</p>

<p align="center">
  <a href="https://github.com/rswmovo/ovo-chatslo-ios/releases/latest"><img alt="下载" src="https://img.shields.io/badge/%E4%B8%8B%E8%BD%BD-IPA-3F8DF5?style=flat-square&logo=apple&logoColor=white"></a>
  <img alt="iOS 14+" src="https://img.shields.io/badge/iOS-14%2B-000000?style=flat-square&logo=apple&logoColor=white">
  <img alt="Objective-C" src="https://img.shields.io/badge/Objective--C-ARC-2F81F7?style=flat-square">
  <img alt="UIKit" src="https://img.shields.io/badge/UI-UIKit-14C8F5?style=flat-square">
  <img alt="License" src="https://img.shields.io/badge/License-GPL--3.0-3DA639?style=flat-square">
  <img alt="最新版本" src="https://img.shields.io/github/v/release/rswmovo/ovo-chatslo-ios?style=flat-square&color=8A63D2&label=%E7%89%88%E6%9C%AC">
</p>

<p align="center">
  <a href="#安装">安装</a> ·
  <a href="#功能">功能</a> ·
  <a href="#构建">构建</a> ·
  <a href="#目录结构">目录结构</a> ·
  <a href="#更新日志">更新日志</a>
</p>

---

## 简介

ovo-chatslo 是一个 iOS 聊天客户端，全部界面用 Objective-C 和 UIKit 手写，没有 Storyboard，也没有引入任何第三方 UI 框架。

好处是包小、启动快，iOS 14 的老机器也能装；界面里每一处圆角、阴影、动效都是自己画的，包括弹窗、底栏切换、气泡弹出这些通常交给系统的地方。代价是代码量大，所有布局都得手写。

界面风格取自 Material 3 的配色和液态玻璃的层次感，深色浅色都做了适配。

## 功能

| 模块 | 内容 |
|---|---|
| 会话 | 会话列表、未读与置顶、消息免打扰、长消息折叠与全文阅读、引用回复、消息修改与撤回、转发、文件与图片、语音、名片 |
| 群聊 | 建群、群资料、群公告、成员管理、扫码进群 |
| 通讯录 | 好友列表、好友请求、备注、黑名单、全局搜索 |
| 动态 | 朋友圈、发布图文与视频、评论、收藏 |
| 视频 | 首页视频流、标签页、全屏播放、弹幕、投稿 |
| 消息 | 系统邮箱式列表，只显示正文，长消息可全屏逐条翻阅 |
| 娱乐 | 2027 跨年倒计时与弹幕 |
| 我的 | 资料、签到、外观与字体、多语言、插件、多账号、应用锁 |
| 系统 | 自绘弹窗接管系统弹窗、检查更新与应用内下载、接收系统分享、隐私模糊 |

## 安装

Release 里提供的是**未签名 IPA**，需要自己签名安装：

| 工具 | 说明 |
|---|---|
| [AltStore](https://altstore.io) / [SideStore](https://sidestore.io) | 免费 Apple ID 即可，7 天后要重新签名 |
| [Sideloadly](https://sideloadly.io) | 电脑端签名安装，支持免费或付费开发者账号 |
| [TrollStore](https://github.com/opa334/TrollStore) | 支持的系统版本可永久安装 |

装的包名是 `com.local.chatslo`，需要 iOS 14.0 及以上。

## 构建

不需要 Xcode，也不需要 Mac。用 clang 交叉编译到 arm64 iOS，再用 `ld64.lld` 链接：

```bash
bash build_ios.sh
```

脚本会遍历下面这些目录里的所有 `.m`，逐个编成 `.o` 后统一链接：

```
src/App  src/Core  src/DesignSystem  src/Shared  src/Features
```

链接用到的框架：UIKit、Foundation、CoreGraphics、QuartzCore、AVFoundation、AudioToolbox、Photos、PhotosUI、CoreImage、Security、CoreText、ImageIO、CoreMedia、MobileCoreServices、UniformTypeIdentifiers、WebKit、LocalAuthentication、Speech、UserNotifications。

接口地址和分享码在 `src/Core/LGConfig.m` 顶部，仓库里提交的是占位值，发版前自己填。

## 目录结构

2.6.8 起按功能分模块，一个类一对 `.h/.m`。完整说明见 [src/STRUCTURE.md](src/STRUCTURE.md)。

<details>
<summary>展开看目录</summary>

```
src/
├── LGUmbrella.h        伞头，所有 .m 只 import 这一个
├── LGForward.h         所有类的前向声明
├── LGExterns.h         跨文件的 C 函数与全局变量声明
├── App/                入口、AppDelegate、底部栏、主容器、启动层、应用锁、更新、自绘弹窗
├── Core/               网络、加密、端到端、反爬、会话、消息存储、全局变量
├── DesignSystem/       调色板、多语言、LBL/BTN 等文本工厂
├── Shared/             图片缓存、图片查看器、名片选择、接收分享
└── Features/
    ├── Chat/           会话列表、聊天页、气泡、表情、文件、备注、转发
    ├── Comment/        评论面板
    ├── Video/          视频流、播放器、弹幕、投稿
    ├── Moments/        朋友圈、发布、视频号
    ├── Forum/          论坛、收藏、全屏播放器
    ├── Friends/        好友页、请求、加好友
    ├── Group/          群资料、建群、扫码进群
    ├── Profile/        我的、资料、签到、功能中心
    ├── Settings/       外观、语言、字体、插件、黑名单、管理员
    ├── Auth/           注册、找回、二维码登录、守则
    ├── Tools/          接口中心
    ├── Search/         搜索
    ├── Call/           语音与视频通话
    ├── AI/             AI 问答
    └── NewYear/        2027 跨年
```

- 共 83 个 `.m`、136 个类头文件、135 个私有方法头。
- `@implementation` 里没写进接口的方法，构建时自动生成 `<类名>+LGPrivate.h`，跨文件调用才看得见。
- 原来靠单文件共享的 `static` 函数和全局变量，拆分后声明进 `LGExterns.h`，定义集中到 `Core/LGGlobals.m`，全工程只留一份。

</details>

3.0.4 在 3.0.3 基础上补了字体、音效和更多贴图：字体用站酷快乐体（OFL），音效用合成器自己做的四个短音，贴图继续从公开壁纸里找图抠出来。

3.0.3 是一次性的吉伊卡哇皮肤版：底栏、主背景、配色、启动页统一换成贴纸风格，下一版即回到常规外观。素材来自公开壁纸与表情图，经裁剪与抠图后作为 UI 资源放在 `Assets/Kawaii/`，仅用于界面装饰。

3.0 与 3.0.1 是概念版，已经下架：底栏炫彩流光，3.0.1 把同一套光效语言扩到整个界面，主背景是会漂移的霓虹极光，配色统一到霓虹紫，字体换圆体，系统控件一起染色。3.0.2 起回归常规主题，相关代码仍留在 `LGBar.m`、`LGConceptAurora` 与 `LGColor.m` 里，由 Info.plist 的 `LGConceptUI` 开关控制，当前构建不带这个键，所以不生效。，底栏光效只在这一版出现；从 3.0.1 起回到常规底栏，代码保留在 `LGBar.m` 里，由 Info.plist 的 `LGConceptUI` 开关控制，后续构建不带这个键就自动关闭。

`Source/` 是 2.6.7 及以前的历史归档，其中 `Source/main.m` 是旧的单文件版本，2.6.8 起不再参与编译。

## 更新日志

<details open>
<summary>最近几个版本</summary>

| 版本 | 说明 |
|---|---|
| **3.0.5 吉伊卡哇版** | 全局字体替换（含按钮、弹窗、输入框）、音效开关与首次询问、金币条与每条评论挂贴纸、气泡角上趴角色、卡片加白描边 |
| **3.0.4 吉伊卡哇版** | 贴纸字体、界面音效、更多贴图：底栏换成三张动作图，主按钮做成贴纸片，启动页与大图位换新图 |
| **3.0.3 吉伊卡哇版** | 一次性皮肤版：底栏三个按钮换成吉伊卡哇贴纸，主背景换成淡蓝贴纸壁纸，全局配色改奶油＋草莓粉，启动页与「我的」页放角色，字体走圆体 |
| 3.0.2 | 下架概念版，外观回到常规主题；底栏、配色、字体、系统控件全部恢复，概念版代码留在代码里但不再启用 |
| 3.0.1 概念版（已下架） | 概念版扩到整套主题：全局极光背景、玻璃紫配色、圆体字、系统控件统一霓虹；外观页三档主题合一 |
| 3.0 概念版（已下架） | 一次性外观版本：底栏改炫彩流光，外圈 18pt 彩虹光晕缓慢自转，内圈 2pt 亮线，一条高光斜扫过栏体，选中项背后有跟随的炫彩光斑呼吸，切换页面淡入上浮。下个版本回归普通底栏 |
| 2.6.12 | 应用内更新加完整性校验：大小不符或文件头不对就自动重试，不再产出半截安装包 |
| 2.6.11 | 论坛列表卡片直接可投币，不用进详情；投币改成底部卡片，可选 1/2 颗后确认 |
| 2.6.10 | 论坛新增投币：列表与详情页显示总币数，单次最多投 2 颗，投过的高亮 |
| 2.6.9 | 下线「刷 B 站」整块功能，入口、页面与权限一并移除 |
| 2.6.8 | 单文件拆成标准目录结构；修好备注保存、跨年弹幕发送、消息修改三处；刷 B 站改为直接内嵌 B 站网页 |
| 2.6.7 | 我的新增刷 B 站入口，带启动动画，装了轻哩可直接拉起 |
| 2.6.6 | 聊天客户端移除 OVO 账号授权登录 |
| 2.6.5 | 授权登录按键加拉起前探测，避免停在报错页 |
| 2.4.63 | 底栏改好友/通讯录/我的；论坛与消息移入通讯录；下线视频与 AI 入口；气泡配色按参考对齐 |
| 2.4.61 | 气泡宽高与文字渲染共用同一份富文本；启动预热好友与头像 |
| 2.4.57 | 超过 100 字自动折叠，点开可展开 |
| 2.4.54 | 历史消息同步、公告权限 |
| 2.3.1 | 群资料进群即预取，打开群资料秒开 |
| 2.0 | 功能中心新增自动更新 |
| 1.0 | 首个公开发布 |

</details>

完整列表见 [Releases](https://github.com/rswmovo/ovo-chatslo-ios/releases)。

## 开发者

- rswmovo
- 豆包

## 协议

GNU General Public License v3.0，见 [LICENSE](LICENSE)。

Copyright (C) 2026 rswmovo
