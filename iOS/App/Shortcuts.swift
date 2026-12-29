import AppIntents
import SwiftUI

@MainActor @Observable final class PracticeEntry {
  static let shared = PracticeEntry()
  var pending: String?
}

struct ResumeStudy: AppIntent {
  static let title: LocalizedStringResource = "继续今天的学习"
  static let openAppWhenRun = true
  @MainActor func perform() async throws -> some IntentResult {
    PracticeEntry.shared.pending = "daily"
    return .result()
  }
}

struct QuickStudy: AppIntent {
  static let title: LocalizedStringResource = "摸鱼一分钟"
  static let openAppWhenRun = true
  @MainActor func perform() async throws -> some IntentResult {
    PracticeEntry.shared.pending = "short"
    return .result()
  }
}

struct PracticeShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: ResumeStudy(), phrases: ["用 \(.applicationName) 继续学习"],
      shortTitle: "继续学习", systemImageName: "book.fill")
    AppShortcut(
      intent: QuickStudy(), phrases: ["用 \(.applicationName) 摸鱼一分钟"],
      shortTitle: "摸鱼一分钟", systemImageName: "bolt.fill")
  }
}
