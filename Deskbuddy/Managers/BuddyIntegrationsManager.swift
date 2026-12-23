import Foundation
import AppKit
import ApplicationServices
import Combine
import EventKit
import CoreAudio
import SQLite3
import FoundationModels
@preconcurrency import Contacts

enum BuddyCallState: String {
    case idle
    case ringing
    case active
}

private struct AppleScriptError: Error, Sendable {
    let message: String
}

/// Carries an alert payload for BuddyView (OTP codes, calendar alarms, reminders, mail, birthdays).
struct BuddyAlertPayload {
    let text: String
    let mood: BuddyMood
    let duration: Double
    let playSound: Bool
}

/// Links Deskbuddy with macOS Calendar, Reminders, Contacts, Music, Mail (with OTP detection),
/// Notes, and Phone/FaceTime using public APIs and macOS Automation (AppleScript).
@MainActor
final class BuddyIntegrationsManager: ObservableObject {
    static let shared = BuddyIntegrationsManager()

    // MARK: - Published Status for SettingsView
    @Published var calendarStatus: String = "Not connected"
    @Published var remindersStatus: String = "Not connected"
    @Published var contactsStatus: String = "Not connected"
    @Published var musicNowPlaying: String = "Not playing"
    @Published private(set) var isMusicPlaying: Bool = false
    @Published var activeMusicApp: String = ""
    @Published var lastMailCheckStatus: String = "Idle"
    @Published var messagesStatus: String = "Idle"
    @Published var latestMessageSummary: String = "None yet"
    @Published var needsFullDiskAccess: Bool = false
    @Published var notesStatus: String = "Idle"
    @Published var phoneStatus: String = "Idle"
    @Published var callState: BuddyCallState = .idle
    @Published var activeCallApp: String = ""
    @Published var activeCallLabel: String = ""

    @Published var nextEventSummary: String = "No upcoming events today"
    @Published var nextReminderSummary: String = "No due reminders"
    @Published var latestNoteTitle: String = "None yet"
    @Published var todaysBirthdays: [String] = []

    @Published var lastDetectedOTP: String?
    @Published var lastOTPSender: String?
    @Published var powerStateLabel: String = "Active"

    // MARK: - Core Stores & Timers
    private let eventStore = EKEventStore()
    private let contactStore = CNContactStore()
    private let scriptQueue = DispatchQueue(label: "com.mv33.Deskbuddy.applescript", qos: .utility)
    private let messagesQueue = DispatchQueue(label: "com.mv33.Deskbuddy.messages", qos: .utility)

    private var calendarTimer: Timer?
    private var mailNotesMessagesTimer: Timer?
    private var callMonitorTimer: Timer?
    private var callMonitorInterval: TimeInterval = 0
    private var isStarted: Bool = false
    private var isSuspended: Bool = false
    private var lastMessagesDBModDate: Date?
    private var lastMessagesWALModDate: Date?
    private var lastFDARetryDate: Date = .distantPast
    private var lastContactsRefreshDate: Date = .distantPast
    private var lastScreenCallDetectedAt: Date = .distantPast
    private var lastScreenCallApp: String = ""
    private var lastScreenCallKind: String = ""
    private var lastScreenCallState: BuddyCallState = .idle

    // MARK: - Deduplication State
    private var alertedEventKeys: Set<String> = []
    private var alertedReminderKeys: Set<String> = []
    private var alertedBirthdayDateKey: String = ""
    private var seenMailIDs: Set<String> = []
    private var didSeedMailIDs: Bool = false
    private var lastSeenNoteSignature: String = ""
    private var didSeedNotes: Bool = false
    private var lastMusicTrackSignature: String = ""
    private var musicPlayerStates: [String: (isPlaying: Bool, label: String, signature: String, status: String)] = [:]
    private var isCheckingMail: Bool = false
    private var isCheckingMessages: Bool = false
    private var didSeedMessages: Bool = false
    private var lastSeenMessageROWID: Int64 = 0
    private var isCheckingNotes: Bool = false

    // Cached contact lookups
    private var emailToNameCache: [String: String] = [:]
    private var phoneDigitsToNameCache: [String: String] = [:]

    private init() {}

    // MARK: - Lifecycle

    func start(promptIfNotDetermined: Bool = false) {
        guard !isStarted else { return }
        isStarted = true

        observeEventStoreChanges()
        observeContactsChanges()
        observeMusicNotifications()
        observePhoneApps()
        observePowerStateChanges()

        Task {
            if promptIfNotDetermined {
                await requestAllEnabledPermissions()
            }
            refreshAll(force: true)
            scheduleBackgroundTimers()
            updateCallMonitorTimer()
            updatePowerStateLabel()
        }
    }

    /// Checks Automation (Apple Events) consent without triggering a macOS popup
    /// unless `allowPrompt` is true. Prevents repeated prompts on every relaunch.
    private func canAutomate(bundleID: String, allowPrompt: Bool) -> Bool {
        if allowPrompt { return true }
        guard let running = NSWorkspace.shared.runningApplications.first(where: {
            $0.bundleIdentifier?.caseInsensitiveCompare(bundleID) == .orderedSame
        }), let exactID = running.bundleIdentifier else {
            return false
        }
        let target = NSAppleEventDescriptor(bundleIdentifier: exactID)
        guard let aeDesc = target.aeDesc else { return false }
        let status = AEDeterminePermissionToAutomateTarget(aeDesc, typeWildCard, typeWildCard, false)
        return status == noErr
    }

    func setSuspended(_ suspended: Bool) {
        guard isSuspended != suspended else { return }
        isSuspended = suspended
        if suspended {
            stopAllTimers()
            powerStateLabel = "Idle (paused)"
        } else {
            updatePowerStateLabel()
            if isStarted {
                scheduleBackgroundTimers()
                refreshAll(force: false)
                updateCallMonitorTimer()
            }
        }
    }

    private func stopAllTimers() {
        calendarTimer?.invalidate()
        calendarTimer = nil
        mailNotesMessagesTimer?.invalidate()
        mailNotesMessagesTimer = nil
        callMonitorTimer?.invalidate()
        callMonitorTimer = nil
        callMonitorInterval = 0
    }

    private func observePowerStateChanges() {
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name.NSProcessInfoPowerStateDidChange,
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                let manager = BuddyIntegrationsManager.shared
                manager.updatePowerStateLabel()
                if !manager.isSuspended {
                    manager.scheduleBackgroundTimers()
                    manager.updateCallMonitorTimer()
                }
            }
        }
    }

    private func updatePowerStateLabel() {
        if isSuspended {
            powerStateLabel = "Idle (paused)"
        } else if ProcessInfo.processInfo.isLowPowerModeEnabled {
            powerStateLabel = "Low-power idle"
        } else if callState != .idle {
            powerStateLabel = "Active (on call)"
        } else if runningCallAppNames().isEmpty {
            powerStateLabel = "Eco idle"
        } else {
            powerStateLabel = "Active"
        }
    }

    private func scheduleBackgroundTimers() {
        calendarTimer?.invalidate()
        calendarTimer = nil
        mailNotesMessagesTimer?.invalidate()
        mailNotesMessagesTimer = nil

        guard !isSuspended else { return }

        let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        let calInterval: TimeInterval = lowPower ? 180.0 : 60.0
        let msgInterval: TimeInterval = lowPower ? 90.0 : 30.0

        let calTimer = Timer.scheduledTimer(withTimeInterval: calInterval, repeats: true) { _ in
            Task { @MainActor in
                BuddyIntegrationsManager.shared.runCalendarTick()
            }
        }
        calTimer.tolerance = lowPower ? 45.0 : 15.0
        calendarTimer = calTimer

        let poll = Timer.scheduledTimer(withTimeInterval: msgInterval, repeats: true) { _ in
            Task { @MainActor in
                BuddyIntegrationsManager.shared.runMessagingTick()
            }
        }
        poll.tolerance = lowPower ? 30.0 : 10.0
        mailNotesMessagesTimer = poll
    }

    private func runCalendarTick() {
        guard !isSuspended else { return }
        let settings = BuddySettings.shared
        if settings.calendarAlertsEnabled {
            checkCalendarEvents()
        }
        if settings.remindersAlertsEnabled {
            checkReminders()
        }
        if settings.contactsLinkEnabled {
            refreshContactsAndBirthdays(force: false)
        }
    }

    private func runMessagingTick() {
        guard !isSuspended else { return }
        let settings = BuddySettings.shared
        let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

        if settings.messagesOTPEnabled {
            checkMessagesDatabase(force: false)
        }

        // Skip AppleScript polling in Low Power Mode to preserve battery
        if !lowPower {
            if settings.mailOTPEnabled {
                checkMailInbox(forceSeedAlert: false)
            }
            if settings.notesLinkEnabled {
                checkLatestNote()
            }
        }
    }

    private func updateCallMonitorTimer() {
        let shouldMonitor = !isSuspended && BuddySettings.shared.phoneLinkEnabled && (!runningCallAppNames().isEmpty || callState != .idle)
        guard shouldMonitor else {
            if callMonitorTimer != nil {
                callMonitorTimer?.invalidate()
                callMonitorTimer = nil
                callMonitorInterval = 0
            }
            updatePowerStateLabel()
            return
        }

        let desiredInterval: TimeInterval
        if callState != .idle {
            desiredInterval = 2.0
        } else if ProcessInfo.processInfo.isLowPowerModeEnabled {
            desiredInterval = 10.0
        } else {
            desiredInterval = 5.0
        }

        if callMonitorTimer != nil && callMonitorInterval == desiredInterval {
            return
        }

        callMonitorTimer?.invalidate()
        callMonitorInterval = desiredInterval
        let timer = Timer.scheduledTimer(withTimeInterval: desiredInterval, repeats: true) { _ in
            Task { @MainActor in
                BuddyIntegrationsManager.shared.updatePhoneAppStatus()
            }
        }
        timer.tolerance = desiredInterval * 0.25
        callMonitorTimer = timer
        updatePowerStateLabel()
    }

    func requestAllEnabledPermissions() async {
        let settings = BuddySettings.shared

        if settings.calendarAlertsEnabled {
            await requestCalendarAccess()
        } else {
            calendarStatus = "Disabled"
        }

        if settings.remindersAlertsEnabled {
            await requestRemindersAccess()
        } else {
            remindersStatus = "Disabled"
        }

        if settings.contactsLinkEnabled {
            await requestContactsAccess()
        } else {
            contactsStatus = "Disabled"
        }

        if settings.musicLinkEnabled {
            syncMusicPlaybackStateViaScript(allowPrompt: true)
        } else {
            musicPlayerStates.removeAll()
            activeMusicApp = ""
            musicNowPlaying = "Disabled"
            setMusicActive(false)
        }

        if settings.mailOTPEnabled {
            checkMailInbox(forceSeedAlert: false, allowPrompt: true)
        } else {
            lastMailCheckStatus = "Disabled"
        }

        if settings.messagesOTPEnabled {
            checkMessagesDatabase(force: true)
        } else {
            messagesStatus = "Disabled"
            needsFullDiskAccess = false
        }

        if settings.notesLinkEnabled {
            checkLatestNote(allowPrompt: true)
        } else {
            notesStatus = "Disabled"
        }

        updatePhoneAppStatus()
    }

    func refreshAll(force: Bool = false) {
        let settings = BuddySettings.shared

        if settings.calendarAlertsEnabled {
            checkCalendarEvents()
        } else {
            calendarStatus = "Disabled"
        }

        if settings.remindersAlertsEnabled {
            checkReminders()
        } else {
            remindersStatus = "Disabled"
        }

        if settings.contactsLinkEnabled {
            refreshContactsAndBirthdays(force: force)
        } else {
            contactsStatus = "Disabled"
        }

        if settings.musicLinkEnabled {
            syncMusicPlaybackStateViaScript()
        } else {
            musicPlayerStates.removeAll()
            activeMusicApp = ""
            musicNowPlaying = "Disabled"
            setMusicActive(false)
        }

        if settings.mailOTPEnabled {
            checkMailInbox(forceSeedAlert: false)
        } else {
            lastMailCheckStatus = "Disabled"
        }

        if settings.messagesOTPEnabled {
            checkMessagesDatabase(force: force)
        } else {
            messagesStatus = "Disabled"
            needsFullDiskAccess = false
        }

        if settings.notesLinkEnabled {
            checkLatestNote()
        } else {
            notesStatus = "Disabled"
        }

        if settings.phoneLinkEnabled {
            updatePhoneAppStatus()
        } else {
            phoneStatus = "Disabled"
            updateCallMonitorTimer()
        }
    }

    func copyLastOTPToPasteboard() {
        guard let code = lastDetectedOTP, !code.isEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(code, forType: .string)
        emitAlert("Copied OTP \(code)!", mood: .kiss, duration: 3.0, playSound: false)
    }

    // MARK: - Calendar (EventKit)

    private func observeEventStoreChanges() {
        NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: eventStore,
            queue: .main
        ) { _ in
            Task { @MainActor in
                BuddyIntegrationsManager.shared.checkCalendarEvents()
                BuddyIntegrationsManager.shared.checkReminders()
            }
        }
    }

    private func requestCalendarAccess() async {
        let status = EKEventStore.authorizationStatus(for: .event)
        switch status {
        case .fullAccess:
            calendarStatus = "Connected"
            checkCalendarEvents()
        case .notDetermined:
            do {
                let granted = try await eventStore.requestFullAccessToEvents()
                calendarStatus = granted ? "Connected" : "Access denied"
                if granted { checkCalendarEvents() }
            } catch {
                calendarStatus = "Permission error"
            }
        case .denied, .restricted:
            calendarStatus = "Allow in System Settings"
        case .writeOnly:
            calendarStatus = "Needs Full Access"
        @unknown default:
            calendarStatus = "Unavailable"
        }
    }

    private func checkCalendarEvents() {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
            calendarStatus = "Needs access"
            return
        }
        calendarStatus = "Connected"

        let now = Date()
        let endOfDay = Calendar.current.date(byAdding: .hour, value: 24, to: now) ?? now.addingTimeInterval(86400)
        let predicate = eventStore.predicateForEvents(withStart: now.addingTimeInterval(-120), end: endOfDay, calendars: nil)
        let events = eventStore.events(matching: predicate)
            .filter { !$0.isAllDay }
            .sorted { $0.startDate < $1.startDate }

        let timeFormatter = DateFormatter()
        timeFormatter.timeStyle = .short

        if let next = events.first(where: { $0.endDate > now }) {
            let title = next.title ?? "Event"
            nextEventSummary = "\(title) at \(timeFormatter.string(from: next.startDate))"
        } else {
            nextEventSummary = "No upcoming events in 24h"
        }

        for event in events {
            let eventID = event.eventIdentifier ?? event.calendarItemIdentifier
            let title = (event.title ?? "Event").trimmingCharacters(in: .whitespacesAndNewlines)
            let secondsUntil = event.startDate.timeIntervalSince(now)

            // 5-minute warning
            if secondsUntil > 60 && secondsUntil <= 300 {
                let key = "\(eventID)-5m"
                if alertedEventKeys.insert(key).inserted {
                    let mins = max(1, Int(ceil(secondsUntil / 60.0)))
                    emitAlert(
                        "Event in \(mins)m: \(title) (\(timeFormatter.string(from: event.startDate)))",
                        mood: .surprised,
                        duration: 9.0,
                        playSound: true
                    )
                    return
                }
            }

            // Starting now alert
            if secondsUntil >= -60 && secondsUntil <= 60 {
                let key = "\(eventID)-now"
                if alertedEventKeys.insert(key).inserted {
                    emitAlert(
                        "Event alarm! \"\(title)\" is starting now!",
                        mood: .surprised,
                        duration: 10.0,
                        playSound: true
                    )
                    return
                }
            }
        }
    }

    // MARK: - Reminders (EventKit)

    private func requestRemindersAccess() async {
        let status = EKEventStore.authorizationStatus(for: .reminder)
        switch status {
        case .fullAccess:
            remindersStatus = "Connected"
            checkReminders()
        case .notDetermined:
            do {
                let granted = try await eventStore.requestFullAccessToReminders()
                remindersStatus = granted ? "Connected" : "Access denied"
                if granted { checkReminders() }
            } catch {
                remindersStatus = "Permission error"
            }
        case .denied, .restricted:
            remindersStatus = "Allow in System Settings"
        case .writeOnly:
            remindersStatus = "Needs Full Access"
        @unknown default:
            remindersStatus = "Unavailable"
        }
    }

    private func checkReminders() {
        guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess else {
            remindersStatus = "Needs access"
            return
        }
        remindersStatus = "Connected"

        let now = Date()
        let start = now.addingTimeInterval(-3600)
        let end = now.addingTimeInterval(86400)
        let predicate = eventStore.predicateForIncompleteReminders(withDueDateStarting: start, ending: end, calendars: nil)

        eventStore.fetchReminders(matching: predicate) { [weak self] reminders in
            guard let self, let reminders else { return }
            let sorted = reminders.sorted {
                let d1 = $0.dueDateComponents?.date ?? .distantFuture
                let d2 = $1.dueDateComponents?.date ?? .distantFuture
                return d1 < d2
            }

            Task { @MainActor in
                let formatter = DateFormatter()
                formatter.timeStyle = .short

                if let next = sorted.first, let due = next.dueDateComponents?.date {
                    let title = next.title ?? "Reminder"
                    self.nextReminderSummary = "\(title) at \(formatter.string(from: due))"
                } else {
                    self.nextReminderSummary = "No reminders due soon"
                }

                for reminder in sorted {
                    guard let due = reminder.dueDateComponents?.date else { continue }
                    let secondsUntil = due.timeIntervalSince(now)
                    let key = reminder.calendarItemIdentifier

                    // Alert when due within 2 minutes or recently overdue (up to 5 minutes)
                    if secondsUntil >= -300 && secondsUntil <= 120 {
                        if self.alertedReminderKeys.insert(key).inserted {
                            let title = reminder.title ?? "Reminder"
                            let label = secondsUntil > 20 ? "Reminder soon: \(title)" : "Reminder due: \(title)"
                            self.emitAlert(label, mood: .surprised, duration: 9.0, playSound: true)
                            return
                        }
                    }
                }
            }
        }
    }

    // MARK: - Contacts & Birthdays

    private func observeContactsChanges() {
        NotificationCenter.default.addObserver(
            forName: .CNContactStoreDidChange,
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                BuddyIntegrationsManager.shared.refreshContactsAndBirthdays(force: true)
            }
        }
    }

    private func requestContactsAccess() async {
        let status = CNContactStore.authorizationStatus(for: .contacts)
        switch status {
        case .authorized:
            contactsStatus = "Connected"
            refreshContactsAndBirthdays(force: true)
        case .notDetermined:
            do {
                let granted = try await contactStore.requestAccess(for: .contacts)
                contactsStatus = granted ? "Connected" : "Access denied"
                if granted { refreshContactsAndBirthdays(force: true) }
            } catch {
                contactsStatus = "Permission error"
            }
        case .denied, .restricted:
            contactsStatus = "Allow in System Settings"
        @unknown default:
            contactsStatus = "Unavailable"
        }
    }

    private func refreshContactsAndBirthdays(force: Bool = false) {
        let status = CNContactStore.authorizationStatus(for: .contacts)
        guard status == .authorized else {
            contactsStatus = "Needs access"
            return
        }
        contactsStatus = "Connected"

        let todayComponents = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        let todayKey = "\(todayComponents.year ?? 0)-\(todayComponents.month ?? 0)-\(todayComponents.day ?? 0)"

        // Only re-enumerate the Contacts database when forced, on first load, on day change, or once per hour.
        let now = Date()
        let isStale = now.timeIntervalSince(lastContactsRefreshDate) >= 3600.0
        let isNewDay = (alertedBirthdayDateKey != todayKey)
        if !force && !emailToNameCache.isEmpty && !isStale && !isNewDay {
            return
        }
        lastContactsRefreshDate = now

        DispatchQueue.global(qos: .utility).async {
            let localStore = CNContactStore()
            var emails: [String: String] = [:]
            var phones: [String: String] = [:]
            var birthdays: [String] = []

            let request = CNContactFetchRequest(keysToFetch: [
                CNContactGivenNameKey as CNKeyDescriptor,
                CNContactFamilyNameKey as CNKeyDescriptor,
                CNContactEmailAddressesKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactBirthdayKey as CNKeyDescriptor
            ])
            try? localStore.enumerateContacts(with: request) { contact, _ in
                let fullName = [contact.givenName, contact.familyName]
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                guard !fullName.isEmpty else { return }

                for email in contact.emailAddresses {
                    let normalized = (email.value as String).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
                    if !normalized.isEmpty {
                        emails[normalized] = fullName
                    }
                }

                for phone in contact.phoneNumbers {
                    let digits = phone.value.stringValue.filter(\.isNumber)
                    if digits.count >= 7 {
                        phones[String(digits.suffix(10))] = fullName
                    }
                }

                if let bday = contact.birthday,
                   bday.month == todayComponents.month,
                   bday.day == todayComponents.day {
                    birthdays.append(fullName)
                }
            }

            let resolvedEmails = emails
            let resolvedPhones = phones
            let resolvedBirthdays = birthdays

            Task { @MainActor in
                let manager = BuddyIntegrationsManager.shared
                manager.emailToNameCache = resolvedEmails
                manager.phoneDigitsToNameCache = resolvedPhones
                manager.todaysBirthdays = resolvedBirthdays

                if !resolvedBirthdays.isEmpty && manager.alertedBirthdayDateKey != todayKey {
                    manager.alertedBirthdayDateKey = todayKey
                    let names = resolvedBirthdays.joined(separator: ", ")
                    manager.emitAlert("Happy Birthday reminder: \(names)!", mood: .celebrate, duration: 9.0, playSound: true)
                }
            }
        }
    }

    /// Resolves an email address or Mail sender header ("Name <addr@example.com>") using Contacts.
    func resolveSenderName(_ rawSender: String) -> String {
        let trimmed = rawSender.trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = trimmed.firstIndex(of: "<"),
           let end = trimmed.firstIndex(of: ">"),
           start < end {
            let email = String(trimmed[trimmed.index(after: start)..<end]).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if let contactName = emailToNameCache[email] {
                return contactName
            }
            let displayName = String(trimmed[..<start]).trimmingCharacters(in: CharacterSet(charactersIn: " \"'"))
            if !displayName.isEmpty {
                return displayName
            }
            return email
        }

        if let contactName = emailToNameCache[trimmed.lowercased()] {
            return contactName
        }

        if let atIndex = trimmed.firstIndex(of: "@") {
            return String(trimmed[..<atIndex])
        }
        return trimmed.isEmpty ? "Mail" : trimmed
    }

    // MARK: - Music & Spotify (DistributedNotificationCenter + AppleScript sync)

    nonisolated private static let appleMusicBundleID = "com.apple.Music"
    nonisolated private static let spotifyBundleID = "com.spotify.client"

    private func observeMusicNotifications() {
        let dnc = DistributedNotificationCenter.default()

        dnc.addObserver(
            forName: NSNotification.Name("com.apple.Music.playerInfo"),
            object: nil,
            queue: .main
        ) { notification in
            guard let userInfo = notification.userInfo else { return }
            let state = (userInfo["Player State"] as? String) ?? ""
            let title = (userInfo["Name"] as? String) ?? ""
            let artist = (userInfo["Artist"] as? String) ?? ""

            Task { @MainActor in
                BuddyIntegrationsManager.shared.handleMusicUpdate(
                    source: "Apple Music",
                    state: state,
                    title: title,
                    artist: artist
                )
            }
        }

        dnc.addObserver(
            forName: NSNotification.Name("com.spotify.client.PlaybackStateChanged"),
            object: nil,
            queue: .main
        ) { notification in
            guard let userInfo = notification.userInfo else { return }
            let state = (userInfo["Player State"] as? String) ?? ""
            let title = (userInfo["Name"] as? String) ?? ""
            let artist = (userInfo["Artist"] as? String) ?? ""

            Task { @MainActor in
                BuddyIntegrationsManager.shared.handleMusicUpdate(
                    source: "Spotify",
                    state: state,
                    title: title,
                    artist: artist
                )
            }
        }

        let wsCenter = NSWorkspace.shared.notificationCenter
        wsCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleID = app.bundleIdentifier,
                  bundleID == Self.appleMusicBundleID || bundleID == Self.spotifyBundleID else {
                return
            }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                guard BuddySettings.shared.musicLinkEnabled, !BuddyIntegrationsManager.shared.isSuspended else { return }
                BuddyIntegrationsManager.shared.syncMusicPlaybackStateViaScript()
            }
        }

        wsCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleID = app.bundleIdentifier else {
                return
            }
            let source: String
            if bundleID == Self.appleMusicBundleID {
                source = "Apple Music"
            } else if bundleID == Self.spotifyBundleID {
                source = "Spotify"
            } else {
                return
            }
            Task { @MainActor in
                let manager = BuddyIntegrationsManager.shared
                manager.musicPlayerStates.removeValue(forKey: source)
                manager.recomputeMusicState(triggerAlertForSource: nil)
            }
        }
    }

    private func syncMusicPlaybackStateViaScript(allowPrompt: Bool = false) {
        guard BuddySettings.shared.musicLinkEnabled else {
            musicPlayerStates.removeAll()
            activeMusicApp = ""
            musicNowPlaying = "Disabled"
            setMusicActive(false)
            return
        }

        let musicRunning = isAppRunning(bundleID: Self.appleMusicBundleID)
        let spotifyRunning = isAppRunning(bundleID: Self.spotifyBundleID)

        if !musicRunning {
            musicPlayerStates.removeValue(forKey: "Apple Music")
        }
        if !spotifyRunning {
            musicPlayerStates.removeValue(forKey: "Spotify")
        }

        guard musicRunning || spotifyRunning else {
            recomputeMusicState(triggerAlertForSource: nil)
            return
        }

        if musicRunning && canAutomate(bundleID: Self.appleMusicBundleID, allowPrompt: allowPrompt) {
            let musicScript = """
            tell application "Music"
                if player state is playing then
                    set trackName to name of current track
                    set trackArtist to artist of current track
                    return "Playing||" & trackName & "||" & trackArtist
                else
                    return "Paused||||"
                end if
            end tell
            """
            runAppleScript(musicScript) { result in
                Task { @MainActor in
                    let manager = BuddyIntegrationsManager.shared
                    switch result {
                    case .success(let output):
                        let parts = output.components(separatedBy: "||")
                        let state = parts.indices.contains(0) ? parts[0] : "Paused"
                        let title = parts.indices.contains(1) ? parts[1] : ""
                        let artist = parts.indices.contains(2) ? parts[2] : ""
                        manager.handleMusicUpdate(source: "Apple Music", state: state, title: title, artist: artist)
                    case .failure:
                        manager.musicPlayerStates["Apple Music"] = (false, "", "", "Allow Automation for Music")
                        manager.recomputeMusicState(triggerAlertForSource: nil)
                    }
                }
            }
        } else if musicRunning {
            musicPlayerStates["Apple Music"] = (false, "", "", "Allow Automation for Music")
            recomputeMusicState(triggerAlertForSource: nil)
        }

        if spotifyRunning && canAutomate(bundleID: Self.spotifyBundleID, allowPrompt: allowPrompt) {
            let spotifyScript = """
            tell application "Spotify"
                if player state is playing then
                    set trackName to name of current track
                    set trackArtist to artist of current track
                    return "Playing||" & trackName & "||" & trackArtist
                else
                    return "Paused||||"
                end if
            end tell
            """
            runAppleScript(spotifyScript) { result in
                Task { @MainActor in
                    let manager = BuddyIntegrationsManager.shared
                    switch result {
                    case .success(let output):
                        let parts = output.components(separatedBy: "||")
                        let state = parts.indices.contains(0) ? parts[0] : "Paused"
                        let title = parts.indices.contains(1) ? parts[1] : ""
                        let artist = parts.indices.contains(2) ? parts[2] : ""
                        manager.handleMusicUpdate(source: "Spotify", state: state, title: title, artist: artist)
                    case .failure:
                        manager.musicPlayerStates["Spotify"] = (false, "", "", "Allow Automation for Spotify")
                        manager.recomputeMusicState(triggerAlertForSource: nil)
                    }
                }
            }
        } else if spotifyRunning {
            musicPlayerStates["Spotify"] = (false, "", "", "Allow Automation for Spotify")
            recomputeMusicState(triggerAlertForSource: nil)
        }
    }

    private func handleMusicUpdate(source: String, state: String, title: String, artist: String) {
        guard BuddySettings.shared.musicLinkEnabled else {
            musicPlayerStates.removeAll()
            activeMusicApp = ""
            musicNowPlaying = "Disabled"
            setMusicActive(false)
            return
        }

        let normalizedState = state.trimmingCharacters(in: .whitespacesAndNewlines)
        let isPlaying = normalizedState.caseInsensitiveCompare("Playing") == .orderedSame

        if isPlaying {
            let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanArtist = artist.trimmingCharacters(in: .whitespacesAndNewlines)
            let label: String
            if !cleanTitle.isEmpty && !cleanArtist.isEmpty {
                label = "\(cleanTitle) — \(cleanArtist)"
            } else if !cleanTitle.isEmpty {
                label = cleanTitle
            } else {
                label = "Playing"
            }

            let signature = "\(source)|\(cleanTitle)|\(cleanArtist)"
            musicPlayerStates[source] = (true, label, signature, "Playing")
            recomputeMusicState(triggerAlertForSource: source)
        } else {
            let statusText = normalizedState.isEmpty ? "Paused" : normalizedState
            musicPlayerStates[source] = (false, "", "", statusText)
            recomputeMusicState(triggerAlertForSource: nil)
        }
    }

    private func recomputeMusicState(triggerAlertForSource: String?) {
        // Prefer the player that just updated, otherwise fall back to any active player.
        let orderedSources: [String]
        if let preferred = triggerAlertForSource {
            orderedSources = [preferred] + ["Spotify", "Apple Music"].filter { $0 != preferred }
        } else {
            orderedSources = ["Spotify", "Apple Music"]
        }

        if let activeSource = orderedSources.first(where: { musicPlayerStates[$0]?.isPlaying == true }),
           let info = musicPlayerStates[activeSource] {
            activeMusicApp = activeSource
            musicNowPlaying = info.label

            let trackChanged = (info.signature != lastMusicTrackSignature && !info.label.isEmpty && info.label != "Playing")
            lastMusicTrackSignature = info.signature
            setMusicActive(true)

            if trackChanged && triggerAlertForSource == activeSource && BuddySettings.shared.activeAvatar {
                emitAlert("Vibing to \(info.label)", mood: .music, duration: 4.5, playSound: false)
            }
            return
        }

        activeMusicApp = ""
        setMusicActive(false)

        if let permissionMsg = musicPlayerStates.values.first(where: { $0.status.contains("Allow Automation") })?.status {
            musicNowPlaying = permissionMsg
        } else if !isAppRunning(bundleID: Self.appleMusicBundleID) && !isAppRunning(bundleID: Self.spotifyBundleID) {
            musicNowPlaying = "Spotify & Apple Music closed"
        } else if let paused = musicPlayerStates.values.first(where: { !$0.status.isEmpty })?.status {
            musicNowPlaying = paused
        } else {
            musicNowPlaying = "Not playing"
        }
    }

    private func setMusicActive(_ active: Bool) {
        guard isMusicPlaying != active else { return }
        isMusicPlaying = active
        NotificationCenter.default.post(name: .musicStateChanged, object: active)
        NotificationCenter.default.post(name: .buddyMoodChanged, object: active ? BuddyMood.music : BuddyMood.normal)
    }

    // MARK: - Mail App & OTP Detection (AppleScript Automation)

    private func checkMailInbox(forceSeedAlert: Bool, allowPrompt: Bool = false) {
        guard !isCheckingMail else { return }
        guard isAppRunning(bundleID: "com.apple.Mail") else {
            lastMailCheckStatus = "Mail app not running"
            return
        }
        guard canAutomate(bundleID: "com.apple.Mail", allowPrompt: allowPrompt) else {
            lastMailCheckStatus = "Allow Automation for Mail"
            return
        }

        isCheckingMail = true
        let recordSep = "<<<DB_REC>>>"
        let fieldSep = "<<<DB_FLD>>>"

        let safeScript = """
        tell application "Mail"
            set msgCount to count of messages of inbox
            if msgCount = 0 then return ""
            if msgCount > 5 then set msgCount to 5
            set outText to ""
            repeat with i from 1 to msgCount
                set msg to message i of inbox
                set msgID to (id of msg as string)
                set msgSender to (sender of msg as string)
                set msgSubject to (subject of msg as string)
                set msgRead to (read status of msg as string)
                set msgContent to ""
                try
                    set rawContent to (content of msg as string)
                    if length of rawContent > 600 then
                        set msgContent to text 1 thru 600 of rawContent
                    else
                        set msgContent to rawContent
                    end if
                end try
                set outText to outText & msgID & "\(fieldSep)" & msgSender & "\(fieldSep)" & msgSubject & "\(fieldSep)" & msgRead & "\(fieldSep)" & msgContent & "\(recordSep)"
            end repeat
            return outText
        end tell
        """

        runAppleScript(safeScript) { result in
            Task { @MainActor in
                let manager = BuddyIntegrationsManager.shared
                manager.isCheckingMail = false

                switch result {
                case .failure(let error):
                    manager.lastMailCheckStatus = error.message
                    return
                case .success(let output):
                    manager.lastMailCheckStatus = "Connected"
                    let records = output.components(separatedBy: recordSep)
                        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty }

                    var parsed: [(id: String, sender: String, subject: String, isRead: Bool, content: String)] = []
                    for rec in records {
                        let fields = rec.components(separatedBy: fieldSep)
                        guard fields.count >= 4 else { continue }
                        let id = fields[0].trimmingCharacters(in: .whitespacesAndNewlines)
                        let sender = fields[1].trimmingCharacters(in: .whitespacesAndNewlines)
                        let subject = fields[2].trimmingCharacters(in: .whitespacesAndNewlines)
                        let isRead = fields[3].lowercased().contains("true")
                        let content = fields.count > 4 ? fields[4] : ""
                        parsed.append((id, sender, subject, isRead, content))
                    }

                    // Seed initial IDs on first run so existing emails don't spam alerts.
                    if !manager.didSeedMailIDs && !forceSeedAlert {
                        manager.didSeedMailIDs = true
                        for item in parsed {
                            manager.seenMailIDs.insert(item.id)
                        }
                        return
                    }

                    for item in parsed.reversed() {
                        guard manager.seenMailIDs.insert(item.id).inserted else { continue }
                        let senderName = manager.resolveSenderName(item.sender)
                        let combinedText = "\(item.subject)\n\(item.content)"

                        if let otp = Self.extractOTP(from: combinedText) {
                            manager.lastDetectedOTP = otp
                            manager.lastOTPSender = senderName

                            var copiedNote = ""
                            if BuddySettings.shared.autoCopyOTP {
                                let pasteboard = NSPasteboard.general
                                pasteboard.clearContents()
                                pasteboard.setString(otp, forType: .string)
                                copiedNote = " (copied!)"
                            }

                            manager.emitAlert(
                                "OTP from \(senderName): \(otp)\(copiedNote)",
                                mood: .surprised,
                                duration: 12.0,
                                playSound: true
                            )
                        } else if !item.isRead {
                            let shortSubject = item.subject.count > 48
                                ? String(item.subject.prefix(45)) + "..."
                                : item.subject
                            manager.emitAlert(
                                "New mail from \(senderName): \(shortSubject)",
                                mood: .blush,
                                duration: 7.5,
                                playSound: true
                            )
                        }
                    }
                }
            }
        }
    }

    /// Extracts likely 4–8 digit OTP / verification codes only when nearby context keywords match.
    static func extractOTP(from text: String) -> String? {
        let lower = text.lowercased()
        let otpKeywords = [
            "otp", "one-time", "one time", "verification code", "verify",
            "security code", "passcode", "login code", "sign-in code",
            "auth code", "authentication code", "confirmation code", "2fa"
        ]
        guard otpKeywords.contains(where: { lower.contains($0) }) else {
            return nil
        }

        // Pattern 1: keyword closely followed by a 4-8 digit code
        let patterns = [
            #"(?i)(?:otp|code|passcode|pin|verify|verification)[^\d]{0,30}\b(\d{4,8})\b"#,
            #"(?i)\b(\d{4,8})\b[^\d]{0,25}(?:is your|otp|verification|security code|passcode|code)"#
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
               let range = Range(match.range(at: 1), in: text) {
                return String(text[range])
            }
        }

        return nil
    }

    // MARK: - Messages App (SQLite Read-Only, OTP + 8–10 Word Smart Summary)

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    func openPrivacySettings(anchor: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)") {
            NSWorkspace.shared.open(url)
        }
    }

    func openAppleIntelligenceSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Siri-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Lightweight read-only probe for Full Disk Access (does not open SQLite or wake Messages).
    func probeFullDiskAccess() -> Bool {
        let dbPath = (NSHomeDirectory() as NSString).appendingPathComponent("Library/Messages/chat.db")
        let fd = open(dbPath, O_RDONLY)
        if fd >= 0 {
            close(fd)
            return true
        }
        return false
    }

    func requestCalendarPermission() async {
        await requestCalendarAccess()
    }

    func requestRemindersPermission() async {
        await requestRemindersAccess()
    }

    func requestContactsPermission() async {
        await requestContactsAccess()
    }

    private func resolvePhoneOrEmailSender(_ rawHandle: String) -> String {
        let trimmed = rawHandle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "Messages" }

        if trimmed.contains("@") {
            return resolveSenderName(trimmed)
        }

        let digits = trimmed.filter(\.isNumber)
        if digits.count >= 7 {
            let key = String(digits.suffix(10))
            if let name = phoneDigitsToNameCache[key] {
                return name
            }
        }
        return trimmed
    }

    private func checkMessagesDatabase(force: Bool = false) {
        guard !isCheckingMessages else { return }

        let now = Date()
        if needsFullDiskAccess && !force && now.timeIntervalSince(lastFDARetryDate) < 120.0 {
            return
        }

        let dbPath = (NSHomeDirectory() as NSString).appendingPathComponent("Library/Messages/chat.db")
        let walPath = dbPath + "-wal"
        let fm = FileManager.default
        let dbModDate = (try? fm.attributesOfItem(atPath: dbPath))?[.modificationDate] as? Date
        let walModDate = (try? fm.attributesOfItem(atPath: walPath))?[.modificationDate] as? Date

        // Avoid opening SQLite entirely when neither chat.db nor its WAL file changed.
        if !force && didSeedMessages && !needsFullDiskAccess {
            if let dbModDate,
               dbModDate == lastMessagesDBModDate && walModDate == lastMessagesWALModDate {
                return
            }
        }

        lastFDARetryDate = now
        isCheckingMessages = true

        let didSeed = didSeedMessages
        let lastRowID = lastSeenMessageROWID
        let snapshotDBModDate = dbModDate
        let snapshotWALModDate = walModDate

        messagesQueue.async {
            var db: OpaquePointer?
            let openStatus = sqlite3_open_v2(dbPath, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX, nil)
            guard openStatus == SQLITE_OK, let database = db else {
                if let db { sqlite3_close(db) }
                Task { @MainActor in
                    let manager = BuddyIntegrationsManager.shared
                    manager.isCheckingMessages = false
                    manager.needsFullDiskAccess = true
                    manager.messagesStatus = "Needs Full Disk Access"
                }
                return
            }
            defer { sqlite3_close(database) }

            // Seed current max ROWID on first run so existing SMS/iMessages don't spam alerts.
            if !didSeed {
                var seedRowID: Int64 = 0
                var maxStmt: OpaquePointer?
                if sqlite3_prepare_v2(database, "SELECT COALESCE(MAX(ROWID), 0) FROM message", -1, &maxStmt, nil) == SQLITE_OK {
                    if sqlite3_step(maxStmt) == SQLITE_ROW {
                        seedRowID = sqlite3_column_int64(maxStmt, 0)
                    }
                    sqlite3_finalize(maxStmt)
                } else {
                    Task { @MainActor in
                        let manager = BuddyIntegrationsManager.shared
                        manager.isCheckingMessages = false
                        manager.needsFullDiskAccess = true
                        manager.messagesStatus = "Needs Full Disk Access"
                    }
                    return
                }

                let finalSeedRowID = seedRowID
                Task { @MainActor in
                    let manager = BuddyIntegrationsManager.shared
                    manager.isCheckingMessages = false
                    manager.needsFullDiskAccess = false
                    manager.didSeedMessages = true
                    manager.lastSeenMessageROWID = finalSeedRowID
                    manager.lastMessagesDBModDate = snapshotDBModDate
                    manager.lastMessagesWALModDate = snapshotWALModDate
                    manager.messagesStatus = "Connected"
                }
                return
            }

            let sql = """
            SELECT m.ROWID, COALESCE(h.id, ''), m.text, m.attributedBody
            FROM message m
            LEFT JOIN handle h ON m.handle_id = h.ROWID
            WHERE m.is_from_me = 0 AND m.ROWID > ?
            ORDER BY m.ROWID ASC
            LIMIT 10
            """

            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(database, sql, -1, &stmt, nil) == SQLITE_OK else {
                Task { @MainActor in
                    let manager = BuddyIntegrationsManager.shared
                    manager.isCheckingMessages = false
                    manager.messagesStatus = "Read error"
                }
                return
            }
            defer { sqlite3_finalize(stmt) }

            sqlite3_bind_int64(stmt, 1, lastRowID)

            var fetched: [(rowID: Int64, sender: String, body: String)] = []
            var maxSeen = lastRowID

            while sqlite3_step(stmt) == SQLITE_ROW {
                let rowID = sqlite3_column_int64(stmt, 0)
                if rowID > maxSeen { maxSeen = rowID }

                let handlePtr = sqlite3_column_text(stmt, 1)
                let sender = handlePtr.map { String(cString: $0) } ?? ""

                var bodyText = ""
                if let textPtr = sqlite3_column_text(stmt, 2) {
                    bodyText = String(cString: textPtr).trimmingCharacters(in: .whitespacesAndNewlines)
                }

                // On modern macOS, Messages often stores text inside attributedBody while text is NULL.
                if bodyText.isEmpty,
                   let blobPtr = sqlite3_column_blob(stmt, 3) {
                    let blobLen = Int(sqlite3_column_bytes(stmt, 3))
                    if blobLen > 0 {
                        let data = Data(bytes: blobPtr, count: blobLen)
                        bodyText = Self.extractTextFromAttributedBody(data)
                    }
                }

                if !bodyText.isEmpty {
                    fetched.append((rowID, sender, bodyText))
                }
            }

            let newMessages = fetched
            let latestRowID = maxSeen

            Task { @MainActor in
                let manager = BuddyIntegrationsManager.shared
                manager.isCheckingMessages = false
                manager.needsFullDiskAccess = false
                manager.messagesStatus = "Connected"
                manager.lastSeenMessageROWID = latestRowID
                manager.lastMessagesDBModDate = snapshotDBModDate
                manager.lastMessagesWALModDate = snapshotWALModDate

                for msg in newMessages {
                    await manager.handleIncomingMessage(senderRaw: msg.sender, body: msg.body)
                }
            }
        }
    }

    private func handleIncomingMessage(senderRaw: String, body: String) async {
        let senderName = resolvePhoneOrEmailSender(senderRaw)

        if let otp = Self.extractOTP(from: body) {
            lastDetectedOTP = otp
            lastOTPSender = senderName

            var copiedNote = ""
            if BuddySettings.shared.autoCopyOTP {
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setString(otp, forType: .string)
                copiedNote = " (copied!)"
            }

            let alertText = "OTP from \(senderName): \(otp)\(copiedNote)"
            latestMessageSummary = alertText
            emitAlert(alertText, mood: .surprised, duration: 12.0, playSound: true)
            return
        }

        let summary = await summarizeMessage(sender: senderName, body: body)
        latestMessageSummary = summary
        emitAlert(summary, mood: .blush, duration: 8.5, playSound: true)
    }

    private func summarizeMessage(sender: String, body: String) async -> String {
        let fallback = Self.quickRuleSummary(sender: sender, body: body)

        guard !ProcessInfo.processInfo.isLowPowerModeEnabled else {
            return fallback
        }

        let model = SystemLanguageModel.default
        guard model.isAvailable else {
            return fallback
        }

        let clipped = String(body.prefix(400))
        let instructions = """
        Summarize the incoming SMS/text message in ONE ultra-short phrase of 6 to 10 words max.
        - Focus on the core alert: low data remaining, bank debit/credit amount, bill due, delivery, or key update.
        - Plain text only. No emojis, no hashtags, no quotes.
        """
        let prompt = "Sender: \(sender)\nMessage: \(clipped)"

        do {
            let session = LanguageModelSession(instructions: instructions)
            let response = try await session.respond(to: prompt)
            let cleaned = response.content
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "\"", with: "")
            let words = cleaned.split(whereSeparator: { $0.isWhitespace })
            if words.isEmpty {
                return fallback
            }
            return words.prefix(10).joined(separator: " ")
        } catch {
            return fallback
        }
    }

    /// Instant deterministic 6–10 word summarizer for data, bank, delivery, bill, or general SMS.
    static func quickRuleSummary(sender: String, body: String) -> String {
        let lower = body.lowercased()

        // 1. Low data / mobile plan alerts
        if (lower.contains("data") || lower.contains("internet") || lower.contains("pack") || lower.contains("quota")) &&
            (lower.contains("low") || lower.contains("left") || lower.contains("remaining") || lower.contains("exhaust") || lower.contains("consumed") || lower.contains("used") || lower.contains("%")) {
            if let regex = try? NSRegularExpression(pattern: #"(?i)(\d+(?:\.\d+)?\s*(?:MB|GB|KB|%))"#),
               let match = regex.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
               let range = Range(match.range(at: 1), in: body) {
                let amount = String(body[range]).replacingOccurrences(of: " ", with: "")
                if lower.contains("used") || lower.contains("consumed") {
                    return "Data alert: \(amount) used on plan."
                }
                return "Low data: \(amount) left on plan."
            }
            return "Low data alert from \(sender)."
        }

        // 2. Bank / payment debit, credit, or balance alerts
        let isBank = lower.contains("debited") || lower.contains("credited") || lower.contains("spent") ||
            lower.contains("a/c") || lower.contains("acct") || lower.contains("account") ||
            lower.contains("upi") || lower.contains("avl bal") || lower.contains("available balance") ||
            lower.contains("bank")
        if isBank {
            var amountText = ""
            if let regex = try? NSRegularExpression(pattern: #"(?i)(?:Rs\.?|INR|₹|\$|USD)\s*([\d,]+(?:\.\d{1,2})?)"#),
               let match = regex.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
               let range = Range(match.range(at: 0), in: body) {
                amountText = String(body[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if lower.contains("debited") || lower.contains("spent") || lower.contains("paid") || lower.contains("withdrawn") {
                return amountText.isEmpty ? "Bank debit alert from \(sender)." : "\(sender): \(amountText) debited."
            }
            if lower.contains("credited") || lower.contains("received") || lower.contains("deposited") {
                return amountText.isEmpty ? "Bank credit alert from \(sender)." : "\(sender): \(amountText) credited."
            }
            if lower.contains("balance") || lower.contains("avl bal") {
                return amountText.isEmpty ? "Bank balance update from \(sender)." : "\(sender) balance: \(amountText)."
            }
            return amountText.isEmpty ? "Bank update from \(sender)." : "\(sender): \(amountText) bank alert."
        }

        // 3. Delivery / courier alerts
        if lower.contains("out for delivery") || lower.contains("delivered") || lower.contains("shipped") || lower.contains("order") {
            if lower.contains("out for delivery") { return "Package out for delivery from \(sender)." }
            if lower.contains("delivered") { return "Package delivered notification from \(sender)." }
            return "Delivery update from \(sender)."
        }

        // 4. Bill / recharge / due reminders
        if lower.contains("due") || lower.contains("bill") || lower.contains("recharge") || lower.contains("expir") {
            return "Bill or recharge alert from \(sender)."
        }

        // 5. Generic short summary (max 9–10 words)
        let compact = body
            .replacingOccurrences(of: "\n", with: " ")
            .split(whereSeparator: { $0.isWhitespace })
            .prefix(7)
            .joined(separator: " ")
        return "\(sender): \(compact)"
    }

    /// Extracts plain UTF-8 text from macOS Messages' NSArchiver typedstream `attributedBody` blob.
    nonisolated private static func extractTextFromAttributedBody(_ data: Data) -> String {
        guard let markerRange = data.range(of: Data("NSString".utf8)) else {
            return ""
        }
        var cursor = markerRange.upperBound
        let bytes = [UInt8](data)

        // Skip typedstream header bytes until the '+' (0x2B) length prefix marker.
        guard cursor < bytes.count else { return "" }
        while cursor < bytes.count && bytes[cursor] != 0x2B {
            cursor += 1
        }
        guard cursor + 1 < bytes.count else { return "" }
        cursor += 1 // skip '+'

        // Decode typedstream length:
        // < 0x80: single-byte length
        // 0x81: 2-byte little-endian length
        // 0x82: 4-byte little-endian length
        let firstLen = bytes[cursor]
        let length: Int
        if firstLen == 0x81 && cursor + 2 < bytes.count {
            length = Int(bytes[cursor + 1]) | (Int(bytes[cursor + 2]) << 8)
            cursor += 3
        } else if firstLen == 0x82 && cursor + 4 < bytes.count {
            length = Int(bytes[cursor + 1])
                | (Int(bytes[cursor + 2]) << 8)
                | (Int(bytes[cursor + 3]) << 16)
                | (Int(bytes[cursor + 4]) << 24)
            cursor += 5
        } else if firstLen < 0x80 {
            length = Int(firstLen)
            cursor += 1
        } else {
            return ""
        }

        guard length > 0, cursor + length <= bytes.count else { return "" }
        let slice = Data(bytes[cursor..<(cursor + length)])
        return (String(data: slice, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Notes App (AppleScript Automation)

    private func checkLatestNote(allowPrompt: Bool = false) {
        guard !isCheckingNotes else { return }
        guard isAppRunning(bundleID: "com.apple.Notes") else {
            notesStatus = "Notes app not running"
            return
        }
        guard canAutomate(bundleID: "com.apple.Notes", allowPrompt: allowPrompt) else {
            notesStatus = "Allow Automation for Notes"
            return
        }

        isCheckingNotes = true
        let script = """
        tell application "Notes"
            if (count of notes) = 0 then return ""
            set latestNote to note 1
            return (id of latestNote as string) & "||" & (name of latestNote as string) & "||" & (modification date of latestNote as string)
        end tell
        """

        runAppleScript(script) { result in
            Task { @MainActor in
                let manager = BuddyIntegrationsManager.shared
                manager.isCheckingNotes = false

                switch result {
                case .failure(let error):
                    manager.notesStatus = error.message
                case .success(let output):
                    manager.notesStatus = "Connected"
                    let parts = output.components(separatedBy: "||")
                    guard parts.count >= 3 else {
                        manager.latestNoteTitle = "No notes found"
                        return
                    }
                    let noteID = parts[0]
                    let title = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
                    let modified = parts[2]
                    let signature = "\(noteID)|\(modified)"

                    manager.latestNoteTitle = title.isEmpty ? "Untitled Note" : title

                    if !manager.didSeedNotes {
                        manager.didSeedNotes = true
                        manager.lastSeenNoteSignature = signature
                        return
                    }

                    if signature != manager.lastSeenNoteSignature {
                        manager.lastSeenNoteSignature = signature
                        if BuddySettings.shared.activeAvatar {
                            manager.emitAlert("Updated note: \(manager.latestNoteTitle)", mood: .writing, duration: 5.5, playSound: false)
                        }
                    }
                }
            }
        }
    }

    func createQuickNote(title: String, body: String) {
        let escapedTitle = title.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        let escapedBody = body.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        let script = """
        tell application "Notes"
            make new note with properties {name:"\(escapedTitle)", body:"\(escapedBody)"}
        end tell
        """

        runAppleScript(script) { result in
            Task { @MainActor in
                let manager = BuddyIntegrationsManager.shared
                switch result {
                case .success:
                    manager.emitAlert("Saved note: \(title)", mood: .kiss, duration: 4.0, playSound: false)
                    manager.checkLatestNote()
                case .failure(let error):
                    manager.notesStatus = error.message
                }
            }
        }
    }

    // MARK: - Phone, FaceTime & WhatsApp Calls

    private func observePhoneApps() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in BuddyIntegrationsManager.shared.updatePhoneAppStatus() }
        }
        center.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in BuddyIntegrationsManager.shared.updatePhoneAppStatus() }
        }
        center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in BuddyIntegrationsManager.shared.updatePhoneAppStatus() }
        }
    }

    private func isWhatsAppRunning() -> Bool {
        NSWorkspace.shared.runningApplications.contains { app in
            let bundle = app.bundleIdentifier?.lowercased() ?? ""
            let name = app.localizedName?.lowercased() ?? ""
            return bundle.contains("whatsapp") || name.contains("whatsapp")
        }
    }

    private func runningCallAppNames() -> [String] {
        var names: [String] = []
        if isAppRunning(bundleID: "com.apple.Phone") { names.append("Phone") }
        if isAppRunning(bundleID: "com.apple.FaceTime") { names.append("FaceTime") }
        if isWhatsAppRunning() { names.append("WhatsApp") }
        return names
    }

    /// Detects live Phone, FaceTime, and WhatsApp call banners from ScreenCaptureKit OCR text.
    func updateCallStatusFromScreen(appName: String, ocrText: String) {
        guard BuddySettings.shared.phoneLinkEnabled else { return }

        let lowerApp = appName.lowercased()
        let lowerText = ocrText.lowercased()
        let micActive = Self.isSystemMicrophoneInUse()

        let isPhoneApp = lowerApp.contains("phone")
        let isFaceTimeApp = lowerApp.contains("facetime")
        let isWhatsAppApp = lowerApp.contains("whatsapp")

        let isCallRelevantContext =
            isPhoneApp ||
            isFaceTimeApp ||
            isWhatsAppApp ||
            lowerText.contains("using your iphone") ||
            lowerText.contains("facetime") ||
            lowerText.contains("click to return") ||
            (lowerText.contains("whatsapp") && (lowerText.contains("call") || lowerText.contains("ringing")))

        guard isCallRelevantContext else { return }

        // Always trust the active frontmost calling app first so a "WhatsApp" field inside a
        // Phone contact card never mislabels a Phone call as a WhatsApp call.
        let inferredApp: String
        if isPhoneApp || lowerText.contains("using your iphone") {
            inferredApp = "Phone"
        } else if isFaceTimeApp {
            inferredApp = "FaceTime"
        } else if isWhatsAppApp {
            inferredApp = "WhatsApp"
        } else if lowerText.contains("facetime") {
            inferredApp = "FaceTime"
        } else if lowerText.contains("whatsapp") {
            inferredApp = "WhatsApp"
        } else {
            inferredApp = "Call"
        }

        let isIncoming =
            lowerText.contains("incoming voice call") ||
            lowerText.contains("incoming video call") ||
            lowerText.contains("incoming call") ||
            (lowerText.contains("decline") && lowerText.contains("accept")) ||
            lowerText.contains("ringing...")

        let hasLiveBannerText =
            lowerText.contains("using your iphone") ||
            lowerText.contains("in call") ||
            lowerText.contains("click to return") ||
            lowerText.contains("end call") ||
            lowerText.contains("calling...") ||
            lowerText.contains("leave call")

        let hasMediaCallText =
            lowerText.contains("video call") ||
            lowerText.contains("voice call") ||
            (lowerText.contains("mute") && (lowerText.contains("video") || lowerText.contains("speaker") || lowerText.contains("camera")))

        let isActive = hasLiveBannerText || (micActive && hasMediaCallText)

        let callKind: String
        if lowerText.contains("video call") || lowerText.contains("facetime video") {
            callKind = "Video Call"
        } else if lowerText.contains("voice call") || lowerText.contains("facetime audio") {
            callKind = "Voice Call"
        } else {
            callKind = "Call"
        }

        if isIncoming {
            lastScreenCallDetectedAt = Date()
            lastScreenCallApp = inferredApp
            lastScreenCallKind = callKind
            lastScreenCallState = .ringing
            applyCallTransition(newState: .ringing, app: inferredApp, kind: callKind)
        } else if isActive {
            lastScreenCallDetectedAt = Date()
            lastScreenCallApp = inferredApp
            lastScreenCallKind = callKind
            lastScreenCallState = .active
            applyCallTransition(newState: .active, app: inferredApp, kind: callKind)
        }
    }

    private func detectCallFromWindowTitles() -> (state: BuddyCallState, app: String, kind: String)? {
        guard let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }

        var floatingPhoneOrFaceTime: (state: BuddyCallState, app: String, kind: String)?

        for info in windowList {
            let owner = (info[kCGWindowOwnerName as String] as? String) ?? ""
            let title = (info[kCGWindowName as String] as? String) ?? ""
            let layer = (info[kCGWindowLayer as String] as? Int) ?? 0
            let lowerOwner = owner.lowercased()
            let lowerTitle = title.lowercased()

            let isPhoneOwner = lowerOwner.contains("phone") || lowerOwner.contains("callservices") || lowerOwner.contains("continuity")
            let isFaceTimeOwner = lowerOwner.contains("facetime")
            let isWhatsAppOwner = lowerOwner.contains("whatsapp")
            let isBannerOwner = lowerOwner.contains("notificationcenter") || lowerOwner.contains("notification center")

            guard isPhoneOwner || isFaceTimeOwner || isWhatsAppOwner || isBannerOwner else {
                continue
            }

            let appLabel: String
            if isWhatsAppOwner || lowerTitle.contains("whatsapp") {
                appLabel = "WhatsApp"
            } else if isFaceTimeOwner || lowerTitle.contains("facetime") {
                appLabel = "FaceTime"
            } else {
                appLabel = "Phone"
            }

            if lowerTitle.contains("incoming") || lowerTitle.contains("ringing") {
                let kind = lowerTitle.contains("video") ? "Video Call" : "Voice Call"
                return (.ringing, appLabel, kind)
            }
            if lowerTitle.contains("video call") {
                return (.active, appLabel, "Video Call")
            }
            if lowerTitle.contains("voice call") || lowerTitle.contains("in call") || lowerTitle.contains("calling") {
                return (.active, appLabel, "Voice Call")
            }

            // Continuity Phone / FaceTime active call HUDs often float on a higher layer without a window title.
            if layer > 0 && (isPhoneOwner || isFaceTimeOwner) && floatingPhoneOrFaceTime == nil {
                if let bounds = info[kCGWindowBounds as String] as? [String: Any],
                   let w = bounds["Width"] as? Double,
                   let h = bounds["Height"] as? Double,
                   w >= 120 && h >= 44 && w <= 560 && h <= 360 {
                    floatingPhoneOrFaceTime = (.active, isFaceTimeOwner ? "FaceTime" : "Phone", "Call")
                }
            }
        }
        return floatingPhoneOrFaceTime
    }

    private func updatePhoneAppStatus() {
        guard BuddySettings.shared.phoneLinkEnabled else {
            phoneStatus = "Disabled"
            callState = .idle
            activeCallApp = ""
            activeCallLabel = ""
            updateCallMonitorTimer()
            return
        }

        let runningApps = runningCallAppNames()
        let micActive = Self.isSystemMicrophoneInUse()

        // 1. Check live window titles & floating call HUDs first (Phone, FaceTime, WhatsApp)
        if let winCall = detectCallFromWindowTitles() {
            lastScreenCallDetectedAt = Date()
            lastScreenCallApp = winCall.app
            lastScreenCallKind = winCall.kind
            lastScreenCallState = winCall.state
            applyCallTransition(newState: winCall.state, app: winCall.app, kind: winCall.kind)
            updateCallMonitorTimer()
            return
        }

        // 2. Keep recent OCR-detected call state alive while mic is active or within short grace window
        let screenCallAge = Date().timeIntervalSince(lastScreenCallDetectedAt)
        if lastScreenCallState != .idle && (screenCallAge < 12.0 || (micActive && !lastScreenCallApp.isEmpty && runningApps.contains(lastScreenCallApp))) {
            applyCallTransition(newState: lastScreenCallState, app: lastScreenCallApp, kind: lastScreenCallKind)
            updateCallMonitorTimer()
            return
        } else if !micActive && screenCallAge >= 12.0 && lastScreenCallState != .idle {
            // Clear stale OCR call state so a past WhatsApp call never mislabels a future Phone call.
            lastScreenCallState = .idle
            lastScreenCallApp = ""
            lastScreenCallKind = ""
        }

        // 3. Fallback when mic is active: NEVER blindly default to WhatsApp if Phone/FaceTime may be calling.
        if micActive {
            let inferredApp: String
            if let frontName = NSWorkspace.shared.frontmostApplication?.localizedName?.lowercased(),
               let match = runningApps.first(where: { frontName.contains($0.lowercased()) }) {
                inferredApp = match
            } else if runningApps.count == 1 {
                inferredApp = runningApps[0]
            } else if runningApps.contains("Phone") {
                inferredApp = "Phone"
            } else if runningApps.contains("FaceTime") {
                inferredApp = "FaceTime"
            } else {
                // Ambiguous (e.g., WhatsApp open in background while on a Continuity Phone call)
                inferredApp = ""
            }
            applyCallTransition(newState: .active, app: inferredApp, kind: "Call")
            updateCallMonitorTimer()
            return
        }

        // 4. Otherwise idle
        if callState != .idle {
            applyCallTransition(newState: .idle, app: activeCallApp, kind: "")
        }

        if !runningApps.isEmpty {
            phoneStatus = "Monitoring \(runningApps.joined(separator: ", "))"
        } else {
            phoneStatus = "Idle (paused until call app opens)"
        }
        updateCallMonitorTimer()
    }

    private func applyCallTransition(newState: BuddyCallState, app: String, kind: String) {
        let previousState = callState
        callState = newState
        let prefix = app.isEmpty ? "" : "\(app) "

        switch newState {
        case .ringing:
            let label = kind.isEmpty ? "Incoming \(prefix)Call" : "Incoming \(prefix)\(kind)"
            activeCallApp = app
            activeCallLabel = label
            phoneStatus = label

            if previousState != .ringing {
                emitAlert("\(label)!", mood: .surprised, duration: 9.0, playSound: true)
            }

        case .active:
            let label = kind.isEmpty ? "\(prefix)Call Active" : "\(prefix)\(kind) Active"
            activeCallApp = app
            activeCallLabel = label
            phoneStatus = label

            if previousState != .active {
                let spoken = app.isEmpty ? "On a call!" : "On a \(app) \(kind.isEmpty ? "call" : kind.lowercased())!"
                emitAlert(spoken, mood: .call, duration: 6.0, playSound: false)
            }

        case .idle:
            let endedApp = app.isEmpty ? "Call" : app
            activeCallApp = ""
            activeCallLabel = ""
            if previousState == .active || previousState == .ringing {
                emitAlert("\(endedApp) call ended.", mood: .normal, duration: 3.5, playSound: false)
            }
        }
    }

    private static func isSystemMicrophoneInUse() -> Bool {
        var defaultInputID = AudioDeviceID(kAudioObjectUnknown)
        var propertySize = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &propertySize,
            &defaultInputID
        )
        guard status == noErr, defaultInputID != kAudioObjectUnknown else {
            return false
        }

        var isRunning: UInt32 = 0
        var runningSize = UInt32(MemoryLayout<UInt32>.size)
        var runningAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let runStatus = AudioObjectGetPropertyData(
            defaultInputID,
            &runningAddress,
            0,
            nil,
            &runningSize,
            &isRunning
        )
        return runStatus == noErr && isRunning != 0
    }

    func callPhoneNumber(_ input: String) {
        let digits = input.filter { $0.isNumber || $0 == "+" }
        guard !digits.isEmpty, let url = URL(string: "tel:\(digits)") else { return }
        NSWorkspace.shared.open(url)
    }

    func callWhatsApp(_ input: String) {
        let digits = input.filter(\.isNumber)
        guard !digits.isEmpty, let url = URL(string: "whatsapp://send?phone=\(digits)") else { return }
        NSWorkspace.shared.open(url)
    }

    // MARK: - Helpers

    private func isAppRunning(bundleID: String) -> Bool {
        NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == bundleID }
    }

    private func emitAlert(_ text: String, mood: BuddyMood, duration: Double, playSound: Bool) {
        if playSound {
            NSSound(named: "Glass")?.play()
        }
        let payload = BuddyAlertPayload(text: text, mood: mood, duration: duration, playSound: playSound)
        NotificationCenter.default.post(name: .triggerAlertBubble, object: payload)
    }

    private func runAppleScript(_ source: String, completion: @escaping @Sendable (Result<String, AppleScriptError>) -> Void) {
        scriptQueue.async {
            var errorInfo: NSDictionary?
            guard let script = NSAppleScript(source: source) else {
                completion(.failure(AppleScriptError(message: "Script init failed")))
                return
            }
            let descriptor = script.executeAndReturnError(&errorInfo)
            if let errorInfo {
                let code = errorInfo[NSAppleScript.errorNumber] as? Int ?? 0
                if code == -1743 {
                    completion(.failure(AppleScriptError(message: "Allow Automation in System Settings")))
                } else {
                    let msg = (errorInfo[NSAppleScript.errorMessage] as? String) ?? "Automation error (\(code))"
                    completion(.failure(AppleScriptError(message: msg)))
                }
                return
            }
            completion(.success(descriptor.stringValue ?? ""))
        }
    }
}
