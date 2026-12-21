import AppKit
import CryptoKit
import SwiftUI

extension Desktop {
  var deck: Deck {
    profile.book < builtIn.count
      ? builtIn[profile.book] : profile.custom[profile.book - builtIn.count]
  }
  func candidates(_ date: Date) -> [Int] {
    let fresh = profile.days[Calendar.current.startOfDay(for: date)]?.fresh ?? 0
    return profile.shelves[profile.book].menuWords(
      count: deck.words.count, allowance: profile.goal - fresh, now: date)
  }
  func commit(_ next: Profile) -> Bool {
    do {
      try Store.save(next)
      profile = next
      return true
    } catch {
      notice = "保存失败，请检查磁盘空间"
      return false
    }
  }
  func grade(_ id: Int, book: Int, ok: Bool) -> Bool {
    let date = Date()
    guard !privateMode, book == profile.book, candidates(date).contains(id) else { return false }
    var next = profile
    next.record(id, ok: ok, now: date)
    return commit(next)
  }
  @objc func collectWord(
    _ board: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>
  ) {
    guard !privateMode else {
      error.pointee = "请先退出 Moyu 隐私模式"
      return
    }
    guard let text = board.string(forType: .string),
      let (b, i) = profile.lookup(text, count: builtIn.count, deck: { builtIn[$0] })
    else {
      error.pointee = "本地词库未找到匹配词条，请选中一个单词或短语。"
      return
    }
    var next = profile
    let added = next.shelves[b].saved.insert(i).inserted
    guard !added || commit(next) else {
      error.pointee = notice as NSString
      return
    }
    let name = b < builtIn.count ? builtIn.names[b] : profile.custom[b - builtIn.count].name
    notice = (added ? "已收藏 · " : "已在收藏夹 · ") + name
    banner(notice)
  }
  func begin() {
    schedule()
    let center = NSWorkspace.shared.notificationCenter
    for name in [NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.willSleepNotification]
    {
      center.addObserver(self, selector: #selector(suspend(_:)), name: name, object: nil)
    }
    for name in [NSWorkspace.sessionDidBecomeActiveNotification, NSWorkspace.didWakeNotification] {
      center.addObserver(self, selector: #selector(resumeSession(_:)), name: name, object: nil)
    }
    scheduleUpdate()
  }
  func scheduleUpdate() {
    updateClock?.invalidate()
    updateClock = nil
    guard automatic else { return }
    check()
    updateClock = Timer.scheduledTimer(withTimeInterval: 86400, repeats: true) { [weak self] _ in
      Task { @MainActor in if self?.automatic == true { self?.check() } }
    }
    updateClock?.tolerance = 120
  }
  @objc func suspend(_ notification: Notification) {
    sessionLocked = true
    schedule()
  }
  @objc func resumeSession(_ notification: Notification) {
    sessionLocked = false
    schedule()
  }
  func schedule() {
    dismissToast?.cancel()
    dismissToast = nil
    toast?.orderOut(nil)
    toast = nil
    clock?.invalidate()
    clock = nil
    guard [5, 15, 30, 60].contains(reminder), !sessionLocked, !privateMode else { return }
    clock = Timer.scheduledTimer(withTimeInterval: Double(reminder) * 60, repeats: false) {
      [weak self] timer in
      Task { @MainActor in
        guard let self, self.clock === timer else { return }
        self.tick(Date())
      }
    }
    clock?.tolerance = 2
  }
  func tick(_ now: Date) {
    guard reminder > 0 else { return }
    schedule()
    guard !privateMode, !sessionLocked, !menuOpen, !NSApp.isActive,
      let id = candidates(now).first
    else { return }
    banner(deck.words[id].en + "    ·    点菜单栏小鱼复习")
  }
  func banner(_ text: String) {
    guard !privateMode, !sessionLocked, let area = NSScreen.main?.visibleFrame else { return }
    dismissToast?.cancel()
    toast?.orderOut(nil)
    let panel = NSPanel(
      contentRect: NSRect(x: area.maxX - 346, y: area.maxY - 84, width: 330, height: 66),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.level = .floating
    panel.canHide = false
    panel.hidesOnDeactivate = false
    panel.ignoresMouseEvents = true
    panel.contentView = NSHostingView(
      rootView: HStack {
        Image(systemName: "fish.fill").foregroundStyle(mint)
        Text(text).lineLimit(2)
        Spacer()
      }.padding().frame(width: 330, height: 66).background(
        .regularMaterial, in: RoundedRectangle(cornerRadius: 16)))
    toast = panel
    panel.orderFrontRegardless()
    dismissToast = Task { @MainActor [weak self, weak panel] in
      try? await Task.sleep(for: .seconds(6))
      if !Task.isCancelled {
        panel?.orderOut(nil)
        self?.toast = nil
        self?.dismissToast = nil
      }
    }
  }
  func conceal() {
    privateMode = true
    notice = ""
    schedule()
    NSApp.hide(nil)
  }
  func unlock() {
    privateMode = false
    schedule()
  }
}

struct StudyMenu: View {
  @ObservedObject var desktop: Desktop
  @State private var shown = false
  @State private var now = Date()
  @State private var answered = 0
  var body: some View {
    VStack(alignment: .leading, spacing: 13) {
      HStack {
        Label("Moyu", systemImage: "fish.fill").font(.headline).foregroundStyle(mint)
        Spacer()
        if desktop.package != nil && !desktop.privateMode { Text("更新已就绪").font(.caption) }
        Button("退出") { NSApp.terminate(nil) }.buttonStyle(.plain)
      }
      if desktop.privateMode {
        Button("退出隐私模式") { desktop.unlock() }
      } else {
        let book = desktop.profile.book
        let deck = desktop.deck
        if answered < 3, let id = desktop.candidates(now).first {
          let word = deck.words[id]
          Text(deck.name + " · " + String(answered + 1) + " / 3").foregroundStyle(.secondary)
            .lineLimit(1)
          Text(word.en).font(.system(size: 29, weight: .medium, design: .serif)).lineLimit(2)
            .minimumScaleFactor(0.6)
          if shown {
            ScrollView { Text(word.zh).frame(maxWidth: .infinity, alignment: .leading) }.frame(
              height: 54)
            HStack {
              ForEach([false, true], id: \.self) { ok in
                Button(ok ? "2  记住了" : "1  忘了") {
                  if desktop.grade(id, book: book, ok: ok) { answered += 1 }
                  shown = false
                  now = Date()
                }.buttonStyle(ActionStyle(filled: ok)).keyboardShortcut(
                  ok ? "2" : "1", modifiers: [])
              }
            }
          } else {
            Button("显示释义    Space") { shown = true }.buttonStyle(ActionStyle()).keyboardShortcut(
              .space, modifiers: [])
          }
        } else {
          Text(answered > 0 ? "本轮已练 \(answered) 词" : "暂无待学词，可继续未完成的练习").font(.headline)
          if answered > 0 {
            Button("再看一组") {
              answered = 0
              now = Date()
            }
          }
        }
        if !desktop.notice.isEmpty { Text(desktop.notice).font(.caption) }
        Divider()
        HStack {
          Button("打开 Moyu") { desktop.present(.today) }
          Button("摸鱼一分钟") { desktop.present(.quick) }
          Button("迷你窗") { desktop.present(.small) }
        }.buttonStyle(.bordered)
        HStack {
          Button("极简一行") { desktop.present(.strip) }
          Button("隐藏") { NSApp.hide(nil) }
          Button("隐私模式") { desktop.conceal() }
        }.buttonStyle(.bordered)
      }
    }.padding(18).frame(width: 326, alignment: .leading)
      .background(Color(nsColor: .windowBackgroundColor))
      .onAppear {
        desktop.menuOpen = true
        now = Date()
        answered = 0
        shown = false
        desktop.toast?.orderOut(nil)
      }
      .onDisappear {
        desktop.menuOpen = false
        shown = false
      }
      .onChange(of: desktop.profile.book) { _, _ in
        shown = false
        answered = 0
      }
      .onChange(of: desktop.privateMode) { _, _ in
        shown = false
        answered = 0
      }
  }
}

enum ReleaseDownload {
  struct Release: Decodable { let tag_name: String }
  static func fetch(_ address: String) async throws -> Data {
    guard let url = URL(string: address) else { throw URLError(.badURL) }
    let (data, response) = try await URLSession.shared.data(from: url)
    guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.scheme == "https" else {
      throw URLError(.badServerResponse)
    }
    return data
  }
  static func download(_ version: String) async throws -> URL {
    let file = "Moyu-" + version + ".dmg"
    let base = "https://github.com/xcouturecc/Moyu/releases/download/v" + version + "/" + file
    let sum = try await fetch(base + ".sha256")
    guard let source = URL(string: base) else { throw URLError(.badURL) }
    let (temporary, response) = try await URLSession.shared.download(from: source)
    defer { try? FileManager.default.removeItem(at: temporary) }
    guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.scheme == "https" else {
      throw URLError(.badServerResponse)
    }
    let reader = try FileHandle(forReadingFrom: temporary)
    defer { try? reader.close() }
    var hasher = SHA256()
    while let block = try reader.read(upToCount: 256 * 1024), !block.isEmpty {
      try Task.checkCancellation()
      hasher.update(data: block)
    }
    let digest = hasher.finalize().map { String(format: "%02x", $0) }.joined()
    guard
      String(decoding: sum, as: UTF8.self).split(whereSeparator: { $0.isWhitespace }) == [
        Substring(digest), Substring(file),
      ]
    else { throw URLError(.cannotDecodeContentData) }
    let folder = Store.directory.appendingPathComponent("Updates", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let url = folder.appendingPathComponent(file)
    if FileManager.default.fileExists(atPath: url.path) {
      _ = try FileManager.default.replaceItemAt(url, withItemAt: temporary)
    } else {
      try FileManager.default.moveItem(at: temporary, to: url)
    }
    return url
  }
}
extension Desktop {
  func check() {
    guard !updating else { return }
    updating = true
    status = "正在检查更新…"
    Task {
      defer { updating = false }
      do {
        let data = try await ReleaseDownload.fetch(
          "https://api.github.com/repos/xcouturecc/Moyu/releases/latest")
        let latest = try JSONDecoder().decode(ReleaseDownload.Release.self, from: data)
        let current =
          Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
          ?? "1.5.2"
        guard let v = Versions.newer(latest.tag_name, than: current) else {
          status = "当前已是最新版"
          package = nil
          return
        }
        status = "正在下载 " + v + " 并校验…"
        package = try await ReleaseDownload.download(v)
        status = "Moyu " + v + " 已校验，打开后拖入应用程序"
      } catch { status = "检查或下载失败，请稍后重试或前往发布页。" }
    }
  }
}
struct WorkSettings: View {
  @ObservedObject var desktop: Desktop
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Picker("定时弹词", selection: $desktop.reminder) {
          Text("关闭").tag(0)
          ForEach([5, 15, 30, 60], id: \.self) { n in Text("每 \(n) 分钟").tag(n) }
        }.fixedSize()
        Button("预览") { desktop.banner("moment    ·    点菜单栏小鱼复习") }
        Button("进入隐私模式") { desktop.conceal() }
      }
      Text("隐私模式会隐藏学习内容并暂停提醒。点菜单栏小鱼退出。").foregroundStyle(.secondary)
      Text("选中单词 → 右键 → 服务 → 收藏到 Moyu，优先匹配当前词书。").foregroundStyle(.secondary)
      Divider()
      HStack {
        Toggle("自动检查并下载更新", isOn: $desktop.automatic)
        Button("检查更新") { desktop.check() }.disabled(desktop.updating)
        if let url = desktop.package { Button("打开安装包") { NSWorkspace.shared.open(url) } }
        Link("发布页", destination: URL(string: "https://github.com/xcouturecc/Moyu/releases/latest")!)
      }
      if !desktop.status.isEmpty { Text(desktop.status).foregroundStyle(.secondary) }
    }
  }
}
