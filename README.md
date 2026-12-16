# Deskbuddy

A lightweight native macOS desktop companion built with Swift, SwiftUI, ScreenCaptureKit, Vision, and Apple Intelligence (`FoundationModels`).

<p align="center">
  <img src="Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="128" height="128" alt="Deskbuddy Icon" />
</p>

---

## Features

- **GF & BF Pixel Avatars:** Frame-accurate 32-bit pixel sprites with automatic height normalization, dynamic ground shadows, walking physics, 10-second idle sitting, and music/dance states.
- **On-Device Screen Intelligence:** Uses ScreenCaptureKit and Vision OCR paired with Apple's on-device `SystemLanguageModel` to react to your screen with compliments, opinions, and logic/brainstorm hints when code or math is visible.
- **Active Avatar & Ambient Modes:** Toggle full AI text replies (or click the avatar 3x) vs. expression-only reactions with 5/10-minute ambient check-ins.
- **Apple-Style Setup & Studio:** 3-step onboarding flow and dynamic `<Name>'s Studio` settings panel with custom themes, walk speed, sprite sizing, and `⌘⇧D` boss-key hide/summon shortcut.

---

## Requirements

- **OS:** macOS 14.0+ (Tested on macOS Sequoia with Apple Silicon)
- **Hardware:** Apple Silicon (M1, M2, M3, M4) with Apple Intelligence enabled in System Settings
- **Permissions:** Screen & System Audio Recording permission granted in **System Settings → Privacy & Security**

---

## Installation & First-Run Guide

### Method A: From Release (Pre-built .dmg / .app)
1. Download `Deskbuddy.dmg` or `Deskbuddy.app` from the [Releases](https://github.com/simplylovelydev/deskbuddy/releases) page.
2. Drag **Deskbuddy.app** into your **Applications** folder.
3. Right-click **Deskbuddy.app** and select **Open** (to pass gatekeeper if unsigned).
4. **Grant Screen Recording Permission:**
   - When prompted, click **Open System Settings**.
   - Enable the toggle for **Deskbuddy** under **Privacy & Security → Screen & System Audio Recording**.
   - Restart Deskbuddy if requested.

### Method B: Build From Source (Xcode)
1. Clone the repository:
   ```bash
   git clone [https://github.com/simplylovelydev/deskbuddy.git](https://github.com/simplylovelydev/deskbuddy.git)
   cd deskbuddy
