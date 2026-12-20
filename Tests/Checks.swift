import Foundation

@main struct Checks {
  static func main() throws {
    let url = URL(fileURLWithPath: "Art/moyu.db")
    let decks = try Library.catalog.indices.map { try Library.load($0, url: url) }
    print("Loaded", decks.map { $0.count })
    let now = Date()
    var p = Profile()
    let n = decks[0].count
    precondition(p.shelves[0].queue(count: n, limit: 5, newLimit: 2, now: now) == [0, 1])
    p.record(0, ok: true, now: now)
    p.record(1, ok: false, now: now)
    precondition(
      p.shelves[0].queue(count: n, limit: 5, newLimit: 0, now: now.addingTimeInterval(601)) == [1])
    precondition(p.shelves[0].wrong.contains(1) && p.shelves[1].wrong.isEmpty)
    p.shelves[0].activate("daily", ids: [2, 3], quiz: false)
    p.shelves[0].rounds["daily"]?.index = 1
    p.shelves[0].activate("quick", ids: [3, 4], quiz: false)
    p.shelves[0].activate("daily", ids: [7], quiz: false)
    precondition(p.shelves[0].pending?.index == 1)
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: tmp) }
    try "a\t甲\nb\t乙\nc\t丙\nd\t丁".write(to: tmp, atomically: true, encoding: .utf8)
    p.custom.append(try Library.imported(tmp))
    p.shelves.append(Shelf())
    try JSONEncoder().encode(p).write(to: tmp)
    let copy = try Profile.read(tmp, counts: decks.map { $0.count })
    precondition(copy == p)
    for count in [4, 5, 6, n] {
      let answers = Round(ids: [0], quiz: true).choices(count: count)
      precondition(Set(answers).count == 4 && answers.contains(0))
    }
    p.shelves[0].wrong.insert(n)
    try JSONEncoder().encode(p).write(to: tmp)
    do {
      _ = try Profile.read(tmp, counts: decks.map { $0.count })
      fatalError("Invalid index accepted")
    } catch Failure.backup {}
    let old = try Profile.read(
      URL(fileURLWithPath: "Tests/profile-1.0.json"), counts: decks.map { $0.count })
    var s = old.shelves[0]
    precondition(s.saved.contains(2) && s.wrong.contains(1) && s.pending?.index == 2)
    let future = Date(timeIntervalSince1970: 1_700_300_000)
    let short = s.sprint(count: n, allowance: 1, now: future)
    precondition(short == [1, 0, 5])
    s.activate("short", ids: short, quiz: false)
    precondition(s.unfinished == ["short", "daily"])
    s.rounds["short"]?.index = 3
    precondition(s.unfinished == ["daily"])
    s.select("daily")
    precondition(s.pending?.ids[s.pending!.index] == 2)
    precondition(Shelf().sprint(count: n, allowance: 0, now: now).isEmpty)
    precondition(Shelf().sprint(count: 4, allowance: 2, now: now) == [0, 1])
    var stats = Profile()
    stats.record(0, ok: false, now: now)
    stats.record(0, ok: true, now: now)
    let day = stats.days.values.first!
    precondition(Versions.newer("v1.10", than: "1.9") == "1.10")
    precondition(Versions.newer("v1.4.1", than: "1.4") == "1.4.1")
    for tag in ["v1.3", "v1.4", "v1.5-beta", "v1.5/other", "v9..1", "v1.5?", "2.0"] {
      precondition(Versions.newer(tag, than: "1.4") == nil)
    }
    var menu = Shelf()
    menu.activate("daily", ids: [1, 2], quiz: false)
    menu.memory[3] = Memory(step: -1, due: now)
    menu.memory[4] = Memory(step: 0, due: now.addingTimeInterval(600))
    precondition(menu.menuWords(count: 7, allowance: 2, now: now) == [3, 0, 5])
    precondition(menu.menuWords(count: 7, allowance: 0, now: now) == [3])
    precondition(Shelf().menuWords(count: 7, allowance: 0, now: now).isEmpty)
    let library = decks.map { Deck(name: "Sample", words: $0) }
    var lookup = Profile()
    lookup.book = 1
    precondition(lookup.lookup(" " + decks[1][0].en.uppercased() + "! ", library: library)?.0 == 1)
    precondition(lookup.lookup("...", library: library) == nil)
    let phrase = Word(en: "It's fine", phon: "", zh: "没关系", sample: "", translation: "")
    precondition(
      phrase.accepts("  IT’S   Fine ") && !phrase.accepts("its fine") && !phrase.accepts(""))
    precondition(old.pace == nil && old.retryMinutes == nil)
    for pace in Pace.allCases {
      var trial = Profile()
      trial.pace = pace
      trial.retryMinutes = 20
      trial.record(0, ok: false, now: now)
      var date = trial.shelves[0].memory[0]!.due
      precondition(date.timeIntervalSince(now) == 1200)
      for interval in pace.days {
        trial.record(0, ok: true, now: date)
        let expected = Calendar.current.date(
          byAdding: .day, value: interval, to: Calendar.current.startOfDay(for: date))
        date = trial.shelves[0].memory[0]!.due
        precondition(date == expected)
      }
      trial.shelves[0].activate("spell", ids: [0, 1], quiz: true)
      trial.shelves[0].rounds["spell"]?.answer = "example"
      trial.shelves[0].rounds["spell"]?.pick = -1
      try JSONEncoder().encode(trial).write(to: tmp)
      let verified = try Profile.read(tmp, counts: decks.map { $0.count })
      precondition(verified == trial)
    }
    let csv = tmp.appendingPathExtension("csv")
    let json = tmp.appendingPathExtension("json")
    defer { for file in [csv, json] { try? FileManager.default.removeItem(at: file) } }
    let fixture =
      "\u{feff}word,meaning,phonetic,example,translation\r\na,甲,,\"say \"\"hello\"\",\r\nagain\",\r\nb,乙\r\nc,丙\r\nd,丁\r\na,重复"
    try Data(fixture.utf8).write(to: csv)
    let deck = try Library.imported(csv)
    precondition(deck.words.count == 4 && deck.words[0].sample == "say \"hello\",\r\nagain")
    for file in [csv, json] {
      try deck.data(json: file == json).write(to: file)
      let result = try Library.imported(file)
      precondition(result.words == deck.words && result.uid != deck.uid)
    }
    try Data((fixture + "\na,\"broken").utf8).write(to: csv)
    do {
      _ = try Library.imported(csv)
      fatalError("Broken CSV accepted")
    } catch Failure.format {}
    do {
      _ = try Profile.read(json, counts: decks.map { $0.count })
      fatalError("Deck accepted as backup")
    } catch Failure.backup {}
    var legacy = Profile()
    legacy.version = 1
    legacy.custom = [deck, deck]
    legacy.shelves += [Shelf(), Shelf()]
    legacy.book = decks.count + 1
    legacy.custom[0].uid = nil
    legacy.custom[1].uid = nil
    legacy.record(0, ok: false, now: now)
    legacy.shelves[legacy.book].saved.insert(2)
    try JSONEncoder().encode(legacy).write(to: json)
    do {
      _ = try Library.imported(json)
      fatalError("Backup accepted as deck")
    } catch Failure.deck {}
    var migrated = try Profile.read(json, counts: decks.map { $0.count })
    precondition(migrated.version == 2 && migrated.custom[0].uid != migrated.custom[1].uid)
    migrated.removeDeck(decks.count)
    precondition(migrated.book == decks.count && migrated.shelves[migrated.book].saved.contains(2))
    let wait = migrated.shelves[migrated.book].memory[0]!
    migrated.record(0, ok: true, now: now)
    precondition(migrated.shelves[migrated.book].memory[0] == wait)
    precondition(migrated.days.values.first!.seen.count == 1)
    migrated.record(0, ok: true, now: wait.due)
    precondition(migrated.shelves[migrated.book].memory[0]?.step == 0)
    var schedule = Shelf()
    schedule.memory = [
      0: Memory(step: 3, due: now.addingTimeInterval(-7200)), 1: Memory(step: -1, due: now),
    ]
    precondition(schedule.sprint(count: 4, allowance: 0, now: now) == [1, 0])
    precondition(schedule.queue(count: 4, limit: 1, newLimit: 0, now: now) == [1])
    for (i, words) in decks.enumerated() {
      let exported = Deck(name: Library.catalog[i].1, words: words)
      for file in [csv, json] {
        try exported.data(json: file == json).write(to: file)
        let result = try Library.imported(file)
        precondition(result.words == words)
      }
    }
    precondition(day.accuracy == "50%" && day.seen.count == 1 && Day().accuracy == "—")
    print("Checks passed")
  }
}
