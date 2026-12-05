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


## License

GNU General Public License v3.0 — see [LICENSE](LICENSE).

Copyright (C) 2026 rswmovo
