import Foundation
import SQLite3

struct Word: Codable, Equatable {
  let en, phon, zh, sample, translation: String
}
struct Deck: Codable, Equatable {
  let name: String
  let words: [Word]
}
enum Library {
  static let catalog = [
    ("CET6_2", "大学英语六级"), ("CET4_3", "大学英语四级"), ("IELTS_3", "雅思核心词汇"),
    ("KaoYan_3", "考研英语"), ("TOEFL_3", "托福"), ("GRE_3", "GRE"),
    ("GMAT_3", "GMAT"), ("SAT_2", "SAT"), ("Level4_1", "英语专业四级"),
    ("Level8_1", "英语专业八级"), ("Goin", "日语五十音"), ("StdJp_Mid", "标准日本语 · 中级"),
  ]
  static func load(_ index: Int, url: URL) throws -> [Word] {
    let table = catalog[index].0
    var db: OpaquePointer?
    defer { sqlite3_close(db) }
    guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
      throw Failure.database
    }
    let fields: String
    switch table {
    case "Goin": fields = "hiragana,romaji,katakana,'',''"
    case "StdJp_Mid": fields = "headWord,hiragana,tranCN,pos,''"
    default: fields = "headWord,usphone,tranCN,sentence,sentenceCN"
    }
    var statement: OpaquePointer?
    defer { sqlite3_finalize(statement) }
    guard
      sqlite3_prepare_v2(
        db, "SELECT \(fields) FROM \(table) ORDER BY wordRank", -1, &statement, nil) == SQLITE_OK
    else { throw Failure.database }
    func text(_ i: Int32) -> String {
      guard let ptr = sqlite3_column_text(statement, i) else { return "" }
      return String(cString: ptr).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    var result = [Word]()
    var unique = Set<String>()
    while sqlite3_step(statement) == SQLITE_ROW {
      let term = text(0)
      let meaning = text(2)
      if !term.isEmpty && !meaning.isEmpty && unique.insert(term).inserted {
        result.append(
          Word(en: term, phon: text(1), zh: meaning, sample: text(3), translation: text(4)))
      }
    }
    guard sqlite3_errcode(db) == SQLITE_DONE, result.count >= 4 else { throw Failure.database }
    return result
  }
  static func imported(_ url: URL) throws -> Deck {
    guard try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0 < 10_000_000 else {
      throw Failure.format
    }
    var unique = Set<String>()
    var list = [Word]()
    let text = try String(contentsOf: url, encoding: .utf8).replacingOccurrences(
      of: "\u{feff}", with: "")
    for line in text.split(whereSeparator: { $0.isNewline }) {
      let columns = line.components(separatedBy: "\t").map {
        $0.trimmingCharacters(in: .whitespaces)
      }
      guard (2...5).contains(columns.count), !columns[0].isEmpty, !columns[1].isEmpty else {
        throw Failure.format
      }
      let c = columns + ["", "", ""]
      if unique.insert(c[0]).inserted {
        list.append(Word(en: c[0], phon: c[2], zh: c[1], sample: c[3], translation: c[4]))
      }
    }
    guard list.count >= 4 else { throw Failure.format }
    return Deck(name: url.deletingPathExtension().lastPathComponent, words: list)
  }
}
enum Failure: String, LocalizedError {
  case database = "无法读取内置词库，请重新安装。"
  case format = "请导入 UTF-8 制表符分隔文本，每行至少有单词和释义，至少 4 个不同单词，文件小于 10 MB。"
  case backup = "备份格式或版本不匹配，现有数据未覆盖。"
  var errorDescription: String? { rawValue }
}
struct Round: Codable, Equatable {
  var ids: [Int]
  var quiz = false, index = 0, revealed = false, pick: Int? = nil
  var missed = [Int]()
  var seed = Int.random(in: 0..<10000)
  func choices(count: Int) -> [Int] {
    let target = ids[min(index, ids.count - 1)]
    var generator = UInt64(seed + index)
    var choices = [Int]()
    while choices.count < 3 {
      generator = generator &* 1_664_525 &+ 1_013_904_223
      let id = Int(generator % UInt64(count))
      if id != target && !choices.contains(id) { choices.append(id) }
    }
    choices.insert(target, at: (seed + index * 3) % 4)
    return choices
  }
}
struct Memory: Codable, Equatable {
  var step: Int
  var due: Date
}
struct Shelf: Codable, Equatable {
  var saved = Set<Int>(), wrong = Set<Int>()
  var rounds = [String: Round](), active = ""
  // Older backups have no recency list. Preserve their active round first.
  var recent: [String]?
  var unfinished: [String] {
    let keys = [active] + (recent ?? []) + rounds.keys.sorted()
    var seen = Set<String>()
    return keys.filter { key in
      guard seen.insert(key).inserted, let r = rounds[key] else { return false }
      return r.index < r.ids.count
    }
  }
  mutating func select(_ key: String) {
    recent = [key] + unfinished.filter { $0 != key }
    active = key
  }
  func dueCount(at date: Date) -> Int { memory.values.filter { $0.due <= date }.count }
  func sprint(count: Int, allowance: Int, now: Date) -> [Int] {
    if let saved = rounds["short"], saved.index < saved.ids.count { return saved.ids }
    let reserved = Set(
      unfinished.flatMap { key -> [Int] in
        guard let r = rounds[key] else { return [] }
        return Array(r.ids.dropFirst(r.index))
      })
    let available = memory.filter { !reserved.contains($0.key) }
    let due = available.filter { $0.value.due <= now }.sorted { $0.value.due < $1.value.due }.map {
      $0.key
    }
    var ids = Array(due.prefix(3))
    let fresh = (0..<count).lazy.filter { memory[$0] == nil && !reserved.contains($0) }
    ids += fresh.prefix(min(3 - ids.count, max(0, allowance)))
    // Extra practice must not push a forgotten word past its ten-minute wait.
    let other = available.filter { $0.value.due > now && $0.value.step >= 0 }.sorted {
      $0.value.due < $1.value.due
    }
    ids += other.prefix(3 - ids.count).map { $0.key }
    return ids
  }
  var memory = [Int: Memory]()
  var pending: Round? {
    guard let r = rounds[active], r.index < r.ids.count else { return nil }
    return r
  }
  mutating func activate(_ key: String, ids: [Int], quiz: Bool) {
    select(key)
    if pending == nil || key == "retry" || (key.hasPrefix("list") && rounds[key]?.ids != ids) {
      rounds[key] = Round(ids: ids, quiz: quiz)
    }
  }
  func queue(count: Int, limit: Int, newLimit: Int, now: Date) -> [Int] {
    let due = memory.filter { $0.value.due <= now }.sorted { $0.value.due < $1.value.due }.prefix(
      limit
    ).map { $0.key }
    return due
      + (0..<count).lazy.filter { memory[$0] == nil }.prefix(
        min(limit - due.count, max(0, newLimit)))
  }
}
struct Day: Codable, Equatable {
  var accuracy: String {
    guard attempts > 0 else { return "—" }
    return String(format: "%.0f%%", 100 * Double(correct) / Double(attempts))
  }
  var seen = Set<String>(), fresh = 0, attempts = 0, correct = 0
}
struct Profile: Codable, Equatable {
  var version = 1, book = 0, style = 0, goal = 10
  var custom = [Deck]()
  var shelves = Library.catalog.map { _ in Shelf() }
  var days = [Date: Day]()
  var pinned = false
  var opacity = 1.0
  mutating func record(_ id: Int, ok: Bool, now: Date) {
    let day = Calendar.current.startOfDay(for: now)
    var d = days[day] ?? Day()
    let previous = shelves[book].memory[id]
    if previous == nil { d.fresh += 1 }
    d.attempts += 1
    d.seen.insert("\(book):\(id)")
    if ok { d.correct += 1 } else { shelves[book].wrong.insert(id) }
    let intervals = [1, 3, 7, 14, 30, 60]
    let step = ok ? min((previous?.step ?? -1) + 1, intervals.count - 1) : -1
    let due =
      ok
      ? Calendar.current.date(byAdding: .day, value: intervals[step], to: day)!
      : now.addingTimeInterval(600)
    shelves[book].memory[id] = Memory(step: step, due: due)
    days[day] = d
  }
  static func read(_ url: URL, counts: [Int]) throws -> Profile {
    let p = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: url))
    let sizes = counts + p.custom.map { $0.words.count }
    guard p.version == 1, sizes.count == p.shelves.count, sizes.indices.contains(p.book),
      (0...100).contains(p.goal), (0...2).contains(p.style), (0.5...1).contains(p.opacity)
    else { throw Failure.backup }
    for (n, s) in zip(sizes, p.shelves) {
      let range = 0..<n
      guard n >= 4, s.saved.allSatisfy(range.contains), s.wrong.allSatisfy(range.contains),
        s.memory.allSatisfy({ range.contains($0.key) && (-1...5).contains($0.value.step) })
      else { throw Failure.backup }
      for r in s.rounds.values {
        guard !r.ids.isEmpty, (0...r.ids.count).contains(r.index), r.ids.allSatisfy(range.contains),
          r.missed.allSatisfy(range.contains), (0..<10000).contains(r.seed)
        else { throw Failure.backup }
      }
    }
    return p
  }
}
