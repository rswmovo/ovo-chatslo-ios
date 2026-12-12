<img src="Assets/AppIcon/Icon-1024.png" width="96" align="right" alt="ovo-chatslo">

# ovo-chatslo iOS

iOS 客户端，Objective-C + UIKit，纯原生视图，不用 SwiftUI、不用 Storyboard，界面全部代码布局。

## 结构

2.6.8 起按功能分模块，不再是单文件。一个类一对 `.h/.m`，目录按职责划分：

```
src/
├── LGUmbrella.h        伞头，所有 .m 只 import 这一个
├── LGForward.h         所有类的前向声明
├── LGExterns.h         跨文件的 C 函数与全局变量声明
├── STRUCTURE.md        每个目录放什么的详细说明
├── App/                入口、AppDelegate、底部栏、主容器、启动层、应用锁、更新、自绘弹窗
├── Core/               网络、加密、端到端、反爬、会话、消息存储、全局变量
├── DesignSystem/       调色板、多语言、LBL/BTN 等文本工厂
├── Shared/             图片缓存、图片查看器、名片选择、接收分享
└── Features/           Chat / Comment / Video / Moments / Forum / Friends / Group
                        / Profile / Settings / Auth / Tools / Search / Call / AI
                        / Bilibili / NewYear
```

- 共 84 个 `.m`、137 个类头文件、136 个私有方法头。
- `@implementation` 里没有写进接口的方法，构建时自动生成 `<类名>+LGPrivate.h`，保证跨文件调用可见。
- 原来靠单文件共享的 `static` 函数与全局变量，拆分后声明进 `LGExterns.h`，定义集中到 `Core/LGGlobals.m`，全工程只留一份。

`Source/` 是 2.6.7 及以前的历史归档，其中 `Source/main.m` 为旧的单文件版本，2.6.8 起不再参与编译。

## 构建

```bash
bash build_ios.sh
```

遍历 `src/App`、`src/Core`、`src/DesignSystem`、`src/Shared`、`src/Features` 下所有 `.m`，用 clang（zig cc）以 ARC 逐个编成 `.o`，再统一链接，产物写入 `Payload/LiquidGlass.app/`。

链接框架：UIKit / Foundation / CoreGraphics / QuartzCore / AVFoundation / AudioToolbox /
Photos / PhotosUI / CoreImage / Security / CoreText / ImageIO / CoreMedia /
MobileCoreServices / UniformTypeIdentifiers / WebKit / LocalAuthentication / Speech /
UserNotifications。

最低支持 iOS 14.0。

## 配置

接口地址与分享码在 `src/Core/LGConfig.m` 顶部，`kAPIBase` / `kOrigin` / `kShareCode` 与 `LGShareURL()`。
仓库里提交的是占位值，发版前自行填。

## 界面

底部三个入口：好友、通讯录、我的。论坛与消息都在通讯录里打开。

## Releases

| 版本 | 说明 |
| --- | --- |
| 2.6.8 | 单文件拆成标准目录结构；修好备注保存、跨年弹幕发送、消息修改三处；刷 B 站改为直接内嵌 B 站网页 |
| 2.6.7 | 我的新增刷 B 站入口，带启动动画，装了轻哩可直接拉起 |
| 2.6.6 | 聊天客户端移除 OVO 账号授权登录 |
| 2.6.5 | 授权登录按键加拉起前探测，避免停在报错页 |
| 2.4.63 | 底栏改好友/通讯录/我的；论坛与消息移入通讯录；下线视频与 AI 入口；附件菜单去掉视频；气泡配色按参考对齐 |
| 2.4.62 | 聊天消息格注册左滑引用手势 |
| 2.4.61 | 气泡宽高与文字渲染共用同一份富文本；启动预热好友与头像 |
| 2.4.60 | 折叠消息把「展开」行计入高度，文字不再被裁 |
| 2.4.59 | 气泡高度与列表高度统一按折叠文本计算；隐藏残留播放按钮 |
| 2.4.58 | 名片气泡加头像与三行文案 |
| 2.4.57 | 超过 100 字自动折叠，点开可展开 |
| 2.4.56 | 超长消息防卡死 |
| 2.4.54 | 历史消息同步、公告权限 |
| 2.3.1 | 群资料进群即预取，打开群资料秒开 |
| 2.0 | 功能中心新增自动更新 |
| 1.0 | 首个公开发布 |

## License

GNU General Public License v3.0 — see [LICENSE](LICENSE).

Copyright (C) 2026 rswmovo
