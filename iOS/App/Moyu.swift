import SwiftUI
import UniformTypeIdentifiers

@main struct Moyu: App {
  @State private var study: Study?
  @State private var error: String?
  var body: some Scene {
    WindowGroup {
      Group {
        if let study {
          Root(m: study).environment(study).tint(jade)
        } else if let error {
          ContentUnavailableView(
            "无法加载学习数据", systemImage: "exclamationmark.triangle",
            description: Text(error + " 原记录未被覆盖。"))
        } else {
          ProgressView("加载本地词库…").task {
            do {
              study = try await Task.detached(priority: .userInitiated) { try Study() }.value
            } catch { self.error = error.localizedDescription }
          }
        }
      }.onOpenURL { url in
        guard url.scheme == "moyu", let key = url.host,
          ["short", "daily", "quiz", "spell"].contains(key)
        else { return }
        PracticeEntry.shared.pending = key
      }
    }
  }
}
extension View {
  func studyError(_ m: Study) -> some View {
    alert(
      "Moyu", isPresented: Binding(get: { m.message != nil }, set: { if !$0 { m.message = nil } })
    ) {
      Button("知道了") { m.message = nil }
    } message: {
      Text(m.message ?? "")
    }
  }
}
struct Root: View {
  @Bindable var m: Study
  @State private var tab = 0
  @State private var clockChange = 0
  private var clockKey: [Int] {
    guard phase == .active, !m.showing, !m.loading, tab != 3 else { return [] }
    return [tab, m.book, clockChange, m.day.attempts]
  }
  @Environment(\.scenePhase) var phase
  var body: some View {
    TabView(selection: $tab) {
      NavigationStack { Today(tab: $tab) }.tabItem { Label("今天", systemImage: "sun.max") }.tag(0)
      NavigationStack { Books(tab: $tab) }.id(m.book).tabItem { Label("词库", systemImage: "book") }
        .tag(1)
      NavigationStack { History() }.tabItem { Label("足迹", systemImage: "chart.bar") }.tag(2)
      NavigationStack { Preferences(m: m) }.tabItem {
        Label("我的", systemImage: "slider.horizontal.3")
      }.tag(3)
    }
    .task(id: phase == .active && !m.loading ? PracticeEntry.shared.pending : nil) {
      guard phase == .active, !m.loading, let key = PracticeEntry.shared.pending else { return }
      PracticeEntry.shared.pending = nil
      guard !m.showing else { return }
      tab = 0
      m.startExercise(key)
    }
    .fullScreenCover(isPresented: $m.showing) { Practice().interactiveDismissDisabled() }
    .preferredColorScheme(m.profile.style == 0 ? nil : m.profile.style == 1 ? .light : .dark)
    .task(id: clockKey) {
      guard !clockKey.isEmpty else { return }
      await m.refreshClock(home: true)
    }
    .onReceive(
      NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
    ) {
      _ in clockChange += 1
    }
    .disabled(m.loading)
    .overlay {
      if m.loading {
        ProgressView().padding(24).background(
          .regularMaterial, in: RoundedRectangle(cornerRadius: 20))
      }
    }
    .onChange(of: phase) { _, p in
      if p == .background { m.flush() }
    }
    .previewPrivacy(phase)
    .studyError(m)
  }
}
struct Books: View {
  @Environment(Study.self) var m
  @Binding var tab: Int
  var body: some View {
    List {
      Section(m.books[m.book]) {
        NavigationLink {
          BrowseDictionary()
        } label: {
          Label("本书查词", systemImage: "magnifyingglass")
        }
        ForEach([true, false], id: \.self) { wrong in
          NavigationLink {
            SavedWords(wrong: wrong)
          } label: {
            LabeledContent(
              wrong ? "错词本" : "收藏夹",
              value: String(wrong ? m.shelf.wrong.count : m.shelf.saved.count))
          }
        }
      }
      DeckLibrary(tab: $tab)
    }.navigationTitle("词库")
  }
}
struct SavedWords: View {
  @Environment(Study.self) var m
  let wrong: Bool
  @State private var query = ""
  var body: some View {
    let words = m.words
    let ids = (wrong ? m.shelf.wrong : m.shelf.saved).filter {
      query.isEmpty || words[$0].en.localizedCaseInsensitiveContains(query)
        || words[$0].zh.contains(query)
    }.sorted()
    List {
      if !ids.isEmpty { Button("练习这组词") { m.begin(wrong ? "listWrong" : "listSaved", ids: ids) } }
      ForEach(ids, id: \.self) { i in
        NavigationLink {
          WordDetail(id: i)
        } label: {
          VStack(alignment: .leading, spacing: 6) {
            Text(words[i].en).font(.headline)
            Text(words[i].zh).foregroundStyle(.secondary)
          }
        }.swipeActions {
          Button("移出", role: .destructive) {
            m.change { p in
              if wrong {
                p.shelves[p.book].wrong.remove(i)
              } else {
                p.shelves[p.book].saved.remove(i)
              }
            }
          }
        }
      }
    }.navigationTitle(wrong ? "错词本" : "收藏夹")
      .overlay {
        if ids.isEmpty {
          ContentUnavailableView("暂无单词", systemImage: wrong ? "checkmark.circle" : "star")
        }
      }
      .searchable(text: $query, prompt: "搜索单词或释义")
  }
}
struct History: View {
  @Environment(Study.self) var m
  var body: some View {
    let week = (0..<7).map {
      Calendar.current.date(byAdding: .day, value: $0 - 6, to: m.today) ?? m.today
    }
    let peak = max(1, week.map { m.profile.days[$0]?.seen.count ?? 0 }.max() ?? 0)
    List {
      Section {
        ReviewOutlook(shelf: m.shelf, now: m.now, accent: jade) {
          m.begin("review", ids: Array(m.shelf.reviews(at: Date()).prefix(m.batch)))
        }
      }
      Section("今天") {
        LabeledContent("连续学习", value: "\(m.profile.streak(at: m.now)) 天")
        LabeledContent("已学词数", value: String(m.day.seen.count))
        LabeledContent("答题次数", value: String(m.day.attempts))
        LabeledContent("正确率", value: m.day.accuracy)
      }
      Section("近七天") {
        ForEach(week, id: \.self) { d in
          let n = m.profile.days[d]?.seen.count ?? 0
          HStack {
            Text(d == m.today ? "今天" : d.formatted(.dateTime.month(.twoDigits).day())).frame(
              width: 65)
            ProgressView(value: Double(n), total: Double(peak))
            Text("\(n) 词").monospacedDigit()
          }
        }
      }
      LabeledContent("累计学习", value: "\(m.profile.days.count) 天")
    }.navigationTitle("足迹")
  }
}
struct Backup: FileDocument {
  static var readableContentTypes: [UTType] { [.json] }
  let profile: Profile
  init(_ p: Profile) { profile = p }
  init(configuration: ReadConfiguration) throws {
    profile = try JSONDecoder().decode(
      Profile.self, from: configuration.file.regularFileContents ?? Data())
  }
  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: try JSONEncoder().encode(profile))
  }
}
struct Preferences: View {
  @Bindable var m: Study
  @AppStorage("hidePreview") private var hidePreview = false
  @State private var exporting = false
  @State private var importing = false
  @State private var pending: Profile?
  var body: some View {
    Form {
      Section("学习计划") {
        Stepper(
          "每日新词  \(m.goal)",
          value: Binding(get: { m.goal }, set: { v in m.change { $0.goal = v } }), in: 0...100,
          step: 5)
        Picker("每组词数", selection: $m.batch) {
          ForEach([3, 5, 10], id: \.self) { Text("\($0) 词").tag($0) }
        }
        Picker(
          "答错后重练",
          selection: Binding(
            get: { m.profile.retryMinutes ?? 10 },
            set: { value in m.change { $0.retryMinutes = value } }
          )
        ) {
          ForEach([5, 10, 20, 30], id: \.self) { Text("\($0) 分钟").tag($0) }
        }
        Picker(
          "复习节奏",
          selection: Binding(
            get: { m.profile.pace ?? .standard }, set: { v in m.change { $0.pace = v } })
        ) {
          ForEach(Pace.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
      }
      Picker(
        "外观", selection: Binding(get: { m.profile.style }, set: { v in m.change { $0.style = v } })
      ) {
        Text("跟随系统").tag(0)
        Text("浅色").tag(1)
        Text("深色").tag(2)
      }
      ReminderSettings()
      Toggle("在多任务预览中模糊内容", isOn: $hidePreview)
      Section {
        Button("导出学习记录") { exporting = true }
        Button("从 Mac 或 iPhone 恢复备份") { importing = true }
        if FileManager.default.fileExists(atPath: Study.recovery.path) {
          Button("恢复上次替换或删除前的记录") {
            do { pending = try Profile.read(Study.recovery, counts: Study.counts) } catch {
              m.message = error.localizedDescription
            }
          }
        }
      } footer: {
        Text("学习数据保存在本机。卸载或更换签名之前，请导出到应用目录以外的位置。")
      }
      LabeledContent(
        "Moyu",
        value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
          ?? "—")
    }.navigationTitle("我的")
      .fileExporter(
        isPresented: $exporting, document: Backup(m.profile), contentType: .json,
        defaultFilename: "Moyu-iOS"
      ) { result in
        if case .failure(let error) = result { m.message = error.localizedDescription }
      }
      .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
        do {
          let url = try result.get()
          let access = url.startAccessingSecurityScopedResource()
          defer { if access { url.stopAccessingSecurityScopedResource() } }
          let p = try Profile.read(url, counts: Study.counts)

          pending = p
        } catch { m.message = error.localizedDescription }
      }
      .alert(
        "用备份替换当前学习进度？",
        isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })
      ) {
        Button("取消", role: .cancel) { pending = nil }
        Button("恢复", role: .destructive) {
          if let p = pending { Task { _ = await m.select(p.book, restore: p, protect: true) } }
          pending = nil
        }
      } message: {
        Text(
          "备份包含 \(pending?.days.count ?? 0) 天记录、\(pending?.custom.count ?? 0) 本自定义词书。将替换本机数据，并保留最近一次操作前的副本，不自动合并。"
        )
      }
  }
}

struct PreviewPrivacy: ViewModifier {
  let phase: ScenePhase
  @AppStorage("hidePreview") private var enabled = false
  func body(content: Content) -> some View {
    content.overlay {
      if enabled && phase == .background {
        Rectangle().fill(.thickMaterial).ignoresSafeArea().overlay {
          Label("Moyu", systemImage: "fish.fill").font(.title2.bold()).foregroundStyle(jade)
        }
      }
    }
  }
}
extension View {
  func previewPrivacy(_ phase: ScenePhase) -> some View { modifier(PreviewPrivacy(phase: phase)) }
  @ViewBuilder func glassAction(primary: Bool = true) -> some View {
    if #available(iOS 26.0, *) {
      if primary { self.buttonStyle(.glassProminent).tint(ocean) } else { self.buttonStyle(.glass) }
    } else {
      if primary {
        self.buttonStyle(.borderedProminent).tint(ocean).buttonBorderShape(.capsule)
      } else {
        self.buttonStyle(.bordered).buttonBorderShape(.capsule)
      }
    }
  }
}

struct WordDetail: View {
  @Environment(Study.self) var m
  @Environment(\.scenePhase) var phase
  let id: Int
  var body: some View {
    let word = m.words[id]
    let saved = m.shelf.saved.contains(id)
    List {
      Section {
        Text(word.en).font(.system(.largeTitle, design: .serif)).textSelection(.enabled)
        if !word.phon.isEmpty { Text(word.phon).foregroundStyle(.secondary) }
        Button("朗读", systemImage: "speaker.wave.2") { m.pronounce(id) }
      }
      Section("释义") { Text(word.zh).textSelection(.enabled) }
      if !word.sample.isEmpty {
        Section("例句") {
          Text(word.sample).textSelection(.enabled)
          if !word.translation.isEmpty { Text(word.translation).foregroundStyle(.secondary) }
        }
      }
      if let memory = m.shelf.memory[id] {
        Section("复习计划") {
          Text(memory.explanation).font(.subheadline).foregroundStyle(.secondary)
          Text(
            memory.due <= Date()
              ? "已到复习时间" : memory.due.formatted(date: .abbreviated, time: .shortened))
        }
      }
    }.navigationTitle("单词详情").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        Button(saved ? "取消收藏" : "收藏", systemImage: saved ? "star.fill" : "star") {
          m.change { profile in
            if saved {
              profile.shelves[profile.book].saved.remove(id)
            } else {
              profile.shelves[profile.book].saved.insert(id)
            }
          }
        }
      }
      .onDisappear { m.stopSpeech(release: true) }
      .onChange(of: phase) { _, state in if state != .active { m.stopSpeech(release: true) } }
  }
}
