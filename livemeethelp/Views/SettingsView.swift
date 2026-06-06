import SwiftUI

// MARK: - Settings sheet

struct SettingsView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    @State private var activeTab: Tab = .provider

    enum Tab: String, CaseIterable {
        case provider   = "AI Provider"
        case appearance = "Appearance"
        case advanced   = "Advanced"

        var icon: String {
            switch self {
            case .provider:   return "brain"
            case .appearance: return "paintbrush"
            case .advanced:   return "gearshape.2"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // ── Header ──────────────────────────────────────────────────
            HStack {
                Text("Settings")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Button {
                    state.saveSettings()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.5))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(.white.opacity(0.09)))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 13)

            Divider().background(.white.opacity(0.08))

            // ── Tab bar ──────────────────────────────────────────────────
            HStack(spacing: 4) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.spring(duration: 0.2)) { activeTab = tab }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: tab.icon).font(.system(size: 11))
                            Text(tab.rawValue).font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(activeTab == tab ? .white : .white.opacity(0.4))
                        .padding(.vertical, 7)
                        .padding(.horizontal, 11)
                        .background(
                            activeTab == tab
                                ? RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.white.opacity(0.1))
                                : nil
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)

            Divider().background(.white.opacity(0.08))

            // ── Content ──────────────────────────────────────────────────
            ScrollView {
                VStack(spacing: 14) {
                    switch activeTab {
                    case .provider:   ProviderTab()
                    case .appearance: AppearanceTab()
                    case .advanced:   AdvancedTab()
                    }
                }
                .padding(16)
            }

            Divider().background(.white.opacity(0.08))

            // ── Footer ───────────────────────────────────────────────────
            HStack {
                Spacer()
                Button {
                    state.saveSettings()
                    dismiss()
                } label: {
                    Text("Save & Close")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(LinearGradient(
                                    colors: [.blue, Color(red: 0.55, green: 0.35, blue: 1)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .background(
            ZStack {
                Color.black.opacity(0.88)
                GlassBackground()
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.09), lineWidth: 1)
        )
        .frame(width: 430, height: 500)
    }
}

// MARK: - Provider Tab

private struct ProviderTab: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var st = state

        VStack(spacing: 12) {
            // Provider selector
            SettingsCard(title: "PROVIDER") {
                VStack(spacing: 6) {
                    ForEach(AIProviderType.allCases) { provider in
                        ProviderRow(provider: provider, selected: st.settings.selectedProvider == provider) {
                            st.settings.selectedProvider = provider
                        }
                    }
                }
            }

            // Per-provider API config
            switch state.settings.selectedProvider {
            case .openAI:  OpenAIConfig()
            case .gemini:  GeminiConfig()
            case .claude:  ClaudeConfig()
            case .ollama:  OllamaConfig()
            }
        }
    }
}

private struct ProviderRow: View {
    let provider: AIProviderType
    let selected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: provider.icon)
                    .font(.system(size: 14))
                    .foregroundColor(selected ? .blue : .white.opacity(0.45))
                    .frame(width: 24)
                Text(provider.rawValue)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(selected ? .white : .white.opacity(0.6))
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(selected ? Color.blue.opacity(0.12) : Color.white.opacity(0.04))
            )
        }
        .buttonStyle(.plain)
    }
}

private struct OpenAIConfig: View {
    @Environment(AppState.self) private var state
    var body: some View {
        @Bindable var st = state
        SettingsCard(title: "OPENAI") {
            VStack(spacing: 10) {
                SecureRow(label: "API Key", placeholder: "sk-…",      text: $st.settings.openAIKey)
                PickerRow( label: "Model",   selection: $st.settings.openAIModel,
                           options: AIProviderType.openAI.defaultModels)
            }
        }
    }
}

private struct GeminiConfig: View {
    @Environment(AppState.self) private var state
    var body: some View {
        @Bindable var st = state
        SettingsCard(title: "GOOGLE GEMINI") {
            VStack(spacing: 10) {
                SecureRow(label: "API Key", placeholder: "AIza…",     text: $st.settings.geminiKey)
                PickerRow( label: "Model",   selection: $st.settings.geminiModel,
                           options: AIProviderType.gemini.defaultModels)
            }
        }
    }
}

private struct ClaudeConfig: View {
    @Environment(AppState.self) private var state
    var body: some View {
        @Bindable var st = state
        SettingsCard(title: "ANTHROPIC CLAUDE") {
            VStack(spacing: 10) {
                SecureRow(label: "API Key", placeholder: "sk-ant-…",  text: $st.settings.claudeKey)
                PickerRow( label: "Model",   selection: $st.settings.claudeModel,
                           options: AIProviderType.claude.defaultModels)
            }
        }
    }
}

private struct OllamaConfig: View {
    @Environment(AppState.self) private var state
    var body: some View {
        @Bindable var st = state
        SettingsCard(title: "OLLAMA (LOCAL)") {
            VStack(spacing: 10) {
                FieldRow(label: "Server URL", placeholder: "http://localhost:11434",
                         text: $st.settings.ollamaURL)
                FieldRow(label: "Model",      placeholder: "llama3.2",
                         text: $st.settings.ollamaModel)
            }
        }
    }
}

// MARK: - Appearance Tab

private struct AppearanceTab: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var st = state

        SettingsCard(title: "DISPLAY") {
            VStack(spacing: 14) {
                SliderRow(
                    label: "Font size",
                    value: $st.settings.fontSize,
                    range: 11...17,
                    format: { "\(Int($0))pt" }
                )
                SliderRow(
                    label: "Opacity",
                    value: $st.settings.panelOpacity,
                    range: 0.65...1.0,
                    format: { "\(Int($0 * 100))%" }
                )
            }
        }
    }
}

// MARK: - Advanced Tab

private struct AdvancedTab: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var st = state

        VStack(spacing: 14) {
            SettingsCard(title: "SYSTEM PROMPT") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Override the default assistant behaviour")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.35))

                    TextEditor(text: $st.settings.systemPrompt)
                        .font(.system(size: 11.5))
                        .foregroundColor(.white)
                        .scrollContentBackground(.hidden)
                        .frame(height: 90)
                        .padding(9)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .stroke(.white.opacity(0.09), lineWidth: 1)
                                )
                        )
                }
            }

            SettingsCard(title: "CAPTURE") {
                DarkToggle(
                    label: "Auto-start on launch",
                    subtitle: "Begin listening as soon as the app opens",
                    isOn: $st.settings.autoCapture
                )
            }

            SettingsCard(title: "PRIVACY") {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Window hidden from all screen shares", systemImage: "eye.slash")
                    Label("Audio processed locally via Apple Speech", systemImage: "lock.shield")
                    Label("API keys stored only in UserDefaults",   systemImage: "key")
                }
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.45))
                .labelStyle(.titleAndIcon)
            }
        }
    }
}

// MARK: - Reusable card container

struct SettingsCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(.white.opacity(0.35))
                .kerning(1.1)
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(.white.opacity(0.07), lineWidth: 1)
                )
        )
    }
}

private struct SecureRow: View {
    let label: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        LabeledRow(label: label) {
            SecureField(placeholder, text: $text)
                .textFieldStyle(DarkFieldStyle())
        }
    }
}

private struct FieldRow: View {
    let label: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        LabeledRow(label: label) {
            TextField(placeholder, text: $text)
                .textFieldStyle(DarkFieldStyle())
        }
    }
}

private struct PickerRow: View {
    let label: String
    @Binding var selection: String
    let options: [String]

    var body: some View {
        LabeledRow(label: label) {
            Picker("", selection: $selection) {
                ForEach(options, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            .tint(.blue)
        }
    }
}

private struct SliderRow: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let format: (Double) -> String

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Text(format(value))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .frame(width: 38, alignment: .trailing)
            }
            Slider(value: $value, in: range)
                .tint(.blue)
        }
    }
}

private struct DarkToggle: View {
    let label: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 12))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.38))
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .toggleStyle(.switch)
                .tint(.blue)
                .labelsHidden()
        }
    }
}

private struct LabeledRow<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 0) {
            Text(label)
                .font(.system(size: 11.5))
                .foregroundColor(.white.opacity(0.65))
                .frame(width: 82, alignment: .leading)
            content
        }
    }
}

struct DarkFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .font(.system(size: 11.5))
            .foregroundColor(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.white.opacity(0.07))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(.white.opacity(0.1), lineWidth: 1)
                    )
            )
    }
}
