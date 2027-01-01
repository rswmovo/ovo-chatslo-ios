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

当前版本：**3.0.72**（build 472）

## 简介

ovo-chatslo 是一个 iOS 聊天客户端，全部界面用 Objective-C 和 UIKit 手写，没有 Storyboard，也没有引入任何第三方 UI 框架。

好处是包小、启动快，iOS 14 的老机器也能装；界面里每一处圆角、阴影、动效都是自己画的，包括弹窗、底栏切换、气泡弹出这些通常交给系统的地方。代价是代码量大，所有布局都得手写。

界面风格取自 Material 3 的配色和液态玻璃的层次感，深色浅色都做了适配。

## 功能

| 模块 | 内容 |
|---|---|
| 会话 | 会话列表、未读与置顶、消息免打扰、长消息折叠与全文阅读、引用回复、消息修改与撤回、转发、文件与图片、语音、名片 |
| 群聊 | 建群、群资料、群公告、群待办、群投票、成员管理、扫码进群 |
| 通讯录 | 好友列表、好友请求、备注、黑名单、全局搜索、名片与个人二维码 |
| 论坛 | 帖子列表、详情、发帖、语音评论、投币、收藏；帖子账户独立于聊天账号，可设名字、头像、背景、简介，点作者头像进主页并可关注 |
| 消息 | 系统邮箱式列表，只显示正文，长消息可全屏逐条翻阅 |
| 贴纸 | 贴纸面板、贴纸包商店 |
| 我的 | 资料、帖子主页、注销账号、签到、外观与字体、多语言、插件、多账号、应用锁、存储管理 |
| 工具 | 接口中心、网络测速、界面诊断 |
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

```bash
bash build_ios.sh
```

脚本遍历 `src` 各模块下的 `.m` 与 `.c`，逐个编成 `.o` 后统一链接，产物是 `ovo-chatslo-<版本>.ipa`。

工具链通过环境变量传入，脚本里不写死路径：

| 变量 | 用途 |
|---|---|
| `ZIG` | 编译器（zig cc，也可以用 clang） |
| `SDK` | iOS SDK 目录 |
| `LD` | 链接器 `ld64.lld` |

版本号只改脚本顶部两行 `VER` / `VCODE`，构建时会自动写进两个 `Info.plist`。

链接用到的框架：UIKit、Foundation、CoreGraphics、QuartzCore、AVFoundation、AudioToolbox、Photos、PhotosUI、CoreImage、Security、CoreText、ImageIO、CoreMedia、MobileCoreServices、UniformTypeIdentifiers、WebKit、LocalAuthentication、Speech、UserNotifications、SystemConfiguration。

接口地址在 `src/Core/LGAPI.m`，分享码在 `src/Core/LGConfig.m`。

## 目录结构

2.6.8 起按功能分模块，一个类一对 `.h/.m`。

```
src/
├── LGUmbrella.h        伞头，所有 .m 只 import 这一个
├── LGExterns.h         跨文件的 C 函数与全局变量声明
├── App/                入口、AppDelegate、底部栏、主容器、启动层、应用锁、更新、自绘弹窗
├── Core/               网络、加密、会话、消息存储、全局变量
├── DesignSystem/       调色板、多语言、LBL/BTN 等文本工厂
├── Shared/             图片缓存、图片查看器、名片选择、接收分享
└── Features/
    ├── Chat/           会话列表、聊天页、气泡、表情、文件、备注、转发
    ├── Forum/          论坛、收藏、帖子主页与帖子账户、注销
    ├── Friends/        好友页、请求、加好友
    ├── Group/          群资料、建群、群待办、群投票、扫码进群
    ├── Profile/        我的、资料、签到、功能中心
    ├── Settings/       外观、语言、字体、插件、黑名单、管理员
    ├── Auth/           注册、找回、二维码登录、守则
    ├── OVOAI/          Agent 模式与内置 PHP 引擎
    └── …
```

构建脚本只遍历 `src/App`、`src/Core`、`src/DesignSystem`、`src/Shared`、`src/Features`，`src/main.m` 是历史归档，不参与编译。

## 更新日志

| 版本 | 说明 |
|---|---|
| 3.0.72 | 底部导航改真导航栏常驻、详情页圆形返回箭头压在帖子上、头像排最右真关注按钮与私聊、帖子私聊方角气泡带时间可发图、评论卡片与真实点赞、归属地只显示省、跨年入口下线 |
| **3.0.70** | 帖子主页显示 IP 归属；帖子详情名字右边加真关注按钮；论坛底部加导航栏（帖子/收藏/我的主页）；搜索改成真翻帖子；评论去掉发语音 |
| **3.0.69** | 应用图标换成那双眼睛 |
| **3.0.68** | AI 图标换成自带那张脸，聊天头像、通讯录入口、空状态说明一起换；论坛顶部收藏左边加本人主页入口；帖子主页里传到自己 uid 也当本人，不能关注自己 |
| **3.0.67** | 新增帖子主页：名字、头像、背景图、简介可改，显示帖子数、粉丝数、关注数，主页里按最新分页列出自己的帖子；论坛里点作者头像或名字进对方主页，可关注与取关；论坛帖子的名字头像统一取帖子账户资料；发帖、评论未创建帖子账户时弹「先创建帖子账户」并可直接去创建；我的新增「帖子主页」与「注销账号」，注销需输密码并二次确认，注销后账号名与邮箱可重新注册 |

更早的版本见 [Releases](https://github.com/rswmovo/ovo-chatslo-ios/releases)。

## License

GNU General Public License v3.0 — see [LICENSE](LICENSE).
