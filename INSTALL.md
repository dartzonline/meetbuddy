# LiveMeetHelp — Installation & Developer Guide

> A stealth AI meeting assistant for macOS (Intel & Apple Silicon).  
> Hidden from all screen shares and recordings. Always listening. Always helpful.

---

## Table of Contents

1. [Requirements](#1-requirements)
2. [Get the Code](#2-get-the-code)
3. [Open in Xcode](#3-open-in-xcode)
4. [Configure Signing](#4-configure-signing)
5. [Build & Run](#5-build--run)
6. [First-Run Permissions](#6-first-run-permissions)
7. [Set Up an AI Provider](#7-set-up-an-ai-provider)
8. [Using the App](#8-using-the-app)
9. [Install on a Personal Mac (no Xcode)](#9-install-on-a-personal-mac-no-xcode)
10. [Architecture Overview](#10-architecture-overview)
11. [Adding a New AI Provider](#11-adding-a-new-ai-provider)
12. [Troubleshooting](#12-troubleshooting)

---

## 1. Requirements

| Item | Minimum |
|------|---------|
| macOS | **Sequoia 15** or later (ScreenCaptureKit system audio requires macOS 13+; this project targets 14+) |
| Xcode | **16.0** or later |
| Apple Silicon **or** Intel Mac | Both architectures supported |
| Internet access | Required for hosted AI providers (OpenAI / Gemini / Claude). Not required for Ollama. |

---

## 2. Get the Code

If you cloned the repo already, skip this step.

```bash
# Clone via HTTPS
git clone https://github.com/YOUR_USERNAME/livemeethelp.git

# — or — copy the project folder to your machine
```

---

## 3. Open in Xcode

```bash
cd livemeethelp
open livemeethelp.xcodeproj
```

Xcode will open the project. Wait for the **Swift Package Index** to resolve (it may show a spinner in the toolbar — there are no external packages here, so it resolves immediately).

---

## 4. Configure Signing

LiveMeetHelp uses **Sign to Run Locally** by default, which is fine for personal use on your own Mac without a paid Apple Developer account.

### Option A — No Developer Account (personal use only)

1. Select the **livemeethelp** project in the Project Navigator.
2. Select the **livemeethelp** target.
3. Go to **Signing & Capabilities**.
4. Set **Team** to *None* and **Signing Certificate** to *Sign to Run Locally*.

> This lets you run the app on the Mac you build on. The app will not be notarised and cannot be distributed to others this way.

### Option B — Paid Developer Account (distribute to others)

1. In **Signing & Capabilities**, set **Team** to your Apple Developer team.
2. Make sure **Automatically manage signing** is checked.
3. Xcode will generate a provisioning profile automatically.

---

## 5. Build & Run

### From Xcode

1. Select the **livemeethelp** scheme in the toolbar (next to the Run button).
2. Select **My Mac** as the destination.
3. Press **⌘R** (or click the ▶ Run button).

The app will build and launch. Because it runs as an *accessory app*, **no window opens automatically** — look for the waveform icon (〰) in your **menu bar**.

### From the terminal

```bash
cd livemeethelp

# Point to your Xcode installation if needed
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer

xcodebuild \
  -scheme livemeethelp \
  -destination 'platform=macOS' \
  -configuration Debug \
  build
```

The compiled `.app` bundle is placed at:
```
~/Library/Developer/Xcode/DerivedData/livemeethelp-*/Build/Products/Debug/livemeethelp.app
```

---

## 6. First-Run Permissions

macOS will present two permission prompts the first time you press **Start**:

### Screen Recording
> *"livemeethelp" would like to record this computer's screen.*

- Click **Open System Settings**.
- Toggle **livemeethelp** on under **Privacy & Security → Screen Recording**.
- Re-launch the app (required after granting this permission).

### Speech Recognition
> *"livemeethelp" would like to use Speech Recognition.*

- Click **OK** to allow.
- No re-launch required.

Both permissions are stored in `System Settings → Privacy & Security`. You can revoke them at any time.

---

## 7. Set Up an AI Provider

Click the **gear icon** in the top-right corner of the panel (or select *Settings* from the menu-bar icon) to open Settings.

### ChatGPT (OpenAI)
1. Go to [platform.openai.com/api-keys](https://platform.openai.com/api-keys).
2. Create a new secret key (starts with `sk-`).
3. Paste it into **Settings → AI Provider → OpenAI → API Key**.
4. Choose a model (default: `gpt-4o`).

### Gemini (Google)
1. Go to [aistudio.google.com/app/apikey](https://aistudio.google.com/app/apikey).
2. Click **Create API key**.
3. Paste it into **Settings → AI Provider → Gemini → API Key**.
4. Choose a model (default: `gemini-2.0-flash`).

### Claude (Anthropic)
1. Go to [console.anthropic.com/keys](https://console.anthropic.com/settings/keys).
2. Create a new API key (starts with `sk-ant-`).
3. Paste it into **Settings → AI Provider → Claude → API Key**.
4. Choose a model (default: `claude-sonnet-4-5`).

### Ollama (Local — no API key needed)
1. Install Ollama: `brew install ollama`
2. Pull a model: `ollama pull llama3.2`
3. Start the server: `ollama serve`
4. In Settings, set **Server URL** to `http://localhost:11434` and **Model** to `llama3.2`.

> Ollama runs 100% locally. No data leaves your Mac.

---

## 8. Using the App

### Show / Hide the overlay
- **Menu bar** → click the 〰 icon → *Show / Hide*
- **Global hotkey**: **⌘⇧L** (works even when the app is not focused)

### Start / stop audio capture
- Click the **Start** button in the top bar of the overlay.
- A red pulsing dot and "Listening" label confirm the pipeline is active.
- Click **Listening** again to stop.

### Ask the AI a question
1. Type your question in the input bar at the bottom-right.
2. Press **Return** or click the blue send button (↑).
3. The AI receives the last 40 transcript segments as context automatically.

### Clear the session
- Click the **trash** icon to wipe the transcript and conversation history.

### Stealth guarantee
- The overlay window is excluded from **all** screen capture APIs via `NSPanel.sharingType = .none`.
- The app has no Dock icon and no App Switcher entry.
- Meeting apps (Zoom, Teams, Google Meet, Webex) cannot detect or display the overlay.

---

## 9. Install on a Personal Mac (no Xcode)

If you want to move the app from your development Mac to a personal laptop **without installing Xcode** on the target machine:

### Step 1 — Archive the app on your dev Mac

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer

xcodebuild \
  -scheme livemeethelp \
  -destination 'generic/platform=macOS' \
  -configuration Release \
  -archivePath ~/Desktop/livemeethelp.xcarchive \
  archive
```

### Step 2 — Export a Developer ID or ad-hoc build

**Without a Developer account (ad-hoc, personal use only):**

The `.app` bundle inside the archive can be used directly:

```bash
cp -R ~/Desktop/livemeethelp.xcarchive/Products/Applications/livemeethelp.app \
      ~/Desktop/livemeethelp.app
```

**With a Developer account (for sharing with others):**

Open Xcode → **Window → Organizer → Archives** → select the archive → **Distribute App** → **Developer ID** → follow the wizard to notarise and export a `.dmg` or `.pkg`.

### Step 3 — Transfer to the target Mac

- AirDrop, a USB drive, or any file-sharing method works.
- Copy `livemeethelp.app` to `/Applications` on the target Mac.

### Step 4 — Bypass Gatekeeper (ad-hoc builds only)

Because an ad-hoc build is not notarised, macOS will quarantine it:

```bash
# Remove the quarantine flag
xattr -dr com.apple.quarantine /Applications/livemeethelp.app

# Or: right-click → Open in Finder → click "Open" in the dialog
```

### Step 5 — Grant permissions on the target Mac

Repeat the Screen Recording and Speech Recognition permission steps from [§6](#6-first-run-permissions) on the new machine.

---

## 10. Architecture Overview

```
livemeethelp/
│
├── livemeethelpApp.swift          Entry point; AppDelegate; menu-bar icon
├── AppState.swift                 @Observable central state (MainActor)
├── FloatingWindowManager.swift    NSPanel with sharingType = .none
│
├── Models/
│   ├── AIProvider.swift           AIProviderType enum + AppSettings (Codable)
│   └── Message.swift              Message, MessageRole, TranscriptEntry
│
├── Services/
│   ├── AudioCaptureService.swift  ScreenCaptureKit system audio → CMSampleBuffer stream
│   ├── SpeechRecognitionService.swift  SFSpeechRecognizer → transcript callbacks
│   └── AIService.swift            Protocol + OpenAI / Gemini / Claude / Ollama impls
│
└── Views/
    ├── MainOverlayView.swift      Two-panel overlay (transcript + chat)
    └── SettingsView.swift         Tabbed settings sheet
```

### Data flow

```
ScreenCaptureKit
    │  CMSampleBuffer (16 kHz mono)
    ▼
SpeechRecognitionService
    │  onTranscript(text, isFinal)  [background thread]
    ▼
AppState.transcriptEntries          [MainActor]
    │
    │  (user types question)
    ▼
AppState.sendMessage()
    │  builds prompt = system + prior history + transcript context + question
    ▼
AIServiceFactory.create(settings)
    │  URLSession HTTPS POST
    ▼
OpenAI / Gemini / Claude / Ollama
    │  response string
    ▼
AppState.messages                   [MainActor]
    │
    ▼
ChatPanel (SwiftUI)
```

---

## 11. Adding a New AI Provider

1. **Add a case** to `AIProviderType` in `Models/AIProvider.swift`:
   ```swift
   case myProvider = "My Provider"
   ```

2. **Add icon and models**:
   ```swift
   var icon: String {
       case .myProvider: return "cpu"
   }
   var defaultModels: [String] {
       case .myProvider: return ["model-v1", "model-v2"]
   }
   ```

3. **Implement the service** in `Services/AIService.swift`:
   ```swift
   struct MyProviderService: AIServiceProtocol {
       let apiKey: String
       let model:  String

       func sendMessage(_ messages: [Message]) async throws -> String {
           // Build URLRequest, call API, decode response
       }
   }
   ```

4. **Register it** in `AIServiceFactory.create(settings:)`:
   ```swift
   case .myProvider:
       return MyProviderService(apiKey: settings.myProviderKey, model: settings.myProviderModel)
   ```

5. **Add settings fields** to `AppSettings` and a config card in `SettingsView.ProviderTab`.

---

## 12. Troubleshooting

### "Build Failed — no Xcode developer directory"
```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
```

### The overlay is visible in my screen share
Ensure you are running the **macOS** target, not an iOS simulator. The `sharingType = .none` API is macOS-only. Also verify you are not running under Rosetta on Apple Silicon — open Activity Monitor, find livemeethelp, and confirm **Kind** is *Apple* (not *Intel*).

### "Screen Recording permission not working"
After granting permission in System Settings, you **must fully quit and relaunch** the app. ScreenCaptureKit checks the permission at process start.

### Audio capture starts but transcript is empty
- Confirm the meeting app is producing audio (unmute yourself or a participant).
- Check `System Settings → Sound → Output` — ScreenCaptureKit captures the selected output device.
- `SFSpeechRecognizer` requires an active internet connection for server-based recognition by default. Switch to Ollama for fully offline operation.

### AI returns "Enter your API key in Settings"
Open **Settings → AI Provider**, select your provider, and paste a valid API key. Keys are saved only after you click **Save & Close**.

### Global hotkey ⌘⇧L not working
- Ensure **Accessibility** permission is not blocking input monitoring (Settings → Privacy & Security → Accessibility).
- The Carbon hotkey requires no special permission on macOS 13+; it should work out of the box.

### App not visible in menu bar after launch
The menu-bar icon appears next to the system clock. If it is hidden, click the `>>` chevron at the right edge of the menu bar to reveal overflow items, or drag menu-bar icons while holding ⌘ to rearrange them.
