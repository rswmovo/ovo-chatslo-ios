# iOS 桌面小组件 · Xcode 工程

这里是一个 **XcodeGen 工程描述**。跑两行命令就能得到完整的 Xcode 工程，主 App 和小组件扩展都在里面，App Group 也已经配好。

## 为什么还要 Mac

WidgetKit 扩展不是一段能塞进现有二进制的代码，它是独立的 `.appex`：

- 界面只能用 **SwiftUI** 画（Objective-C 构建不出 SwiftUI 视图树）
- 有独立的 Info.plist（`NSExtensionPointIdentifier = com.apple.widgetkit-extension`）和独立签名
- 要嵌到 `Payload/LiquidGlass.app/PlugIns/OVOWidgetExt.appex`，主包再重签一次

现有 ipa 是 `zig + ld64.lld` 手工编的单个 ObjC 可执行文件，没有 Xcode 工程、没有 iOS Swift 运行时、没有签名身份，Linux 上产不出合法 `.appex`。这一环只能在 macOS 上走 Xcode。

## 三步出包

```bash
# 1. 装 XcodeGen（一次性）
brew install xcodegen

# 2. 在这个目录生成工程
cd ipa/xcode
xcodegen generate

# 3. 打开并填 Team
open OVO.xcodeproj
```

打开后：

1. 选中 **OVO** target → Signing & Capabilities → 选你的 Team
2. 选中 **OVOWidgetExt** target → 同样选 Team（两个 target 必须同一 Team）
3. App Groups 两项应已经是 `group.com.ovo.chatslo`，没有的话各加一次
4. 真机跑一次 → 长按桌面 → 添加小组件 → 搜「OVO 消息」

要出 ipa 就 `Product → Archive → Distribute App`。

## 数据从哪来

主 App 里的 `src/Core/LGWigetBridge.m` 负责写：

| 字段 | 来源 |
|---|---|
| `unread` | 会话总未读 |
| `latestChatName` / `latestChatPreview` | 会话列表最新一条 |
| `posts` | `/forum_posts` 第一页，按时间取最近 3 条 |
| `hot` | 同一份数据里点赞最多的那条 |

写到 App Group 的 `UserDefaults`，key 是 `ovo.widget.snapshot`，内容是一段 JSON。组件侧的 `OVOWidget.swift` 直接读这个 key。

写入失败（比如没开 App Group）会自己跳过，不影响主 App。

## 组件长什么样

- **小尺寸**：未读数 + 最新一条消息（谁、说了什么）
- **中尺寸**：左边未读数，右边最近 3 条帖子（带点赞数）+ 最热帖子（火焰 + 点赞数）
- 15 分钟自动刷新一次

## 文件

```
xcode/
├── project.yml                 # 工程描述（XcodeGen 读这个）
├── OVO.entitlements            # 主 App：App Group
├── OVOWidget.entitlements      # 扩展：同一个 App Group
└── OVOWidget/
    ├── OVOWidget.swift         # 组件实现（SwiftUI + WidgetKit）
    └── Info.plist              # com.apple.widgetkit-extension
```
