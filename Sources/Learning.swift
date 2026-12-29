import Foundation
import SQLite3

struct Word: Codable, Equatable {
  let en, phon, zh, sample, translation: String
}
extension Word {
  func accepts(_ answer: String) -> Bool {
    func clean(_ s: String) -> String {
      s.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ").lowercased()
        .replacingOccurrences(of: "’", with: "'")
    }
    return !clean(answer).isEmpty && clean(answer) == clean(en)
  }
}
enum Pace: String, Codable, CaseIterable {
  case intensive = "加强"
  case standard = "标准"
  case relaxed = "舒缓"
  var days: [Int] {
    switch self {
    case .intensive: return [1, 2, 4, 7, 14, 30]
    case .standard: return [1, 3, 7, 14, 30, 60]
    case .relaxed: return [2, 5, 10, 20, 40, 90]
    }
  }
}
struct Deck: Codable, Equatable {
  var name: String
  let words: [Word]
  var uid: UUID? = nil
}
enum Library {
  // Word indices in both clients' saved profiles refer to the deduplicated bundled lists.
  static let counts = [1982, 2514, 3297, 3514, 3963, 5341, 2643, 3887, 530, 562, 104, 3561]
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

}
enum Failure: String, LocalizedError {
  case database = "无法读取内置词库，请重新安装。"
  case format = "请检查 CSV、TSV 或 JSON 词书格式，每行至少有单词和释义，至少 4 个不同单词，文件小于 10 MB。"
  case deck = "请选择单本 JSON 词书。整库备份请前往设置恢复。"
  case backup = "备份格式或版本不匹配，现有数据未覆盖。"
  var errorDescription: String? { rawValue }
}
struct Round: Codable, Equatable {
  var ids: [Int]
  var quiz = false, index = 0, revealed = false, pick: Int? = nil
  var answer: String?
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
  func dueCount(at date: Date) -> Int {
    memory.values.reduce(into: 0) { if $1.due <= date { $0 += 1 } }
  }
  func reviews(at now: Date) -> [Int] {
    memory.filter { $0.value.due <= now }.sorted {
      let a = $0.value
      let b = $1.value
      if (a.step < 0) != (b.step < 0) { return a.step < 0 }
      if a.due != b.due { return a.due < b.due }
      return $0.key < $1.key
    }.map { $0.key }
  }
  func sprint(count: Int, allowance: Int, now: Date) -> [Int] {
    if let saved = rounds["short"], saved.index < saved.ids.count { return saved.ids }
    let reserved = Set(
      unfinished.flatMap { key -> [Int] in
        guard let r = rounds[key] else { return [] }
        return Array(r.ids.dropFirst(r.index))
      })
    let available = memory.filter { !reserved.contains($0.key) }
    let due = reviews(at: now).filter { !reserved.contains($0) }
    var ids = Array(due.prefix(3))
    let fresh = (0..<count).lazy.filter { memory[$0] == nil && !reserved.contains($0) }
    ids += fresh.prefix(min(3 - ids.count, max(0, allowance)))
    // Extra practice must not push a forgotten word past its scheduled review.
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
    let due = Array(reviews(at: now).prefix(limit))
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
  var version = 2, book = 0, style = 0, goal = 10
  var custom = [Deck]()
  var shelves = Library.catalog.map { _ in Shelf() }
  var days = [Date: Day]()
  var pace: Pace?
  var retryMinutes: Int?
  var pinned = false
  var opacity = 1.0
  mutating func removeDeck(_ index: Int) {
    let offset = index - Library.catalog.count
    guard custom.indices.contains(offset) else { return }
    custom.remove(at: offset)
    shelves.remove(at: index)
    if book == index { book = 0 } else if book > index { book -= 1 }
  }
  func identifier(_ index: Int) -> String {
    if index < Library.catalog.count { return String(index) }
    return custom[index - Library.catalog.count].uid?.uuidString ?? String(index)
  }
  mutating func record(_ id: Int, ok: Bool, now: Date) {
    let day = Calendar.current.startOfDay(for: now)
    var d = days[day] ?? Day()
    let previous = shelves[book].memory[id]
    if previous == nil { d.fresh += 1 }
    d.attempts += 1
    d.seen.insert("\(identifier(book)):\(id)")
    if ok { d.correct += 1 } else { shelves[book].wrong.insert(id) }
    // Practice before the scheduled review counts towards accuracy only.
    days[day] = d
    if ok, let previous, previous.due > now { return }
    let intervals = (pace ?? .standard).days
    let step = ok ? min((previous?.step ?? -1) + 1, intervals.count - 1) : -1
    let due =
      ok
      ? Calendar.current.date(byAdding: .day, value: intervals[step], to: day)!
      : now.addingTimeInterval(Double(retryMinutes ?? 10) * 60)
    shelves[book].memory[id] = Memory(step: step, due: due)
  }
  static func read(_ url: URL, counts: [Int]) throws -> Profile {
    var p: Profile
    let data = try Data(contentsOf: url)
    do { p = try JSONDecoder().decode(Profile.self, from: data) } catch { throw Failure.backup }
    let sizes = counts + p.custom.map { $0.words.count }
    guard [5, 10, 20, 30].contains(p.retryMinutes ?? 10), (1...2).contains(p.version),
      sizes.count == p.shelves.count,
      sizes.indices.contains(p.book),
      (0...100).contains(p.goal), (0...2).contains(p.style), (0.5...1).contains(p.opacity)
    else { throw Failure.backup }
    if p.version == 1 {
      for i in p.custom.indices { p.custom[i].uid = UUID() }
      for date in Array(p.days.keys) {
        var day = p.days[date]!
        day.seen = Set(
          day.seen.map { key in
            let parts = key.split(separator: ":")
            guard parts.count == 2, let index = Int(parts[0]), sizes.indices.contains(index) else {
              return key
            }
            return p.identifier(index) + ":" + parts[1]
          })
        p.days[date] = day
      }
      p.version = 2
    }
    guard Set(p.custom.compactMap { $0.uid }).count == p.custom.count,
      p.custom.allSatisfy({ deck in deck.words.allSatisfy { !$0.en.isEmpty && !$0.zh.isEmpty } }),
      p.days.values.allSatisfy({
        (0...1_000_000_000).contains($0.attempts) && (0...$0.attempts).contains($0.correct)
          && (0...$0.attempts).contains($0.fresh)
      })
    else { throw Failure.backup }
    for (n, s) in zip(sizes, p.shelves) {
      let range = 0..<n
      guard n >= 4, s.saved.allSatisfy(range.contains), s.wrong.allSatisfy(range.contains),
        s.memory.allSatisfy({ range.contains($0.key) && (-1...5).contains($0.value.step) })
      else { throw Failure.backup }
      for (key, r) in s.rounds {
        let writing = key == "listen" || key == "spell"
        if writing && !r.quiz { throw Failure.backup }
        if let pick = r.pick {
          guard r.quiz, r.index < r.ids.count,
            range.contains(pick) || (writing && pick == -1)
          else { throw Failure.backup }
        }
        guard !r.ids.isEmpty, (0...r.ids.count).contains(r.index), r.ids.allSatisfy(range.contains),
          r.missed.allSatisfy(range.contains), (0..<10000).contains(r.seed)
        else { throw Failure.backup }
      }
    }
    return p
  }
}

extension Shelf {
  func menuWords(count: Int, allowance: Int, now: Date) -> [Int] {
    let reserved = Set(
      unfinished.flatMap { key -> [Int] in
        guard let r = rounds[key] else { return [] }
        return Array(r.ids.dropFirst(r.index))
      })
    var ids = reviews(at: now).filter { !reserved.contains($0) }
    ids += (0..<count).lazy.filter { memory[$0] == nil && !reserved.contains($0) }.prefix(
      max(0, allowance))
    return Array(ids.prefix(3))
  }
}

extension Profile {
  func lookup(_ raw: String, library: [Deck]) -> (Int, Int)? {
    lookup(raw, count: library.count, deck: { library[$0] })
  }
  func lookup(_ raw: String, count: Int, deck: (Int) -> Deck) -> (Int, Int)? {
    guard raw.utf8.count <= 512 else { return nil }
    let term = raw.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
    guard !term.isEmpty else { return nil }
    let indices = 0..<(count + custom.count)
    for b in [book] + indices.filter({ $0 != book }) where indices.contains(b) {
      let candidate = b < count ? deck(b) : custom[b - count]
      if let id = candidate.words.firstIndex(where: {
        $0.en.caseInsensitiveCompare(term) == .orderedSame
      }) {
        return (b, id)
      }
    }
    return nil
  }
}

enum Versions {
  static func newer(_ tag: String, than current: String) -> String? {
    guard tag.hasPrefix("v") else { return nil }
    let v = String(tag.dropFirst())
    let parts = v.split(separator: ".", omittingEmptySubsequences: false)
    guard (2...3).contains(parts.count),
      parts.allSatisfy({
        !$0.isEmpty && $0.count <= 5 && $0.allSatisfy { $0.isASCII && $0.isNumber }
      }), v.compare(current, options: .numeric) == .orderedDescending
    else { return nil }
    return v
  }
}

enum WordScope: String, CaseIterable {
  case all = "全部"
  case due = "到期"
  case new = "未学"
  case learned = "已学"
  case difficult = "待巩固"
}

extension Shelf {
  func matching(_ words: [Word], query: String, scope: WordScope, now: Date) -> [Int] {
    let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
    let ids = scope == .due ? reviews(at: now) : Array(words.indices)
    return ids.filter { i in
      switch scope {
      case .new: guard memory[i] == nil else { return false }
      case .learned: guard memory[i] != nil else { return false }
      case .difficult: guard memory[i]?.step == -1 else { return false }
      default: break
      }
      let word = words[i]
      return term.isEmpty || word.en.localizedCaseInsensitiveContains(term)
        || word.zh.localizedCaseInsensitiveContains(term)
        || word.phon.localizedCaseInsensitiveContains(term)
    }
  }

  // A single pass over scheduled words. Overdue reviews belong to the first bucket.
  func forecast(at date: Date, calendar: Calendar = .current) -> [Int] {
    let start = calendar.startOfDay(for: date)
    let ends = (1...7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    var buckets = Array(repeating: 0, count: 7)
    for m in memory.values {
      if let day = ends.firstIndex(where: { m.due < $0 }) { buckets[day] += 1 }
    }
    return buckets
  }

  func nextRefresh(after now: Date) -> Date {
    var wake =
      Calendar.current.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(3600)
    for item in memory.values where item.due > now && item.due < wake { wake = item.due }
    return wake
  }
}

extension Memory {
  var explanation: String {
    step < 0 ? "上次没记住，安排短时重练" : "第 \(step + 1) 阶段 · 按答题时的复习节奏安排"
  }
}

extension Profile {
  var bookNames: [String] { Library.catalog.map { $0.1 } + custom.map { $0.name } }
  func streak(at now: Date, calendar: Calendar = .current) -> Int {
    var day = calendar.startOfDay(for: now)
    if (days[day]?.attempts ?? 0) == 0 {
      guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
      day = yesterday
    }
    var count = 0
    while (days[day]?.attempts ?? 0) > 0 {
      count += 1
      guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
      day = previous
    }
    return count
  }
}
