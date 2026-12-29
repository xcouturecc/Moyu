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
    NSApp.servicesProvider = Desktop.shared
    Desktop.shared.begin()
    NSApp.setActivationPolicy(.regular)
    NSApp.activate(ignoringOtherApps: true)
  }

}
@main struct Moyu: App {
  @NSApplicationDelegateAdaptor(Delegate.self) var delegate
  @StateObject private var desktop = Desktop.shared
  var body: some Scene {
    Window("Moyu", id: "moyu") {
      Main(desktop: desktop, profile: $desktop.profile).tint(teal)
    }.windowStyle(.hiddenTitleBar).defaultSize(width: 1040, height: 700).windowResizability(
      .contentSize)
    MenuBarExtra("Moyu", systemImage: "fish.fill") {
      StudyMenu(desktop: desktop)
    }.menuBarExtraStyle(.window)
  }
}
struct TilePress: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) var reduce
  func makeBody(configuration c: Configuration) -> some View {
    c.label.scaleEffect(!reduce && c.isPressed ? 0.97 : 1)
      .opacity(c.isPressed ? 0.8 : 1)
      .animation(reduce ? nil : .spring(duration: 0.2, bounce: 0.18), value: c.isPressed)
  }
}
struct ActionStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) var reduce
  var filled = true
  func makeBody(configuration c: Configuration) -> some View {
    c.label.font(.system(size: 15, weight: .semibold)).padding(.horizontal, 20)
      .frame(minHeight: 45).foregroundStyle(filled ? Color.white : Color.primary)
      .background(filled ? teal : mint.opacity(0.16), in: RoundedRectangle(cornerRadius: 13))
      .opacity(c.isPressed ? 0.7 : 1).scaleEffect(!reduce && c.isPressed ? 0.98 : 1)
      .animation(reduce ? nil : .smooth(duration: 0.18), value: c.isPressed)
  }
}
struct Art: View {
  // One static Retina bitmap keeps the dashboard idle between user actions.
  private static let illustration: Image = {
    let size = NSSize(width: 1500, height: 560)
    let rendered = NSImage(size: size, flipped: false) { bounds in
      for name in ["sea", "fish"] {
        let url = Bundle.main.url(forResource: name, withExtension: "svg")!
        NSImage(contentsOf: url)?.draw(in: bounds)
      }
      return true
    }
    let cg = rendered.cgImage(forProposedRect: nil, context: nil, hints: nil)!
    return Image(decorative: cg, scale: 2)
  }()
  var body: some View {
    Self.illustration.resizable().accessibilityHidden(true)
  }
}
struct Main: View {
  @Environment(\.colorScheme) private var appearance
  @ObservedObject var desktop: Desktop
  @Environment(\.openWindow) private var openWindow
  @AppStorage("batch") var batch = 5
  @AppStorage("corner") var corner = 0
  @AppStorage("collapse") var collapse = true
  @State var typed = ""
  @FocusState var writing: Bool
  @State var detail: WordInfo?
  var spelling: Bool { shelf.active == "spell" || shelf.active == "listen" }
  @State var strip = false
  @State var hovering = false
  @State var offerFree = false
  @State var freeMini = false
  @State var hideTask: Task<Void, Never>?
  var compact: Bool { mini && strip && !hovering && !round.quiz }
  var sprint: [Int] { shelf.sprint(count: words.count, allowance: goal - stats.fresh, now: now) }
  var due: Int { shelf.dueCount(at: now) }
  var routine: [Int] {
    let ready = planned
    let reviews = due
    if reviews > 0 { return Array(ready.prefix(reviews)) }
    return ready
  }
  func groupSize(reviews: Int) -> Int {
    return min(
      batch,
      reviews > 0 ? reviews : min(max(0, goal - stats.fresh), words.count - shelf.memory.count))
  }
  func taskName(due: Int, readyCount: Int) -> String {
    if resume { return "接着上次学" }
    if due > 0 { return "复习 \(min(due,batch)) 个词" }
    if goal == 0 { return "新词计划已暂停" }
    return readyCount == 0 ? "今日计划完成" : "学习 \(readyCount) 个新词"
  }
  func title(_ key: String) -> String {
    [
      "daily": "日常学习", "short": "摸鱼一分钟", "quiz": "选择题", "list2": "错词本", "list3": "收藏夹",
      "listWrong": "错词本", "listSaved": "收藏夹", "listSearch": "查词练习", "review": "到期复习",
      "retry": "再练错词", "spell": "拼写练习", "listen": "听写练习",
    ][key] ?? "练习"
  }
  func position() {
    desktop.apply(
      mini: mini, compact: compact, corner: corner, pinned: profile.pinned,
      opacity: profile.opacity, quiz: round.quiz
    )
  }
  func enter(_ key: String) {
    profile.shelves[book].select(key)
    navigate(6)
  }
  func quick(_ small: Bool) {
    now = Date()
    let ids = sprint
    if ids.isEmpty {
      freeMini = small
      offerFree = true
      return
    }
    start("short", ids)
    mini = small
    strip = false
  }
  func finishGuide(_ choice: GuideChoice?) {
    desktop.welcome = false
    UserDefaults.standard.set(true, forKey: "guideSeen")
    guard let choice, books.indices.contains(choice.book) else { return }
    var updated = profile
    updated.book = choice.book
    updated.goal = choice.goal
    profile = updated
    batch = choice.batch
    navigate(0)
  }
  func handle(_ request: Desktop.Command?) {
    guard let request else { return }
    if desktop.welcome { finishGuide(nil) }
    desktop.command = nil
    switch request {
    case .today: navigate(0)
    case .quick: quick(true)
    case .small, .strip:
      if request == .strip
        && ((page == 6 && round.quiz)
          || (page != 6 && ["quiz", "spell", "listen"].contains(shelf.unfinished.first ?? "")))
      {
        quick(true)
        guard !offerFree else { return }
      } else if page != 6 {
        go()
      }
      mini = true
      strip = request == .strip && !round.quiz
      hovering = false
    }
  }
  func hover(_ inside: Bool) {
    hideTask?.cancel()
    guard strip && mini else { return }
    if inside {
      hovering = true
      if !round.revealed { reveal() }
    } else if collapse {
      hideTask = Task { @MainActor in
        try? await Task.sleep(for: .milliseconds(450))
        guard !Task.isCancelled else { return }
        hovering = false
        speech?.stopSpeaking(at: .immediate)
      }
    }
  }
  var stripView: some View {
    HStack(spacing: 12) {
      Image(systemName: "fish.fill").foregroundStyle(mint)
      Text(words[current].en).font(.system(size: 21, weight: .semibold, design: .serif)).lineLimit(
        1
      ).minimumScaleFactor(0.6)
      Spacer()
      Text("\(round.index+1)/\(round.ids.count)").foregroundStyle(.secondary)
      Button("展开") { strip = false }.keyboardShortcut("m", modifiers: [.command, .shift])
      Button {
        navigate(0)
      } label: {
        Image(systemName: "pause.fill")
      }.keyboardShortcut(.cancelAction)
    }.padding(.horizontal, 16).frame(maxWidth: .infinity, maxHeight: .infinity).buttonStyle(.plain)
  }

  @State private var page = 0
  @Binding var profile: Profile
  @State private var active = true
  @State private var now = Date()
  @State private var filter = ""
  @State private var browsing = false
  @State private var scope: WordScope = .all
  @Namespace private var selection
  var books: [String] { builtIn.names + profile.custom.map { $0.name } }
  var book: Int { profile.book }
  var words: [Word] {
    book < builtIn.count ? builtIn[book].words : profile.custom[book - builtIn.count].words
  }
  var goal: Int { profile.goal }
  var style: Int { profile.style }
  var today: Date { Calendar.current.startOfDay(for: now) }
  var stats: Day { profile.days[today] ?? Day() }
  var planned: [Int] {
    shelf.queue(count: words.count, limit: batch, newLimit: goal - stats.fresh, now: now)
  }
  var weekly: [Int] {
    (0...6).map {
      profile.days[Calendar.current.date(byAdding: .day, value: $0 - 6, to: today)!]?.seen.count
        ?? 0
    }
  }
  @State var mini = false
  @State private var speech: AVSpeechSynthesizer?
  @Environment(\.accessibilityReduceMotion) var reduce
  var shelf: Shelf { profile.shelves[book] }
  var round: Round { shelf.rounds[shelf.active] ?? Round(ids: [0]) }
  var current: Int { round.ids[min(round.index, round.ids.count - 1)] }
  var remaining: Int { round.ids.count - round.index }
  var resume: Bool { !shelf.unfinished.isEmpty }
  var total: Int { stats.seen.count }
  func update(_ r: Round) { profile.shelves[book].rounds[shelf.active] = r }
  func navigate(_ p: Int) {
    speech?.stopSpeaking(at: .immediate)
    now = Date()
    filter = ""
    browsing = false
    scope = .all
    typed = ""
    page = p
    if p != 6 {
      mini = false
      strip = false
      hovering = false
      hideTask?.cancel()
    }
  }
  func start(_ key: String, _ ids: [Int], _ quiz: Bool = false) {
    guard !ids.isEmpty else { return }
    profile.shelves[book].activate(key, ids: ids, quiz: quiz)
    navigate(6)
  }
  func go() {
    if let key = shelf.unfinished.first {
      enter(key)
    } else {
      let ids = routine
      start("daily", ids.isEmpty ? Array(words.indices.shuffled().prefix(batch)) : ids)
    }
  }
  func next() {
    speech?.stopSpeaking(at: .immediate)
    guard remaining > 0, !round.quiz || round.pick != nil else { return }
    var r = round
    r.index += 1
    typed = ""
    r.answer = nil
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
    if spelling { r.answer = typed }
    r.pick = pick
    update(r)
    if pick == nil { next() }
  }
  func reveal() {
    guard page == 6, remaining > 0, !round.quiz else { return }
    var r = round
    r.revealed = true
    withAnimation(reduce ? nil : .easeOut(duration: 0.27)) { update(r) }
  }
  var body: some View {
    content
      .opacity(desktop.privateMode ? 0 : 1)
      .disabled(desktop.privateMode)
      .overlay { if desktop.privateMode { Button("退出隐私模式") { desktop.unlock() } } }
      .background(
        WindowProbe { window in
          desktop.reopen = { openWindow(id: "moyu") }
          desktop.bind(window)
          handle(desktop.command)
        }
      )
      .sheet(isPresented: $desktop.welcome) {
        WelcomeGuide(
          names: books, choice: GuideChoice(book: book, goal: goal, batch: batch),
          finish: finishGuide
        )
        .interactiveDismissDisabled()
      }
      .sheet(item: $detail) { info in
        WordSheet(
          info: info, play: { pronounce(info.word) }, stop: { speech?.stopSpeaking(at: .immediate) }
        )
      }
      .onChange(of: desktop.privateMode) { _, v in
        if v {
          speech?.stopSpeaking(at: .immediate)
          detail = nil
          desktop.welcome = false
        }
      }
      .onChange(of: desktop.command) { _, v in handle(v) }
      .onReceive(NotificationCenter.default.publisher(for: NSWindow.didMoveNotification)) {
        desktop.moved($0)
      }
      .onReceive(
        NotificationCenter.default.publisher(
          for: NSApplication.didChangeScreenParametersNotification)
      ) { _ in position() }
      .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEndLiveResizeNotification)) {
        desktop.rememberResize($0)
      }
      .onReceive(
        NotificationCenter.default.publisher(for: NSWindow.willEnterFullScreenNotification)
      ) { if $0.object as? NSWindow === desktop.window { desktop.transition(true) } }
      .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEnterFullScreenNotification))
    { if $0.object as? NSWindow === desktop.window { desktop.transition(false) } }
      .onReceive(NotificationCenter.default.publisher(for: NSWindow.willExitFullScreenNotification))
    { if $0.object as? NSWindow === desktop.window { desktop.transition(true) } }
      .onReceive(NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification))
    {
      if $0.object as? NSWindow === desktop.window {
        desktop.transition(false)
        position()
      }
    }
      .onChange(of: compact) { _, _ in position() }
      .onChange(of: mini) { _, _ in position() }
      .onChange(of: round.quiz) { _, _ in if mini { position() } }
      .onHover(perform: hover)
      .alert("没有可安排的短练词", isPresented: $offerFree) {
        Button("取消", role: .cancel) {}
        Button("自由练习") {
          start("short", Array(words.indices.shuffled().prefix(3)))
          mini = freeMini
          strip = false
        }
      } message: {
        Text("自由练习会随机抽词，遇到的新词也会计入今天的学习记录。")
      }
  }
  var content: some View {
    HStack(spacing: 0) {
      if compact {
        stripView
      } else {
        if !mini {
          sidebar
          Divider()
        }
        VStack(spacing: 0) {
          HStack {
            if page == 6 {
              Button("暂停") { navigate(0) }.keyboardShortcut(.cancelAction)
              Spacer()
              Text(round.quiz ? title(shelf.active) : "闪卡练习").fontWeight(.medium)
            } else {
              Text(page == 7 ? "本轮完成" : "学习   /   " + pages[page]).foregroundStyle(.secondary)
            }
            Spacer()
            if !mini && page != 6 {
              Button {
                navigate(1)
                browsing = true
              } label: {
                Label("查词", systemImage: "magnifyingglass")
                  .foregroundStyle(appearance == .dark ? Color.white : Color.black)
              }
              .utilityAction().keyboardShortcut("f", modifiers: .command).help("在当前词书中查找单词 ⌘F")
              Divider().frame(height: 14).padding(.horizontal, 5)
            }
            if mini && !round.quiz {
              Button(strip ? "固定展开" : "极简") {
                strip.toggle()
                hovering = false
              }
            }
            Button {
              strip = false
              if page != 6 { go() }
              mini.toggle()
            } label: {
              Label(mini ? "展开" : "迷你窗", systemImage: "macwindow.on.rectangle")
            }.keyboardShortcut("m", modifiers: [.command, .shift])
          }.buttonStyle(.plain).padding(.horizontal, mini ? 18 : 26).padding(.top, mini ? 26 : 18)
            .padding(.bottom, 12)
          Group {
            switch page {
            case 0:
              GeometryReader { proxy in
                let width = max(1, min(1040, proxy.size.width - 8))
                ScrollView {
                  home(narrow: width < 670, short: proxy.size.height < 580).frame(width: width)
                    .padding(4).frame(
                      maxWidth: .infinity)
                }.frame(width: proxy.size.width)
              }
            case 4: ScrollView { details.padding(4) }
            case 6: practice
            case 7: done
            default: details
            }
          }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(.horizontal, mini ? 18 : 26)
            .padding(.bottom, mini ? 18 : page == 0 ? 16 : 32)
        }.background(Color(nsColor: .windowBackgroundColor).opacity(0.65))
      }
    }.frame(
      minWidth: mini ? Desktop.miniMinimum.width : Desktop.mainMinimum.width,
      idealWidth: mini ? Desktop.miniDefault.width : Desktop.mainDefault.width,
      maxWidth: .infinity,
      minHeight: compact
        ? 50 : mini ? (round.quiz ? 460 : Desktop.miniMinimum.height) : Desktop.mainMinimum.height,
      idealHeight: compact
        ? 50 : mini ? (round.quiz ? 460 : Desktop.miniDefault.height) : Desktop.mainDefault.height,
      maxHeight: compact ? 50 : .infinity
    )
    .onChange(of: profile) { _, p in
      do { try Store.save(p) } catch { NSAlert(error: error).runModal() }
    }

    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didHideNotification)) {
      _ in
      hovering = false
      speech?.stopSpeaking(at: .immediate)
    }
    .onReceive(
      NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
    ) { _ in
      active = true
      now = Date()
    }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification))
    {
      _ in active = false
    }
    .task(
      id: active && [0, 1, 4].contains(page) ? [page, book, stats.attempts, browsing ? 1 : 0] : []
    ) {
      guard active, [0, 1, 4].contains(page) else { return }
      while !Task.isCancelled {
        let wake =
          page == 1 && !browsing
          ? profile.shelves.map { $0.nextRefresh(after: now) }.min()
            ?? shelf.nextRefresh(after: now) : shelf.nextRefresh(after: now)
        do {
          try await Task.sleep(
            for: .seconds(max(0.1, wake.timeIntervalSinceNow)), tolerance: .seconds(1))
        } catch { return }
        now = Date()
      }
    }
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
          .padding(13).background {
            if page == i {
              RoundedRectangle(cornerRadius: 12).fill(teal).matchedGeometryEffect(
                id: "section", in: selection)
            }
          }
          .foregroundStyle(page == i ? Color.white : .primary).contentShape(Rectangle())
        }.buttonStyle(.plain)
      }
    }.animation(reduce ? nil : .smooth(duration: 0.22), value: page).font(.system(size: 15))
      .padding(15).padding(.top, 33).frame(width: 182).background(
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
    }.buttonStyle(TilePress())
  }
  func home(narrow: Bool, short: Bool) -> some View {
    let due = self.due
    let readyCount = groupSize(reviews: due)
    return VStack(alignment: .leading, spacing: short ? 10 : 18) {
      HStack {
        Text("今天").font(.largeTitle.bold())
        Spacer()
        if !shelf.unfinished.isEmpty {
          Menu("未完成 · \(shelf.unfinished.count)") {
            ForEach(shelf.unfinished, id: \.self) { key in
              if let r = shelf.rounds[key] {
                Button("\(title(key)) · 剩余 \(r.ids.count-r.index) 词") { enter(key) }
              }
            }
          }.fixedSize()
        }
        Button(books[book] + "  ›") { navigate(1) }.buttonStyle(.plain)
      }
      VStack(alignment: .leading, spacing: short ? 6 : 10) {
        Text("今日已学 \(total) 词   ·   本书到期 \(due) 词")
        Text(taskName(due: due, readyCount: readyCount)).font(
          .system(size: narrow || short ? 25 : 32, weight: .bold))
        if let key = shelf.unfinished.first, let r = shelf.rounds[key] {
          Text("\(title(key)) · 还剩 \(r.ids.count-r.index) 词")
        } else {
          Text(readyCount == 0 ? "可以自由练习" : "本组 \(readyCount) 词 · 到期优先")
        }
        Button(action: go) {
          Label(resume ? "继续学习" : readyCount == 0 ? "自由练习" : "开始学习", systemImage: "arrow.right")
            .frame(width: 120)
        }.buttonStyle(ActionStyle()).padding(.top, short ? 4 : 13)
      }.foregroundStyle(Color(red: 0.06, green: 0.24, blue: 0.22)).padding(
        .leading, narrow ? 22 : 36
      )
      .frame(maxWidth: .infinity, alignment: .leading).frame(
        height: short ? 180 : narrow ? 218 : 250
      )
      .background { Art() }.clipShape(RoundedRectangle(cornerRadius: 24))
      HStack(spacing: 10) {
        OrderedExercises { item in
          let key = item.id
          let tone = item.tone
          Button {
            if key == "short" {
              quick(false)
            } else {
              start(key, Array(words.indices.shuffled().prefix(batch)), true)
            }
          } label: {
            VStack(alignment: .leading, spacing: 6) {
              HStack {
                Image(systemName: item.symbol).font(.title3).foregroundStyle(tone)
                  .frame(width: 31, height: 31).background(tone.opacity(0.13), in: Circle())
                Spacer()
                Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(.secondary)
              }
              Text(item.title).font(.headline).lineLimit(1)
              if !short { Text(item.hint).font(.callout).foregroundStyle(.secondary) }
            }.padding(.horizontal, narrow ? 12 : 16).padding(.vertical, short ? 10 : 14)
              .frame(maxWidth: .infinity, alignment: .leading)
              .background(.background, in: RoundedRectangle(cornerRadius: 18))
              .overlay(RoundedRectangle(cornerRadius: 18).stroke(.quaternary))
              .contentShape(Rectangle())
          }.buttonStyle(TilePress()).help("拖动卡片调整顺序")
        }
      }
      HStack {
        Text("今日进度").font(.headline)
        Spacer()
        Button("查看足迹  ›") { navigate(4) }.buttonStyle(.plain)
      }
      HStack(spacing: 35) {
        ZStack {
          Circle().stroke(Color.secondary.opacity(0.15), lineWidth: 8)
          Circle().trim(
            from: 0, to: goal == 0 ? 0 : min(1, CGFloat(stats.fresh) / CGFloat(max(1, goal)))
          ).stroke(
            mint, lineWidth: 8
          ).rotationEffect(.degrees(-90))
          VStack {
            Text(goal == 0 ? "—" : "\(min(100,stats.fresh * 100 / max(1,goal)))%")
              .font(short ? .headline : .title2.bold()).monospacedDigit()
              .contentTransition(reduce ? .identity : .numericText())
            Text("新词目标").font(.caption)
          }
        }.frame(width: short ? 66 : 88, height: short ? 66 : 88).padding(5)
        VStack(spacing: 12) {
          HStack {
            Text("●").foregroundStyle(mint)
            Text("新词")
            Spacer()
            Text(goal == 0 ? "计划暂停" : "\(stats.fresh) / \(goal) 词")
          }
          Divider()
          HStack {
            Text("●").foregroundStyle(orange)
            Text("复习")
            Spacer()
            Text("已练 \(max(0,total-stats.fresh)) 词")
          }
        }
      }.animation(reduce ? nil : .smooth(duration: 0.3), value: stats.fresh)
      if !short {
        HStack {
          Label("连续学习 \(profile.streak(at: now)) 天", systemImage: "flame")
          Spacer()
          Text("今天已答 \(stats.attempts) 题 · 正确率 \(stats.accuracy)")
        }.foregroundStyle(.secondary).monospacedDigit()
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
        if round.quiz ? round.pick != nil : round.revealed {
          Button("详情") { showWord(current) }.buttonStyle(.plain)
        }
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
        .symbolEffect(
          .bounce, options: .nonRepeating, value: reduce ? false : shelf.saved.contains(current))
      }
      ProgressView(value: Double(round.index + 1) / Double(round.ids.count)).tint(mint)
        .animation(reduce ? nil : .smooth(duration: 0.25), value: round.index)
      Spacer(minLength: 2)
      if spelling {
        typingPractice.id(round.index)
      } else if round.quiz {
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
            pronounce(w)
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
      HStack {
        Text(pages[page]).font(.largeTitle.bold())
        Spacer()
        if page == 1 {
          Picker("浏览范围", selection: $browsing) {
            Text("全部词书").tag(false)
            Text("本书查词").tag(true)
          }.labelsHidden().pickerStyle(.segmented).frame(width: 200)
            .onChange(of: browsing) { _, _ in filter = "" }
        }
      }
      switch page {
      case 1 where browsing:
        BrowseWords(
          words: words, shelf: shelf, now: now, batch: batch,
          scope: $scope, saved: $profile.shelves[book].saved,
          show: showWord, practice: { start("listSearch", $0) })
      case 1:
        HStack {
          Button {
            chooseFile(restore: false)
          } label: {
            Label("导入词书…", systemImage: "square.and.arrow.down")
          }
          Text("CSV、TSV、TXT 或 JSON").foregroundStyle(.secondary)
          Spacer()
          TextField("搜索词书", text: $filter).textFieldStyle(.roundedBorder).frame(width: 190)
        }
        let indices = (Array(builtIn.count..<books.count) + Array(builtIn.indices)).filter {
          filter.isEmpty || books[$0].localizedCaseInsensitiveContains(filter)
        }
        if indices.isEmpty {
          ContentUnavailableView(
            "没有找到词书", systemImage: "magnifyingglass", description: Text("换个关键词，或清空搜索框查看全部词书。"))
        }
        ScrollView {
          LazyVStack(spacing: 12) {
            ForEach(indices, id: \.self) { i in
              let count =
                i < builtIn.count
                ? builtIn.counts[i] : profile.custom[i - builtIn.count].words.count
              let info = profile.shelves[i]
              HStack {
                tile(
                  books[i],
                  (i >= builtIn.count ? "自定义 · " : "")
                    + "已学 \(info.memory.count) / \(count) · 到期 \(info.dueCount(at:now))",
                  i == book ? "checkmark.circle.fill" : "book.closed", mint
                ) {
                  profile.book = i
                  navigate(0)
                }
                deckMenu(i)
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
                Button("详情") { showWord(i) }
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
        ReviewOutlook(shelf: shelf, now: now, accent: mint) {
          start("review", Array(shelf.reviews(at: Date()).prefix(batch)))
        }.padding(16).background(.background, in: RoundedRectangle(cornerRadius: 20))
        Heatmap(today: today, days: profile.days)
        Text("近七天   ·   今日已学 \(total) 词").font(.title2)
        HStack(alignment: .bottom, spacing: 18) {
          ForEach(0..<7, id: \.self) { i in
            let n = weekly[i]
            VStack {
              Text("\(n)")
              RoundedRectangle(cornerRadius: 8).fill(i == 6 ? teal : mint.opacity(0.55)).frame(
                height: 96 * CGFloat(n) / CGFloat(max(1, weekly.max() ?? 1)))
              Text(i == 6 ? "今天" : "\(6-i) 天前")
            }
          }
        }.frame(height: 150, alignment: .bottom)
        Text("今日已答 \(stats.attempts) 题，答对 \(stats.correct) 题　·　正确率 \(stats.accuracy)")
        if weekly.allSatisfy({ $0 == 0 }) { Text("近七天还没有学习记录").foregroundStyle(.secondary) }
      default:
        ScrollView {
          VStack(alignment: .leading, spacing: 16) {
            Picker("外观", selection: $profile.style) {
              Text("跟随系统").tag(0)
              Text("浅色").tag(1)
              Text("深色").tag(2)
            }.pickerStyle(.segmented)
            HStack {
              Button("重新查看入门引导") { desktop.welcome = true }
              Spacer()
              Text("Moyu 1.5.3").foregroundStyle(.secondary)
            }
            WorkSettings(desktop: desktop)
            Divider()
            planControls
            Stepper("每日新词   \(goal)", value: $profile.goal, in: 0...100, step: 5)
            Picker("每组词数", selection: $batch) {
              ForEach([3, 5, 10], id: \.self) { n in Text("\(n) 词").tag(n) }
            }.pickerStyle(.segmented)
            Divider()
            Picker(
              "全局唤醒 / 隐藏", selection: Binding(get: { desktop.key }, set: { desktop.changeKey($0) })
            ) {
              ForEach(Shortcut.keys.indices, id: \.self) { n in Text(Shortcut.keys[n]).tag(n) }
            }
            Toggle(
              "登录时打开 Moyu", isOn: Binding(get: { desktop.launch }, set: { desktop.setLogin($0) }))
            if !desktop.message.isEmpty { Text(desktop.message).foregroundStyle(.orange) }
            Text("空格显示释义　·　1 忘了　·　2 记住了　·　Esc 暂停")
            Text("⇧⌘M 切换迷你窗　·　⌘H 隐藏应用")
            Picker("迷你窗位置", selection: $corner) {
              ForEach(Desktop.corners.indices, id: \.self) { n in Text(Desktop.corners[n]).tag(n) }
            }
            Toggle("极简模式移出鼠标后自动收起", isOn: $collapse)
            Toggle("迷你窗置顶", isOn: $profile.pinned)
            Slider(value: $profile.opacity, in: 0.5...1) { Text("迷你窗不透明度") }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 116))], alignment: .leading) {
              Button("导出备份") { export() }
              Button("恢复备份") { chooseFile(restore: true) }
              Button("查看备份目录") { NSWorkspace.shared.open(Store.directory) }
              Button("查看数据目录") { NSWorkspace.shared.activateFileViewerSelecting([Store.file]) }
            }
            Text("学习记录保存在本机").foregroundStyle(.secondary)
          }.padding(4)
        }.onAppear { desktop.refreshLogin() }
      }
      Spacer()
    }.padding(.top, 22)
  }
}

struct WordInfo: Identifiable {
  let id: Int
  let word: Word
  let memory: Memory?
}
struct WordSheet: View {
  @State private var copied = false
  let info: WordInfo
  let play: () -> Void
  let stop: () -> Void
  @Environment(\.dismiss) var dismiss
  var body: some View {
    let w = info.word
    VStack(alignment: .leading, spacing: 18) {
      HStack {
        Text("单词详情").font(.headline)
        Spacer()
        Button("完成") { dismiss() }.keyboardShortcut(.cancelAction)
      }
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          HStack {
            Text(w.en).font(.system(size: 36, weight: .medium, design: .serif))
            Button {
              NSPasteboard.general.clearContents()
              NSPasteboard.general.setString(w.en, forType: .string)
              copied = true
            } label: {
              Image(systemName: copied ? "checkmark" : "doc.on.doc")
            }.help(copied ? "已复制" : "复制单词")
            Button(action: play) { Image(systemName: "speaker.wave.2") }.help("朗读单词")
          }
          if !w.phon.isEmpty { Text(w.phon).foregroundStyle(.secondary) }
          Text(w.zh).font(.title3.bold())
          Divider()
          if !w.sample.isEmpty { Text(w.sample).font(.title3) }
          if !w.translation.isEmpty { Text(w.translation).foregroundStyle(.secondary) }
        }.textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
      }
      if let m = info.memory {
        Text(m.explanation).foregroundStyle(.secondary)
        Label(
          "下次复习  " + m.due.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
      } else {
        Text("尚未安排复习").foregroundStyle(.secondary)
      }
    }.padding(24).frame(width: 400, height: 360).onDisappear(perform: stop)
  }
}

extension Main {
  func pronounce(_ word: Word) {
    speech?.stopSpeaking(at: .immediate)
    let u = AVSpeechUtterance(string: word.en)
    let japanese =
      (10...11).contains(book)
      || word.en.unicodeScalars.contains { (0x3040...0x30ff).contains($0.value) }
    u.voice = AVSpeechSynthesisVoice(language: japanese ? "ja-JP" : "en-US")
    if speech == nil { speech = AVSpeechSynthesizer() }
    speech?.speak(u)
  }
  func showWord(_ id: Int) { detail = WordInfo(id: id, word: words[id], memory: shelf.memory[id]) }
  func submitSpelling() {
    guard spelling, round.pick == nil else { return }
    let ok = words[current].accepts(typed)
    rate(ok, ok ? current : -1)
  }
  var typingPractice: some View {
    let w = words[current]
    let listening = shelf.active == "listen"
    return VStack(spacing: mini ? 10 : 20) {
      if listening {
        Button {
          pronounce(w)
        } label: {
          Label("播放单词", systemImage: "waveform").font(.title2).padding(7)
        }.buttonStyle(.borderedProminent).tint(teal).foregroundStyle(.white).keyboardShortcut(
          "r", modifiers: .command)
        if round.pick == nil { Text("⌘R 重听").foregroundStyle(.secondary) }
      } else {
        ScrollView { Text(w.zh).font(.title2.bold()) }.frame(height: mini ? 50 : 85)
      }
      if let pick = round.pick {
        Label(
          pick == current ? "回答正确" : "再记一次",
          systemImage: pick == current ? "checkmark.circle.fill" : "xmark.circle"
        )
        .foregroundStyle(pick == current ? mint : orange)
        ScrollView {
          Text(w.en).font(.title.bold()).textSelection(.enabled)
          if listening { Text(w.zh) }
          if pick != current, let answer = round.answer, !answer.isEmpty {
            Text("你的答案  " + answer).foregroundStyle(.secondary)
          }
        }.frame(height: mini ? 85 : 120)
        Button("继续") { next() }.buttonStyle(ActionStyle()).keyboardShortcut(.defaultAction)
      } else {
        TextField(listening ? "输入听到的单词" : "根据释义拼写单词", text: $typed)
          .font(.title2).textFieldStyle(.roundedBorder).focused($writing)
          .autocorrectionDisabled().onSubmit { if !typed.isEmpty { submitSpelling() } }
          .onAppear { writing = true }
        HStack {
          Button("不会") {
            typed = ""
            submitSpelling()
          }.buttonStyle(ActionStyle(filled: false))
          Button("提交") { submitSpelling() }.buttonStyle(ActionStyle()).disabled(
            typed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
    }.frame(maxWidth: 500).frame(maxHeight: .infinity)
  }
  var planControls: some View {
    let pace = profile.pace ?? .standard
    return VStack(alignment: .leading, spacing: 10) {
      Picker(
        "复习节奏", selection: Binding(get: { profile.pace ?? .standard }, set: { profile.pace = $0 })
      ) {
        ForEach(Pace.allCases, id: \.self) { Text($0.rawValue).tag($0) }
      }.pickerStyle(.segmented)
      Text("答对后间隔 " + pace.days.map(String.init).joined(separator: "、") + " 天，已安排的复习时间不变。")
        .foregroundStyle(.secondary)
      Picker(
        "答错后重练",
        selection: Binding(get: { profile.retryMinutes ?? 10 }, set: { profile.retryMinutes = $0 })
      ) {
        ForEach([5, 10, 20, 30], id: \.self) { Text("\($0) 分钟").tag($0) }
      }
    }
  }
}
struct Heatmap: View {
  let today: Date
  let days: [Date: Day]
  @State private var selected: Date?
  func shade(_ n: Int) -> Color {
    if n == 0 { return .secondary.opacity(0.13) }
    return n >= 30 ? teal : mint.opacity(n >= 15 ? 1 : n >= 5 ? 0.68 : 0.35)
  }
  var body: some View {
    let date = selected ?? today
    let day = days[date] ?? Day()
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text("近 16 周 · 每列 7 天").font(.headline)
        Spacer()
        Text("少")
        ForEach([0, 1, 5, 15, 30], id: \.self) { n in
          RoundedRectangle(cornerRadius: 3).fill(shade(n)).frame(width: 12, height: 12)
        }
        Text("多")
      }
      HStack(spacing: 6) {
        ForEach(0..<16, id: \.self) { column in
          VStack(spacing: 5) {
            ForEach(0..<7, id: \.self) { row in
              let d =
                Calendar.current.date(byAdding: .day, value: column * 7 + row - 111, to: today)
                ?? today
              let n = days[d]?.seen.count ?? 0
              let hint = d.formatted(date: .abbreviated, time: .omitted) + " · \(n) 词"
              Button {
                selected = d
              } label: {
                RoundedRectangle(cornerRadius: 4).fill(shade(n)).frame(height: 15)
                  .overlay(
                    RoundedRectangle(cornerRadius: 4).stroke(
                      date == d ? Color.primary : Color.clear, lineWidth: 1.5))
              }.buttonStyle(.plain).help(hint).accessibilityLabel(hint)
            }
          }
        }
      }
      Text(
        date.formatted(date: .abbreviated, time: .omitted)
          + "   ·   已学 \(day.seen.count) 词   ·   答题 \(day.attempts) 次   ·   正确率 " + day.accuracy
      ).foregroundStyle(.secondary)
    }
  }
}

struct GuideChoice {
  var book: Int
  var goal: Int
  var batch: Int
}
struct WelcomeGuide: View {
  let names: [String]
  @State var choice: GuideChoice
  let finish: (GuideChoice?) -> Void
  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      ZStack(alignment: .leading) {
        Art()
        VStack(alignment: .leading, spacing: 8) {
          Text("欢迎使用 Moyu").font(.title.bold())
          Text("从一小组单词开始").font(.headline)
        }.padding(.leading, 22).foregroundStyle(Color(red: 0.06, green: 0.24, blue: 0.22))
      }.frame(height: 136).clipShape(RoundedRectangle(cornerRadius: 18))
      Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 14) {
        GridRow {
          Text("学习词书")
          Picker("学习词书", selection: $choice.book) {
            ForEach(names.indices, id: \.self) { i in Text(names[i]).tag(i) }
          }.labelsHidden()
        }
        GridRow {
          Text("每日新词")
          Stepper(value: $choice.goal, in: 0...100, step: 5) {
            Text(choice.goal == 0 ? "仅复习" : "\(choice.goal) 词").monospacedDigit()
          }
        }
        GridRow {
          Text("每组词数")
          Picker("每组词数", selection: $choice.batch) {
            ForEach([3, 5, 10], id: \.self) { n in Text("\(n) 词").tag(n) }
          }.labelsHidden().pickerStyle(.segmented)
        }
      }
      Divider()
      Label("点菜单栏小鱼，随时练习 3 个词。", systemImage: "fish.fill")
      Label("空格查看释义，按 1 标记忘了，按 2 标记记住了。", systemImage: "keyboard")
        .foregroundStyle(.secondary)
      HStack {
        Button("稍后再说") { finish(nil) }.keyboardShortcut(.cancelAction)
        Spacer()
        Button("保存并前往今天") { finish(choice) }.keyboardShortcut(.defaultAction).buttonStyle(
          .borderedProminent
        ).tint(teal)
      }
    }.padding(26).frame(width: 510).background(Color(nsColor: .windowBackgroundColor))
  }
}
