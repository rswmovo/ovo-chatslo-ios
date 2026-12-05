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
| 2.0 | 视频评论发送按钮改为圆角；功能中心新增「自动更新」（启动时检查 GitHub Release，发现新版本提示下载） |
| 1.0 | 首个公开发布 |

## License

GNU General Public License v3.0 — see [LICENSE](LICENSE).

Copyright (C) 2026 rswmovo
