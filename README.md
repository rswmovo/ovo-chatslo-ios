# ovo-chatslo iOS

Native iOS client written in Objective-C with UIKit. No web views, no hybrid wrapper.

## Layout

    Source/
      App/         app entry, tab bar controller, splash, onboarding
      Chat/        conversation list, thread, message cell, store, poller, groups
      Feed/        vertical video feed, player, composer, comments
      Forum/       forum list, detail, composer
      AI/          lmvool v1 chat
      Vacc/        video channel home, notifications, favorites
      Settings/    profile, appearance, language, font, storage, legal, admin
      Common/      LGCore (palette, text factory, networking helpers), LGAPI, shared views, sticker tray

## Build

Open the Sources in Xcode, link UIKit / Foundation / AVFoundation / CoreImage /
Photos / Speech / UserNotifications / Security, and set the bundle identifier.
`Info.plist` is included at the repository root.

## Configuration

Endpoint and client key live in `Source/Common/LGCore.m`. The committed values are
placeholders; fill in your own before shipping.


## Releases

| 版本 | 说明 |
| --- | --- |
| 2.3.1 | 群资料进群即预取，打开群资料秒开（本地缓存 5 分钟，后台静默刷新）；修复评论发送按钮空内容仍可点、安卓设置自动更新开关触发整页重建的控件问题 |
| 2.0 | 视频评论发送按钮改为圆角；功能中心新增「自动更新」（启动时检查 GitHub Release，发现新版本提示下载） |
| 1.0 | 首个公开发布 |

## License

GNU General Public License v3.0 — see [LICENSE](LICENSE).

Copyright (C) 2026 rswmovo

## Build source

The shipped build uses `Source/main.m` (single-file Objective-C, current version 2.4.48).
The per-directory files under `Source/` are an older split layout kept for reference and
are not part of the build.


## App icon

`Assets/AppIcon/` 下是图标源文件（40/60/76/83.5 各倍图 + 1024 母版），构建时拷进 `Payload/LiquidGlass.app/`。
