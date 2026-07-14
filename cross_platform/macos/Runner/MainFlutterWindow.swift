import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var recordingOverlayHost: RecordingOverlayWindowHost?
  private var recordingOverlayChannel: FlutterMethodChannel?
  private var recordingShortcutHost: MacOSRecordingShortcutHost?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    titleVisibility = .hidden
    titlebarAppearsTransparent = true
    styleMask.insert(.fullSizeContentView)
    minSize = NSSize(width: 860, height: 540)
    backgroundColor = NSColor(
      calibratedRed: 250.0 / 255.0,
      green: 250.0 / 255.0,
      blue: 249.0 / 255.0,
      alpha: 1
    )
    setContentSize(NSSize(width: 1080, height: 720))
    center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    recordingShortcutHost = MacOSRecordingShortcutHost(
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )

    let overlayHost = RecordingOverlayWindowHost()
    let overlayChannel = FlutterMethodChannel(
      name: "voice/overlay_host",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    overlayChannel.setMethodCallHandler { [weak overlayHost] call, result in
      guard let overlayHost else {
        result(FlutterError(code: "overlay_unavailable", message: nil, details: nil))
        return
      }
      let arguments = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "show":
        overlayHost.show(arguments: arguments)
        result(nil)
      case "update":
        overlayHost.update(arguments: arguments)
        result(nil)
      case "hide":
        overlayHost.hide()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    recordingOverlayHost = overlayHost
    recordingOverlayChannel = overlayChannel
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak overlayHost] in
      overlayHost?.prepare()
    }

    super.awakeFromNib()
  }
}

/// Native adapter for the application-layer recording shortcut contract. It
/// intentionally owns no transcription state; it only turns system key events
/// into start/stop/cancel lifecycle messages for Flutter.
private final class MacOSRecordingShortcutHost {
  private let channel: FlutterMethodChannel
  private let monitor = PushToTalkMonitor()
  private var sessionActive = false
  private var playSounds = false

  init(binaryMessenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "voice/recording_shortcuts",
      binaryMessenger: binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(code: "shortcut_unavailable", message: nil, details: nil))
        return
      }
      switch call.method {
      case "configure":
        let arguments = call.arguments as? [String: Any] ?? [:]
        self.monitor.rightCommandEnabled = arguments["rightCommand"] as? Bool ?? true
        self.monitor.functionKeyEnabled = arguments["functionKey"] as? Bool ?? false
        self.playSounds = arguments["playSounds"] as? Bool ?? false
        self.monitor.startMonitoring()
        result(nil)
      case "stopMonitoring":
        self.monitor.stopMonitoring()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    monitor.isSessionActive = { [weak self] in self?.sessionActive ?? false }
    monitor.onStart = { [weak self] in self?.emit(.start) }
    monitor.onStop = { [weak self] in self?.emit(.stop) }
    monitor.onCancel = { [weak self] in self?.emit(.cancel) }
  }

  deinit {
    monitor.stopMonitoring()
  }

  private func emit(_ event: RecordingShortcutEvent) {
    switch event {
    case .start:
      guard !sessionActive else { return }
      sessionActive = true
      if playSounds { NSSound(named: "Pop")?.play() }
    case .stop:
      guard sessionActive else { return }
      sessionActive = false
      if playSounds { NSSound(named: "Glass")?.play() }
    case .cancel:
      guard sessionActive else { return }
      sessionActive = false
    }
    channel.invokeMethod("event", arguments: ["type": event.rawValue])
  }
}

private enum RecordingShortcutEvent: String {
  case start
  case stop
  case cancel
}

/// Matches the original Voice Mac behavior: a 300 ms arm delay prevents normal
/// shortcuts from firing dictation, while a quick double tap locks hands-free
/// recording. Right Command is the safe default; Fn remains opt-in.
private final class PushToTalkMonitor {
  var onStart: () -> Void = {}
  var onStop: () -> Void = {}
  var onCancel: () -> Void = {}
  var isSessionActive: () -> Bool = { false }
  var functionKeyEnabled = false
  var rightCommandEnabled = true

  private enum TriggerKey: Equatable {
    case function
    case rightCommand
  }

  private var monitors: [Any] = []
  private var armTimer: Timer?
  private var activeKey: TriggerKey?
  private var pendingKey: TriggerKey?
  private var lastTap: (key: TriggerKey, at: Date)?

  private let armDelay: TimeInterval = 0.30
  private let doubleTapWindow: TimeInterval = 0.45
  private let rightCommandKeyCode: UInt16 = 54

  func startMonitoring() {
    stopMonitoring()
    let flagsGlobal = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) {
      [weak self] event in
      DispatchQueue.main.async { self?.handleFlags(event) }
    }
    let keysGlobal = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) {
      [weak self] event in
      DispatchQueue.main.async { self?.handleKeyDown(event) }
    }
    let flagsLocal = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) {
      [weak self] event in
      self?.handleFlags(event)
      return event
    }
    let keysLocal = NSEvent.addLocalMonitorForEvents(matching: .keyDown) {
      [weak self] event in
      self?.handleKeyDown(event)
      return event
    }
    monitors = [flagsGlobal, keysGlobal, flagsLocal, keysLocal].compactMap { $0 }
  }

  func stopMonitoring() {
    monitors.forEach(NSEvent.removeMonitor)
    monitors = []
    disarm()
  }

  private func handleFlags(_ event: NSEvent) {
    let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
    let pressed = pressedTrigger(event, flags: flags)

    if let key = activeKey {
      if !stillHeld(key, flags: flags) {
        activeKey = nil
        onStop()
      }
      return
    }

    if pressed != nil, isSessionActive() {
      disarm()
      lastTap = nil
      onStop()
      return
    }

    if let key = pressed {
      arm(key)
    } else if flags.isEmpty {
      keyWentUp()
    } else {
      disarm()
    }
  }

  private func pressedTrigger(
    _ event: NSEvent,
    flags: NSEvent.ModifierFlags
  ) -> TriggerKey? {
    if flags == .function, functionKeyEnabled { return .function }
    if flags == .command,
       event.keyCode == rightCommandKeyCode,
       rightCommandEnabled {
      return .rightCommand
    }
    return nil
  }

  private func stillHeld(
    _ key: TriggerKey,
    flags: NSEvent.ModifierFlags
  ) -> Bool {
    switch key {
    case .function:
      return flags.contains(.function)
    case .rightCommand:
      return flags.contains(.command)
    }
  }

  private func handleKeyDown(_ event: NSEvent) {
    if isSessionActive(), event.keyCode == 53 {
      activeKey = nil
      lastTap = nil
      onCancel()
      return
    }
    disarm()
    lastTap = nil
  }

  private func arm(_ key: TriggerKey) {
    guard pendingKey != key else { return }
    disarm()
    pendingKey = key
    armTimer = Timer.scheduledTimer(withTimeInterval: armDelay, repeats: false) {
      [weak self] _ in
      guard let self, let pending = self.pendingKey else { return }
      self.pendingKey = nil
      self.activeKey = pending
      self.onStart()
    }
  }

  private func keyWentUp() {
    let tapped = pendingKey
    disarm()
    guard let key = tapped else {
      lastTap = nil
      return
    }
    if let previous = lastTap,
       previous.key == key,
       Date().timeIntervalSince(previous.at) < doubleTapWindow {
      lastTap = nil
      onStart()
    } else {
      lastTap = (key, Date())
    }
  }

  private func disarm() {
    armTimer?.invalidate()
    armTimer = nil
    pendingKey = nil
  }
}

private final class RecordingOverlayWindowHost {
  private var panel: NSPanel?
  private var engine: FlutterEngine?
  private var contentChannel: FlutterMethodChannel?
  private var latestArguments: [String: Any] = [
    "preview": true,
    "audioLevel": 0.05,
    "partialTranscript": "",
  ]
  private var contentReady = false

  deinit {
    engine?.shutDownEngine()
  }

  func prepare() {
    prepareIfNeeded()
  }

  func show(arguments: [String: Any]) {
    latestArguments = arguments
    prepareIfNeeded()
    guard let panel else { return }
    position(panel)
    pushLatestContent()
    panel.orderFrontRegardless()
    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0.25
      panel.animator().alphaValue = 1
    }
    #if DEBUG
    NSLog("Voice overlay: show frame=%@ screen=%@", NSStringFromRect(panel.frame), panel.screen?.localizedName ?? "none")
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
      NSLog("Voice overlay: visible=%d alpha=%.2f occluded=%d", panel.isVisible, panel.alphaValue, panel.occlusionState.contains(.visible))
    }
    #endif
  }

  func update(arguments: [String: Any]) {
    latestArguments = arguments
    pushLatestContent()
  }

  func hide() {
    guard let panel else { return }
    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0.35
      panel.animator().alphaValue = 0
    } completionHandler: {
      panel.orderOut(nil)
    }
  }

  private func prepareIfNeeded() {
    guard panel == nil, let screen = NSScreen.main else { return }

    let project = FlutterDartProject()
    let overlayEngine = FlutterEngine(
      name: "voice.recording.overlay",
      project: project,
      allowHeadlessExecution: true
    )
    let controller = FlutterViewController(
      engine: overlayEngine,
      nibName: nil,
      bundle: nil
    )
    controller.backgroundColor = .clear
    guard overlayEngine.run(withEntrypoint: "overlayMain") else { return }
    #if DEBUG
    NSLog("Voice overlay: secondary Flutter engine started")
    #endif

    let overlayPanel = NSPanel(
      contentRect: overlayFrame(for: screen),
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    overlayPanel.contentViewController = controller
    overlayPanel.isOpaque = false
    overlayPanel.backgroundColor = .clear
    overlayPanel.hasShadow = false
    overlayPanel.level = .statusBar
    overlayPanel.ignoresMouseEvents = true
    overlayPanel.hidesOnDeactivate = false
    overlayPanel.collectionBehavior = [
      .canJoinAllSpaces,
      .stationary,
      .fullScreenAuxiliary,
    ]
    overlayPanel.alphaValue = 0

    let channel = FlutterMethodChannel(
      name: "voice/overlay_content",
      binaryMessenger: overlayEngine.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "ready" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.contentReady = true
      self?.pushLatestContent()
      #if DEBUG
      NSLog("Voice overlay: Flutter content ready")
      #endif
      result(nil)
    }

    engine = overlayEngine
    panel = overlayPanel
    contentChannel = channel
  }

  private func position(_ panel: NSPanel) {
    guard let screen = NSScreen.main else { return }
    panel.setFrame(overlayFrame(for: screen), display: true)
  }

  private func overlayFrame(for screen: NSScreen) -> NSRect {
    let height = min(420, screen.frame.height * 0.45)
    return NSRect(
      x: screen.frame.minX,
      y: screen.frame.minY,
      width: screen.frame.width,
      height: height
    )
  }

  private func pushLatestContent() {
    guard contentReady else { return }
    contentChannel?.invokeMethod("setData", arguments: latestArguments)
  }
}
