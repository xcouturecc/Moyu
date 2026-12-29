import SwiftUI
import UserNotifications

struct ReminderSettings: View {
  @Environment(\.scenePhase) var phase
  @State private var time =
    Calendar.current.date(bySettingHour: 19, minute: 30, second: 0, of: Date()) ?? Date()
  @State private var enabled = false
  @State private var busy = true
  @State private var blocked = false
  @State private var error: String?
  private let center = UNUserNotificationCenter.current()
  private let key = "moyu.daily"
  var body: some View {
    Section {
      Toggle("每日学习提醒", isOn: Binding(get: { enabled }, set: { set($0, at: time) }))
      if enabled {
        DatePicker(
          "提醒时间", selection: Binding(get: { time }, set: { set(true, at: $0) }),
          displayedComponents: .hourAndMinute)
      }
      if blocked, let url = URL(string: UIApplication.openSettingsURLString) {
        Link("在系统设置中允许通知", destination: url)
      }
      if let error { Text(error).foregroundStyle(.orange) }
    } footer: {
      Text("使用系统本地通知，锁屏不显示单词和释义。")
    }.disabled(busy)
      .task(id: phase) {
        guard phase == .active else { return }
        await refresh()
      }
  }
  @MainActor private func refresh() async {
    let settings = await center.notificationSettings()
    let requests = await center.pendingNotificationRequests()
    let trigger = requests.first { $0.identifier == key }?.trigger as? UNCalendarNotificationTrigger
    blocked = settings.authorizationStatus == .denied
    enabled = trigger != nil
    if let date = trigger?.nextTriggerDate() { time = date }
    busy = false
  }
  private func set(_ value: Bool, at date: Date) {
    busy = true
    error = nil
    Task { @MainActor in
      do {
        if !value {
          center.removePendingNotificationRequests(withIdentifiers: [key])
        } else if try await center.requestAuthorization(options: [.alert, .sound]) {
          let content = UNMutableNotificationContent()
          content.title = "Moyu"
          content.body = "留一分钟，继续今天的练习。"
          content.sound = .default
          let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
          let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
          try await center.add(
            UNNotificationRequest(identifier: key, content: content, trigger: trigger))
        }
      } catch { self.error = error.localizedDescription }
      await refresh()
    }
  }
}
