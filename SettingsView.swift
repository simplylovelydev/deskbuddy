import SwiftUI
import AppKit

struct SettingsView: View {
    @ObservedObject private var settings = BuddySettings.shared

    private var previewSpriteName: String {
        if settings.persona == .bf, NSImage(named: "bf_idle") != nil {
            return "bf_idle"
        }
        return "buddy_idle"
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.90, green: 0.93, blue: 1.0),
                    Color(red: 0.96, green: 0.96, blue: 0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Header Card
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.white)
                                .frame(width: 60, height: 60)
                                .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 4)

                            Image(previewSpriteName)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 48, height: 48)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(settings.studioTitle)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                            Text("Customize companion & intelligence")
                                .font(.system(size: 12.5))
                                .foregroundColor(.secondary)
                        }

                        Spacer()
                    }
                    .padding(.top, 4)

                    // Identity Card
                    settingsCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Name")
                                    .font(.system(size: 13, weight: .medium))
                                Spacer()
                                TextField("Nikky", text: $settings.buddyName)
                                    .textFieldStyle(.plain)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(width: 160)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.black.opacity(0.05))
                                    .cornerRadius(8)
                            }

                            Divider()

                            HStack {
                                Text("Avatar")
                                    .font(.system(size: 13, weight: .medium))
                                Spacer()
                                Picker("", selection: $settings.personaRaw) {
                                    ForEach(BuddyPersona.allCases) { p in
                                        Text(p.rawValue).tag(p.rawValue)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 140)
                            }

                            Divider()

                            HStack {
                                Text("Cloud Theme")
                                    .font(.system(size: 13, weight: .medium))
                                Spacer()
                                Picker("", selection: $settings.bubbleThemeRaw) {
                                    ForEach(BubbleTheme.allCases) { theme in
                                        Text(theme.rawValue).tag(theme.rawValue)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 190)
                            }
                        }
                    }

                    // Global Screen Check & Intelligence Card
                    settingsCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle(isOn: $settings.screenReactionsEnabled) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Global Screen Check")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("Watches screen for music, code, math & reactions")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                            }
                            .toggleStyle(.switch)

                            if settings.screenReactionsEnabled {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("Screen Check Interval")
                                            .font(.system(size: 12))
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        Text("Every \(Int(settings.aiCheckInterval))s")
                                            .font(.system(size: 12, weight: .semibold))
                                    }
                                    Slider(value: $settings.aiCheckInterval, in: 10.0...20.0, step: 1.0)
                                }
                            }

                            Divider()

                            Toggle(isOn: $settings.activeAvatar) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Active Avatar (Text Replies)")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("ON: text replies • OFF: expressions only (or click 3x)")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                            }
                            .toggleStyle(.switch)

                            if !settings.activeAvatar {
                                Divider()
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Ambient Check-In")
                                            .font(.system(size: 13, weight: .medium))
                                        Text("3s check-in while Active Avatar is off")
                                            .font(.system(size: 11))
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Picker("", selection: $settings.ambientCheckInMinutes) {
                                        Text("5 min").tag(5)
                                        Text("10 min").tag(10)
                                    }
                                    .pickerStyle(.segmented)
                                    .frame(width: 130)
                                }
                            }
                        }
                    }

                    // Movement & Size Card
                    settingsCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle(isOn: $settings.followCursor) {
                                Text("Follow Cursor")
                                    .font(.system(size: 13, weight: .medium))
                            }
                            .toggleStyle(.switch)

                            if settings.followCursor {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("Walk Speed")
                                            .font(.system(size: 12))
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        Text("\(Int(settings.followSpeed * 100))%")
                                            .font(.system(size: 12, weight: .semibold))
                                    }
                                    Slider(value: $settings.followSpeed, in: 0.02...0.25)
                                }
                            }

                            Divider()

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Avatar Size")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(Int(settings.spriteSize)) px")
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                Slider(value: $settings.spriteSize, in: 64...160, step: 8)
                            }
                        }
                    }

                    // Shortcuts, Setup & Poses Card
                    settingsCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Hide / Summon Shortcut")
                                    .font(.system(size: 13, weight: .medium))
                                Spacer()
                                Text("⌘ ⇧ D")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.black.opacity(0.06))
                                    .cornerRadius(6)
                            }

                            Divider()

                            HStack {
                                Text("Onboarding Screen")
                                    .font(.system(size: 13, weight: .medium))
                                Spacer()
                                Button("Open Setup Guide") {
                                    NotificationCenter.default.post(name: .openBuddyOnboarding, object: nil)
                                }
                                .font(.system(size: 12, weight: .semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.06))
                                .clipShape(Capsule())
                                .buttonStyle(.plain)
                            }

                            Divider()

                            VStack(spacing: 8) {
                                HStack(spacing: 8) {
                                    previewChip("Blush", mood: .blush, text: "Hehe, why are you clicking me?")
                                    previewChip("Kiss", mood: .kiss, text: "Mwah! You're my favorite human!")
                                    previewChip("Sit", mood: .sit, text: "Taking a quick rest.")
                                }
                                HStack(spacing: 8) {
                                    previewChip("Music", mood: .music, text: "")
                                    previewChip("Dance", mood: .dance, text: "")
                                    previewChip("Idle", mood: .normal, text: "")
                                }
                            }
                        }
                    }

                    Button(action: {
                        NotificationCenter.default.post(name: .triggerAIReaction, object: nil)
                    }) {
                        Text("Trigger AI Reaction Now")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.accentColor)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
        }
        .frame(width: 420, height: 680)
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .background(Color.white.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
    }

    private func previewChip(_ title: String, mood: BuddyMood, text: String) -> some View {
        Button(action: {
            NotificationCenter.default.post(name: .buddyMoodChanged, object: mood)
            if text.isEmpty {
                NotificationCenter.default.post(name: .hideBubble, object: nil)
            } else {
                NotificationCenter.default.post(name: .triggerBubble, object: text)
            }
        }) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.05))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
