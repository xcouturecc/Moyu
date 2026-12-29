import AVFoundation
import SwiftUI

let ocean = Color(red: 0.03, green: 0.41, blue: 0.37)
let jade = Color(red: 0.16, green: 0.61, blue: 0.53)

let modes = [
  "listSearch": "查词练习", "review": "到期复习", "list2": "错词本", "list3": "收藏夹",
  "daily": "日常学习", "quiz": "选择题测试", "short": "摸鱼一分钟", "retry": "再练错词", "listWrong": "错词本",
  "listSaved": "收藏夹", "spell": "拼写练习", "listen": "听写练习",
]

@Observable final class Study {
  static let file = URL.applicationSupportDirectory.appendingPathComponent("profile.json")
  // Index of the bundled, deduplicated word lists. Validate before using saved indices.
  static let counts = Library.counts
  private let writer = DispatchQueue(label: "moyu.profile", qos: .userInitiated)
  private let lock = NSLock()
  @ObservationIgnored private var pendingSave: Profile?
  private(set) var words: [Word]
  var loading = false
  var books: [String] { profile.bookNames }
  static var recovery: URL {
    file.deletingLastPathComponent().appendingPathComponent("previous.json")
  }
  private static func loadBook(_ index: Int, in profile: Profile) throws -> [Word] {
    let offset = index - counts.count
    if profile.custom.indices.contains(offset) { return profile.custom[offset].words }
    guard counts.indices.contains(index),
      let db = Bundle.main.url(forResource: "moyu", withExtension: "db")
    else { throw Failure.database }
    let list = try Library.load(index, url: db)
    guard list.count == counts[index] else { throw Failure.database }
    return list
  }
  @MainActor func select(_ index: Int, restore: Profile? = nil, protect: Bool = false) async -> Bool
  {
    guard !loading else { return false }
    if index == book && restore == nil { return true }
    loading = true
    defer { loading = false }
    let previous = profile
    var next = restore ?? previous
    next.book = index
    let snapshot = next
    do {
      let list = try await Task.detached(priority: .userInitiated) {
        try Study.loadBook(index, in: snapshot)
      }.value
      guard previous == profile else { throw Failure.backup }
      if restore != nil {
        try await withCheckedThrowingContinuation {
          (continuation: CheckedContinuation<Void, Error>) in
          writer.async {
            do {
              if protect {
                try JSONEncoder().encode(previous).write(to: Study.recovery, options: .atomic)
              }
              try JSONEncoder().encode(snapshot).write(to: Study.file, options: .atomic)
              continuation.resume()
            } catch { continuation.resume(throwing: error) }
          }
        }
        profile = next
      } else {
        commit(next)
      }
      words = list
      now = Date()
      return true
    } catch {
      message = error.localizedDescription
      return false
    }
  }
  func flush() { writer.sync {} }
  var profile: Profile
  var showing = false
  var message: String?
  var now = Date()
  @ObservationIgnored private var voice: AVSpeechSynthesizer?
  func stopSpeech(release: Bool = false) {
    voice?.stopSpeaking(at: .immediate)
    if release { voice = nil }
  }
  init() throws {
    let file = Self.file
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    let saved =
      FileManager.default.fileExists(atPath: file.path)
      ? try Profile.read(file, counts: Self.counts) : Profile()
    words = try Self.loadBook(saved.book, in: saved)
    profile = saved
  }
  var book: Int { profile.book }

  var goal: Int { profile.goal }
  var shelf: Shelf { profile.shelves[book] }
  var round: Round { shelf.rounds[shelf.active] ?? Round(ids: []) }
  var remaining: Int { round.ids.count - round.index }
  var current: Int {
    round.ids.indices.contains(round.index) ? round.ids[round.index] : round.ids.last ?? 0
  }
  var today: Date { Calendar.current.startOfDay(for: now) }
  var day: Day { profile.days[today] ?? Day() }
  var due: Int {
    shelf.dueCount(at: now)
  }
  func readyCount(due: Int) -> Int {
    let fresh = min(max(0, goal - day.fresh), words.count - shelf.memory.count)
    return min(batch, due > 0 ? due : fresh)
  }
  @MainActor func refreshClock(home: Bool) async {
    while !Task.isCancelled {
      let date = Date()
      now = date
      guard let midnight = Calendar.current.dateInterval(of: .day, for: date)?.end else { return }
      let wake = home ? shelf.nextRefresh(after: date) : midnight
      do { try await Task.sleep(for: .seconds(max(0.1, wake.timeIntervalSinceNow))) } catch {
        return
      }
    }
  }
  var sprint: [Int] { shelf.sprint(count: words.count, allowance: goal - day.fresh, now: now) }
  var planned: [Int] {
    shelf.queue(count: words.count, limit: batch, newLimit: goal - day.fresh, now: now)
  }
  var batch = UserDefaults.standard.object(forKey: "batch") as? Int ?? 5 {
    didSet { UserDefaults.standard.set(batch, forKey: "batch") }
  }
  @discardableResult func commit(_ p: Profile) -> Bool {
    profile = p
    // Keep only the newest queued snapshot while an earlier write is in flight.
    let enqueue = lock.withLock {
      let empty = pendingSave == nil
      pendingSave = p
      return empty
    }
    guard enqueue else { return true }
    writer.async { [self] in
      guard
        let p = lock.withLock({ () -> Profile? in
          defer { pendingSave = nil }
          return pendingSave
        })
      else { return }
      do { try JSONEncoder().encode(p).write(to: Study.file, options: .atomic) } catch {
        DispatchQueue.main.async { [weak self] in self?.message = "进度未写入磁盘，请检查可用空间并导出备份。" }
      }
    }
    return true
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
  func randomGroup() -> [Int] {
    var ids = [Int]()
    while ids.count < min(batch, words.count) {
      let id = Int.random(in: words.indices)
      if !ids.contains(id) { ids.append(id) }
    }
    return ids
  }
  func startExercise(_ key: String) {
    guard !loading, !showing else { return }
    now = Date()
    switch key {
    case "short": begin(key, ids: sprint)
    case "spell", "listen", "quiz": begin(key, ids: randomGroup(), quiz: true)
    case "daily": go()
    default: break
    }
  }
  func go() {
    now = Date()
    if let key = shelf.unfinished.first {
      resume(key)
      return
    }
    let ids = planned
    let count = due
    begin("daily", ids: count > 0 ? Array(ids.prefix(count)) : ids.isEmpty ? randomGroup() : ids)
  }
  var typing: Bool { shelf.active == "spell" || shelf.active == "listen" }
  func submit(_ text: String) {
    guard typing, remaining > 0, round.pick == nil else { return }
    let result = words[current].accepts(text)
    answer(result, pick: result ? current : -1, typed: text)
  }
  func read() {
    guard remaining > 0 else { return }
    pronounce(current)
  }
  func pronounce(_ id: Int) {
    stopSpeech()
    let line = AVSpeechUtterance(string: words[id].en)
    line.voice = AVSpeechSynthesisVoice(
      language: (10...11).contains(book)
        || words[id].en.unicodeScalars.contains(where: { (0x3040...0x30ff).contains($0.value) })
        ? "ja-JP" : "en-US")
    if voice == nil { voice = AVSpeechSynthesizer() }
    voice?.speak(line)
  }
  func answer(_ good: Bool, pick: Int? = nil, typed: String? = nil) {
    guard remaining > 0, round.pick == nil, round.quiz ? pick != nil : round.revealed else {
      return
    }
    stopSpeech()
    now = Date()
    var next = profile
    var r = round
    next.record(current, ok: good, now: now)
    if !good { r.missed.append(current) }
    r.answer = typed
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
    r.answer = nil
    r.pick = nil
    r.revealed = false
    save(r)
  }
}
