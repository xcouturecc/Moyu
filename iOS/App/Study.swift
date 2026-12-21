import AVFoundation
import SwiftUI

let ocean = Color(red: 0.03, green: 0.41, blue: 0.37)
let jade = Color(red: 0.16, green: 0.61, blue: 0.53)
let books = Library.catalog.map { $0.1 }
let modes = [
  "daily": "日常学习", "quiz": "选择题测试", "short": "摸鱼一分钟", "retry": "再练错词", "listWrong": "错词本",
  "listSaved": "收藏夹",
]

@Observable final class Study {
  static let file = URL.applicationSupportDirectory.appendingPathComponent("profile.json")
  let catalog: [[Word]]
  var profile: Profile
  var showing = false
  var message: String?
  var now = Date()
  let voice = AVSpeechSynthesizer()
  init() throws {
    guard let db = Bundle.main.url(forResource: "moyu", withExtension: "db") else {
      throw Failure.database
    }
    let decks = try Library.catalog.indices.map { try Library.load($0, url: db) }
    catalog = decks
    let file = Self.file
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    profile =
      FileManager.default.fileExists(atPath: file.path)
      ? try Profile.read(file, counts: decks.map { $0.count }) : Profile()
  }
  var book: Int { profile.book }
  var words: [Word] { catalog[book] }
  var goal: Int { profile.goal }
  var shelf: Shelf { profile.shelves[book] }
  var round: Round { shelf.rounds[shelf.active] ?? Round(ids: []) }
  var remaining: Int { round.ids.count - round.index }
  var current: Int {
    round.ids.indices.contains(round.index) ? round.ids[round.index] : round.ids.last ?? 0
  }
  var today: Date { Calendar.current.startOfDay(for: now) }
  var day: Day { profile.days[today] ?? Day() }
  var due: Int { shelf.dueCount(at: now) }
  var sprint: [Int] { shelf.sprint(count: words.count, allowance: goal - day.fresh, now: now) }
  var planned: [Int] {
    shelf.queue(count: words.count, limit: batch, newLimit: goal - day.fresh, now: now)
  }
  var batch = UserDefaults.standard.object(forKey: "batch") as? Int ?? 5 {
    didSet { UserDefaults.standard.set(batch, forKey: "batch") }
  }
  @discardableResult func commit(_ p: Profile) -> Bool {
    do {
      try JSONEncoder().encode(p).write(to: Self.file, options: .atomic)
      profile = p
      return true
    } catch {
      message = "未能保存进度，请检查手机存储空间后重试。"
      return false
    }
  }
  func change(_ update: (inout Profile) -> Void) {
    var next = profile
    update(&next)
    commit(next)
  }
  func save(_ r: Round) {
    let key = shelf.active
    change { $0.shelves[book].rounds[key] = r }
  }
  func resume(_ key: String) {
    guard shelf.unfinished.contains(key) else { return }
    var next = profile
    next.shelves[book].select(key)
    if commit(next) { showing = true }
  }
  func begin(_ key: String, ids: [Int], quiz: Bool = false) {
    guard !ids.isEmpty else {
      message = "目前没有可用的词，请先完成暂停的练习或稍后再试。"
      return
    }
    var next = profile
    next.shelves[book].activate(key, ids: ids, quiz: quiz)
    if commit(next) { showing = true }
  }
  func go() {
    now = Date()
    if let key = shelf.unfinished.first {
      resume(key)
      return
    }
    begin("daily", ids: planned.isEmpty ? Array(words.indices.shuffled().prefix(batch)) : planned)
  }
  func read() {
    guard remaining > 0 else { return }
    voice.stopSpeaking(at: .immediate)
    let line = AVSpeechUtterance(string: words[current].en)
    line.voice = AVSpeechSynthesisVoice(language: book >= 10 ? "ja-JP" : "en-US")
    voice.speak(line)
  }
  func answer(_ good: Bool, pick: Int? = nil) {
    guard remaining > 0, round.pick == nil, round.quiz ? pick != nil : round.revealed else {
      return
    }
    voice.stopSpeaking(at: .immediate)
    now = Date()
    var next = profile
    var r = round
    next.record(current, ok: good, now: now)
    if !good { r.missed.append(current) }
    r.pick = pick
    if pick == nil {
      r.index += 1
      r.revealed = false
    }
    next.shelves[book].rounds[shelf.active] = r
    commit(next)
  }
  func advance() {
    guard remaining > 0, round.quiz, round.pick != nil else { return }
    var r = round
    r.index += 1
    r.pick = nil
    r.revealed = false
    save(r)
  }
}
