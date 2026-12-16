import SwiftUI
import AppKit

struct OnboardingView: View {
    @ObservedObject private var settings = BuddySettings.shared
    @State private var step: Int = 0
    var onFinish: () -> Void

    private var gradientColors: [Color] {
        switch step {
        case 0:
            return [Color(red: 0.80, green: 0.86, blue: 1.0), Color(red: 0.95, green: 0.88, blue: 1.0)]
        case 1:
            return [Color(red: 0.82, green: 0.96, blue: 0.88), Color(red: 0.84, green: 0.92, blue: 1.0)]
        default:
            return [Color(red: 0.96, green: 0.86, blue: 0.96), Color(red: 0.84, green: 0.90, blue: 1.0)]
        }
    }

    private func idleSprite(for persona: BuddyPersona) -> String {
        if persona == .bf, NSImage(named: "bf_idle") != nil {
            return "bf_idle"
        }
        return "buddy_idle"
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: gradientColors + [Color.white, Color.white],
                startPoint: .topLeading,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                heroContent
                    .frame(height: 155)
                Spacer()

                VStack(alignment: .leading, spacing: 14) {
                    if step == 0 {
                        Text("Welcome to Deskbuddy")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        Text("Your lightweight pixel companion for macOS. Reacts to your screen, brainstorms code, and keeps you company.")
                            .font(.system(size: 13.5, weight: .regular))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if step == 1 {
                        Text("Pick & Name Your Buddy")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        TextField("Enter a name (e.g. Nikky)", text: $settings.buddyName)
                            .textFieldStyle(.plain)
                            .font(.system(size: 14, weight: .medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.black.opacity(0.05))
                            .cornerRadius(10)
                    } else {
                        Text("Quick Shortcuts")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        Text("Press ⌘⇧D anytime to instantly hide or summon \(settings.displayName). Click 3x to toggle Active Avatar text replies.")
                            .font(.system(size: 13.5, weight: .regular))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack {
                        Button(action: {
                            if step < 2 {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                    step += 1
                                }
                            } else {
                                settings.hasCompletedOnboarding = true
                                onFinish()
                            }
                        }) {
                            Text(step < 2 ? "Continue" : "Get Started")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 9)
                                .background(Color.accentColor)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        if step > 0 {
                            Button("Back") {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                    step -= 1
                                }
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.secondary)
                        }
                    }
                    .padding(.top, 4)

                    HStack(spacing: 6) {
                        Spacer()
                        ForEach(0..<3, id: \.self) { index in
                            Circle()
                                .fill(index == step ? Color.primary : Color.primary.opacity(0.2))
                                .frame(width: 6, height: 6)
                        }
                        Spacer()
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
        }
        .frame(width: 400, height: 430)
    }

    @ViewBuilder
    private var heroContent: some View {
        if step == 0 {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 108, height: 108)
                    .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 8)

                Image(idleSprite(for: settings.persona))
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 82, height: 82)
            }
        } else if step == 1 {
            HStack(spacing: 18) {
                avatarPreviewCard(persona: .gf, title: "GF Avatar")
                avatarPreviewCard(persona: .bf, title: "BF Avatar")
            }
        } else {
            HStack(spacing: 12) {
                keyCap("⌘")
                keyCap("⇧")
                keyCap("D")
            }
        }
    }

    private func avatarPreviewCard(persona: BuddyPersona, title: String) -> some View {
        let isSelected = (settings.persona == persona)
        return Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                settings.persona = persona
            }
        }) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white)
                        .frame(width: 106, height: 106)
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 3)
                        )
                        .shadow(color: Color.black.opacity(isSelected ? 0.12 : 0.06), radius: 12, x: 0, y: 6)

                    Image(idleSprite(for: persona))
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 78, height: 78)
                }

                Text(title)
                    .font(.system(size: 12.5, weight: isSelected ? .bold : .medium, design: .rounded))
                    .foregroundColor(isSelected ? Color.accentColor : .secondary)
            }
        }
        .buttonStyle(.plain)
    }

    private func keyCap(_ symbol: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .frame(width: 68, height: 68)
                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 6)

            Text(symbol)
                .font(.system(size: 24, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
    }
}
