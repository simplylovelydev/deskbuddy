# Deskbuddy

A lightweight native macOS desktop companion built with Swift, SwiftUI, ScreenCaptureKit, Vision, and Apple Intelligence (`FoundationModels`).

## Features

- **GF & BF Pixel Avatars:** Frame-accurate 32-bit pixel sprites with automatic height normalization, dynamic ground shadows, walking physics, 10-second idle sitting, and music/dance states.
- **On-Device Screen Intelligence:** Uses ScreenCaptureKit and Vision OCR paired with Apple's on-device `SystemLanguageModel` to react to your screen with compliments, opinions, and logic/brainstorm hints when code or math is visible.
- **Active Avatar & Ambient Modes:** Toggle full AI text replies (or click the avatar 3x) vs. expression-only reactions with 5/10-minute ambient check-ins.
- **Apple-Style Setup & Studio:** 3-step onboarding flow and dynamic `<Name>'s Studio` settings panel with custom themes, walk speed, sprite sizing, and `⌘⇧D` boss-key hide/summon shortcut.

## Requirements

- macOS 26.0+ (Apple Silicon with Apple Intelligence enabled)
- Xcode 26+
- Screen Recording permission granted in **System Settings → Privacy & Security → Screen & System Audio Recording**

## Setup

1. Clone the repository and open `Deskbuddy.xcodeproj` in Xcode.
2. Select your signing certificate under **Signing & Capabilities**.
3. Build and run (`⌘R`), complete the 3-step onboarding, and allow Screen Recording when prompted.
