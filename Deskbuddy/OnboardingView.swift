import SwiftUI
import AppKit
import EventKit
import Contacts

struct OnboardingView: View {
    @ObservedObject private var settings = BuddySettings.shared
    @ObservedObject private var packManager = SpritePackManager.shared
    @ObservedObject private var integrations = BuddyIntegrationsManager.shared
    @Environment(\.colorScheme) private var colorScheme

    @State private var step: Int = 0
    @State private var isMovingForward: Bool = true
    @State private var heroFloating: Bool = false
    @State private var glowPulse: Bool = false
    @State private var contentVisible: Bool = false
    @State private var activeKeyIndex: Int = 0
    @State private var isFinishing: Bool = false

    // Live permission snapshot for step 3
    @State private var hasScreenAccess: Bool = false
    @State private var hasCalendarAccess: Bool = false
    @State private var hasRemindersAccess: Bool = false
    @State private var hasContactsAccess: Bool = false
    @State private var hasFullDiskAccess: Bool = false

    var onFinish: () -> Void

    private let totalSteps = 5

    private var grantedPermissionRowCount: Int {
        var count = 0
        if hasScreenAccess { count += 1 }
        if hasCalendarAccess && hasRemindersAccess { count += 1 }
        if hasContactsAccess { count += 1 }
        if hasFullDiskAccess { count += 1 }
        return count
    }

    private var gradientColors: [Color] {
        if colorScheme == .dark {
            let base = Color(red: 0.08, green: 0.09, blue: 0.12)
            switch step {
            case 0:
                return [Color(red: 0.14, green: 0.18, blue: 0.34), Color(red: 0.21, green: 0.14, blue: 0.30), base, base]
            case 1:
                return [Color(red: 0.10, green: 0.24, blue: 0.22), Color(red: 0.12, green: 0.18, blue: 0.30), base, base]
            case 2:
                return [Color(red: 0.26, green: 0.14, blue: 0.24), Color(red: 0.14, green: 0.17, blue: 0.30), base, base]
            case 3:
                return [Color(red: 0.10, green: 0.20, blue: 0.32), Color(red: 0.12, green: 0.22, blue: 0.24), base, base]
            default:
                return [Color(red: 0.18, green: 0.16, blue: 0.32), Color(red: 0.12, green: 0.22, blue: 0.28), base, base]
            }
        }
        switch step {
        case 0:
            return [Color(red: 0.81, green: 0.87, blue: 1.0), Color(red: 0.94, green: 0.87, blue: 1.0), .white, .white]
        case 1:
            return [Color(red: 0.80, green: 0.96, blue: 0.90), Color(red: 0.84, green: 0.92, blue: 1.0), .white, .white]
        case 2:
            return [Color(red: 0.99, green: 0.86, blue: 0.93), Color(red: 0.87, green: 0.90, blue: 1.0), .white, .white]
        case 3:
            return [Color(red: 0.81, green: 0.91, blue: 1.0), Color(red: 0.84, green: 0.96, blue: 0.95), .white, .white]
        default:
            return [Color(red: 0.88, green: 0.85, blue: 1.0), Color(red: 0.84, green: 0.94, blue: 1.0), .white, .white]
        }
    }

    private var accentAuraColor: Color {
        switch step {
        case 0: return Color(red: 0.36, green: 0.56, blue: 1.0)
        case 1: return Color(red: 0.20, green: 0.78, blue: 0.65)
        case 2: return Color(red: 0.92, green: 0.38, blue: 0.62)
        case 3: return Color(red: 0.24, green: 0.62, blue: 0.98)
        default: return Color(red: 0.58, green: 0.44, blue: 0.98)
        }
    }

    private var surfaceColor: Color {
        colorScheme == .dark
            ? Color(red: 0.16, green: 0.17, blue: 0.22).opacity(0.95)
            : Color.white.opacity(0.96)
    }

    private var surfaceBorder: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.10)
            : Color.black.opacity(0.05)
    }

    private var inputBackground: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.09)
            : Color.black.opacity(0.05)
    }

    private func idleSpriteImage(for persona: BuddyPersona) -> NSImage? {
        packManager.image(persona: persona, pose: "idle").image
    }

    private var pageTransition: AnyTransition {
        let insertionEdge: Edge = isMovingForward ? .trailing : .leading
        let removalEdge: Edge = isMovingForward ? .leading : .trailing
        return .asymmetric(
            insertion: .move(edge: insertionEdge).combined(with: .opacity).combined(with: .scale(scale: 0.96)),
            removal: .move(edge: removalEdge).combined(with: .opacity).combined(with: .scale(scale: 0.96))
        )
    }

    var body: some View {
        ZStack {
            // Adaptive Apple-style gradient backdrop
            LinearGradient(
                colors: gradientColors,
                startPoint: .topLeading,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.55), value: step)

            // Ambient breathing aura behind hero stage
            Circle()
                .fill(accentAuraColor.opacity(colorScheme == .dark ? 0.22 : 0.18))
                .frame(width: 240, height: 240)
                .blur(radius: 52)
                .offset(y: -140)
                .scaleEffect(glowPulse ? 1.12 : 0.92)
                .animation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true), value: glowPulse)

            VStack(spacing: 0) {
                // Top Step Counter
                HStack {
                    Text("STEP \(step + 1) OF \(totalSteps)")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                        .tracking(0.8)

                    Spacer()
                }
                .padding(.horizontal, 28)
                .padding(.top, 26)

                // Animated Hero Stage
                heroContent
                    .frame(height: 168)
                    .frame(maxWidth: .infinity)
                    .id("hero-\(step)")
                    .transition(pageTransition)
                    .padding(.top, 4)

                // Step Content Area
                VStack(alignment: .leading, spacing: 14) {
                    stepBodyContent
                }
                .id("body-\(step)")
                .transition(pageTransition)
                .padding(.horizontal, 28)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                // Bottom Navigation
                HStack(spacing: 12) {
                    if step > 0 {
                        Button(action: { goToStep(step - 1) }) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 11.5, weight: .semibold))
                                Text("Back")
                                    .font(.system(size: 13, weight: .medium))
                            }
                            .foregroundColor(.primary.opacity(0.8))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(inputBackground)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    }

                    Spacer()

                    Button(action: {
                        if step < totalSteps - 1 {
                            goToStep(step + 1)
                        } else {
                            completeOnboarding()
                        }
                    }) {
                        HStack(spacing: 6) {
                            Text(step < totalSteps - 1 ? "Continue" : "Get Started")
                                .font(.system(size: 13.5, weight: .semibold))
                            if step < totalSteps - 1 {
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(accentAuraColor)
                        .clipShape(Capsule())
                        .shadow(color: accentAuraColor.opacity(0.35), radius: 10, x: 0, y: 4)
                        .scaleEffect(isFinishing ? 0.96 : 1.0)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 26)
            }
        }
        .frame(width: 480, height: 560)
        .opacity(isFinishing ? 0.0 : 1.0)
        .scaleEffect(isFinishing ? 0.98 : 1.0)
        .onAppear {
            heroFloating = true
            glowPulse = true
            contentVisible = true
            refreshPermissionsSnapshot()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if step == 3 {
                refreshPermissionsSnapshot()
            }
        }
        .task(id: step == 4) {
            guard step == 4 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 650_000_000)
                guard !Task.isCancelled else { break }
                withAnimation(.spring(response: 0.30, dampingFraction: 0.70)) {
                    activeKeyIndex = (activeKeyIndex + 1) % 3
                }
            }
        }
    }

    // MARK: - Hero Stage

    @ViewBuilder
    private var heroContent: some View {
        switch step {
        case 0:
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(surfaceColor)
                    .frame(width: 112, height: 112)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(surfaceBorder, lineWidth: 1)
                    )
                    .shadow(color: accentAuraColor.opacity(colorScheme == .dark ? 0.40 : 0.20), radius: 22, x: 0, y: 10)

                if let heroImage = idleSpriteImage(for: settings.persona) {
                    Image(nsImage: heroImage)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 86, height: 86)
                        .scaleEffect(heroFloating ? 1.03 : 0.98)
                }
            }
            .offset(y: heroFloating ? -6 : 6)
            .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: heroFloating)

        case 1:
            HStack(spacing: 20) {
                avatarPreviewCard(persona: .gf, title: "GF Avatar")
                avatarPreviewCard(persona: .bf, title: "BF Avatar")
            }

        case 2:
            VStack(spacing: 8) {
                ThoughtCloudView(
                    text: "Looking sharp in \(settings.bubbleTheme.rawValue)!",
                    theme: settings.bubbleTheme
                )
                .scaleEffect(0.86)
                .offset(y: heroFloating ? -3 : 3)
                .animation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true), value: heroFloating)

                if let heroImage = idleSpriteImage(for: settings.persona) {
                    Image(nsImage: heroImage)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 78, height: 78)
                        .id(packManager.activePackID)
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.30, dampingFraction: 0.78), value: settings.bubbleThemeRaw)
            .animation(.spring(response: 0.30, dampingFraction: 0.78), value: packManager.activePackID)

        case 3:
            let progress = Double(grantedPermissionRowCount) / 4.0
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(colorScheme == .dark ? 0.14 : 0.08), lineWidth: 6)
                    .frame(width: 96, height: 96)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        grantedPermissionRowCount == 4 ? Color.green : accentAuraColor,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .frame(width: 96, height: 96)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.45, dampingFraction: 0.82), value: progress)

                VStack(spacing: 1) {
                    Text("\(grantedPermissionRowCount)/4")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .contentTransition(.numericText())
                    Text("ready")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }

        default:
            HStack(spacing: 14) {
                keyCap("⌘", isLit: activeKeyIndex == 0)
                keyCap("⇧", isLit: activeKeyIndex == 1)
                keyCap("D", isLit: activeKeyIndex == 2)
            }
        }
    }

    // MARK: - Step Body Content

    @ViewBuilder
    private var stepBodyContent: some View {
        switch step {
        case 0:
            Text("Welcome to Deskbuddy")
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            Text("A charming pixel companion built natively for macOS.")
                .font(.system(size: 13.5))
                .foregroundColor(.secondary)

            VStack(spacing: 10) {
                featureRow(
                    title: "On-Device AI Companion",
                    subtitle: "Reacts when you switch windows and brainstorms code or math.",
                    index: 0
                )
                featureRow(
                    title: "Zero-Drain Eco Idle",
                    subtitle: "Automatically pauses when sitting, hidden, locked, or asleep.",
                    index: 1
                )
                featureRow(
                    title: "Connected Mac Apps",
                    subtitle: "Calendar alarms, Mail & Messages OTPs, Notes, Music & calls.",
                    index: 2
                )
            }
            .padding(.top, 2)

        case 1:
            Text("Meet Your Companion")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            VStack(alignment: .leading, spacing: 6) {
                Text("Name")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(.secondary)
                TextField("Enter a name (e.g. Nikky)", text: $settings.buddyName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(surfaceColor)
                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(surfaceBorder, lineWidth: 1))
                    .cornerRadius(11)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Reply Mode")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(.secondary)
                Picker("", selection: $settings.companionModeRaw) {
                    ForEach(CompanionMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)

                Text(
                    settings.companionMode == .companion
                        ? "Playful, sweet replies for everyday apps + sharp brainstorms on code & math."
                        : "Focused, practical Mac helper tips + sharp brainstorms on code & math."
                )
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .animation(.easeInOut(duration: 0.2), value: settings.companionModeRaw)
            }

        case 2:
            Text("Style & Sprite Packs")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            VStack(alignment: .leading, spacing: 8) {
                Text("Cloud Theme")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(.secondary)
                HStack(spacing: 8) {
                    ForEach(BubbleTheme.allCases) { theme in
                        let selected = (settings.bubbleTheme == theme)
                        Button(action: {
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.8)) {
                                settings.bubbleTheme = theme
                            }
                        }) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(theme.borderColor)
                                    .frame(width: 9, height: 9)
                                Text(theme.rawValue)
                                    .font(.system(size: 12.5, weight: selected ? .bold : .medium))
                            }
                            .foregroundColor(selected ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(selected ? accentAuraColor : surfaceColor)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(selected ? Color.clear : surfaceBorder, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Sprite Pack (\(packManager.activePack.name))")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(.secondary)

                Text("Have a custom sprite pack? Pick the extracted folder or .zip right now — extra expressions like thinking, writing & call load automatically.")
                    .font(.system(size: 11.5))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Button(action: { packManager.pickAndImportFolder() }) {
                        Text("Import Folder…")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(surfaceColor)
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(surfaceBorder, lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button(action: { packManager.pickAndImportZip() }) {
                        Text("Import .zip…")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(surfaceColor)
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(surfaceBorder, lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if let msg = packManager.lastImportMessage {
                    Text(msg)
                        .font(.system(size: 11))
                        .foregroundColor(packManager.lastImportIsError ? .orange : .green)
                        .lineLimit(2)
                }
            }

        case 3:
            Text("Connect macOS Features")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            Text("Optional — grant only what you want. You can check all permissions anytime in Settings → Permissions.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 8) {
                onboardingPermissionRow(
                    title: "Screen Recording",
                    granted: hasScreenAccess,
                    actionTitle: "Allow"
                ) {
                    _ = CGRequestScreenCaptureAccess()
                    integrations.openPrivacySettings(anchor: "Privacy_ScreenCapture")
                }

                onboardingPermissionRow(
                    title: "Calendar & Reminders",
                    granted: hasCalendarAccess && hasRemindersAccess,
                    actionTitle: "Allow"
                ) {
                    Task {
                        await integrations.requestCalendarPermission()
                        await integrations.requestRemindersPermission()
                        refreshPermissionsSnapshot()
                    }
                }

                onboardingPermissionRow(
                    title: "Contacts & Birthdays",
                    granted: hasContactsAccess,
                    actionTitle: "Allow"
                ) {
                    Task {
                        await integrations.requestContactsPermission()
                        refreshPermissionsSnapshot()
                    }
                }

                onboardingPermissionRow(
                    title: "Full Disk Access (Messages OTP)",
                    granted: hasFullDiskAccess,
                    actionTitle: "Open"
                ) {
                    integrations.openFullDiskAccessSettings()
                }
            }

        default:
            Text("You're All Set!")
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            Text("Press ⌘⇧D anytime to hide or summon \(settings.displayName).")
                .font(.system(size: 13.5))
                .foregroundColor(.secondary)

            VStack(spacing: 10) {
                featureRow(
                    title: "Triple-Click Avatar",
                    subtitle: "Quickly toggle Active Avatar text replies on or off.",
                    index: 0
                )
                featureRow(
                    title: "Drag Anywhere",
                    subtitle: "Turn off Follow Cursor to park \(settings.displayName) anywhere on screen.",
                    index: 1
                )
                featureRow(
                    title: "Customize in Settings",
                    subtitle: "Open the menu bar icon for Sprites, Permissions & connected apps.",
                    index: 2
                )
            }
            .padding(.top, 2)
        }
    }

    // MARK: - Components

    private func featureRow(title: String, subtitle: String, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundColor(.primary)
            Text(subtitle)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(surfaceColor.opacity(0.88))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(surfaceBorder, lineWidth: 1))
        .opacity(contentVisible ? 1 : 0)
        .offset(y: contentVisible ? 0 : 12)
        .animation(.spring(response: 0.42, dampingFraction: 0.80).delay(Double(index) * 0.08), value: contentVisible)
    }

    private func onboardingPermissionRow(
        title: String,
        granted: Bool,
        actionTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(granted ? Color.green : Color.secondary.opacity(0.35))
                .frame(width: 8, height: 8)

            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(.primary)
                .lineLimit(1)

            Spacer()

            if granted {
                Text("Ready")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.green)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.14))
                    .clipShape(Capsule())
            } else {
                Button(actionTitle, action: action)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(accentAuraColor)
                    .clipShape(Capsule())
                    .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(surfaceColor.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(surfaceBorder, lineWidth: 1))
        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: granted)
    }

    private func avatarPreviewCard(persona: BuddyPersona, title: String) -> some View {
        let isSelected = (settings.persona == persona)
        return Button(action: {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                settings.persona = persona
            }
        }) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(surfaceColor)
                        .frame(width: 110, height: 110)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(isSelected ? accentAuraColor : surfaceBorder, lineWidth: isSelected ? 3 : 1)
                        )
                        .shadow(
                            color: isSelected ? accentAuraColor.opacity(0.35) : Color.black.opacity(colorScheme == .dark ? 0.28 : 0.06),
                            radius: isSelected ? 16 : 10,
                            x: 0,
                            y: 6
                        )

                    if let previewImage = idleSpriteImage(for: persona) {
                        Image(nsImage: previewImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 82, height: 82)
                            .scaleEffect(isSelected ? 1.06 : 0.96)
                    }
                }
                .scaleEffect(isSelected ? 1.04 : 0.96)

                Text(title)
                    .font(.system(size: 12.5, weight: isSelected ? .bold : .medium, design: .rounded))
                    .foregroundColor(isSelected ? accentAuraColor : .secondary)
            }
        }
        .buttonStyle(.plain)
    }

    private func keyCap(_ symbol: String, isLit: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(isLit ? accentAuraColor : surfaceColor)
                .frame(width: 74, height: 74)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(isLit ? accentAuraColor : surfaceBorder, lineWidth: 1.5)
                )
                .shadow(
                    color: isLit ? accentAuraColor.opacity(0.45) : Color.black.opacity(colorScheme == .dark ? 0.35 : 0.08),
                    radius: isLit ? 16 : 10,
                    x: 0,
                    y: isLit ? 3 : 7
                )

            Text(symbol)
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundColor(isLit ? .white : .secondary)
        }
        .offset(y: isLit ? 2 : 0)
        .scaleEffect(isLit ? 1.05 : 1.0)
    }

    // MARK: - Helpers

    private func goToStep(_ next: Int) {
        let clamped = max(0, min(totalSteps - 1, next))
        guard clamped != step else { return }
        isMovingForward = clamped > step
        contentVisible = false
        withAnimation(.spring(response: 0.38, dampingFraction: 0.84)) {
            step = clamped
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.spring(response: 0.40, dampingFraction: 0.80)) {
                contentVisible = true
            }
        }
        if clamped == 3 {
            refreshPermissionsSnapshot()
        }
    }

    private func refreshPermissionsSnapshot() {
        hasScreenAccess = CGPreflightScreenCaptureAccess()
        hasCalendarAccess = (EKEventStore.authorizationStatus(for: .event) == .fullAccess)
        hasRemindersAccess = (EKEventStore.authorizationStatus(for: .reminder) == .fullAccess)
        hasContactsAccess = (CNContactStore.authorizationStatus(for: .contacts) == .authorized)
        hasFullDiskAccess = integrations.probeFullDiskAccess()
    }

    private func completeOnboarding() {
        settings.hasCompletedOnboarding = true
        withAnimation(.easeInOut(duration: 0.22)) {
            isFinishing = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            onFinish()
        }
    }
}
