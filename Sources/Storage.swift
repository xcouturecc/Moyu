import AppKit
import SwiftUI
import UniformTypeIdentifiers

let builtIn: [Deck] = {
  do {
    guard let url = Bundle.main.url(forResource: "moyu", withExtension: "db") else {
      throw Failure.database
    }
    return try Library.catalog.indices.map {
      Deck(name: Library.catalog[$0].1, words: try Library.load($0, url: url))
    }
  } catch {
    let alert = NSAlert(error: error)
    alert.runModal()
    exit(1)
  }
}()
enum Store {
  static let file = URL.applicationSupportDirectory.appendingPathComponent(
    "com.xcouturecc.moyu.mac/profile.json")
  static func save(_ p: Profile, to url: URL = file) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try JSONEncoder().encode(p).write(to: url, options: .atomic)
  }
  static func load() -> Profile {
    guard FileManager.default.fileExists(atPath: file.path) else { return Profile() }
    do { return try Profile.read(file, counts: builtIn.map { $0.words.count }) } catch {
      let a = NSAlert(error: error)
      a.informativeText = "无法读取学习记录，已停止写入。请检查 " + file.path
      a.runModal()
      exit(1)
    }
  }
}
extension Main {
  func chooseFile(restore: Bool) {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = restore ? [.json] : [.tabSeparatedText, .plainText]
    panel.message =
      restore ? "恢复将替换当前进度。恢复前会自动备份当前记录。" : "UTF-8 文本，每行用制表符分隔单词、释义，可附音标、例句和译文。至少 4 词。"
    panel.prompt = restore ? "备份并恢复" : "导入词书"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do {
      if restore {
        let recovered = try Profile.read(url, counts: builtIn.map { $0.words.count })
        let backup = Store.file.deletingLastPathComponent().appendingPathComponent(
          "before-restore-" + UUID().uuidString + ".json")
        try Store.save(profile, to: backup)
        try Store.save(recovered)
        profile = recovered
      } else {
        let deck = try Library.imported(url)
        profile.custom.append(deck)
        profile.shelves.append(Shelf())
        profile.book = profile.shelves.count - 1
      }
      navigate(0)
    } catch { NSAlert(error: error).runModal() }
  }
  func export() {
    let panel = NSSavePanel()
    panel.nameFieldStringValue = "Moyu-1.0.json"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do { try Store.save(profile, to: url) } catch { NSAlert(error: error).runModal() }
  }
  func windowStyle() {
    guard
      let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "moyu" })
        ?? NSApp.windows.first(where: { $0.title == "Moyu" })
    else { return }
    window.level = mini && profile.pinned ? .floating : .normal
    window.alphaValue = mini ? profile.opacity : 1
  }
}
