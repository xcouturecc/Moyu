import Foundation

extension Library {
  static func csv(_ text: String) throws -> [[String]] {
    var rows = [[String]]()
    var row = [String]()
    var value = ""
    var quoted = false
    var closed = false
    func field() throws {
      guard row.count < 5 else { throw Failure.format }
      row.append(value)
      value = ""
      closed = false
    }
    func end() throws {
      try field()
      if row.count > 1 || !row[0].isEmpty { rows.append(row) }
      row = []
    }
    for c in text {
      if quoted {
        if c == "\"" {
          quoted = false
          closed = true
        } else {
          value.append(c)
        }
      } else if c == "," {
        try field()
      } else if c.isNewline {
        try end()
      } else if c == "\"" && (closed || value.isEmpty) {
        if closed { value.append(c) }
        closed = false
        quoted = true
      } else {
        guard !closed && c != "\"" else { throw Failure.format }
        value.append(c)
      }
    }
    guard !quoted else { throw Failure.format }
    try end()
    return rows
  }

  static func imported(_ url: URL) throws -> Deck {
    guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size < 10_000_000
    else { throw Failure.format }
    let ext = url.pathExtension.lowercased()
    var name = url.deletingPathExtension().lastPathComponent
    var rows: [[String]]
    if ext == "json" {
      guard let deck = try? JSONDecoder().decode(Deck.self, from: Data(contentsOf: url)) else {
        throw Failure.deck
      }
      name = deck.name
      rows = deck.rows
    } else {
      var text = try String(contentsOf: url, encoding: .utf8)
      if text.first == "\u{feff}" { text.removeFirst() }
      if ext == "csv" {
        rows = try csv(text)
        if let first = rows.first {
          let header = first.prefix(2).map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
          if [["word", "meaning"], ["单词", "释义"], ["en", "zh"]].contains(header) {
            rows.removeFirst()
          }
        }
      } else {
        rows = text.split(whereSeparator: { $0.isNewline }).map { $0.components(separatedBy: "\t") }
      }
    }
    var unique = Set<String>()
    var words = [Word]()
    for row in rows {
      let c = row.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } + ["", "", ""]
      guard (2...5).contains(row.count), !c[0].isEmpty, !c[1].isEmpty else { throw Failure.format }
      if unique.insert(c[0]).inserted {
        words.append(Word(en: c[0], phon: c[2], zh: c[1], sample: c[3], translation: c[4]))
      }
    }
    guard words.count >= 4 else { throw Failure.format }
    return Deck(name: name, words: words, uid: UUID())
  }
}

extension Deck {
  var rows: [[String]] { words.map { [$0.en, $0.zh, $0.phon, $0.sample, $0.translation] } }
  func data(json: Bool) throws -> Data {
    if json { return try JSONEncoder().encode(Deck(name: name, words: words)) }
    let lines = rows.map { row in
      row.map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }.joined(
        separator: ",")
    }
    return Data(
      ("\u{feff}word,meaning,phonetic,example,translation\r\n" + lines.joined(separator: "\r\n"))
        .utf8)
  }
}
