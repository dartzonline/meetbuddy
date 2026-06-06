//
//  livemeethelpApp.swift
//  MeetBuddy
//

import SwiftUI
import AppKit

@main
struct livemeethelpApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        // No window scene — all UI lives in the floating NSPanel
        Settings { EmptyView() }
    }
}

// MARK: - App Delegate

final class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        // No Dock icon, no App Switcher entry
        NSApp.setActivationPolicy(.accessory)

        FloatingWindowManager.shared.setup()
        FloatingWindowManager.shared.buildStatusBarItem()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Menu Actions (targets for NSMenuItem)

    @objc func toggleOverlay() {
        FloatingWindowManager.shared.toggle()
        FloatingWindowManager.shared.rebuildMenu()
    }

    @objc func toggleCapture() {
        let state = FloatingWindowManager.shared.appState
        Task { @MainActor in
            if state.isCapturing { state.stopCapture() }
            else { await state.startCapture() }
            FloatingWindowManager.shared.rebuildMenu()
        }
    }

    @objc func toggleClickThrough() {
        let mgr = FloatingWindowManager.shared
        mgr.setClickThrough(!mgr.appState.isClickThrough)
    }

    @objc func toggleCompact() {
        let state = FloatingWindowManager.shared.appState
        state.isCompactMode.toggle()
        FloatingWindowManager.shared.rebuildMenu()
    }

    @objc func setOpacity(_ sender: NSMenuItem) {
        let pct = Double(sender.tag) / 100.0
        FloatingWindowManager.shared.appState.settings.panelOpacity = pct
        FloatingWindowManager.shared.appState.saveSettings()
        FloatingWindowManager.shared.rebuildMenu()
    }

    @objc func setProvider(_ sender: NSMenuItem) {
        let providers = AIProviderType.allCases
        guard sender.tag < providers.count else { return }
        FloatingWindowManager.shared.appState.settings.selectedProvider = providers[sender.tag]
        FloatingWindowManager.shared.appState.saveSettings()
        FloatingWindowManager.shared.rebuildMenu()
    }

    @objc func askClipboard() {
        FloatingWindowManager.shared.show()
        FloatingWindowManager.shared.appState.askFromClipboard()
    }

    @objc func clearConversation() {
        FloatingWindowManager.shared.appState.clearConversation()
    }

    @objc func openSettings() {
        FloatingWindowManager.shared.show()
        FloatingWindowManager.shared.appState.showSettings = true
    }
}
