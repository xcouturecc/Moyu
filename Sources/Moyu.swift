import AVFoundation
import AppKit
import Combine
import SwiftUI

let teal = Color(red: 0.03, green: 0.42, blue: 0.37)
let mint = Color(red: 0.23, green: 0.71, blue: 0.61)
let orange = Color(red: 0.96, green: 0.63, blue: 0.29)
let pages = ["今天", "词库", "错词本", "收藏夹", "足迹", "设置"]
let icons = ["sun.max", "book", "xmark.square", "star", "chart.bar", "slider.horizontal.3"]
final class Delegate: NSObject, NSApplicationDelegate {
  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.regular)
    NSApp.activate(ignoringOtherApps: true)
  }

}
@main struct Moyu: App {
  @NSApplicationDelegateAdaptor(Delegate.self) var delegate
  @Environment(\.openWindow) private var openWindow
  var body: some Scene {
    Window("Moyu", id: "moyu") {
      Main().tint(teal)
    }.windowStyle(.hiddenTitleBar).windowResizability(.contentSize)
    MenuBarExtra("Moyu", systemImage: "fish.fill") {
      Button("打开 Moyu") {
        openWindow(id: "moyu")
        NSApp.activate(ignoringOtherApps: true)
      }
      Button("隐藏") { NSApp.hide(nil) }
      Divider()
      Button("退出 Moyu") { NSApp.terminate(nil) }
    }
  }
}
struct ActionStyle: ButtonStyle {
  var filled = true
  func makeBody(configuration c: Configuration) -> some View {
    c.label.font(.system(size: 15, weight: .semibold)).padding(.horizontal, 20)
      .frame(minHeight: 45).foregroundStyle(filled ? Color.white : Color.primary)
      .background(filled ? teal : mint.opacity(0.16), in: RoundedRectangle(cornerRadius: 13))
      .opacity(c.isPressed ? 0.7 : 1).scaleEffect(c.isPressed ? 0.98 : 1)
  }
}
struct Art: View {
  @Environment(\.accessibilityReduceMotion) var reduce
  @State private var up = false
  func asset(_ name: String) -> some View {
    Image(nsImage: NSImage(contentsOf: Bundle.main.url(forResource: name, withExtension: "svg")!)!)
      .resizable().accessibilityHidden(true)
  }
  var body: some View {
    ZStack {
      asset("sea")
      asset("fish").offset(y: up && !reduce ? -7 : 0)
    }.onAppear {
      if !reduce { withAnimation(.easeInOut(duration: 2).repeatForever()) { up = true } }
    }
  }
}
struct Main: View {
  @State private var page = 0
  @State var profile = Store.load()
  @State private var now = Date()
  @State private var filter = ""
  var books: [String] { builtIn.map { $0.name } + profile.custom.map { $0.name } }
  var book: Int { profile.book }
  var words: [Word] {
    book < builtIn.count ? builtIn[book].words : profile.custom[book - builtIn.count].words
  }
  var goal: Int { profile.goal }
  var style: Int { profile.style }
  var today: Date { Calendar.current.startOfDay(for: now) }
  var stats: Day { profile.days[today] ?? Day() }
  var planned: [Int] {
    shelf.queue(count: words.count, limit: 5, newLimit: goal - stats.fresh, now: now)
  }
  var weekly: [Int] {
    (0...6).map {
      profile.days[Calendar.current.date(byAdding: .day, value: $0 - 6, to: today)!]?.seen.count
        ?? 0
    }
  }
  @State var mini = false
  @State private var speech = AVSpeechSynthesizer()
  @Environment(\.accessibilityReduceMotion) var reduce
  var shelf: Shelf { profile.shelves[book] }
  var round: Round { shelf.rounds[shelf.active] ?? Round(ids: [0]) }
  var current: Int { round.ids[min(round.index, round.ids.count - 1)] }
  var remaining: Int { round.ids.count - round.index }
  var resume: Bool { shelf.rounds[shelf.active] != nil && remaining > 0 }
  var total: Int { stats.seen.count }
  func update(_ r: Round) { profile.shelves[book].rounds[shelf.active] = r }
  func navigate(_ p: Int) {
    speech.stopSpeaking(at: .immediate)
    now = Date()
    filter = ""
    page = p
    if p != 6 { mini = false }
  }
  func start(_ key: String, _ ids: [Int], _ quiz: Bool = false) {
    guard !ids.isEmpty else { return }
    profile.shelves[book].activate(key, ids: ids, quiz: quiz)
    navigate(6)
  }
  func go() {
    if resume {
      navigate(6)
    } else {
      start("daily", planned.isEmpty ? Array(words.indices.shuffled().prefix(5)) : planned)
    }
  }
  func next() {
    speech.stopSpeaking(at: .immediate)
    guard remaining > 0, !round.quiz || round.pick != nil else { return }
    var r = round
    r.index += 1
    r.pick = nil
    r.revealed = false
    update(r)
    if remaining == 0 { navigate(7) }
  }
  func rate(_ ok: Bool, _ pick: Int? = nil) {
    guard page == 6, remaining > 0, round.pick == nil, round.quiz ? pick != nil : round.revealed
    else { return }
    now = Date()
    profile.record(current, ok: ok, now: now)
    var r = round
    if !ok { r.missed.append(current) }
    r.pick = pick
    update(r)
    if pick == nil { next() }
  }
  func reveal() {
    var r = round
    r.revealed = true
    withAnimation(reduce ? nil : .easeOut(duration: 0.27)) { update(r) }
  }
  var body: some View {
    HStack(spacing: 0) {
      if !mini {
        sidebar
        Divider()
      }
      VStack(spacing: 0) {
        HStack {
          if page == 6 {
            Button("暂停") { navigate(0) }.keyboardShortcut(.cancelAction)
            Spacer()
            Text(round.quiz ? "选择题测试" : "闪卡练习").fontWeight(.medium)
          } else {
            Text(page == 7 ? "本轮完成" : "学习   /   " + pages[page]).foregroundStyle(.secondary)
          }
          Spacer()
          Button {
            if page != 6 { go() }
            mini.toggle()
          } label: {
            Label(mini ? "展开" : "迷你窗", systemImage: "macwindow.on.rectangle")
          }.keyboardShortcut("m", modifiers: [.command, .shift])
        }.buttonStyle(.plain).padding(.horizontal, mini ? 18 : 26).padding(.top, mini ? 26 : 18)
          .padding(.bottom, 12)
        Group {
          switch page {
          case 0: home
          case 6: practice
          case 7: done
          default: details
          }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(.horizontal, mini ? 20 : 48)
          .padding(.bottom, mini ? 18 : 32)
      }.background(Color(nsColor: .windowBackgroundColor).opacity(0.65))
    }.frame(width: mini ? 420 : 1040, height: mini ? (round.quiz ? 460 : 380) : 700)
      .onChange(of: profile) { _, p in
        do { try Store.save(p) } catch { NSAlert(error: error).runModal() }
      }
      .onChange(of: mini) { _, _ in windowStyle() }
      .onReceive(NotificationCenter.default.publisher(for: NSApplication.didHideNotification)) {
        _ in speech.stopSpeaking(at: .immediate)
      }
      .onReceive(
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
      ) { _ in now = Date() }
      .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { now = $0 }
      .preferredColorScheme(style == 0 ? nil : style == 1 ? .light : .dark)
  }
  var sidebar: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack {
        Image(systemName: "fish.fill").foregroundStyle(mint)
        Text("Moyu").font(.system(size: 27, weight: .bold, design: .serif))
      }.font(.title).padding(.leading, 12).padding(.bottom, 30)
      ForEach(0..<6, id: \.self) { i in
        if i == 2 {
          Text("个人学习").font(.caption).foregroundStyle(.secondary).padding(.leading, 14).padding(
            .top, 20)
        }
        if i == 5 { Spacer() }
        Button {
          navigate(i)
        } label: {
          HStack(spacing: 14) {
            Image(systemName: icons[i]).frame(width: 20)
            Text(pages[i])
            Spacer()
          }
          .padding(13).background(page == i ? teal : .clear, in: RoundedRectangle(cornerRadius: 12))
          .foregroundStyle(page == i ? Color.white : .primary).contentShape(Rectangle())
        }.buttonStyle(.plain)
      }
    }.font(.system(size: 15)).padding(15).padding(.top, 33).frame(width: 202).background(
      .regularMaterial)
  }
  func tile(
    _ label: String, _ hint: String, _ icon: String, _ color: Color, _ action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: 16) {
        Image(systemName: icon).font(.title2).foregroundStyle(color).frame(width: 46, height: 46)
          .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
        VStack(alignment: .leading, spacing: 5) {
          Text(label).font(.headline)
          Text(hint).foregroundStyle(.secondary)
        }
        Spacer()
        Image(systemName: "chevron.right").foregroundStyle(.secondary)
      }.padding(20).background(.background, in: RoundedRectangle(cornerRadius: 18)).overlay(
        RoundedRectangle(cornerRadius: 18).stroke(.quaternary))
    }.buttonStyle(.plain)
  }
  var home: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack {
        Text("今天").font(.largeTitle.bold())
        Spacer()
        Button(books[book] + "  ›") { navigate(1) }.buttonStyle(.plain)
      }
      ZStack(alignment: .leading) {
        Art()
        VStack(alignment: .leading, spacing: 10) {
          Text("今日已学   \(total) 词")
          Text(resume ? "接着上次学" : (planned.isEmpty ? "自由练习" : "学习 \(planned.count) 个词")).font(
            .system(size: 34, weight: .bold))
          Text(resume ? "本轮还剩 \(remaining) 词" : (planned.isEmpty ? "暂无计划任务" : "优先复习到期词"))
          Button(action: go) {
            Label(resume ? "继续学习" : "开始学习", systemImage: "arrow.right").frame(width: 120)
          }.buttonStyle(ActionStyle()).padding(.top, 13)
        }.foregroundStyle(Color(red: 0.06, green: 0.24, blue: 0.22)).padding(.leading, 36)
      }.frame(height: 250).clipShape(RoundedRectangle(cornerRadius: 24))
      HStack(spacing: 16) {
        tile("摸鱼一分钟", "快速回忆 3 个词", "bolt", mint) {
          start("short", Array(words.indices.shuffled().prefix(3)))
        }
        tile("选择题测试", "看释义，选单词", "list.clipboard", orange) {
          start("quiz", Array(words.indices.shuffled().prefix(5)), true)
        }
      }
      HStack {
        Text("今日进度").font(.headline)
        Spacer()
        Button("查看足迹  ›") { navigate(4) }.buttonStyle(.plain)
      }
      HStack(spacing: 35) {
        ZStack {
          Circle().stroke(orange, lineWidth: 8)
          Circle().trim(from: 0, to: CGFloat(stats.fresh) / CGFloat(max(1, total))).stroke(
            mint, lineWidth: 8
          ).rotationEffect(.degrees(-90))
          VStack {
            Text("\(total)").font(.title.bold())
            Text("已学词数").font(.caption)
          }
        }.frame(width: 88, height: 88).padding(5)
        VStack(spacing: 12) {
          HStack {
            Text("●").foregroundStyle(mint)
            Text("新词")
            Spacer()
            Text(goal == 0 ? "计划暂停" : "\(stats.fresh) / \(goal) 词")
          }
          ProgressView(value: min(1, Double(stats.fresh) / Double(max(1, goal)))).tint(mint)
          HStack {
            Text("●").foregroundStyle(orange)
            Text("复习")
            Spacer()
            Text("已练 \(total-stats.fresh) 词")
          }
        }
      }
    }
  }
  var practice: some View {
    let w = words[current]
    return VStack(spacing: mini ? 8 : 16) {
      HStack {
        Text("\(books[book])   ·   \(round.index+1) / \(round.ids.count)").foregroundStyle(
          .secondary)
        Spacer()
        Button {
          if shelf.saved.contains(current) {
            profile.shelves[book].saved.remove(current)
          } else {
            profile.shelves[book].saved.insert(current)
          }
        } label: {
          Label(
            shelf.saved.contains(current) ? "已收藏" : "收藏",
            systemImage: shelf.saved.contains(current) ? "star.fill" : "star")
        }
        .buttonStyle(.plain)
      }
      ProgressView(value: Double(round.index + 1) / Double(round.ids.count)).tint(mint)
      Spacer(minLength: 2)
      if round.quiz {
        ScrollView { Text(w.zh).font(.title2.bold()) }.frame(height: mini ? 65 : 105)
        ForEach(0..<4, id: \.self) { i in
          let id = round.choices(count: words.count)[i]
          Button {
            rate(id == current, id)
          } label: {
            HStack {
              Text("\(i+1)    " + words[id].en)
              Spacer()
              if round.pick != nil {
                if id == current {
                  Text("✓ 正确").foregroundStyle(mint)
                } else if id == round.pick {
                  Text("× 错选").foregroundStyle(.red)
                }
              }
            }.padding(10).background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
          }.buttonStyle(.plain).keyboardShortcut(
            KeyEquivalent(Character(String(i + 1))), modifiers: [])
        }
        if round.pick != nil {
          Button("继续") { next() }.buttonStyle(ActionStyle()).keyboardShortcut(.defaultAction)
        }
      } else {
        Text(w.en).lineLimit(1).minimumScaleFactor(0.32).font(
          .system(size: mini ? 35 : 72, weight: .medium, design: .serif))
        HStack {
          if !w.phon.isEmpty { Text("/" + w.phon + "/").lineLimit(1).foregroundStyle(.secondary) }
          Button {
            speech.stopSpeaking(at: .immediate)
            let u = AVSpeechUtterance(string: w.en)
            u.voice = AVSpeechSynthesisVoice(
              language: books[book].contains("日") ? "ja-JP" : "en-US")
            speech.speak(u)
          } label: {
            Image(systemName: "speaker.wave.2")
          }.buttonStyle(.plain).help("朗读单词")
        }
        if round.revealed {
          ScrollView {
            VStack(spacing: mini ? 4 : 14) {
              Text(w.zh).font(mini ? .headline : .title2.bold())
              Text(w.sample).font(.system(size: mini ? 15 : 22, design: .serif))
              Text(w.translation).foregroundStyle(.secondary)
            }
          }.frame(maxHeight: mini ? 110 : 180).transition(
            .opacity.combined(with: .offset(y: reduce ? 0 : 10)))
        }
        Spacer(minLength: 2)
        if round.revealed {
          HStack {
            Button {
              rate(false)
            } label: {
              Text("1   忘了").frame(maxWidth: .infinity)
            }.buttonStyle(ActionStyle(filled: false)).keyboardShortcut("1", modifiers: [])
            Button {
              rate(true)
            } label: {
              Text("2   记住了").frame(maxWidth: .infinity)
            }.buttonStyle(ActionStyle()).keyboardShortcut("2", modifiers: [])
          }
        } else {
          Button(action: reveal) { Text("显示释义    Space").frame(maxWidth: .infinity) }.buttonStyle(
            ActionStyle()
          ).keyboardShortcut(.space, modifiers: [])
        }
      }
    }
  }
  var done: some View {
    VStack(spacing: 24) {
      Image(systemName: "fish.fill").font(.system(size: 54)).foregroundStyle(mint)
      Text("本轮完成").font(.largeTitle.bold())
      Text("答对 \(round.ids.count-round.missed.count) 词，待复习 \(round.missed.count) 词")
      ScrollView {
        ForEach(round.missed, id: \.self) { i in Text(words[i].en + "   " + words[i].zh) }
      }.frame(maxHeight: 200)
      HStack {
        Button("回到今天") { navigate(0) }.buttonStyle(ActionStyle(filled: false))
        if !round.missed.isEmpty {
          Button("再练错词") { start("retry", round.missed) }.buttonStyle(ActionStyle())
        }
      }
    }
  }
  var details: some View {
    VStack(alignment: .leading, spacing: 20) {
      Text(pages[page]).font(.largeTitle.bold())
      switch page {
      case 1:
        Button("导入 TSV 词书") { chooseFile(restore: false) }
        ScrollView {
          LazyVStack(spacing: 12) {
            ForEach(books.indices, id: \.self) { i in
              tile(books[i], i == book ? "当前词书 · \(words.count) 词" : "切换到此词书", "book.closed", mint)
              {
                profile.book = i
                navigate(0)
              }
            }
          }
        }
      case 2, 3:
        TextField("搜索单词或释义", text: $filter)
        let ids = (page == 2 ? shelf.wrong : shelf.saved).sorted().filter {
          filter.isEmpty || words[$0].en.localizedCaseInsensitiveContains(filter)
            || words[$0].zh.contains(filter)
        }
        if ids.isEmpty { Text("这里暂时没有单词") }
        ScrollView {
          LazyVStack {
            ForEach(ids, id: \.self) { i in
              HStack {
                Text(words[i].en).font(.title2)
                Text(words[i].zh).foregroundStyle(.secondary)
                Spacer()
                Button("移出") {
                  if page == 2 {
                    profile.shelves[book].wrong.remove(i)
                  } else {
                    profile.shelves[book].saved.remove(i)
                  }
                }
              }
              Divider()
            }
          }
        }
        if !ids.isEmpty {
          Button("练习前 10 词") { start("list" + String(page), Array(ids.prefix(10))) }.buttonStyle(
            ActionStyle())
        }
      case 4:
        Text("近七天   ·   今日已学 \(total) 词").font(.title2)
        HStack(alignment: .bottom, spacing: 18) {
          ForEach(0..<7, id: \.self) { i in
            let n = weekly[i]
            VStack {
              Text("\(n)")
              RoundedRectangle(cornerRadius: 8).fill(i == 6 ? teal : mint.opacity(0.55)).frame(
                height: 180 * CGFloat(n) / CGFloat(max(1, weekly.max() ?? 1)))
              Text(i == 6 ? "今天" : "\(6-i) 天前")
            }
          }
        }.frame(height: 275, alignment: .bottom)
        Text("今日已答 \(stats.attempts) 题，答对 \(stats.correct) 题。")
      default:
        Picker("外观", selection: $profile.style) {
          Text("跟随系统").tag(0)
          Text("浅色").tag(1)
          Text("深色").tag(2)
        }.pickerStyle(.segmented)
        Stepper("每日新词   \(goal)", value: $profile.goal, in: 0...100, step: 5)
        Divider()
        Text("空格显示释义　·　1 忘了　·　2 记住了　·　Esc 暂停")
        Text("⇧⌘M 切换迷你窗　·　⌘H 隐藏应用")
        Toggle("迷你窗置顶", isOn: $profile.pinned)
        Slider(value: $profile.opacity, in: 0.5...1) { Text("迷你窗不透明度") }
        HStack {
          Button("导出备份") { export() }
          Button("恢复备份") { chooseFile(restore: true) }
          Button("查看数据目录") { NSWorkspace.shared.activateFileViewerSelecting([Store.file]) }
        }
        Text("Moyu 1.0 · 学习记录保存在本机").foregroundStyle(.secondary)
      }
      Spacer()
    }.padding(.top, 22)
  }
}
