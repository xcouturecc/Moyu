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
    precondition(day.accuracy == "50%" && day.seen.count == 1 && Day().accuracy == "—")
    print("Checks passed")
  }
}
