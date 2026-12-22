<p align="center">
  <img src="Deskbuddy/Assets.xcassets/AppIcon.appiconset/Logo-Photoroom%20(1).png" width="120" height="120" alt="Deskbuddy App Icon" />
</p>

<h1 align="center">Deskbuddy</h1>

<p align="center">
  A lightweight native macOS pixel companion powered by Swift, SwiftUI, AppKit, ScreenCaptureKit, Vision, and on-device Apple Intelligence (<code>FoundationModels</code>).
</p>

<p align="center">
  <a href="https://github.com/simplylovelydev/deskbuddy/releases/latest"><img src="https://img.shields.io/github/v/release/simplylovelydev/deskbuddy?label=release" alt="Latest Release" /></a>
  <img src="https://img.shields.io/badge/platform-macOS%20(Apple%20Silicon)-000000?logo=apple" alt="macOS Apple Silicon" />
  <img src="https://img.shields.io/badge/language-Swift-F05138?logo=swift&logoColor=white" alt="Swift" />
  <a href="LICENSE.md"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT License" /></a>
  <a href="https://deskbuddy-sable.vercel.app"><img src="https://img.shields.io/badge/website-deskbuddy--sable.vercel.app-6366F1?logo=vercel&logoColor=white" alt="Website" /></a>
</p>

---

## Features

- **GF & BF Pixel Companions** — Crisp pixel-art avatars with automatic height normalization, dynamic ground shadows, smooth cursor-following physics, idle sitting, music/dance animations, and drag-anywhere placement.
- **On-Device AI Screen Reactions** — Uses `ScreenCaptureKit`, `Vision` OCR, and Apple's on-device `SystemLanguageModel` (`FoundationModels`) to react when you switch apps or windows. Replies adapt between **Companion** and **Helper** modes and brainstorm ideas when code or math is on screen — completely offline with zero cloud API keys.
- **Zero-Drain Eco Idle** — Stops background timers when sitting, hidden, locked, asleep, or in Low Power Mode. Uses event-driven pointer tracking instead of continuous polling, dynamic call-app detection, and mod-date guards for Messages.
- **Connected Mac Apps** — Optional integrations for:
  - **Calendar** event alarms and **Reminders** alerts
  - **Contacts** sender matching and today's birthday celebrations
  - **Music** live playback sync & dancing
  - **Mail & Messages** OTP extraction (with optional auto-copy) and short 8–10 word summaries
  - **Notes** latest note awareness
  - **Phone, FaceTime & WhatsApp** live call detection
- **Custom Sprite Packs & Extra Expressions** — Import an extracted folder or `.zip` sprite pack directly from **Settings → Sprites**. The folder name automatically becomes the pack name, and optional extra expressions are used whenever included (or gracefully fall back to the closest available pose).
- **Native Menu Bar & Full-Screen Support** — Runs as a proper macOS agent (`LSUIElement`) using an AppKit `NSStatusItem` + `NSMenu` that opens reliably inside full-screen Spaces, with Settings and Setup Guide floating over full-screen apps.
- **Built-In GitHub Auto-Updater** — Checks `simplylovelydev/deskbuddy` releases manually or once a day (skipping Low Power Mode), downloads the `.dmg`, verifies `Info.plist` & bundle ID, swaps the app atomically, and restarts itself.
- **Clean 5-Step Onboarding** — Minimal Apple-style animated setup for picking your companion, name, reply mode, cloud theme, optional sprite pack, and macOS permissions.

---

## Requirements

- **OS:** macOS with Apple Intelligence (`FoundationModels`) support
- **Hardware:** Apple Silicon Mac (M1 / M2 / M3 / M4+)
- **Xcode:** Latest Xcode (only required if building from source)

> Most features work even without every permission — grant only what you want in **Settings → Permissions**.

---

## Installation

### Option 1: Pre-built Release (Recommended)

1. Download **`Deskbuddy-v2.0.1.dmg`** (or the latest release) from the [Releases](https://github.com/simplylovelydev/deskbuddy/releases/latest) page or [deskbuddy-sable.vercel.app](https://deskbuddy-sable.vercel.app).
2. Open the `.dmg` and drag **Deskbuddy.app** into **Applications**.
3. If macOS Gatekeeper warns about an unsigned app, right-click **Deskbuddy.app** → **Open** (or allow it in **System Settings → Privacy & Security**).
4. Complete the setup guide and grant whichever permissions you want.

> **Important:** Keep `Deskbuddy.app` inside `/Applications` so in-app self-updates can replace and relaunch it automatically.

### Option 2: Build from Source

```bash
git clone https://github.com/simplylovelydev/deskbuddy.git
cd deskbuddy
open Deskbuddy.xcodeproj
```

1. Select the **Deskbuddy** scheme and **My Mac** run destination.
2. Press **⌘R** to build and run.

---

## Updating

- **In-App:** Click the Deskbuddy menu bar icon → **Check for Updates...** (or open **Settings → General → Updates**). When a newer `.dmg` release is available, click **Install & Restart**.
- **Automatic Daily Check:** Enabled by default on launch or wake (once every 24 hours, skipped in Low Power Mode). Toggle it anytime in **Settings → General → Updates**.

---

## Permissions

Every permission is live-checked in **Settings → Permissions**:

| Permission | Purpose | Required? |
| :--- | :--- | :--- |
| **Screen Recording** | Reads active window changes for AI reactions and code/math brainstorming | Optional |
| **Apple Intelligence** | Powers on-device screen reactions and short message summaries | Optional |
| **Calendar** | Upcoming event alarms | Optional |
| **Reminders** | Due reminder heads-up bubbles | Optional |
| **Contacts** | Matches sender names and tracks birthdays | Optional |
| **Full Disk Access** | Read-only access to Messages `chat.db` for OTPs & short summaries | Optional |
| **Automation** | AppleScript checks for Mail, Notes, and Music when running | Optional |

> After enabling **Screen Recording** or **Full Disk Access**, quit and reopen Deskbuddy so macOS applies the permission.

---

## Shortcuts & Tips

- **`⌘⇧D`** — Hide or summon Deskbuddy anytime (also pauses activity while hidden).
- **Triple-Click Avatar** — Toggle **Active Avatar** (full text replies vs. expression-only mode).
- **Drag Anywhere** — Turn off **Follow Cursor** in the menu bar or Settings to park your companion anywhere on screen.
- **Cloud Themes** — Switch between **Cream**, **Dark**, and **Sakura** thought clouds in **Settings → Sprites**.

---

## Custom Sprite Packs

Open **Settings → Sprites** and click **Import Folder…** or **Import .zip…**. Imported packs are stored in:

```text
~/Library/Application Support/Deskbuddy/Sprites/<PackName>/
```

### Supported Poses

- **Core Poses (10):** `idle`, `blush`, `kiss`, `sit`, `surprised`, `music`, `dance1`, `dance2`, `walk1`, `walk2`
- **Extra Expressions (9, optional):** `thinking`, `writing`, `call`, `coding`, `reading`, `celebrate`, `sleepy`, `wave`, `angry`

If an extra expression isn't present in a pack, Deskbuddy automatically adjusts to the closest available pose inside that pack (for example `coding → writing → thinking → idle`, `celebrate → dance1 → kiss → blush → idle`, `sleepy → sit → idle`) and shows a small badge. Add the matching `.png` anytime and it will be used automatically.

---

## Project Structure

```text
Deskbuddy/
├── AppUpdateManager.swift          # GitHub Releases check, DMG download & atomic self-install
├── BuddyIntegrationsManager.swift  # Calendar, Reminders, Contacts, Music, Mail, Messages, Notes & calls
├── BuddySettings.swift             # Shared @AppStorage preferences, personas & cloud themes
├── BuddyView.swift                 # Sprite renderer, animations, thought cloud & mood badges
├── DeskbuddyApp.swift              # App entry, NSStatusItem menu, window controller & AI loop
├── OnboardingView.swift            # 5-step animated setup flow
├── SettingsView.swift              # 3-tab Studio window (General, Sprites, Permissions)
├── SpritePackManager.swift         # Built-in Classic pack, folder/.zip importer & pose fallbacks
├── Assets.xcassets/
│   ├── AppIcon.appiconset/
│   └── Sprites/Classic/{GF,BF}/
├── PressStart2P-Regular.ttf        # Pixel thought-cloud font
└── Info.plist
```

---

## Versioning

Deskbuddy uses Semantic Versioning (`MAJOR.MINOR.PATCH`) plus an incrementing build number:

- **MAJOR** (`2.0.0`) — Large overhauls or redesigns
- **MINOR** (`2.1.0`) — New backwards-compatible features
- **PATCH** (`2.0.1`) — Bug fixes and small polish

Previous v1 source is archived on the [`backup-v1`](https://github.com/simplylovelydev/deskbuddy/tree/backup-v1) branch.

---

## Contributing & Community

Contributions, bug reports, and custom sprite packs are welcome!

- [Contributing Guide](CONTRIBUTING.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)
- [Website](https://deskbuddy-sable.vercel.app)

---

## License

Licensed under the [MIT License](LICENSE.md) © 2026 Dinesh Munagala.
