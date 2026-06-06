import SwiftUI
import AppKit

// MARK: - Root overlay view

struct MainOverlayView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var st = state

        Group {
            if state.isCompactMode {
                CompactBar()
            } else {
                FullPanel()
            }
        }
        .background(GlassBackground().opacity(state.settings.panelOpacity))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.09), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.5), radius: 24, y: 8)
        .sheet(isPresented: $st.showSettings) {
            SettingsView().environment(state)
        }
        .alert("Error", isPresented: Binding(
            get: { state.errorMessage != nil },
            set: { if !$0 { state.errorMessage = nil } }
        )) {
            Button("OK") { state.errorMessage = nil }
        } message: {
            Text(state.errorMessage ?? "")
        }
    }
}

// MARK: - Compact bar (collapsed mode)

private struct CompactBar: View {
    @Environment(AppState.self) private var state

    var body: some View {
        HStack(spacing: 10) {
            // Waveform icon
            Image(systemName: "waveform.and.mic")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(accentGradient)

            // Listening indicator
            if state.isCapturing {
                HStack(spacing: 4) {
                    PulsingDot()
                    Text("Listening")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.red)
                }
            } else {
                Text("MeetBuddy")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            // Quick ask field
            TextField("Ask…", text: Binding(
                get: { state.inputText },
                set: { state.inputText = $0 }
            ))
            .textFieldStyle(.plain)
            .font(.system(size: 11))
            .foregroundColor(.white)
            .frame(width: 140)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 7).fill(.white.opacity(0.08)))
            .onSubmit { Task { await state.sendMessage() } }

            // Expand
            IconBtn(icon: "arrow.up.left.and.arrow.down.right", tip: "Expand") {
                state.isCompactMode = false
                FloatingWindowManager.shared.rebuildMenu()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

// MARK: - Full panel

private struct FullPanel: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(spacing: 0) {
            TopBar()
            Divider().background(.white.opacity(0.07))

            HStack(spacing: 0) {
                // Left: transcript
                VStack(spacing: 0) {
                    PanelHeader(title: "TRANSCRIPT", icon: "waveform")
                    TranscriptPanel()
                }
                .frame(width: 250)

                Divider().background(.white.opacity(0.07))

                // Right: AI chat
                VStack(spacing: 0) {
                    PanelHeader(title: "AI ASSISTANT", icon: "sparkles")
                    ChatPanel()
                    Divider().background(.white.opacity(0.07))
                    InputBar().padding(12)
                }
            }
        }
    }
}

// MARK: - Top bar

private struct TopBar: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var st = state

        HStack(spacing: 8) {
            // Logo
            HStack(spacing: 6) {
                Image(systemName: "waveform.and.mic")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(accentGradient)
                Text("MeetBuddy")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
            }

            // Click-through badge
            if state.isClickThrough {
                Text("PASS-THROUGH")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.orange)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(.orange.opacity(0.18)))
            }

            Spacer()

            CaptureToggle()

            IconBtn(icon: "trash", tip: "Clear conversation") { state.clearConversation() }
            IconBtn(icon: "rectangle.compress.vertical", tip: "Compact mode") {
                state.isCompactMode = true
                FloatingWindowManager.shared.rebuildMenu()
            }
            IconBtn(icon: "eye.slash", tip: "Hide overlay (⌘⇧L)") {
                FloatingWindowManager.shared.hide()
            }
            IconBtn(icon: "gear", tip: "Settings") { st.showSettings = true }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

// MARK: - Capture toggle button

private struct CaptureToggle: View {
    @Environment(AppState.self) private var state
    @State private var pulse = false

    var body: some View {
        Button {
            Task {
                if state.isCapturing { state.stopCapture() }
                else { await state.startCapture() }
                FloatingWindowManager.shared.rebuildMenu()
            }
        } label: {
            HStack(spacing: 5) {
                ZStack {
                    if state.isCapturing {
                        Circle()
                            .fill(Color.red.opacity(0.3))
                            .frame(width: 13, height: 13)
                            .scaleEffect(pulse ? 1.5 : 1)
                            .opacity(pulse ? 0 : 1)
                            .animation(.easeOut(duration: 0.9).repeatForever(autoreverses: false), value: pulse)
                    }
                    Circle()
                        .fill(state.isCapturing ? Color.red : .gray.opacity(0.4))
                        .frame(width: 7, height: 7)
                }
                Text(state.isCapturing ? "Listening" : "Start")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(state.isCapturing ? .red : .gray)
            }
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 7).fill(state.isCapturing ? Color.red.opacity(0.1) : .white.opacity(0.06)))
        }
        .buttonStyle(.plain)
        .onAppear { pulse = true }
    }
}

// MARK: - Panel header

private struct PanelHeader: View {
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold)).foregroundColor(.blue.opacity(0.7))
            Text(title).font(.system(size: 9, weight: .semibold)).foregroundColor(.white.opacity(0.28)).kerning(1.2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(.white.opacity(0.025))
    }
}

// MARK: - Transcript panel

private struct TranscriptPanel: View {
    @Environment(AppState.self) private var state

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    if state.transcriptEntries.isEmpty {
                        Text(state.isCapturing ? "Listening for audio…" : "Press Start to capture audio")
                            .font(.system(size: 11)).foregroundColor(.white.opacity(0.2))
                            .padding(10)
                    }
                    ForEach(state.transcriptEntries) { entry in
                        TranscriptRow(entry: entry).id(entry.id)
                    }
                }
                .padding(10)
            }
            .onChange(of: state.transcriptEntries.count) {
                if let last = state.transcriptEntries.last {
                    withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }
}

private struct TranscriptRow: View {
    let entry: TranscriptEntry

    var body: some View {
        Text(entry.text)
            .font(.system(size: 11.5))
            .foregroundColor(entry.isFinal ? .white.opacity(0.82) : .white.opacity(0.32))
            .padding(.horizontal, 10).padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(entry.isFinal ? RoundedRectangle(cornerRadius: 7).fill(.white.opacity(0.04)) : nil)
    }
}

// MARK: - Chat panel

private struct ChatPanel: View {
    @Environment(AppState.self) private var state

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if state.messages.isEmpty { EmptyStateHint() }
                    ForEach(state.messages) { msg in
                        MessageRow(message: msg).id(msg.id)
                    }
                    if state.isProcessingAI { TypingDots().id("typing") }
                }
                .padding(12)
            }
            .onChange(of: state.messages.count) {
                withAnimation { proxy.scrollTo(state.messages.last?.id, anchor: .bottom) }
            }
            .onChange(of: state.isProcessingAI) {
                if state.isProcessingAI { withAnimation { proxy.scrollTo("typing", anchor: .bottom) } }
            }
        }
    }
}

private struct MessageRow: View {
    let message: Message
    @State private var showCopyConfirm = false
    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if isUser { Spacer(minLength: 30) }

            if !isUser {
                Image(systemName: "sparkles")
                    .font(.system(size: 9))
                    .foregroundColor(.blue)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(.blue.opacity(0.14)))
                    .padding(.top, 3)
            }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .font(.system(size: 12.5))
                    .foregroundColor(.white.opacity(isUser ? 1 : 0.9))
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(isUser ? Color.blue.opacity(0.28) : .white.opacity(0.07))
                    )
                    .textSelection(.enabled)

                // Copy button on AI responses
                if !isUser {
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(message.content, forType: .string)
                        showCopyConfirm = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { showCopyConfirm = false }
                    } label: {
                        Label(showCopyConfirm ? "Copied!" : "Copy", systemImage: showCopyConfirm ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(showCopyConfirm ? .green : .white.opacity(0.25))
                    }
                    .buttonStyle(.plain)
                }
            }

            if !isUser { Spacer(minLength: 30) }
        }
    }
}

private struct TypingDots: View {
    @State private var phase = 0
    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { i in
                Circle().fill(.blue.opacity(0.55)).frame(width: 6, height: 6)
                    .scaleEffect(phase == i ? 1.35 : 0.8)
                    .animation(.easeInOut(duration: 0.45).repeatForever().delay(Double(i) * 0.15), value: phase)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.07)))
        .onAppear { phase = 1 }
    }
}

private struct EmptyStateHint: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 24))
                .foregroundStyle(accentGradient)
            Text("Ask anything about your meeting")
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.25))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}

// MARK: - Input bar

private struct InputBar: View {
    @Environment(AppState.self) private var state
    @FocusState private var focused: Bool

    var body: some View {
        @Bindable var st = state
        HStack(spacing: 8) {
            // Clipboard shortcut
            Button {
                state.askFromClipboard()
                focused = true
            } label: {
                Image(systemName: "doc.on.clipboard")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.3))
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Paste clipboard as question")

            TextField("Ask AI…", text: $st.inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
                .foregroundColor(.white)
                .lineLimit(1...4)
                .focused($focused)
                .onSubmit { Task { await state.sendMessage() } }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 11).fill(.white.opacity(0.07))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(focused ? .blue.opacity(0.5) : .white.opacity(0.08), lineWidth: 1))
                )

            Button { Task { await state.sendMessage() } } label: {
                Image(systemName: state.isProcessingAI ? "ellipsis" : "arrow.up")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(sendEnabled ? AnyShapeStyle(accentGradient) : AnyShapeStyle(Color.white.opacity(0.1))))
            }
            .buttonStyle(.plain)
            .disabled(!sendEnabled)
        }
    }

    private var sendEnabled: Bool {
        !state.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !state.isProcessingAI
    }
}

// MARK: - Shared helpers

private let accentGradient = LinearGradient(
    colors: [.blue, Color(red: 0.55, green: 0.35, blue: 1)],
    startPoint: .topLeading, endPoint: .bottomTrailing
)

struct PulsingDot: View {
    @State private var pulse = false
    var body: some View {
        ZStack {
            Circle().fill(.red.opacity(0.3)).frame(width: 10, height: 10)
                .scaleEffect(pulse ? 1.6 : 1).opacity(pulse ? 0 : 1)
                .animation(.easeOut(duration: 0.9).repeatForever(autoreverses: false), value: pulse)
            Circle().fill(.red).frame(width: 6, height: 6)
        }
        .onAppear { pulse = true }
    }
}

struct IconBtn: View {
    let icon: String
    let tip: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.38))
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 7).fill(.white.opacity(0.06)))
        }
        .buttonStyle(.plain)
        .help(tip)
    }
}

// NSVisualEffectView for the glass background blur
struct GlassBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material     = .hudWindow
        v.blendingMode = .behindWindow
        v.state        = .active
        return v
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
