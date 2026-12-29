import SwiftUI
import UniformTypeIdentifiers

struct BrowseDictionary: View {
  @Environment(Study.self) var m
  @State private var scope = WordScope.all
  @State private var query = ""
  var body: some View {
    let words = m.words
    let ids = m.shelf.matching(words, query: query, scope: scope, now: m.now)
    List {
      Section {
        Picker("学习状态", selection: $scope) {
          ForEach(WordScope.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
        if !ids.isEmpty {
          Button("练习前 \(min(ids.count, m.batch)) 词") {
            m.begin("listSearch", ids: Array(ids.prefix(m.batch)))
          }
        }
      }
      Section("共 \(ids.count) 词") {
        if ids.isEmpty { Text("试试其他关键词或筛选条件").foregroundStyle(.secondary) }
        ForEach(ids, id: \.self) { id in
          NavigationLink {
            WordDetail(id: id)
          } label: {
            VStack(alignment: .leading, spacing: 4) {
              Text(words[id].en).font(.system(.title3, design: .serif))
              Text(words[id].zh).foregroundStyle(.secondary).lineLimit(2)
            }
          }
        }
      }
    }.navigationTitle("本书查词").navigationBarTitleDisplayMode(.inline)
      .searchable(text: $query, prompt: "单词、音标或释义")
  }
}

private struct DeckFile: FileDocument {
  static var readableContentTypes: [UTType] { [.json, .commaSeparatedText] }
  let data: Data
  init(data: Data) { self.data = data }
  init(configuration: ReadConfiguration) throws {
    guard let data = configuration.file.regularFileContents else { throw Failure.format }
    self.data = data
  }
  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: data)
  }
}

struct DeckLibrary: View {
  @Environment(Study.self) var m
  @Binding var tab: Int
  @State private var importing = false
  @State private var draft: Deck?
  @State private var name = ""
  @State private var editing: Int?
  @State private var deleting: Int?
  @State private var exporting = false
  @State private var output: DeckFile?
  @State private var json = false
  @State private var busy = false
  var body: some View {
    Section {
      Button {
        importing = true
      } label: {
        Label("导入词书", systemImage: "square.and.arrow.down")
      }
      .disabled(busy)
      Menu("导出当前词书") {
        Button("CSV 表格") { export(false) }
        Button("JSON 词书") { export(true) }
      }
      if busy { ProgressView("处理词书…") }
    } footer: {
      Text("支持 CSV、TSV、制表符分隔的 TXT 和 Moyu 单本 JSON。前两列为单词和释义，至少 4 个不同词条，文件小于 10 MB。")
    }
    .fileImporter(
      isPresented: $importing,
      allowedContentTypes: [.commaSeparatedText, .tabSeparatedText, .plainText, .json]
    ) { result in
      guard case .success(let url) = result else {
        if case .failure(let error) = result { m.message = error.localizedDescription }
        return
      }
      busy = true
      Task {
        defer { busy = false }
        do {
          let deck = try await Task.detached(priority: .userInitiated) {
            let granted = url.startAccessingSecurityScopedResource()
            defer { if granted { url.stopAccessingSecurityScopedResource() } }
            return try Library.imported(url)
          }.value
          editing = nil
          name = deck.name
          draft = deck
        } catch { m.message = error.localizedDescription }
      }
    }
    .fileExporter(
      isPresented: $exporting, document: output,
      contentType: json ? .json : .commaSeparatedText,
      defaultFilename: m.books[m.book].replacingOccurrences(of: "/", with: "-")
    ) { result in
      output = nil
      if case .failure(let error) = result { m.message = error.localizedDescription }
    }
    .sheet(isPresented: Binding(get: { draft != nil }, set: { if !$0 { draft = nil } })) {
      if let deck = draft {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let duplicate = m.books.indices.contains { $0 != editing && m.books[$0] == title }
        NavigationStack {
          Form {
            Section("词书名称") {
              TextField("名称", text: $name)
              if duplicate { Text("名称已使用，请换一个名称").foregroundStyle(.orange) }
            }
            Section("共 \(deck.words.count) 词 · 预览") {
              ForEach(Array(deck.words.prefix(5)), id: \.en) { word in
                LabeledContent(word.en, value: word.zh)
              }
            }
          }.navigationTitle(editing == nil ? "导入词书" : "重命名")
            .toolbar {
              ToolbarItem(placement: .cancellationAction) { Button("取消") { draft = nil } }
              ToolbarItem(placement: .confirmationAction) {
                Button(editing == nil ? "导入并使用" : "保存") {
                  var next = m.profile
                  var copy = deck
                  copy.name = title
                  if let editing {
                    next.custom[editing - Study.counts.count] = copy
                  } else {
                    next.custom.append(copy)
                    next.shelves.append(Shelf())
                    next.book = next.shelves.count - 1
                  }
                  let activate = editing == nil
                  draft = nil
                  Task { if await m.select(next.book, restore: next), activate { tab = 0 } }
                }.disabled(title.isEmpty || duplicate)
              }
            }
        }
      }
    }
    if !m.profile.custom.isEmpty {
      Section("自定义词书") {
        ForEach(Study.counts.count..<m.profile.shelves.count, id: \.self) { i in
          row(i, count: m.profile.custom[i - Study.counts.count].words.count)
            .swipeActions {
              Button("删除", role: .destructive) { deleting = i }
              Button("重命名") {
                editing = i
                name = m.books[i]
                draft = m.profile.custom[i - Study.counts.count]
              }.tint(jade)
            }
        }
      }
      .alert(
        "删除自定义词书？",
        isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
        presenting: deleting
      ) { index in
        Button("取消", role: .cancel) {}
        Button("删除", role: .destructive) {
          var next = m.profile
          next.removeDeck(index)
          Task { _ = await m.select(next.book, restore: next, protect: true) }
        }
      } message: { i in
        Text("删除「\(m.books[i])」的进度、收藏和错词。历史统计保留，删除前会保存一份可恢复的副本。")
      }
    }
    Section("离线词书") {
      ForEach(Study.counts.indices, id: \.self) { i in row(i, count: Study.counts[i]) }
    }
  }
  func row(_ i: Int, count: Int) -> some View {
    Button {
      Task { if await m.select(i) { tab = 0 } }
    } label: {
      HStack {
        VStack(alignment: .leading, spacing: 5) {
          Text(m.books[i]).foregroundStyle(.primary)
          Text("已学 \(m.profile.shelves[i].memory.count) / \(count) 词").font(.caption)
            .foregroundStyle(.secondary)
        }
        Spacer()
        if i == m.book { Image(systemName: "checkmark.circle.fill") }
      }.frame(minHeight: 44)
    }
  }
  func export(_ asJSON: Bool) {
    let deck = Deck(name: m.books[m.book], words: m.words)
    json = asJSON
    busy = true
    Task {
      defer { busy = false }
      do {
        let data = try await Task.detached { try deck.data(json: asJSON) }.value
        output = DeckFile(data: data)
        exporting = true
      } catch { m.message = error.localizedDescription }
    }
  }
}
