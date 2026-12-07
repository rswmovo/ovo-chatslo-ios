# ovo-chatslo iOS

iOS 客户端，Objective-C + UIKit，纯原生视图。

## 结构

    Source/main.m            全部界面与逻辑（单文件）
    Assets/AppIcon/          图标源文件（40/60/76/83.5 各倍图 + 1024 母版）

## 构建

用 clang 以 ARC 编译 `Source/main.m`，链接 UIKit / Foundation / CoreGraphics /
QuartzCore / AVFoundation / Photos / Speech / UserNotifications / WebKit / Security /
CoreMedia / CoreVideo / ImageIO / CoreText / UniformTypeIdentifiers / CoreLocation /
AudioToolbox / LocalAuthentication / MessageUI / Contacts / EventKit / MapKit /
CoreML / Vision / Accelerate，打进 `Payload/LiquidGlass.app/` 后压缩为 ipa。

## 配置

接口地址与分享码在 `Source/main.m` 顶部附近的 `kShareCode` / `LGShareURL()`，
仓库里提交的是占位值，发版前自行填。

## 界面

底部三个入口：好友、通讯录、我的。论坛与消息都在通讯录里打开。

## Releases

| 版本 | 说明 |
| --- | --- |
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
