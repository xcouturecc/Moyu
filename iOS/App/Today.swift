import SwiftUI

struct Today: View {
  @Environment(Study.self) var m
  @Environment(\.accessibilityReduceMotion) var reduce
  @Binding var tab: Int
  @State private var up = false
  var body: some View {
    let pending = m.shelf.unfinished.first
    let count = m.day.seen.count
    let ready = m.planned.count
    let fresh = m.day.fresh

    ScrollView {
      VStack(spacing: 14) {
        HStack {
          Text("今天").font(.largeTitle.bold())
          Spacer()
          Button(books[m.book] + "  ›") { tab = 1 }
        }
        ZStack(alignment: .topLeading) {
          GeometryReader { g in
            ZStack {
              Image("sea").resizable()
              Image("fish").resizable().offset(y: up && !reduce ? -6 : 0)
            }
            .frame(width: g.size.width * 1.5, height: g.size.height)
            .offset(x: -g.size.width * 0.42).accessibilityHidden(true)
          }
          VStack(alignment: .leading, spacing: 8) {
            Text("本书到期  \(m.due) 词").font(.subheadline)
            Text(pending != nil ? "接着上次学" : ready > 0 ? "今日练习" : "今日计划完成").font(.title2.bold())
            if let key = pending, let r = m.shelf.rounds[key] {
              Text((modes[key] ?? "练习") + " · 还剩 \(r.ids.count-r.index) 词").font(.subheadline)
            } else {
              Text(ready > 0 ? "本组 \(ready) 词 · 到期优先" : "可继续自由练习").font(.subheadline)
            }
            Spacer(minLength: 48)
            Button {
              m.go()
            } label: {
              Label(
                pending != nil ? "继续学习" : ready > 0 ? "开始学习" : "自由练习", systemImage: "arrow.right"
              )
              .font(.headline).frame(maxWidth: .infinity, minHeight: 50)
              .foregroundStyle(ocean).background(.white, in: RoundedRectangle(cornerRadius: 16))
            }
          }.padding(19).foregroundStyle(Color(red: 0.06, green: 0.24, blue: 0.22))
        }.frame(minHeight: 232).clipShape(RoundedRectangle(cornerRadius: 26))
        if m.shelf.unfinished.count > 1 {
          Menu("选择未完成的练习") {
            ForEach(m.shelf.unfinished, id: \.self) { key in
              Button(modes[key] ?? "练习") { m.resume(key) }
            }
          }
        }
        HStack(spacing: 12) {
          tile("摸鱼一分钟", "最多练习 3 个词", "bolt", jade) { m.begin("short", ids: m.sprint) }
          tile("选择题测试", "看释义，选单词", "list.clipboard", .orange) {
            m.begin("quiz", ids: Array(m.words.indices.shuffled().prefix(m.batch)), quiz: true)
          }
        }
        HStack {
          Text("今日进度").font(.headline)
          Spacer()
          Button("查看足迹  ›") { tab = 2 }.font(.subheadline)
        }
        HStack(spacing: 25) {

          ZStack {
            Circle().stroke(count == 0 ? Color.secondary.opacity(0.2) : Color.orange, lineWidth: 7)
            Circle().trim(from: 0, to: CGFloat(fresh) / CGFloat(max(count, 1))).stroke(
              jade, lineWidth: 7
            ).rotationEffect(.degrees(-90))
            VStack {
              Text("\(count)").font(.title2.bold())
              Text("已学词数").font(.caption2)
            }
          }.frame(width: 78, height: 78)
          VStack(spacing: 10) {
            LabeledContent("新词", value: m.goal == 0 ? "已暂停" : "\(fresh) / \(m.goal) 词")
            if m.goal > 0 { ProgressView(value: min(1, Double(fresh) / Double(m.goal))) }
            LabeledContent("复习", value: "已练 \(count-fresh) 词")
          }.font(.subheadline)
        }.padding(5)
      }.padding(.horizontal, 20).padding(.vertical, 12)
    }
    .background(Color(uiColor: .systemGroupedBackground))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarLeading) {
        HStack(spacing: 6) {
          Image(systemName: "fish.fill")
          Text("Moyu")
        }.font(.title2.bold()).foregroundStyle(jade)
      }
      ToolbarItem(placement: .topBarTrailing) {
        Button("设置", systemImage: "slider.horizontal.3") { tab = 3 }
      }
    }
    .onAppear {
      if !reduce { withAnimation(.easeInOut(duration: 2).repeatForever()) { up = true } }
    }
  }
  func tile(
    _ title: String, _ hint: String, _ icon: String, _ color: Color, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: 8) {
        Image(systemName: icon).foregroundStyle(color).frame(width: 36, height: 36)
          .background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
        Text(title).font(.headline)
        Text(hint).font(.caption).foregroundStyle(.secondary)
      }.frame(maxWidth: .infinity, alignment: .leading).padding(15)
        .background(
          Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 19))
    }.buttonStyle(.plain)
  }
}
