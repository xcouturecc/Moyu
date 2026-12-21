import AppKit
import SwiftUI
import UniformTypeIdentifiers

// Stable word indices in the bundled database are part of the profile format.
final class BundledDecks {
  let names = Library.catalog.map { $0.1 }
  let counts = [1982, 2514, 3297, 3514, 3963, 5341, 2643, 3887, 530, 562, 104, 3561]
  var count: Int { names.count }
  var indices: Range<Int> { names.indices }
  private var cached: (index: Int, deck: Deck)?

  subscript(index: Int) -> Deck {
    if let cached, cached.index == index { return cached.deck }
    do {
      guard let url = Bundle.main.url(forResource: "moyu", withExtension: "db") else {
        throw Failure.database
      }
      let words = try Library.load(index, url: url)
      guard words.count == counts[index] else { throw Failure.database }
      let deck = Deck(name: names[index], words: words)
      cached = (index, deck)
      return deck
    } catch {
      NSAlert(error: error).runModal()
      exit(1)
    }
  }
}
let builtIn = BundledDecks()
enum Store {
  static let file = URL.applicationSupportDirectory.appendingPathComponent(
    "com.xcouturecc.moyu.mac/profile.json")
  static func save(_ p: Profile, to url: URL = file) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try JSONEncoder().encode(p).write(to: url, options: .atomic)
  }
  static var directory: URL { file.deletingLastPathComponent() }
  static func replace(_ current: Profile, with next: Profile, reason: String) throws {
    let backup = directory.appendingPathComponent(
      "before-" + reason + "-" + UUID().uuidString + ".json")
    try save(current, to: backup)
    try save(next)
  }
  static func load() -> Profile {
    guard FileManager.default.fileExists(atPath: file.path) else { return Profile() }
    do {
      let profile = try Profile.read(file, counts: builtIn.counts)
      struct Header: Decodable { let version: Int }
      if try JSONDecoder().decode(Header.self, from: Data(contentsOf: file)).version == 1 {
        try FileManager.default.copyItem(
          at: file,
          to: directory.appendingPathComponent("before-upgrade-" + UUID().uuidString + ".json"))
        try save(profile)
      }
      return profile
    } catch {
      let a = NSAlert(error: error)
      a.informativeText = "无法安全读取或升级学习记录，已停止写入。请检查 " + file.path
      a.runModal()
      exit(1)
    }
  }
}
extension Main {
  func confirm(_ title: String, _ message: String, action: String) -> Bool {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = message + "\n操作前会自动备份。可在设置中查看备份目录。"
    alert.addButton(withTitle: "取消")
    alert.addButton(withTitle: action).hasDestructiveAction = true
    return alert.runModal() == .alertSecondButtonReturn
  }
  func chooseFile(restore: Bool) {
    let panel = NSOpenPanel()
    panel.allowedContentTypes =
      restore ? [.json] : [.commaSeparatedText, .json, .tabSeparatedText, .plainText]
    panel.message =
      restore ? "选择 Moyu 整库备份，验证后确认恢复。" : "CSV、TSV、TXT 或单本 JSON 词书。至少 4 个不同单词，文件小于 10 MB。"
    panel.prompt = "预览"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do {
      if restore {
        let recovered = try Profile.read(url, counts: builtIn.counts)
        guard
          confirm(
            "替换当前学习记录？",
            "备份含 \(recovered.custom.count) 本自定义词书、\(recovered.days.count) 天学习记录。恢复将覆盖当前词书、进度和学习设置。",
            action: "备份并恢复")
        else { return }
        try Store.replace(profile, with: recovered, reason: "restore")
        profile = recovered
        navigate(0)
      } else {
        try editDeck(Library.imported(url), index: nil)
      }
    } catch { NSAlert(error: error).runModal() }
  }
  func editDeck(_ input: Deck, index: Int?) throws {
    let alert = NSAlert()
    alert.messageText = index == nil ? "导入词书" : "重命名词书"
    alert.informativeText = "共 \(input.words.count) 个不同词条"
    let name = NSTextField(string: input.name)
    name.placeholderString = "词书名称"
    let stack = NSStackView()
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 10
    stack.addArrangedSubview(name)
    name.widthAnchor.constraint(equalToConstant: 360).isActive = true
    if index == nil {
      for word in input.words.prefix(5) {
        let row = NSTextField(labelWithString: word.en + "   ·   " + word.zh)
        row.lineBreakMode = .byTruncatingTail
        row.maximumNumberOfLines = 1
        row.widthAnchor.constraint(equalToConstant: 360).isActive = true
        stack.addArrangedSubview(row)
      }
    }
    stack.frame = NSRect(origin: .zero, size: stack.fittingSize)
    alert.accessoryView = stack
    alert.window.initialFirstResponder = name
    alert.addButton(withTitle: index == nil ? "导入并使用" : "保存")
    alert.addButton(withTitle: "取消")
    while alert.runModal() == .alertFirstButtonReturn {
      var deck = input
      deck.name = name.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !deck.name.isEmpty,
        !books.indices.contains(where: { $0 != index && books[$0] == deck.name })
      else {
        alert.informativeText = "请输入非空且未使用的词书名称。"
        continue
      }
      var next = profile
      if let index {
        next.custom[index - builtIn.count] = deck
      } else {
        next.custom.append(deck)
        next.shelves.append(Shelf())
        next.book = next.shelves.count - 1
      }
      try Store.save(next)
      profile = next
      if index == nil { navigate(0) }
      return
    }
  }
  func remove(_ index: Int) {
    guard index >= builtIn.count,
      confirm("删除「" + books[index] + "」？", "这本词书的进度、收藏和错词将一并删除，历史学习统计会保留。", action: "备份并删除")
    else { return }
    var next = profile
    next.removeDeck(index)
    do {
      try Store.replace(profile, with: next, reason: "delete")
      profile = next
    } catch { NSAlert(error: error).runModal() }
  }
  func exportDeck(_ deck: Deck, json: Bool) {
    let panel = NSSavePanel()
    panel.allowedContentTypes = json ? [.json] : [.commaSeparatedText]
    panel.nameFieldStringValue =
      deck.name.replacingOccurrences(of: "/", with: "-") + (json ? ".json" : ".csv")
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do { try deck.data(json: json).write(to: url, options: .atomic) } catch {
      NSAlert(error: error).runModal()
    }
  }
  func export() {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.json]
    panel.nameFieldStringValue = "Moyu-1.2-backup.json"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do { try Store.save(profile, to: url) } catch { NSAlert(error: error).runModal() }
  }
  func deckMenu(_ i: Int) -> some View {
    func deck() -> Deck { i < builtIn.count ? builtIn[i] : profile.custom[i - builtIn.count] }
    return Menu {
      Button("导出 CSV…") { exportDeck(deck(), json: false) }
      Button("导出 JSON 词书…") { exportDeck(deck(), json: true) }
      if i >= builtIn.count {
        Divider()
        Button("重命名…") {
          do { try editDeck(deck(), index: i) } catch { NSAlert(error: error).runModal() }
        }
        Button("删除词书…", role: .destructive) { remove(i) }
      }
    } label: {
      Image(systemName: "ellipsis.circle").font(.title2)
    }
    .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().accessibilityLabel(
      books[i] + " 的更多操作")
  }
}
