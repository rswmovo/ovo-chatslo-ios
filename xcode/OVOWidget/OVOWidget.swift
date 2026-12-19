// OVO 聊天 · iOS 桌面小组件
// 目标：iOS 14+ / WidgetKit + SwiftUI
// 数据来源：主 App 写入 App Group 的 UserDefaults，key = "ovo.widget.snapshot"
//
// 必须在 Xcode 里作为独立的 Widget Extension target 编译，
// 并与主 App 使用同一个 App Group（entitlements 里两边都要勾）。

import WidgetKit
import SwiftUI

private let appGroup = "group.com.ovo.chatslo"
private let snapshotKey = "ovo.widget.snapshot"

struct OVOSnapshot {
    var unread: Int = 0
    var latestChatName: String = ""
    var latestChatPreview: String = ""
    var posts: [OVOPost] = []
    var hotPost: OVOPost?
}

struct OVOPost {
    var title: String = ""
    var likes: Int = 0
}

private func loadSnapshot() -> OVOSnapshot {
    var snap = OVOSnapshot()
    guard let defaults = UserDefaults(suiteName: appGroup),
          let raw = defaults.string(forKey: snapshotKey),
          let data = raw.data(using: .utf8),
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        return snap
    }
    snap.unread = json["unread"] as? Int ?? 0
    snap.latestChatName = json["latestChatName"] as? String ?? ""
    snap.latestChatPreview = json["latestChatPreview"] as? String ?? ""

    if let list = json["posts"] as? [[String: Any]] {
        snap.posts = list.prefix(3).map {
            OVOPost(title: $0["title"] as? String ?? "", likes: $0["likes"] as? Int ?? 0)
        }
    }
    if let hot = json["hot"] as? [String: Any] {
        snap.hotPost = OVOPost(title: hot["title"] as? String ?? "", likes: hot["likes"] as? Int ?? 0)
    }
    return snap
}

struct OVOEntry: TimelineEntry {
    let date: Date
    let snapshot: OVOSnapshot
}

struct OVOProvider: TimelineProvider {
    func placeholder(in context: Context) -> OVOEntry {
        OVOEntry(date: Date(), snapshot: OVOSnapshot(
            unread: 3,
            latestChatName: "小明",
            latestChatPreview: "晚上打球吗",
            posts: [OVOPost(title: "今天的晚霞", likes: 12)],
            hotPost: OVOPost(title: "周末去哪儿", likes: 88)
        ))
    }

    func getSnapshot(in context: Context, completion: @escaping (OVOEntry) -> Void) {
        completion(OVOEntry(date: Date(), snapshot: loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<OVOEntry>) -> Void) {
        let entry = OVOEntry(date: Date(), snapshot: loadSnapshot())
        // 15 分钟刷新一次；主 App 有变化时可以主动 reloadAllTimelines
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct OVOWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: OVOProvider.Entry

    private var accent: Color { Color(red: 0.10, green: 0.72, blue: 0.45) }

    var body: some View {
        switch family {
        case .systemSmall:
            smallBody
        default:
            mediumBody
        }
    }

    private var smallBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .foregroundColor(accent)
                Text("OVO")
                    .font(.system(size: 13, weight: .semibold))
            }
            Text(entry.snapshot.unread > 0 ? "\(entry.snapshot.unread)" : "0")
                .font(.system(size: 34, weight: .bold, design: .rounded))
            Text("条未读消息")
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            if !entry.snapshot.latestChatName.isEmpty {
                Text(entry.snapshot.latestChatName)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                Text(entry.snapshot.latestChatPreview)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
    }

    private var mediumBody: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .foregroundColor(accent)
                        .font(.system(size: 12))
                    Text("消息")
                        .font(.system(size: 12, weight: .semibold))
                }
                Text("\(entry.snapshot.unread)")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text(entry.snapshot.latestChatName.isEmpty ? "没有新消息" : entry.snapshot.latestChatName)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                if !entry.snapshot.latestChatPreview.isEmpty {
                    Text(entry.snapshot.latestChatPreview)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .frame(width: 96, alignment: .leading)

            Divider()

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Image(systemName: "doc.text.fill")
                        .foregroundColor(accent)
                        .font(.system(size: 11))
                    Text("最近帖子")
                        .font(.system(size: 12, weight: .semibold))
                }
                if entry.snapshot.posts.isEmpty {
                    Text("暂无")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                } else {
                    ForEach(Array(entry.snapshot.posts.enumerated()), id: \.offset) { _, post in
                        HStack(spacing: 4) {
                            Text(post.title)
                                .font(.system(size: 11))
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            Image(systemName: "hand.thumbsup.fill")
                                .font(.system(size: 9))
                                .foregroundColor(.secondary)
                            Text("\(post.likes)")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                }

                if let hot = entry.snapshot.hotPost, !hot.title.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.orange)
                        Text(hot.title)
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text("\(hot.likes)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.orange)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(12)
    }
}

@main
struct OVOWidget: Widget {
    let kind: String = "OVOWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: OVOProvider()) { entry in
            OVOWidgetView(entry: entry)
        }
        .configurationDisplayName("OVO 消息")
        .description("未读消息、最近帖子、最热帖子")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
