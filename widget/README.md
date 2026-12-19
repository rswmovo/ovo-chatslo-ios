# OVO 聊天 iOS 小组件（WidgetKit）

## 先说清楚这一步为什么不能直接给你 ipa

当前 OVO 的 iOS 包是用 `zig + ld64.lld + iPhoneOS14.5.sdk` 手工编出来的**单个原生可执行文件**，没有 Xcode 工程。

而小组件有几个硬要求，只有 Xcode 能满足：

| 要求 | 说明 |
|---|---|
| 独立 `.appex` | 小组件是主 App 里 `PlugIns/OVOWidget.appex`，独立二进制 + 独立 Info.plist（`NSExtensionPointIdentifier = com.apple.widgetkit-extension`） |
| UI 必须是 SwiftUI | WidgetKit 的界面只能用 SwiftUI 画，Objective-C 无法构建 SwiftUI 视图树 |
| iOS 版 Swift 运行时 | 现有工具链是 Linux 版 Swift，交叉编译 iOS 需要 iOS 的 Swift 标准库，这套 SDK 里没有 |
| App Group + 签名 | 主 App 和扩展要共享 `UserDefaults(suiteName:)`，两边的 entitlements 都必须带同一个 App Group，且用同一 Team 签名 |
| 嵌进 ipa | 签名后要手工把 `.appex` 放进 `Payload/LiquidGlass.app/PlugIns/`，并重新签主包 |

所以：**这台 Linux 机器产不出可用的 `.appex`**。这台机器能给你的是完整源码，编译要 Mac + Xcode。

## 目录里有什么

- `OVOWidget.swift` —— 完整小组件实现
  - `systemSmall`：未读数 + 最新一条消息（会话名 + 预览）
  - `systemMedium`：未读数 / 最近 3 条帖子（带点赞数）/ 最热帖子（火焰图标 + 点赞数）
  - 15 分钟刷新一次

## 在 Xcode 里接上（约 10 分钟）

1. 用 Xcode 新建工程，Bundle ID 设为 `com.ovo.chatslo`（与 Info.plist 里的标识一致），把现有 `src/*.m` 作为源码加进去，或先把主 App 跑通。
2. `File → New → Target → Widget Extension`，名字填 `OVOWidget`，**不要**勾 "Include Configuration Intent"。
3. 删掉模板生成的 Swift 文件，把 `OVOWidget.swift` 拖进去。
4. 两个 target 都开 Signing & Capabilities → `+ App Groups` → 新建 `group.com.ovo.chatslo`，两个 target 都勾上。
5. 主 App 每次数据变化时写快照（Objective-C）：

```objc
static NSString *const kOVOAppGroup = @"group.com.ovo.chatslo";
static NSString *const kOVOSnapshotKey = @"ovo.widget.snapshot";

void OVOWidgetPushSnapshot(NSInteger unread,
                           NSString *chatName,
                           NSString *chatPreview,
                           NSArray<NSDictionary *> *posts,   // @[@{@"title":..., @"likes":@12}]
                           NSDictionary *hotPost) {          // @{@"title":..., @"likes":@88}
    NSDictionary *payload = @{
        @"unread": @(unread),
        @"latestChatName": chatName ?: @"",
        @"latestChatPreview": chatPreview ?: @"",
        @"posts": posts ?: @[],
        @"hot": hotPost ?: @{}
    };
    NSData *data = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
    NSString *json = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{}";
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kOVOAppGroup];
    [defaults setObject:json forKey:kOVOSnapshotKey];
    [defaults synchronize];
}
```

6. 主 App 里在收到消息、发帖、点赞时调一次上面这个函数，然后调 `[[NSClassFromString(@"WidgetCenter") performSelector:@selector(sharedCenter)] ...]` 或直接链接 WidgetKit 调 `WidgetCenter.shared.reloadAllTimelines()`（Swift 里）；ObjC 可用：

```objc
#import <WidgetKit/WidgetKit.h>
[[WidgetCenter sharedCenter] reloadAllTimelines];
```

7. 运行到真机，长按桌面 → 添加小组件 → 搜 "OVO 消息"。

## 数据从哪来

| 字段 | 现在能取到的地方 |
|---|---|
| 未读数 | 客户端本地 `LGChatStore` 的会话未读合计 |
| 最新消息 | 会话列表第一条 |
| 最近帖子 | `/forum_list` 返回的本帖列表（按时间） |
| 最热帖子 | 同一份数据里按 `likes` 数量排序取第一条 |

## 如果不想上 Xcode

那就只能做 App 内的"动态概览"页（打开 App 才能看），做不到桌面常驻。要哪个方向，说一声。
