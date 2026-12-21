import AVFoundation
import SwiftUI

struct Practice: View {
  @Environment(Study.self) var m
  @Environment(\.accessibilityReduceMotion) var reduce
  @Environment(\.scenePhase) var phase
  var body: some View {
    NavigationStack {
      Group {
        if m.remaining == 0 {
          ScrollView { result }
        } else {
          VStack(spacing: 18) {
            HStack {
              Text(books[m.book])
              Spacer()
              Text("\(m.round.index+1) / \(m.round.ids.count)")
            }.font(.subheadline).foregroundStyle(.secondary)
            ProgressView(value: Double(m.round.index + 1), total: Double(m.round.ids.count))
            ScrollView {
              if m.round.quiz { quiz } else { flashcard }
            }
            controls
          }.padding(20)
        }
      }
      .navigationTitle(m.remaining == 0 ? "本轮完成" : m.round.quiz ? "选择题" : "闪卡练习")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        if m.remaining > 0 {
          ToolbarItem(placement: .topBarLeading) { Button("暂停") { m.showing = false } }
          ToolbarItem(placement: .topBarTrailing) {
            let i = m.current
            let saved = m.shelf.saved.contains(i)
            Button(saved ? "取消收藏" : "收藏", systemImage: saved ? "star.fill" : "star") {
              if saved {
                m.change { $0.shelves[m.book].saved.remove(i) }
              } else {
                m.change { $0.shelves[m.book].saved.insert(i) }
              }
            }
          }
        }
      }
    }
    .studyError(m)
    .onDisappear { m.voice.stopSpeaking(at: .immediate) }
    .onChange(of: phase) { _, state in
      if state != .active { m.voice.stopSpeaking(at: .immediate) }
    }
    .overlay { if phase != .active { Color(uiColor: .systemBackground).ignoresSafeArea() } }
  }
  var flashcard: some View {
    let w = m.words[m.current]
    return VStack(spacing: 18) {
      Text(w.en).font(.system(size: 48, weight: .medium, design: .serif)).minimumScaleFactor(0.7)
      HStack {
        if !w.phon.isEmpty { Text("/" + w.phon + "/").foregroundStyle(.secondary) }
        Button("朗读", systemImage: "speaker.wave.2") { m.read() }.labelStyle(.iconOnly).frame(
          width: 44, height: 44)
      }
      if m.round.revealed {
        VStack(spacing: 13) {
          Text(w.zh).font(.title3.bold())
          Text(w.sample).font(.system(.title3, design: .serif))
          Text(w.translation).foregroundStyle(.secondary)
        }.transition(.opacity.combined(with: .offset(y: reduce ? 0 : 10)))
      }
    }.multilineTextAlignment(.center).padding(18).frame(maxWidth: .infinity, minHeight: 370)
      .background(
        Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 28))
  }
  var quiz: some View {
    VStack(spacing: 16) {
      Text(m.words[m.current].zh).font(.title2.bold()).padding(.vertical, 30)
      ForEach(0..<4, id: \.self) { index in
        let id = m.round.choices(count: m.words.count)[index]
        Button {
          m.answer(id == m.current, pick: id)
        } label: {
          HStack {
            Text(m.words[id].en).font(.title3)
            Spacer()
            if m.round.pick != nil {
              if id == m.current {
                Text("✓ 正确").foregroundStyle(jade)
              } else if id == m.round.pick {
                Text("× 错选").foregroundStyle(.red)
              }
            }
          }.padding().background(.quaternary, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain).allowsHitTesting(m.round.pick == nil)
      }
    }
  }
  @ViewBuilder var controls: some View {
    if m.round.quiz {
      if m.round.pick != nil { action("继续") { m.advance() } }
    } else if m.round.revealed {
      HStack {
        action("忘了", primary: false) { m.answer(false) }
        action("记住了") { m.answer(true) }
      }
    } else {
      action("显示释义") {
        var r = m.round
        r.revealed = true
        withAnimation(reduce ? nil : .easeOut(duration: 0.26)) { m.save(r) }
      }
    }
  }
  var result: some View {
    VStack(spacing: 20) {
      Image(systemName: "fish.fill").font(.largeTitle).foregroundStyle(jade)
      Text("答对 \(m.round.ids.count-m.round.missed.count) 词，待复习 \(m.round.missed.count) 词")
      ForEach(m.round.missed, id: \.self) { i in Text(m.words[i].en + "   " + m.words[i].zh) }
      if !m.round.missed.isEmpty { action("再练错词") { m.begin("retry", ids: m.round.missed) } }
      action("完成", primary: false) { m.showing = false }
    }.padding()
  }
  func action(_ title: String, primary: Bool = true, perform: @escaping () -> Void) -> some View {
    Button(action: perform) {
      Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 54)
        .foregroundStyle(primary ? Color.white : Color.primary)
        .background(primary ? ocean : jade.opacity(0.16), in: RoundedRectangle(cornerRadius: 17))
    }
  }
}
