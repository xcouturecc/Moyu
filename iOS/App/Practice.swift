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
              Text(m.books[m.book])
              Spacer()
              Text("\(m.round.index+1) / \(m.round.ids.count)").monospacedDigit()
                .contentTransition(reduce ? .identity : .numericText())
                .animation(reduce ? nil : .smooth(duration: 0.25), value: m.round.index)
            }.font(.subheadline).foregroundStyle(.secondary)
            ProgressView(value: Double(m.round.index + 1), total: Double(m.round.ids.count))
              .animation(reduce ? nil : .smooth(duration: 0.28), value: m.round.index)
            ScrollView {
              if m.typing { WritingCard() } else if m.round.quiz { quiz } else { flashcard }
            }.id(m.shelf.active + String(m.round.index))
            controls
          }.padding(20)
        }
      }
      .navigationTitle(m.remaining == 0 ? "本轮完成" : modes[m.shelf.active] ?? "闪卡练习")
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
            }.symbolEffect(.bounce, options: .nonRepeating, value: reduce ? false : saved)
          }
        }
      }
    }
    .studyError(m)
    .onDisappear { m.stopSpeech(release: true) }
    .onChange(of: phase) { _, state in
      if state != .active { m.stopSpeech(release: true) }
    }
    .previewPrivacy(phase)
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
    let choices = m.round.choices(count: m.words.count)
    return VStack(spacing: 16) {
      Text(m.words[m.current].zh).font(.title2.bold()).padding(.vertical, 30)
      ForEach(0..<4, id: \.self) { index in
        let id = choices[index]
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
      Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 40)
        .foregroundStyle(primary ? Color.white : Color.primary)
    }.glassAction(primary: primary)
  }
}

private struct WritingCard: View {
  @Environment(Study.self) var m
  @Environment(\.accessibilityReduceMotion) var reduce
  @State private var draft = ""
  @FocusState private var focused: Bool
  var body: some View {
    let word = m.words[m.current]
    let listening = m.shelf.active == "listen"
    let empty = draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    VStack(spacing: 18) {
      if listening {
        Button {
          m.read()
        } label: {
          Label("再听一次", systemImage: "speaker.wave.2.fill").font(.headline).padding(8)
        }.glassAction(primary: false)
      } else {
        Text(word.zh).font(.title2.bold()).multilineTextAlignment(.center)
      }
      if let pick = m.round.pick {
        let correct = pick == m.current
        Label(
          correct ? "回答正确" : "再记一次",
          systemImage: correct ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill"
        )
        .foregroundStyle(correct ? jade : Color.orange).font(.headline)
        if !correct, let answer = m.round.answer, !answer.isEmpty { Text("你的答案 · " + answer) }
        Text(word.en).font(.system(.largeTitle, design: .serif)).textSelection(.enabled)
        if listening { Text(word.zh) }
        if !word.sample.isEmpty { Text(word.sample).foregroundStyle(.secondary) }
        Button("朗读单词", systemImage: "speaker.wave.2") { m.read() }.frame(minHeight: 44)
      } else {
        TextField("输入单词", text: $draft)
          .autocorrectionDisabled().textInputAutocapitalization(.never)
          .multilineTextAlignment(.center).font(.title3).focused($focused)
          .submitLabel(.done).onSubmit { if !empty { submit(draft) } }
          .padding().background(.background, in: RoundedRectangle(cornerRadius: 16))
        HStack {
          Button("不会") { submit("") }.frame(minHeight: 44)
          Spacer()
          Button {
            submit(draft)
          } label: {
            Text("核对答案").padding(.horizontal, 12).frame(minHeight: 40)
          }
          .glassAction().disabled(empty)
        }
      }
    }.padding(20).frame(maxWidth: .infinity)
      .background(
        Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 26)
      )
      .onAppear {
        guard m.round.pick == nil else { return }
        focused = true
        if listening { m.read() }
      }
  }
  func submit(_ answer: String) {
    focused = false
    withAnimation(reduce ? nil : .smooth(duration: 0.22)) { m.submit(answer) }
  }
}
