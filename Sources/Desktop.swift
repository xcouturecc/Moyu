import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI

// Only register one explicit shortcut. No global keyboard monitoring.
final class Shortcut {
  static let keys = ["关闭", "⌃⌥M", "⌃⌥J", "⌃⌥K", "⌃⌥Space", "⌘⌥M", "⌘⌥J", "⌘⌥K"]
  private let codes = [
    0, kVK_ANSI_M, kVK_ANSI_J, kVK_ANSI_K, kVK_Space, kVK_ANSI_M, kVK_ANSI_J, kVK_ANSI_K,
  ]
  private var binding: EventHotKeyRef?
  private var handler: EventHandlerRef?
  private var serial: UInt32 = 0
  var toggle: (() -> Void)?
  init() {
    var event = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, evt, ptr in
        guard let ptr else { return OSStatus(eventNotHandledErr) }
        let shortcut = Unmanaged<Shortcut>.fromOpaque(ptr).takeUnretainedValue()
        var value = EventHotKeyID()
        guard
          GetEventParameter(
            evt, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &value) == noErr,
          value.signature == 0x4D6F_7975, value.id == shortcut.serial
        else { return OSStatus(eventNotHandledErr) }
        shortcut.toggle?()
        return noErr
      }, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &handler)
  }
  func set(_ i: Int) -> Bool {
    guard codes.indices.contains(i) else { return false }
    var replacement: EventHotKeyRef?
    if i != 0 {
      let mask = UInt32(optionKey | (i < 5 ? controlKey : cmdKey))
      let identifier = EventHotKeyID(signature: 0x4D6F_7975, id: serial &+ 1)
      guard handler != nil,
        RegisterEventHotKey(
          UInt32(codes[i]), mask, identifier, GetApplicationEventTarget(), 0, &replacement) == noErr
      else { return false }
    }
    if let binding { UnregisterEventHotKey(binding) }
    binding = replacement
    serial &+= 1
    return true
  }
  deinit {
    if let binding { UnregisterEventHotKey(binding) }
    if let handler { RemoveEventHandler(handler) }
  }
}

@MainActor final class Desktop: NSObject, ObservableObject {
  static let shared = Desktop()
  @Published var welcome =
    !FileManager.default.fileExists(atPath: Store.file.path)
    && !UserDefaults.standard.bool(forKey: "guideSeen")
  @Published var profile = Store.load()
  @Published var privateMode = false
  @Published var reminder = UserDefaults.standard.integer(forKey: "reminder14") {
    didSet {
      prefs.set(reminder, forKey: "reminder14")
      schedule()
    }
  }
  @Published var notice = ""
  @Published var automatic = UserDefaults.standard.bool(forKey: "automatic14") {
    didSet {
      prefs.set(automatic, forKey: "automatic14")
      scheduleUpdate()
    }
  }
  @Published var updating = false
  @Published var status = ""
  @Published var package: URL?
  var clock: Timer?
  var updateClock: Timer?
  var toast: NSPanel?
  var dismissToast: Task<Void, Never>?
  var menuOpen = false
  var sessionLocked = false

  enum Command { case today, quick, small, strip }
  @Published var command: Command?
  @Published var key = 0
  @Published var message = ""
  @Published var launch = false
  private var shortcut: Shortcut?
  weak var window: NSWindow?
  var reopen: (() -> Void)?
  static let corners = ["记住位置", "左上", "右上", "左下", "右下"]
  private var mode = "main"
  private var oneLine = false
  private var fullScreenTransition = false
  static let mainMinimum = NSSize(width: 780, height: 520)
  static let mainDefault = NSSize(width: 1040, height: 700)
  static let miniMinimum = NSSize(width: 380, height: 380)
  static let miniDefault = NSSize(width: 420, height: 380)
  func rememberResize(_ note: Notification) {
    guard let w = window, note.object as? NSWindow === w, !changing, !fullScreenTransition,
      !w.styleMask.contains(.fullScreen), !w.isMiniaturized
    else { return }
    var size = w.contentLayoutRect.size
    if oneLine { size.height = savedSize(mini: true).height }
    prefs.set(NSStringFromSize(size), forKey: "size-" + mode)
    moved(note)
  }
  func savedSize(mini: Bool) -> NSSize {
    let key = mini ? "size-mini" : "size-main"
    let standard = mini ? Self.miniDefault : Self.mainDefault
    guard let raw = prefs.string(forKey: key) else { return standard }
    let size = NSSizeFromString(raw)
    return size.width.isFinite && size.height.isFinite && size.width > 0 && size.height > 0
      ? size : standard
  }
  func transition(_ value: Bool) {
    fullScreenTransition = value
    if value {
      revision += 1
      changing = false
    }
  }
  private var changing = false
  private var revision = 0
  private var prefs: UserDefaults { .standard }
  func bind(_ w: NSWindow) {
    if window === w { return }
    window = w
    mode = "main"
    w.isMovableByWindowBackground = true
    if shortcut == nil {
      let hot = Shortcut()
      hot.toggle = { [weak self] in
        DispatchQueue.main.async {
          guard let self else { return }
          if self.privateMode { return }
          if NSApp.isActive && self.window?.isVisible == true
            && self.window?.isMiniaturized == false
          {
            NSApp.hide(nil)
          } else {
            self.present(.small)
          }
        }
      }
      shortcut = hot
      changeKey(prefs.object(forKey: "wakeKey") as? Int ?? 1)
    }
    refreshLogin()
    apply(mini: false, compact: false, corner: 0, pinned: false, opacity: 1)
  }
  func present(_ value: Command) {
    guard !privateMode else { return }
    command = value
    if window?.isVisible != true { reopen?() }
    window?.deminiaturize(nil)
    NSApp.unhide(nil)
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }
  func changeKey(_ new: Int) {
    guard key != new else { return }
    guard shortcut?.set(new) == true else {
      message = "快捷键注册失败，请选择其他组合。当前快捷键：" + Shortcut.keys[key]
      return
    }
    key = new
    prefs.set(new, forKey: "wakeKey")
    message = ""
  }
  func refreshLogin() {
    let status = SMAppService.mainApp.status
    launch = status == .enabled || status == .requiresApproval
    if status == .requiresApproval { message = "请在系统设置的登录项中允许 Moyu。" }
  }
  func setLogin(_ enabled: Bool) {
    message = ""
    do {
      if enabled {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
    } catch { message = error.localizedDescription }
    refreshLogin()
  }
  func moved(_ note: Notification) {
    guard !changing, !fullScreenTransition, let w = window, !w.styleMask.contains(.fullScreen),
      note.object as? NSWindow === w, !w.inLiveResize, !w.isMiniaturized
    else {
      return
    }
    prefs.set(
      NSStringFromPoint(NSPoint(x: w.frame.minX, y: w.frame.maxY)), forKey: "anchor-" + mode)
  }
  func apply(
    mini: Bool, compact: Bool, corner: Int, pinned: Bool, opacity: Double, quiz: Bool = false
  ) {
    guard let w = window else { return }
    guard !fullScreenTransition else { return }
    if w.styleMask.contains(.fullScreen) {
      if mini {
        transition(true)
        w.toggleFullScreen(nil)
      }
      return
    }
    oneLine = compact
    changing = true
    revision += 1
    let current = revision
    mode = mini ? "mini" : "main"
    w.level = mini && pinned ? .floating : .normal
    w.alphaValue = mini ? opacity : 1
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) { [weak self, weak w] in
      guard let self, let w, self.revision == current else { return }
      defer { self.changing = false }
      let point = self.prefs.string(forKey: "anchor-" + self.mode).map { NSPointFromString($0) }
      let screen =
        point.flatMap { pt in
          NSScreen.screens.first { $0.frame.contains(NSPoint(x: pt.x + 1, y: pt.y - 1)) }
        } ?? w.screen ?? NSScreen.main
      guard let area = screen?.visibleFrame else { return }
      guard !w.inLiveResize, !w.styleMask.contains(.fullScreen) else { return }
      let preferred = self.savedSize(mini: mini)
      let minimum = mini ? Self.miniMinimum : Self.mainMinimum
      let chrome = max(0, w.frame.height - w.contentLayoutRect.height)
      let height: CGFloat =
        compact ? 50 : max(preferred.height, mini && quiz ? 460 : minimum.height)
      let size = NSSize(
        width: min(area.width, max(minimum.width, preferred.width)),
        height: min(area.height, height + chrome))
      var x = point?.x ?? area.midX - size.width / 2
      var y = (point?.y ?? area.midY + size.height / 2) - size.height
      if mini && corner != 0 {
        x = corner % 2 == 1 ? area.minX + 12 : area.maxX - size.width - 12
        y = corner <= 2 ? area.maxY - size.height - 12 : area.minY + 12
      }
      x = max(area.minX, min(x, area.maxX - size.width))
      y = min(area.maxY - size.height, max(area.minY, y))
      w.setFrame(NSRect(origin: NSPoint(x: x.rounded(), y: y.rounded()), size: size), display: true)
    }
  }
}

struct WindowProbe: NSViewRepresentable {
  let attach: (NSWindow) -> Void
  func makeNSView(context: Context) -> NSView {
    let v = NSView()
    DispatchQueue.main.async { if let w = v.window { attach(w) } }
    return v
  }
  func updateNSView(_ view: NSView, context: Context) {}
}
