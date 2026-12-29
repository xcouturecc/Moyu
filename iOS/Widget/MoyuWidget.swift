import SwiftUI
import WidgetKit

// Launcher only. Never copy words into the extension, even on the lock screen.
struct Entry: TimelineEntry { let date: Date }
struct Launcher: TimelineProvider {
  func placeholder(in context: Context) -> Entry { Entry(date: Date()) }
  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(placeholder(in: context))
  }
  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    completion(Timeline(entries: [placeholder(in: context)], policy: .never))
  }
}
struct LaunchCard: View {
  @Environment(\.widgetFamily) private var family
  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: 6) {
        HStack {
          Image(systemName: "fish.fill").foregroundStyle(.orange)
          Text("Moyu").font(.system(.headline, design: .serif))
        }
        Spacer()
        Text("摸鱼一分钟").font(.headline)
        Label("快速练习", systemImage: "bolt.fill").font(.caption)
      }
      Spacer()
      if family == .systemMedium {
        VStack(alignment: .leading, spacing: 14) {
          Link(destination: URL(string: "moyu://daily")!) {
            Label("继续学习", systemImage: "book.fill")
          }
          Link(destination: URL(string: "moyu://spell")!) { Label("拼写练习", systemImage: "keyboard") }
          Link(destination: URL(string: "moyu://quiz")!) {
            Label("选择题", systemImage: "square.grid.2x2")
          }
        }.font(.subheadline.bold()).padding(.trailing, 6)
      }
    }.foregroundStyle(.white)
      .widgetURL(URL(string: "moyu://short"))
      .containerBackground(for: .widget) {
        LinearGradient(
          colors: [
            Color(red: 0.04, green: 0.47, blue: 0.42), Color(red: 0.02, green: 0.22, blue: 0.25),
          ],
          startPoint: .topLeading, endPoint: .bottomTrailing)
      }
  }
}
@main struct MoyuWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "MoyuPractice", provider: Launcher()) { _ in LaunchCard() }
      .configurationDisplayName("摸鱼背单词")
      .description("一键进入练习，不显示词条或学习记录。")
      .supportedFamilies([.systemSmall, .systemMedium])
  }
}
