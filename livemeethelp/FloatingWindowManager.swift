import AppKit
import SwiftUI
import Carbon

// sharingType = .none  → excluded from Zoom / Teams / Meet / QuickTime / screenshots
// level = .floating     → stays above normal windows without stealing focus
// activationPolicy = .accessory → no Dock icon, no App Switcher entry

@MainActor
final class FloatingWindowManager {

    static let shared = FloatingWindowManager()

    private(set) var panel: NSPanel?
    private(set) var appState = AppState()

    private var statusItem: NSStatusItem?
    private var hotKeyRef: EventHotKeyRef?

    // Saved frame key for UserDefaults
    private let frameKey = "MeetBuddy.panelFrame"

    private init() {}

    // MARK: - Setup

    func setup() {
        buildPanel()
        restoreOrPositionPanel()
        registerGlobalHotkey()

        if appState.settings.autoCapture {
            Task { await appState.startCapture() }
        }
    }

    // MARK: - Panel

    private func buildPanel() {
        let hosting = NSHostingView(
            rootView: MainOverlayView()
                .environment(appState)
                .preferredColorScheme(.dark)
        )

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 700, height: 500),
            styleMask: [
                .nonactivatingPanel,
                .titled,
                .resizable,
                .fullSizeContentView,
                .utilityWindow
            ],
            backing: .buffered,
            defer: false
        )

        panel.title                      = "MeetBuddy"
        panel.titlebarAppearsTransparent = true
        panel.titleVisibility            = .hidden
        panel.backgroundColor            = .clear
        panel.isOpaque                   = false
        panel.hasShadow                  = true
        panel.level                      = .floating
        panel.isFloatingPanel            = true
        panel.isMovableByWindowBackground = true
        panel.minSize                    = NSSize(width: 420, height: 300)

        // Stays visible across all Spaces and over full-screen apps
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

        // ── STEALTH: excluded from all screen capture / recording / sharing ──
        panel.sharingType = .none

        // Remove traffic-light buttons
        [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton]
            .forEach { panel.standardWindowButton($0)?.isHidden = true }

        // Save frame when the window is moved or resized
        NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,   object: panel, queue: .main
        ) { [weak self] _ in self?.saveFrame() }
        NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification, object: panel, queue: .main
        ) { [weak self] _ in self?.saveFrame() }

        panel.contentView = hosting
        self.panel = panel
    }

    // Restore last position, or default to top-right corner
    private func restoreOrPositionPanel() {
        guard let panel else { return }
        if let saved = UserDefaults.standard.string(forKey: frameKey),
           let frame = NSRectFromString(saved) as NSRect?,
           frame.size.width > 100,
           NSScreen.screens.contains(where: { NSIntersectionRect(frame, $0.visibleFrame).width > 50 }) {
            panel.setFrame(frame, display: false)
        } else {
            if let screen = NSScreen.main {
                let sf = screen.visibleFrame
                let pw = panel.frame.width, ph = panel.frame.height
                panel.setFrameOrigin(NSPoint(x: sf.maxX - pw - 20, y: sf.maxY - ph - 20))
            }
        }
        panel.makeKeyAndOrderFront(nil)
    }

    private func saveFrame() {
        guard let panel else { return }
        UserDefaults.standard.set(NSStringFromRect(panel.frame), forKey: frameKey)
    }

    // MARK: - Visibility

    func show() {
        panel?.makeKeyAndOrderFront(nil)
        rebuildMenu()
    }

    func hide() {
        panel?.orderOut(nil)
        rebuildMenu()
    }

    func toggle() {
        guard let panel else { return }
        if panel.isVisible { hide() } else { show() }
    }

    // Toggle click-through: makes overlay non-interactive so you can click apps underneath
    func setClickThrough(_ enabled: Bool) {
        appState.isClickThrough = enabled
        if enabled {
            panel?.ignoresMouseEvents = true
        } else {
            panel?.ignoresMouseEvents = false
        }
        rebuildMenu()
    }

    // Bump the window level above screen-saver when needed, or back to floating
    func setAlwaysOnTop(_ pinned: Bool) {
        panel?.level = pinned ? .screenSaver : .floating
        rebuildMenu()
    }

    // MARK: - Menu Bar

    func buildStatusBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "waveform.and.mic", accessibilityDescription: "MeetBuddy")
            button.image?.isTemplate = true
        }
        rebuildMenu()
    }

    // Rebuilt every time state changes so checkmarks stay accurate
    func rebuildMenu() {
        let menu = NSMenu()

        // ── Status indicator ──────────────────────────────────────────
        let statusTitle = appState.isCapturing ? "● Listening" : "○ Not listening"
        let statusItem  = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
        statusItem.isEnabled = false
        menu.addItem(statusItem)

        menu.addItem(.separator())

        // ── Capture ───────────────────────────────────────────────────
        let captureItem = NSMenuItem(
            title: appState.isCapturing ? "Stop Listening" : "Start Listening",
            action: #selector(AppDelegate.toggleCapture),
            keyEquivalent: ""
        )
        menu.addItem(captureItem)

        menu.addItem(.separator())

        // ── Overlay ───────────────────────────────────────────────────
        let isVisible = panel?.isVisible ?? false
        let showHideItem = NSMenuItem(
            title: isVisible ? "Hide Overlay" : "Show Overlay",
            action: #selector(AppDelegate.toggleOverlay),
            keyEquivalent: "l"
        )
        showHideItem.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(showHideItem)

        // Click-through
        let ctItem = NSMenuItem(
            title: "Click-Through Mode",
            action: #selector(AppDelegate.toggleClickThrough),
            keyEquivalent: ""
        )
        ctItem.state = appState.isClickThrough ? .on : .off
        menu.addItem(ctItem)

        // Compact mode
        let compactItem = NSMenuItem(
            title: "Compact Mode",
            action: #selector(AppDelegate.toggleCompact),
            keyEquivalent: ""
        )
        compactItem.state = appState.isCompactMode ? .on : .off
        menu.addItem(compactItem)

        menu.addItem(.separator())

        // ── Opacity submenu ───────────────────────────────────────────
        let opacityMenu = NSMenu()
        for pct in [40, 60, 80, 100] {
            let item = NSMenuItem(
                title: "\(pct)%",
                action: #selector(AppDelegate.setOpacity(_:)),
                keyEquivalent: ""
            )
            item.tag = pct
            item.state = (Int(appState.settings.panelOpacity * 100) == pct) ? .on : .off
            opacityMenu.addItem(item)
        }
        let opacityParent = NSMenuItem(title: "Opacity", action: nil, keyEquivalent: "")
        menu.addItem(opacityParent)
        menu.setSubmenu(opacityMenu, for: opacityParent)

        // ── AI Provider submenu ───────────────────────────────────────
        let providerMenu = NSMenu()
        for provider in AIProviderType.allCases {
            let item = NSMenuItem(
                title: provider.rawValue,
                action: #selector(AppDelegate.setProvider(_:)),
                keyEquivalent: ""
            )
            item.tag = AIProviderType.allCases.firstIndex(of: provider) ?? 0
            item.state = (appState.settings.selectedProvider == provider) ? .on : .off
            providerMenu.addItem(item)
        }
        let providerParent = NSMenuItem(
            title: "AI: \(appState.settings.selectedProvider.rawValue)",
            action: nil, keyEquivalent: ""
        )
        menu.addItem(providerParent)
        menu.setSubmenu(providerMenu, for: providerParent)

        menu.addItem(.separator())

        // ── Utilities ─────────────────────────────────────────────────
        let clipItem = NSMenuItem(
            title: "Ask AI: Clipboard Content",
            action: #selector(AppDelegate.askClipboard),
            keyEquivalent: ""
        )
        menu.addItem(clipItem)

        let clearItem = NSMenuItem(
            title: "Clear Conversation",
            action: #selector(AppDelegate.clearConversation),
            keyEquivalent: ""
        )
        menu.addItem(clearItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(
            title: "Settings…",
            action: #selector(AppDelegate.openSettings),
            keyEquivalent: ","
        )
        settingsItem.keyEquivalentModifierMask = .command
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        menu.addItem(withTitle: "Quit MeetBuddy",
                     action: #selector(NSApplication.terminate(_:)),
                     keyEquivalent: "q")

        self.statusItem?.menu = menu
    }

    // MARK: - Global Hotkey ⌘⇧L

    private func registerGlobalHotkey() {
        var id = EventHotKeyID()
        id.signature = fourCharCode("MBHK")
        id.id = 1

        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind:  OSType(kEventHotKeyPressed)
        )

        // Swift requires a literal closure for C function pointers
        InstallEventHandler(
            GetApplicationEventTarget(),
            { (_, event, _) -> OSStatus in
                var hkID = EventHotKeyID()
                GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &hkID
                )
                if hkID.id == 1 {
                    Task { @MainActor in FloatingWindowManager.shared.toggle() }
                }
                return noErr
            },
            1, &spec, nil, nil
        )

        RegisterEventHotKey(
            UInt32(kVK_ANSI_L), UInt32(cmdKey | shiftKey),
            id, GetApplicationEventTarget(), 0, &hotKeyRef
        )
    }
}

// MARK: - Helpers

private func fourCharCode(_ s: String) -> FourCharCode {
    var result: FourCharCode = 0
    for c in s.unicodeScalars.prefix(4) { result = (result << 8) + FourCharCode(c.value) }
    return result
}
