import SwiftUI
import AppKit
import EventKit
import Contacts
import FoundationModels

private enum SettingsTab: String, CaseIterable, Identifiable {
    case general = "General"
    case aiEngine = "AI Engine"
    case sprites = "Sprites"
    case permissions = "Permissions"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .general:     return "slider.horizontal.3"
        case .aiEngine:    return "cpu"
        case .sprites:     return "paintpalette"
        case .permissions: return "checkmark.shield"
        }
    }
}

private enum PermissionLevel {
    case granted
    case needsAction
    case unavailable
    case info

    var color: Color {
        switch self {
        case .granted:     return .green
        case .needsAction: return .orange
        case .unavailable: return .red
        case .info:        return .secondary
        }
    }
}

private struct PermissionStatusItem: Identifiable {
    let id: String
    let title: String
    let detail: String
    let statusText: String
    let level: PermissionLevel
    let actionLabel: String
    let action: () -> Void
}

struct SettingsView: View {
    @ObservedObject private var settings = BuddySettings.shared
    @ObservedObject private var integrations = BuddyIntegrationsManager.shared
    @ObservedObject private var packManager = SpritePackManager.shared
    @ObservedObject private var updater = AppUpdateManager.shared
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedTab: SettingsTab = .general
    @State private var previewPose: String = "idle"
    @State private var permissionItems: [PermissionStatusItem] = []
    @State private var showResetDataAlert: Bool = false
    @State private var showUninstallAlert: Bool = false
    @Namespace private var tabNamespace

    private var previewSpriteImage: NSImage? {
        packManager.image(persona: settings.persona, pose: previewPose).image
    }

    private var headerSpriteImage: NSImage? {
        packManager.image(persona: settings.persona, pose: "idle").image
    }

    private var backgroundColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.11, green: 0.13, blue: 0.18),
                Color(red: 0.08, green: 0.09, blue: 0.12)
            ]
        }
        return [
            Color(red: 0.90, green: 0.93, blue: 1.0),
            Color(red: 0.96, green: 0.96, blue: 0.98)
        ]
    }

    private var cardBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.16, green: 0.17, blue: 0.21).opacity(0.95)
            : Color.white.opacity(0.92)
    }

    private var cardBorder: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.08)
            : Color.black.opacity(0.04)
    }

    private var controlBackground: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.10)
            : Color.black.opacity(0.05)
    }

    private var iconContainerBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.19, green: 0.20, blue: 0.25)
            : Color.white
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: backgroundColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Shared Header + Tab Bar
                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(iconContainerBackground)
                                .frame(width: 54, height: 54)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(cardBorder, lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(colorScheme == .dark ? 0.30 : 0.06), radius: 8, x: 0, y: 4)

                            if let headerImage = headerSpriteImage {
                                Image(nsImage: headerImage)
                                    .interpolation(.none)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 44, height: 44)
                            }
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(settings.studioTitle)
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                            Text("\(packManager.activePack.name) pack · \(integrations.powerStateLabel)")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }

                        Spacer()
                    }

                    // 4-Tab Switcher
                    HStack(spacing: 4) {
                        ForEach(SettingsTab.allCases) { tab in
                            let isSelected = (selectedTab == tab)
                            Button(action: {
                                withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
                                    selectedTab = tab
                                }
                                if tab == .permissions {
                                    refreshPermissionsStatus()
                                }
                            }) {
                                HStack(spacing: 5) {
                                    Image(systemName: tab.symbolName)
                                        .font(.system(size: 11, weight: .semibold))
                                        .scaleEffect(isSelected ? 1.06 : 1.0)
                                    Text(tab.rawValue)
                                        .font(.system(size: 11.8, weight: isSelected ? .semibold : .medium))
                                        .lineLimit(1)
                                    if tab == .general && updater.hasUpdateAvailable && !isSelected {
                                        Circle()
                                            .fill(Color.green)
                                            .frame(width: 6, height: 6)
                                    }
                                }
                                .foregroundColor(isSelected ? .white : .primary.opacity(0.82))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background {
                                    if isSelected {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(Color.accentColor)
                                            .matchedGeometryEffect(id: "activeSettingsTab", in: tabNamespace)
                                            .shadow(color: Color.accentColor.opacity(0.32), radius: 6, x: 0, y: 2)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(controlBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 12)

                Divider()
                    .opacity(colorScheme == .dark ? 0.25 : 0.45)

                ScrollView {
                    VStack(spacing: 15) {
                        switch selectedTab {
                        case .general:
                            generalTabContent
                        case .aiEngine:
                            aiEngineTabContent
                        case .sprites:
                            spritesTabContent
                        case .permissions:
                            permissionsTabContent
                        }
                    }
                    .id(selectedTab)
                    .transition(.opacity.combined(with: .offset(y: 6)))
                    .padding(20)
                }
            }
        }
        .frame(width: 490, height: 700)
        .alert("Reset Setup & Local Data?", isPresented: $showResetDataAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset & Relaunch", role: .destructive) {
                AppUninstaller.resetAllDataAndRelaunch()
            }
        } message: {
            Text("This clears all preferences, custom sprite packs, and cached files, then relaunches Deskbuddy with the Setup Guide.")
        }
        .alert("Uninstall Deskbuddy?", isPresented: $showUninstallAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Uninstall Completely", role: .destructive) {
                _ = AppUninstaller.uninstallCompletely()
            }
        } message: {
            if AppUninstaller.canDeleteAppBundle() {
                Text("This resets all Deskbuddy macOS permissions, removes preferences, onboarding state, custom sprite packs, caches, logs, saved state, and deletes Deskbuddy.app so reinstalling starts completely fresh. If macOS keeps Full Disk Access protected, remove it in System Settings → Privacy & Security.")
            } else {
                Text("This resets all Deskbuddy macOS permissions and removes preferences, onboarding state, custom sprite packs, caches, logs, and saved state, then quits. Drag Deskbuddy.app to the Trash manually if needed. If macOS keeps Full Disk Access protected, remove it in System Settings → Privacy & Security.")
            }
        }
        .onAppear {
            refreshPermissionsStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if selectedTab == .permissions {
                refreshPermissionsStatus()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .checkForUpdates)) { _ in
            withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
                selectedTab = .general
            }
        }
    }

    // MARK: - General Tab

    @ViewBuilder
    private var generalTabContent: some View {
        // Identity & Reply Mode Card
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
                        .frame(width: 170)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(controlBackground)
                        .cornerRadius(8)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Reply Mode")
                            .font(.system(size: 13, weight: .medium))
                        Text(
                            settings.companionMode == .companion
                                ? "Flirty/simple replies + code & math brainstorms"
                                : "Practical helper tips + code & math brainstorms"
                        )
                        .font(.system(size: 10.5))
                        .foregroundColor(.secondary)
                    }
                    Spacer()
                    Picker("", selection: $settings.companionModeRaw) {
                        ForEach(CompanionMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 175)
                }
            }
        }

        // Global Screen Check & Intelligence Card
        settingsCard {
            VStack(alignment: .leading, spacing: 12) {
                leftAlignedToggle(isOn: $settings.screenReactionsEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("React to Window Changes")
                            .font(.system(size: 13, weight: .semibold))
                        Text("Low battery: only captures when apps or windows switch (pauses in Low Power Mode)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }

                if settings.screenReactionsEnabled {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Min Cooldown Between Windows")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(Int(settings.aiCheckInterval))s")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        Slider(value: $settings.aiCheckInterval, in: 3.0...20.0, step: 1.0)
                    }
                    .padding(.leading, 46)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                Divider()

                leftAlignedToggle(isOn: $settings.activeAvatar) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Active Avatar (Text Replies)")
                            .font(.system(size: 13, weight: .semibold))
                        Text("ON: text replies • OFF: expressions only (or click 3x)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }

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
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .animation(.spring(response: 0.28, dampingFraction: 0.85), value: settings.screenReactionsEnabled)
            .animation(.spring(response: 0.28, dampingFraction: 0.85), value: settings.activeAvatar)
        }

        // Connected Apps Card
        settingsCard {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Connected Apps")
                            .font(.system(size: 13.5, weight: .bold))
                        Text("Auto-idle when asleep · \(integrations.powerStateLabel)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("Sync Now") {
                        Task {
                            await integrations.requestAllEnabledPermissions()
                            integrations.refreshAll(force: true)
                            refreshPermissionsStatus()
                        }
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(controlBackground)
                    .clipShape(Capsule())
                    .buttonStyle(.plain)
                }

                Divider()

                integrationRow(
                    title: "Calendar Event Alarms",
                    detail: settings.calendarAlertsEnabled ? integrations.nextEventSummary : "Disabled",
                    status: integrations.calendarStatus,
                    isOn: $settings.calendarAlertsEnabled
                )

                integrationRow(
                    title: "Reminders Alerts",
                    detail: settings.remindersAlertsEnabled ? integrations.nextReminderSummary : "Disabled",
                    status: integrations.remindersStatus,
                    isOn: $settings.remindersAlertsEnabled
                )

                integrationRow(
                    title: "Contacts & Birthdays",
                    detail: integrations.todaysBirthdays.isEmpty
                        ? "Matches Mail senders & checks birthdays"
                        : "Today: \(integrations.todaysBirthdays.joined(separator: ", "))",
                    status: integrations.contactsStatus,
                    isOn: $settings.contactsLinkEnabled
                )

                integrationRow(
                    title: "Spotify & Apple Music",
                    detail: integrations.musicNowPlaying,
                    status: !settings.musicLinkEnabled
                        ? "Disabled"
                        : (integrations.activeMusicApp.isEmpty ? "Live" : integrations.activeMusicApp),
                    isOn: $settings.musicLinkEnabled
                )

                Divider()

                integrationRow(
                    title: "Mail & OTP Reader",
                    detail: "Announces new emails & extracts OTP codes",
                    status: integrations.lastMailCheckStatus,
                    isOn: $settings.mailOTPEnabled
                )

                integrationRow(
                    title: "Messages OTP & Summary",
                    detail: integrations.needsFullDiskAccess
                        ? "Requires Full Disk Access to read chat.db (read-only)"
                        : "Latest: \(integrations.latestMessageSummary)",
                    status: integrations.messagesStatus,
                    isOn: $settings.messagesOTPEnabled
                )

                if settings.messagesOTPEnabled && integrations.needsFullDiskAccess {
                    HStack {
                        Text("Check Full Disk Access in Permissions tab")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Spacer()
                        Button("Open Tab") {
                            selectedTab = .permissions
                            refreshPermissionsStatus()
                        }
                        .font(.system(size: 11.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(controlBackground)
                        .clipShape(Capsule())
                        .buttonStyle(.plain)
                    }
                    .padding(.leading, 4)
                }

                if settings.mailOTPEnabled || settings.messagesOTPEnabled {
                    leftAlignedToggle(isOn: $settings.autoCopyOTP) {
                        Text("Auto-copy detected OTP to clipboard")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }

                    if let otp = integrations.lastDetectedOTP {
                        HStack {
                            Text("Latest OTP: \(otp)")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            if let sender = integrations.lastOTPSender {
                                Text("(\(sender))")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Button("Copy") {
                                integrations.copyLastOTPToPasteboard()
                            }
                            .font(.system(size: 11.5, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(controlBackground)
                            .clipShape(Capsule())
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(controlBackground)
                        .cornerRadius(10)
                    }
                }

                Divider()

                integrationRow(
                    title: "Notes Link",
                    detail: "Latest: \(integrations.latestNoteTitle)",
                    status: integrations.notesStatus,
                    isOn: $settings.notesLinkEnabled
                )

                integrationRow(
                    title: "Phone, FaceTime & WhatsApp",
                    detail: integrations.callState == .idle
                        ? "Live call detection via app windows, OCR & mic"
                        : integrations.activeCallLabel,
                    status: integrations.phoneStatus,
                    isOn: $settings.phoneLinkEnabled
                )

                if settings.phoneLinkEnabled {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(
                                integrations.callState == .active ? Color.green :
                                integrations.callState == .ringing ? Color.orange :
                                Color.secondary.opacity(0.4)
                            )
                            .frame(width: 7, height: 7)
                        Text(
                            integrations.callState == .idle
                                ? "No active call"
                                : integrations.activeCallLabel
                        )
                        .font(.system(size: 11.5, weight: integrations.callState == .idle ? .regular : .semibold))
                        .foregroundColor(integrations.callState == .idle ? .secondary : .primary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(controlBackground)
                    .cornerRadius(8)
                }
            }
        }

        // Movement & Shortcuts Card
        settingsCard {
            VStack(alignment: .leading, spacing: 12) {
                leftAlignedToggle(isOn: $settings.followCursor) {
                    Text("Follow Cursor")
                        .font(.system(size: 13, weight: .medium))
                }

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
                    .padding(.leading, 46)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                Divider()

                HStack {
                    Text("Hide / Summon Shortcut")
                        .font(.system(size: 13, weight: .medium))
                    Spacer()
                    Text("⌘ ⇧ D")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(controlBackground)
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
                    .background(controlBackground)
                    .clipShape(Capsule())
                    .buttonStyle(.plain)
                }
            }
        }

        // GitHub Updates Card
        updatesCard

        // Uninstall & Reset Card
        uninstallCard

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

    private var uninstallCard: some View {
        settingsCard {
            VStack(alignment: .leading, spacing: 11) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Uninstall & Reset")
                        .font(.system(size: 13.5, weight: .bold))
                    Text("Uninstall removes Deskbuddy.app, all macOS permissions, preferences, sprite packs, caches, logs & saved state so reinstalling starts completely fresh.")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Divider()

                HStack(spacing: 8) {
                    Button(action: {
                        showResetDataAlert = true
                    }) {
                        Text("Reset Setup & Data")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(controlBackground)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(action: {
                        showUninstallAlert = true
                    }) {
                        Text("Uninstall Deskbuddy…")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.red.opacity(0.88))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - AI Engine Tab

    @ViewBuilder
    private var aiEngineTabContent: some View {
        let aiAvailable = SystemLanguageModel.default.isAvailable
        #if arch(arm64)
        let macArchLabel = "Apple Silicon (arm64)"
        #else
        let macArchLabel = "Intel Mac (x86_64)"
        #endif

        // Active Engine Card
        settingsCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Active AI Engine")
                            .font(.system(size: 13.5, weight: .bold))
                        Text("Detected architecture: \(macArchLabel)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(aiAvailable ? "Active" : "Unavailable")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(aiAvailable ? .green : .orange)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background((aiAvailable ? Color.green : Color.orange).opacity(0.14))
                        .clipShape(Capsule())
                }

                Divider()

                HStack(spacing: 10) {
                    Circle()
                        .fill(aiAvailable ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Apple Intelligence (On-Device)")
                            .font(.system(size: 12.5, weight: .semibold))
                        Text(
                            aiAvailable
                                ? "Running privately on this Mac via FoundationModels — zero cloud API keys."
                                : "Enable Apple Intelligence in System Settings on a supported Apple Silicon Mac."
                        )
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                }

                Button(action: {
                    integrations.openAppleIntelligenceSettings()
                }) {
                    Text("Open Apple Intelligence Settings")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(controlBackground)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }

        // Intel Macs Coming Soon Card
        settingsCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Intel Macs")
                            .font(.system(size: 13.5, weight: .bold))
                        Text("Alternative AI engines for Macs without Apple Intelligence")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text("Coming Soon")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(.blue)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.14))
                        .clipShape(Capsule())
                }

                Divider()

                aiProviderRow(
                    title: "Local Models (Ollama / LM Studio)",
                    detail: "Run open-source models locally on Intel Macs with full privacy.",
                    status: "Coming Soon"
                )
                aiProviderRow(
                    title: "Custom API Endpoint",
                    detail: "Connect your own OpenAI-compatible server or cloud API key.",
                    status: "Coming Soon"
                )
                aiProviderRow(
                    title: "Universal macOS Build",
                    detail: "Ship arm64 + x86_64 builds together once Intel AI engines land.",
                    status: "Planned"
                )

                Text("Intel Mac support is currently in development. Apple Silicon Macs continue to use fast, zero-cost on-device Apple Intelligence automatically.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func aiProviderRow(title: String, detail: String, status: String) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Circle()
                .fill(Color.secondary.opacity(0.4))
                .frame(width: 7, height: 7)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            Text(status)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(controlBackground)
                .clipShape(Capsule())
        }
    }

    private var updatesCard: some View {
        settingsCard {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Updates")
                            .font(.system(size: 13.5, weight: .bold))
                        Text("Current version \(updater.currentVersionLabel)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button(action: {
                        Task {
                            await updater.checkForUpdates(userInitiated: true)
                        }
                    }) {
                        HStack(spacing: 5) {
                            if case .checking = updater.state {
                                ProgressView()
                                    .controlSize(.mini)
                            }
                            Text(checkButtonLabel)
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(controlBackground)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(updater.isBusy)
                }

                Divider()

                leftAlignedToggle(isOn: $settings.autoCheckUpdates) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Check automatically once a day")
                            .font(.system(size: 12.5, weight: .medium))
                        if let checked = updater.lastCheckedDate {
                            Text("Last checked \(checked, style: .relative) ago")
                                .font(.system(size: 10.5))
                                .foregroundColor(.secondary)
                        } else {
                            Text("Only checks on launch or wake (skips Low Power Mode)")
                                .font(.system(size: 10.5))
                                .foregroundColor(.secondary)
                        }
                    }
                }

                leftAlignedToggle(isOn: $settings.autoInstallUpdates) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Download & install updates automatically")
                            .font(.system(size: 12.5, weight: .medium))
                        Text("Installs silently when Deskbuddy.app is in /Applications (skips Low Power Mode)")
                            .font(.system(size: 10.5))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                updateStateContent
            }
        }
    }

    private var checkButtonLabel: String {
        if case .checking = updater.state {
            return "Checking…"
        }
        return "Check Now"
    }

    @ViewBuilder
    private var updateStateContent: some View {
        switch updater.state {
        case .idle, .checking:
            EmptyView()

        case .upToDate(let version):
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 7, height: 7)
                Text("Deskbuddy v\(version) is up to date.")
                    .font(.system(size: 11.5))
                    .foregroundColor(.secondary)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(controlBackground)
            .cornerRadius(9)

        case .updateAvailable(let release, let asset):
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 7, height: 7)
                    Text("Update available: \(release.displayVersion)")
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    if asset.size > 0 {
                        Text(ByteCountFormatter.string(fromByteCount: asset.size, countStyle: .file))
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }

                if let notes = release.body?.trimmingCharacters(in: .whitespacesAndNewlines), !notes.isEmpty {
                    ScrollView {
                        Text(notes)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 84)
                }

                HStack(spacing: 8) {
                    Button(action: {
                        updater.startInstall(release: release, asset: asset)
                    }) {
                        Text("Install & Restart")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(Color.accentColor)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button("Release Page") {
                        updater.openReleasePage()
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(cardBackground)
                    .clipShape(Capsule())
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(controlBackground)
            .cornerRadius(10)

        case .downloading(let progress, let downloaded, let total, let version):
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Downloading \(version)…")
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    if total > 0 {
                        Text("\(ByteCountFormatter.string(fromByteCount: downloaded, countStyle: .file)) / \(ByteCountFormatter.string(fromByteCount: total, countStyle: .file))")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(.secondary)
                    } else {
                        Text(ByteCountFormatter.string(fromByteCount: downloaded, countStyle: .file))
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
                if total > 0 {
                    ProgressView(value: progress)
                } else {
                    ProgressView()
                        .controlSize(.small)
                }
                HStack {
                    Spacer()
                    Button("Cancel") {
                        updater.cancelDownload()
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(cardBackground)
                    .clipShape(Capsule())
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(controlBackground)
            .cornerRadius(10)

        case .installing(let status):
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text(status)
                    .font(.system(size: 12, weight: .medium))
                Spacer()
            }
            .padding(10)
            .background(controlBackground)
            .cornerRadius(10)

        case .error(let message):
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.orange)
                    .frame(width: 7, height: 7)
                Text(message)
                    .font(.system(size: 11))
                    .foregroundColor(.orange)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Button("Open") {
                    updater.openReleasePage()
                }
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(cardBackground)
                .clipShape(Capsule())
                .buttonStyle(.plain)
            }
            .padding(10)
            .background(controlBackground)
            .cornerRadius(10)
        }
    }

    // MARK: - Sprites Customization Tab

    @ViewBuilder
    private var spritesTabContent: some View {
        // Live Preview Stage Card
        settingsCard {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        let resolved = packManager.activePack.bestAvailablePose(persona: settings.persona, requestedPose: previewPose)
                        Text("Live Sprite Preview")
                            .font(.system(size: 13.5, weight: .bold))
                        Text(
                            resolved.isNative
                                ? "\(packManager.activePack.name) · \(settings.persona.rawValue) · \(previewPose.capitalized)"
                                : "\(packManager.activePack.name) · \(previewPose.capitalized) → \(resolved.pose)"
                        )
                        .font(.system(size: 11))
                        .foregroundColor(resolved.isNative ? .secondary : .orange)
                    }
                    Spacer()
                    Picker("", selection: $settings.personaRaw) {
                        ForEach(BuddyPersona.allCases) { p in
                            Text(p.rawValue).tag(p.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 120)
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.accentColor.opacity(colorScheme == .dark ? 0.22 : 0.12),
                                    controlBackground
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 152)

                    VStack(spacing: 6) {
                        ThoughtCloudView(
                            text: "Hi! Using \(packManager.activePack.name)!",
                            theme: settings.bubbleTheme
                        )
                        .scaleEffect(0.76)

                        if let previewImage = previewSpriteImage {
                            Image(nsImage: previewImage)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 78, height: 78)
                                .id("\(packManager.activePackID)-\(settings.persona.rawValue)-\(previewPose)")
                                .transition(.scale(scale: 0.84).combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.28, dampingFraction: 0.72), value: previewPose)
                    .animation(.spring(response: 0.28, dampingFraction: 0.78), value: packManager.activePackID)
                    .animation(.spring(response: 0.28, dampingFraction: 0.78), value: settings.personaRaw)
                }

                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        poseChip("Idle", pose: "idle", mood: .normal, text: "")
                        poseChip("Blush", pose: "blush", mood: .blush, text: "Hehe, why are you clicking me?")
                        poseChip("Kiss", pose: "kiss", mood: .kiss, text: "Mwah! You're my favorite human!")
                        poseChip("Sit", pose: "sit", mood: .sit, text: "Taking a quick rest.")
                    }
                    HStack(spacing: 6) {
                        poseChip("Music", pose: "music", mood: .music, text: "")
                        poseChip("Dance", pose: "dance1", mood: .dance, text: "")
                        poseChip("Shock", pose: "surprised", mood: .surprised, text: "Whoa!")
                        poseChip("Walk", pose: "walk1", mood: .normal, text: "")
                    }
                    HStack(spacing: 6) {
                        poseChip("Think", pose: "thinking", mood: .thinking, text: "Hmm, let me think...")
                        poseChip("Write", pose: "writing", mood: .writing, text: "Jotting this down!")
                        poseChip("Call", pose: "call", mood: .call, text: "On a call right now!")
                        poseChip("Code", pose: "coding", mood: .coding, text: "Debugging with you!")
                    }
                    HStack(spacing: 6) {
                        poseChip("Read", pose: "reading", mood: .reading, text: "Reading your updates!")
                        poseChip("Cheer", pose: "celebrate", mood: .celebrate, text: "Yay! Nice win!")
                        poseChip("Sleepy", pose: "sleepy", mood: .sleepy, text: "Getting sleepy...")
                        poseChip("Wave", pose: "wave", mood: .wave, text: "Hey there!")
                    }
                }
            }
        }

        // Sprite Pack Importer & Picker Card
        settingsCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sprite Packs")
                            .font(.system(size: 13.5, weight: .bold))
                        Text("Select an extracted folder or .zip — the folder name becomes the sprite name.")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                HStack(spacing: 8) {
                    Button(action: {
                        packManager.pickAndImportFolder()
                    }) {
                        Label("Import Folder…", systemImage: "folder.badge.plus")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(Color.accentColor)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(action: {
                        packManager.pickAndImportZip()
                    }) {
                        Label("Import .zip…", systemImage: "doc.zipper")
                            .font(.system(size: 11.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(controlBackground)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(action: {
                        packManager.openSpritesFolderInFinder()
                    }) {
                        Image(systemName: "arrow.up.forward.square")
                            .font(.system(size: 13, weight: .medium))
                            .padding(7)
                            .background(controlBackground)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Open Deskbuddy Sprites folder in Finder")

                    Button(action: {
                        packManager.reloadPacks()
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12.5, weight: .medium))
                            .padding(7)
                            .background(controlBackground)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Rescan imported sprite packs")
                }

                if let msg = packManager.lastImportMessage {
                    HStack(spacing: 6) {
                        Image(systemName: packManager.lastImportIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .foregroundColor(packManager.lastImportIsError ? .orange : .green)
                            .font(.system(size: 11.5))
                        Text(msg)
                            .font(.system(size: 11))
                            .foregroundColor(packManager.lastImportIsError ? .orange : .secondary)
                            .lineLimit(2)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(controlBackground)
                    .cornerRadius(8)
                }

                VStack(spacing: 8) {
                    ForEach(packManager.packs) { pack in
                        spritePackRow(pack)
                    }
                }
            }
        }

        // Detected Poses Checklist Card
        settingsCard {
            let matched = packManager.activePack.matchedPoseSet(for: settings.persona)
            let coreFound = SpritePack.corePoses.filter { matched.contains($0) }.count
            let extraFound = SpritePack.extraPoses.filter { matched.contains($0) }.count

            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    Text("Core Poses (\(settings.persona.rawValue))")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("\(coreFound)/\(SpritePack.corePoses.count) found")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(coreFound == SpritePack.corePoses.count ? .green : .orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(controlBackground)
                        .clipShape(Capsule())
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 6)], spacing: 6) {
                    ForEach(SpritePack.corePoses, id: \.self) { pose in
                        let isFound = matched.contains(pose)
                        HStack(spacing: 4) {
                            Circle()
                                .fill(isFound ? Color.green : Color.secondary.opacity(0.35))
                                .frame(width: 6, height: 6)
                            Text(pose)
                                .font(.system(size: 10.5, weight: isFound ? .semibold : .regular, design: .monospaced))
                                .foregroundColor(isFound ? .primary : .secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(controlBackground)
                        .cornerRadius(7)
                    }
                }

                Divider()

                HStack {
                    Text("Extra Expressions (Optional)")
                        .font(.system(size: 12.5, weight: .semibold))
                    Spacer()
                    Text("\(extraFound)/\(SpritePack.extraPoses.count) custom")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(extraFound > 0 ? .green : .secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(controlBackground)
                        .clipShape(Capsule())
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 6)], spacing: 6) {
                    ForEach(SpritePack.extraPoses, id: \.self) { pose in
                        let resolved = packManager.activePack.bestAvailablePose(persona: settings.persona, requestedPose: pose)
                        HStack(spacing: 4) {
                            Circle()
                                .fill(resolved.isNative ? Color.green : Color.orange.opacity(0.7))
                                .frame(width: 6, height: 6)
                            Text(resolved.isNative ? pose : "\(pose) → \(resolved.pose)")
                                .font(.system(size: 10, weight: resolved.isNative ? .semibold : .regular, design: .monospaced))
                                .foregroundColor(resolved.isNative ? .primary : .secondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(controlBackground)
                        .cornerRadius(7)
                    }
                }

                Text("Missing extra expressions automatically adjust to the closest available pose above (and show a small badge). As soon as a pack includes e.g. thinking.png, writing.png, or call.png, Deskbuddy uses it automatically.")
                    .font(.system(size: 10.5))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }

        // Size & Cloud Theme Card
        settingsCard {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Avatar Size")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Text("\(Int(settings.spriteSize)) px")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    Slider(value: $settings.spriteSize, in: 64...160, step: 8)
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
                    .frame(width: 200)
                }
            }
        }
    }

    private func spritePackRow(_ pack: SpritePack) -> some View {
        let isSelected = (packManager.activePackID == pack.id)
        let thumb = packManager.image(packID: pack.id, persona: settings.persona, pose: "idle").image

        return HStack(spacing: 10) {
            Button(action: {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                    packManager.selectPack(pack)
                }
            }) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.accentColor.opacity(isSelected ? (colorScheme == .dark ? 0.24 : 0.14) : 0.06))
                            .frame(width: 44, height: 44)

                        if let thumb {
                            Image(nsImage: thumb)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 36, height: 36)
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(pack.name)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            if isSelected {
                                Text("Active")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.accentColor)
                                    .clipShape(Capsule())
                            }
                        }
                        Text(pack.summaryLabel)
                            .font(.system(size: 10.5))
                            .foregroundColor(.secondary)
                    }

                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if !pack.isBuiltIn {
                Button(action: {
                    packManager.removePack(pack)
                }) {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .padding(6)
                        .background(controlBackground)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .help("Remove \(pack.name)")
            }
        }
        .padding(9)
        .background(controlBackground.opacity(isSelected ? 1.0 : 0.55))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isSelected ? Color.accentColor : cardBorder, lineWidth: isSelected ? 2 : 1)
        )
    }

    // MARK: - Permissions Tab

    @ViewBuilder
    private var permissionsTabContent: some View {
        let readyCount = permissionItems.filter { $0.level == .granted }.count
        let totalCount = max(permissionItems.count, 1)

        settingsCard {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(readyCount) of \(totalCount) permissions ready")
                        .font(.system(size: 14, weight: .bold))
                    Text("Live macOS privacy & capability check")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button("Refresh") {
                    refreshPermissionsStatus()
                }
                .font(.system(size: 11.5, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(controlBackground)
                .clipShape(Capsule())
                .buttonStyle(.plain)

                Button("Request All") {
                    Task {
                        _ = CGRequestScreenCaptureAccess()
                        await integrations.requestAllEnabledPermissions()
                        refreshPermissionsStatus()
                    }
                }
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Color.accentColor)
                .clipShape(Capsule())
                .buttonStyle(.plain)
            }
        }

        settingsCard {
            VStack(spacing: 12) {
                ForEach(Array(permissionItems.enumerated()), id: \.element.id) { index, item in
                    permissionRow(item)
                    if index < permissionItems.count - 1 {
                        Divider()
                    }
                }
            }
        }

        settingsCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.secondary)
                    .font(.system(size: 14))
                    .padding(.top, 1)

                Text("After enabling Screen Recording or Full Disk Access in System Settings, choose Quit & Reopen so macOS applies the updated permission to Deskbuddy.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func permissionRow(_ item: PermissionStatusItem) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(item.level.color)
                .frame(width: 9, height: 9)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 12.5, weight: .semibold))
                    Text(item.statusText)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(item.level.color)
                }
                Text(item.detail)
                    .font(.system(size: 10.5))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 6)

            Button(item.actionLabel) {
                item.action()
            }
            .font(.system(size: 11, weight: .semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(controlBackground)
            .clipShape(Capsule())
            .buttonStyle(.plain)
        }
    }

    private func refreshPermissionsStatus() {
        var items: [PermissionStatusItem] = []

        // 1. Screen Recording
        let hasScreen = CGPreflightScreenCaptureAccess()
        items.append(
            PermissionStatusItem(
                id: "screen",
                title: "Screen Recording",
                detail: "Needed to react when you switch windows or brainstorm code/math.",
                statusText: hasScreen ? "Allowed" : "Needs Access",
                level: hasScreen ? .granted : .needsAction,
                actionLabel: hasScreen ? "Settings" : "Grant",
                action: {
                    if !hasScreen {
                        _ = CGRequestScreenCaptureAccess()
                    }
                    integrations.openPrivacySettings(anchor: "Privacy_ScreenCapture")
                }
            )
        )

        // 2. Apple Intelligence
        let aiAvailable = SystemLanguageModel.default.isAvailable
        items.append(
            PermissionStatusItem(
                id: "ai",
                title: "Apple Intelligence",
                detail: "Powers on-device AI screen reactions and short message summaries.",
                statusText: aiAvailable ? "Ready" : "Unavailable",
                level: aiAvailable ? .granted : .unavailable,
                actionLabel: "Settings",
                action: {
                    integrations.openAppleIntelligenceSettings()
                }
            )
        )

        // 3. Calendar
        let calStatus = EKEventStore.authorizationStatus(for: .event)
        let calGranted = (calStatus == .fullAccess)
        items.append(
            PermissionStatusItem(
                id: "calendar",
                title: "Calendar",
                detail: "Reads upcoming events to show event alarms.",
                statusText: calGranted ? "Allowed" : (calStatus == .notDetermined ? "Not Requested" : "Denied"),
                level: calGranted ? .granted : .needsAction,
                actionLabel: calStatus == .notDetermined ? "Grant" : "Settings",
                action: {
                    if calStatus == .notDetermined {
                        Task {
                            await integrations.requestCalendarPermission()
                            refreshPermissionsStatus()
                        }
                    } else {
                        integrations.openPrivacySettings(anchor: "Privacy_Calendars")
                    }
                }
            )
        )

        // 4. Reminders
        let remStatus = EKEventStore.authorizationStatus(for: .reminder)
        let remGranted = (remStatus == .fullAccess)
        items.append(
            PermissionStatusItem(
                id: "reminders",
                title: "Reminders",
                detail: "Checks due reminders and shows heads-up bubbles.",
                statusText: remGranted ? "Allowed" : (remStatus == .notDetermined ? "Not Requested" : "Denied"),
                level: remGranted ? .granted : .needsAction,
                actionLabel: remStatus == .notDetermined ? "Grant" : "Settings",
                action: {
                    if remStatus == .notDetermined {
                        Task {
                            await integrations.requestRemindersPermission()
                            refreshPermissionsStatus()
                        }
                    } else {
                        integrations.openPrivacySettings(anchor: "Privacy_Reminders")
                    }
                }
            )
        )

        // 5. Contacts
        let contactsAuth = CNContactStore.authorizationStatus(for: .contacts)
        let contactsGranted = (contactsAuth == .authorized)
        items.append(
            PermissionStatusItem(
                id: "contacts",
                title: "Contacts",
                detail: "Matches sender names on Mail/Messages and tracks birthdays.",
                statusText: contactsGranted ? "Allowed" : (contactsAuth == .notDetermined ? "Not Requested" : "Denied"),
                level: contactsGranted ? .granted : .needsAction,
                actionLabel: contactsAuth == .notDetermined ? "Grant" : "Settings",
                action: {
                    if contactsAuth == .notDetermined {
                        Task {
                            await integrations.requestContactsPermission()
                            refreshPermissionsStatus()
                        }
                    } else {
                        integrations.openPrivacySettings(anchor: "Privacy_Contacts")
                    }
                }
            )
        )

        // 6. Full Disk Access (Messages)
        let hasFDA = integrations.probeFullDiskAccess()
        items.append(
            PermissionStatusItem(
                id: "fda",
                title: "Full Disk Access",
                detail: "Read-only access to Messages chat.db for OTPs & 8-word summaries.",
                statusText: hasFDA ? "Allowed" : "Needs Access",
                level: hasFDA ? .granted : .needsAction,
                actionLabel: hasFDA ? "Settings" : "Open Settings",
                action: {
                    integrations.openFullDiskAccessSettings()
                }
            )
        )

        // 7. Automation (Mail, Notes, Music, Spotify)
        let autoDenied = integrations.lastMailCheckStatus.contains("Allow Automation")
            || integrations.notesStatus.contains("Allow Automation")
            || integrations.musicNowPlaying.contains("Allow Automation")
        items.append(
            PermissionStatusItem(
                id: "automation",
                title: "Automation (Mail, Notes, Music, Spotify)",
                detail: "Allows AppleScript checks when Mail, Notes, Music, or Spotify are open.",
                statusText: autoDenied ? "Needs Approval" : "Managed by macOS",
                level: autoDenied ? .needsAction : .granted,
                actionLabel: "Settings",
                action: {
                    integrations.openPrivacySettings(anchor: "Privacy_Automation")
                }
            )
        )

        permissionItems = items
    }

    // MARK: - Shared Helpers

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(cardBorder, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.28 : 0.05), radius: 10, x: 0, y: 4)
    }

    /// Aligns every macOS switch toggle down a crisp left edge instead of staggering after text width.
    private func leftAlignedToggle<Content: View>(
        isOn: Binding<Bool>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)

            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                isOn.wrappedValue.toggle()
            }
        }
    }

    private func integrationRow(
        title: String,
        detail: String,
        status: String,
        isOn: Binding<Bool>
    ) -> some View {
        leftAlignedToggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold))
                    Text(status)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .onChange(of: isOn.wrappedValue) { _, _ in
            Task {
                await integrations.requestAllEnabledPermissions()
                integrations.refreshAll(force: true)
                refreshPermissionsStatus()
            }
        }
    }

    private func poseChip(_ title: String, pose: String, mood: BuddyMood, text: String) -> some View {
        let isSelected = (previewPose == pose)
        return Button(action: {
            previewPose = pose
            NotificationCenter.default.post(name: .buddyMoodChanged, object: mood)
            if text.isEmpty {
                NotificationCenter.default.post(name: .hideBubble, object: nil)
            } else {
                NotificationCenter.default.post(name: .triggerBubble, object: text)
            }
        }) {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                .foregroundColor(isSelected ? .white : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(isSelected ? Color.accentColor : controlBackground)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
