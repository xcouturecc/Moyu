import SwiftUI

struct Today: View {
  @Environment(Study.self) var m
  @Environment(\.dynamicTypeSize) var typeSize
  @Binding var tab: Int

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        hero
        let layout =
          typeSize.isAccessibilitySize
          ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
          tile("摸鱼一分钟", "随手练 3 词", "bolt.fill", jade) { m.begin("short", ids: m.sprint) }
          tile("选择题", "看释义选单词", "square.grid.2x2.fill", .orange) {
            m.begin("quiz", ids: m.randomGroup(), quiz: true)
          }
        }
        progress
        if m.shelf.unfinished.count > 1 {
          Menu("切换未完成的练习") {
            ForEach(m.shelf.unfinished, id: \.self) { key in
              Button(modes[key] ?? "练习") { m.resume(key) }
            }
          }.frame(minHeight: 44)
        }
      }.padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 30)
    }
    .background(Color(uiColor: .systemGroupedBackground))
    .navigationTitle("今天")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button {
          tab = 1
        } label: {
          HStack(spacing: 7) {
            Image(systemName: "book.closed")
            Text(books[m.book]).font(.subheadline.weight(.medium)).lineLimit(1)
            Image(systemName: "chevron.down").font(.caption2.bold())
          }.foregroundStyle(.primary)
        }.accessibilityHint("前往词库更换词书")
      }
    }
  }
  var hero: some View {
    let key = m.shelf.unfinished.first
    let due = m.due
    let ready = m.readyCount(due: due)
    return VStack(alignment: .leading, spacing: 9) {
      Label("到期 \(due) 词", systemImage: "clock").font(.subheadline.weight(.medium))
      Text(key != nil ? "接着上次学" : ready > 0 ? "练习 \(ready) 个词" : m.goal == 0 ? "新词已暂停" : "今日计划完成")
        .font(.title.bold())
      if let key, let round = m.shelf.rounds[key] {
        Text((modes[key] ?? "练习") + " · 剩余 \(round.ids.count-round.index) 词").font(.subheadline)
      } else {
        Text(ready > 0 ? "先复习，再学新词" : "也可以自由练习").font(.subheadline)
      }
      Spacer(minLength: 56)
      Button {
        m.go()
      } label: {
        HStack(spacing: 10) {
          Text(key != nil ? "继续学习" : ready > 0 ? "开始学习" : "自由练习")
          Image(systemName: "arrow.right")
        }.font(.headline).foregroundStyle(.white).padding(.horizontal, 10).frame(minHeight: 38)
      }.glassAction()
    }.foregroundStyle(Color(red: 0.035, green: 0.22, blue: 0.2))
      .padding(21).frame(maxWidth: .infinity, minHeight: 242, alignment: .leading)
      .background {
        GeometryReader { g in
          ZStack {
            Image("sea").resizable()
            Image("fish").resizable()
          }.frame(width: g.size.width * 1.58, height: g.size.height)
            .offset(x: -g.size.width * 0.28).accessibilityHidden(true)
        }
      }.clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
  }
  var progress: some View {
    let count = m.day.seen.count
    let fresh = m.day.fresh
    return VStack(spacing: 16) {
      HStack {
        Text("今日进度").font(.title3.bold())
        Spacer()
        Button {
          tab = 2
        } label: {
          HStack(spacing: 6) {
            Text("查看足迹")
            Image(systemName: "chevron.right").font(.caption.bold())
          }
          .font(.subheadline).frame(minHeight: 44)
        }
      }
      HStack(spacing: 24) {
        ZStack {
          Circle().stroke(count == 0 ? Color.secondary.opacity(0.13) : .orange, lineWidth: 8)
          Circle().trim(from: 0, to: min(1, CGFloat(fresh) / CGFloat(max(count, 1)))).stroke(
            jade, style: StrokeStyle(lineWidth: 8, lineCap: .round)
          ).rotationEffect(.degrees(-90))
          VStack(spacing: 1) {
            Text("\(count)").font(.title.bold()).monospacedDigit().minimumScaleFactor(0.6)
            Text("已学词数").font(.caption)
          }.dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }.frame(width: 84, height: 84)
        VStack(spacing: 12) {
          LabeledContent("新词", value: m.goal == 0 ? "已暂停" : "\(fresh) / \(m.goal) 词")
          if m.goal > 0 { ProgressView(value: min(1, Double(fresh) / Double(m.goal))) }
          LabeledContent("复习", value: "\(max(0,count-fresh)) 词")
        }.font(.subheadline.monospacedDigit())
      }.padding(.bottom, 8)
    }.padding(.horizontal, 20).padding(.vertical, 12)
      .background(
        Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 26))
  }
  func tile(
    _ title: String, _ hint: String, _ icon: String, _ color: Color, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: 7) {
        HStack {
          Image(systemName: icon).font(.title3).foregroundStyle(color).frame(width: 40, height: 40)
            .background(color.opacity(0.13), in: Circle())
          Spacer()
          Image(systemName: "arrow.up.right").font(.subheadline).foregroundStyle(.tertiary)
        }.padding(.bottom, 5)
        Text(title).font(.headline)
        Text(hint).font(.subheadline).foregroundStyle(.secondary)
      }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(
          Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
    }.buttonStyle(.plain)
  }
}
