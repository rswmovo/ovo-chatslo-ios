<p align="center">
  <img src="Assets/Brand/banner-v3.png" alt="ovo-chatslo，原生 iOS 聊天客户端" width="100%">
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

当前版本：**3.0.61**（build 461）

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
| 论坛 | 帖子列表、详情、发帖、评论、收藏 |
| 消息 | 系统邮箱式列表，只显示正文，长消息可全屏逐条翻阅 |
| 贴纸 | 贴纸面板、贴纸包商店 |
| 我的 | 资料、签到、外观与字体、多语言、插件、多账号、应用锁、存储管理 |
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

脚本遍历 `Source` 下全部 `.m`，逐个编成 `.o` 后统一链接，产物是 `ovo-chatslo-<版本>.ipa`。

工具链通过环境变量传入，脚本里不写死路径：

| 变量 | 用途 |
|---|---|
| `ZIG` | 编译器（zig cc，也可以用 clang） |
| `SDK` | iOS SDK 目录 |
| `LD` | 链接器 `ld64.lld` |

版本号只改脚本顶部两行 `VER` / `VCODE`，构建时会自动写进两个 `Info.plist`。

链接用到的框架：UIKit、Foundation、CoreGraphics、QuartzCore、AVFoundation、AudioToolbox、Photos、PhotosUI、CoreImage、Security、CoreText、ImageIO、CoreMedia、MobileCoreServices、UniformTypeIdentifiers、WebKit、LocalAuthentication、Speech、UserNotifications、SystemConfiguration。

接口地址在 `Source/Common/LGAPI.m` 顶部，分享码在 `Source/Common/LGCore.m`。

## 目录结构

```
Source/
├── main.m              单文件里保留的自绘组件与旧页面
├── App/                入口、AppDelegate、底部栏、启动页、引导页
├── Chat/               会话列表、聊天页、气泡、贴纸、群资料、好友、通话
├── Common/             网络、会话、轮询、图片与语音、上传、搜索、接口中心
├── Forum/              论坛列表、详情、发帖
└── Settings/           我的、资料、外观、字体、语言、插件、应用锁、更新、账号
```

86 个 `.m`、84 个头文件，`main.m` 里另有约 2.8 万行的历史组件。

## 更新日志

| 版本 | 说明 |
|---|---|
| **3.0.61** | 新应用图标；品牌图换成 3.0.61 版；版本号统一到 3.0.61；构建脚本改为单处版本号、工具链走环境变量 |
| 3.0.5 | 全局字体替换（含按钮、弹窗、输入框）、音效开关与首次询问、金币条与每条评论挂贴纸、气泡角上趴角色、卡片加白描边 |
| 3.0.4 | 贴纸字体、界面音效、更多贴图：底栏换成三张动作图，主按钮做成贴纸片，启动页与大图位换新图 |
| 3.0.3 | 一次性皮肤版：底栏三个按钮换成吉伊卡哇贴纸，主背景换成淡蓝贴纸壁纸，全局配色改奶油＋草莓粉，字体走圆体 |
| 3.0.2 | 外观回到常规主题，底栏、配色、字体、系统控件全部恢复 |
| 3.0.1 | 概念版外观：全局极光背景、玻璃紫配色、圆体字、系统控件统一霓虹 |
| 3.0 | 一次性外观版本：底栏炫彩流光与跟随光斑，切换页面淡入上浮 |
| 2.6.12 | 应用内更新加完整性校验：大小不符或文件头不对就自动重试 |
| 2.6.11 | 论坛列表卡片直接可投币，投币改成底部卡片 |
| 2.6.10 | 论坛新增投币：列表与详情页显示总币数，单次最多投 2 颗 |
| 2.6.9 | 下线「刷 B 站」整块功能，入口、页面与权限一并移除 |
| 2.6.8 | 按功能拆分模块，一个类一对 `.h/.m` |
| 1.0 | 首个公开发布 |

## License

GNU General Public License v3.0 — see [LICENSE](LICENSE).
