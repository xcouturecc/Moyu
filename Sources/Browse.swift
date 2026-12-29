import SwiftUI

extension View {
  @ViewBuilder func utilityAction() -> some View {
    #if compiler(>=6.2)
      if #available(macOS 26, *) {
        self.buttonStyle(.plain).padding(.horizontal, 9).padding(.vertical, 4).glassEffect(
          .regular.interactive())
      } else {
        self.buttonStyle(.bordered)
      }
    #else
      self.buttonStyle(.bordered)
    #endif
  }
}

struct BrowseWords: View {
  let words: [Word]
  let shelf: Shelf
  let now: Date
  let batch: Int
  @Binding var scope: WordScope
  @Binding var saved: Set<Int>
  let show: (Int) -> Void
  let practice: ([Int]) -> Void
  @State private var search = ""
  @FocusState private var focused: Bool
  var body: some View {
    let ids = shelf.matching(words, query: search, scope: scope, now: now)
    VStack(spacing: 14) {
      TextField("搜索当前词书的单词、音标或释义", text: $search)
        .textFieldStyle(.roundedBorder).controlSize(.large).focused($focused)
      Picker("筛选", selection: $scope) {
        ForEach(WordScope.allCases, id: \.self) { Text($0.rawValue).tag($0) }
      }.labelsHidden().pickerStyle(.segmented)
      HStack {
        Text("共 \(ids.count) 词").foregroundStyle(.secondary).monospacedDigit()
        Spacer()
        if !ids.isEmpty {
          Button("练习前 \(min(batch, ids.count)) 词") { practice(Array(ids.prefix(batch))) }
            .buttonStyle(.borderedProminent)
        }
      }
      if ids.isEmpty {
        ContentUnavailableView("没有符合条件的词", systemImage: "magnifyingglass")
      } else {
        ScrollView {
          LazyVStack(spacing: 0) {
            ForEach(ids, id: \.self) { id in
              HStack(spacing: 14) {
                Button {
                  show(id)
                } label: {
                  HStack {
                    Text(words[id].en).font(.system(.title3, design: .serif)).fontWeight(.medium)
                    Text(words[id].zh).foregroundStyle(.secondary).lineLimit(2)
                    Spacer()
                  }.contentShape(Rectangle())
                }.buttonStyle(.plain)
                let isSaved = saved.contains(id)
                Button {
                  if isSaved { saved.remove(id) } else { saved.insert(id) }
                } label: {
                  Image(systemName: isSaved ? "star.fill" : "star").foregroundStyle(
                    isSaved ? orange : Color.secondary)
                }.buttonStyle(.plain).help(isSaved ? "取消收藏" : "收藏")
              }.padding(.vertical, 9)
              Divider()
            }
          }
        }.id(scope.rawValue + ":" + search)
      }
    }.onAppear { focused = true }
  }
}
