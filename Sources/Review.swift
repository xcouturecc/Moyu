import SwiftUI

struct ReviewOutlook: View {
  let shelf: Shelf
  let now: Date
  let accent: Color
  let review: () -> Void
  @State private var selected = 0
  @Environment(\.accessibilityReduceMotion) private var reduce
  var body: some View {
    let counts = shelf.forecast(at: now)
    let peak = max(1, counts.max() ?? 0)
    let due = shelf.dueCount(at: now)
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("本书复习计划").font(.headline)
        Spacer()
        if due > 0 {
          Button("复习到期词", action: review).buttonStyle(.bordered)
        }
      }
      HStack(alignment: .bottom, spacing: 3) {
        ForEach(0..<7, id: \.self) { i in
          let date = Calendar.current.date(byAdding: .day, value: i, to: now) ?? now
          let label = i == 0 ? "今天" : date.formatted(.dateTime.month(.defaultDigits).day())
          Button {
            withAnimation(reduce ? nil : .smooth(duration: 0.2)) { selected = i }
          } label: {
            VStack(spacing: 6) {
              Text(String(counts[i])).font(.callout.bold()).monospacedDigit()
              RoundedRectangle(cornerRadius: 5)
                .fill(
                  counts[i] == 0
                    ? Color.secondary.opacity(0.22) : accent.opacity(i == selected ? 1 : 0.45)
                )
                .frame(maxWidth: 36).frame(height: max(3, 60 * CGFloat(counts[i]) / CGFloat(peak)))
              Text(label).font(.caption).foregroundStyle(selected == i ? .primary : .secondary)
            }.lineLimit(1).minimumScaleFactor(0.6).frame(
              maxWidth: .infinity, minHeight: 110, alignment: .bottom
            )
            .padding(.vertical, 6)
            .background(
              accent.opacity(i == selected ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 10)
            )
            .contentShape(Rectangle())
          }.buttonStyle(.plain).accessibilityLabel("\(label)，\(counts[i]) 词")
            .accessibilityAddTraits(i == selected ? .isSelected : [])
        }
      }
      Text(
        selected == 0
          ? "今天共 \(counts[0]) 词（含逾期），当前可复习 \(due) 词" : "\(selected) 天后预计复习 \(counts[selected]) 词"
      )
      .font(.subheadline.monospacedDigit())
      Text("仅统计已安排的复习，答题后会更新。").font(.caption).foregroundStyle(.secondary)
    }
  }
}

// Keep the home layout local to each device, independent of learning backups.
enum Exercise: String, CaseIterable, Identifiable {
  case short, quiz, spell, listen
  var id: String { rawValue }
  var title: String {
    switch self {
    case .short: return "摸鱼一分钟"
    case .quiz: return "选择题"
    case .spell: return "拼写练习"
    case .listen: return "听写练习"
    }
  }
  var hint: String {
    switch self {
    case .short: return "随手练 3 词"
    case .quiz: return "看释义选词"
    case .spell: return "看释义拼写"
    case .listen: return "听发音写词"
    }
  }
  var symbol: String {
    switch self {
    case .short: return "bolt.fill"
    case .quiz: return "square.grid.2x2.fill"
    case .spell: return "keyboard"
    case .listen: return "headphones"
    }
  }
  var tone: Color {
    switch self {
    case .short: return Color(red: 0.19, green: 0.67, blue: 0.56)
    case .quiz: return .orange
    case .spell: return .blue
    case .listen: return .purple
    }
  }
}

struct OrderedExercises<Card: View>: View {
  @AppStorage("homeExerciseOrder") private var order = ""
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var target: Exercise?
  @ViewBuilder let card: (Exercise) -> Card

  private var items: [Exercise] {
    let decoded = order.split(separator: ",").compactMap { Exercise(rawValue: String($0)) }
    return decoded.count == Exercise.allCases.count && Set(decoded) == Set(Exercise.allCases)
      ? decoded : Exercise.allCases
  }
  private func move(_ item: Exercise, to destination: Exercise) {
    var next = items
    guard let i = next.firstIndex(of: item), let j = next.firstIndex(of: destination), i != j else {
      return
    }
    next.insert(next.remove(at: i), at: j)
    order = next.map(\.rawValue).joined(separator: ",")
  }
  var body: some View {
    ForEach(items) { item in
      card(item)
        .overlay(
          RoundedRectangle(cornerRadius: 18).stroke(
            item.tone.opacity(target == item ? 0.9 : 0), lineWidth: 2
          ).allowsHitTesting(false)
        )
        .draggable("moyu-exercise-" + item.id)
        .dropDestination(for: String.self) { values, _ in
          guard let source = items.first(where: { "moyu-exercise-" + $0.id == values.first }) else {
            return false
          }
          move(source, to: item)
          return true
        } isTargeted: { hovered in
          if hovered { target = item } else if target == item { target = nil }
        }
        .accessibilityHint("拖动可调整练习顺序")
        .accessibilityAction(named: "移到首位") { if let first = items.first { move(item, to: first) } }
    }.animation(reduce ? nil : .spring(duration: 0.32, bounce: 0.15), value: order)
  }
}
