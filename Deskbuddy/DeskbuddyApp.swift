import SwiftUI
import AppKit
import ScreenCaptureKit
import Vision
import FoundationModels

@main
struct DeskbuddyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

extension Notification.Name {
    static let triggerBubble = Notification.Name("triggerBubble")
    static let triggerAmbientBubble = Notification.Name("triggerAmbientBubble")
    static let triggerAlertBubble = Notification.Name("triggerAlertBubble")
    static let triggerExpressionOnly = Notification.Name("triggerExpressionOnly")
    static let hideBubble = Notification.Name("hideBubble")
    static let buddyDirectionChanged = Notification.Name("buddyDirectionChanged")
    static let buddyWalkingChanged = Notification.Name("buddyWalkingChanged")
    static let buddyMoodChanged = Notification.Name("buddyMoodChanged")
    static let buddyDraggingChanged = Notification.Name("buddyDraggingChanged")
    static let musicStateChanged = Notification.Name("musicStateChanged")
    static let avatarInteracted = Notification.Name("avatarInteracted")
    static let openBuddySettings = Notification.Name("openBuddySettings")
    static let openBuddyOnboarding = Notification.Name("openBuddyOnboarding")
    static let checkForUpdates = Notification.Name("checkForUpdates")
    static let triggerAIReaction = Notification.Name("triggerAIReaction")
    static let toggleBuddyVisibility = Notification.Name("toggleBuddyVisibility")
    static let buddyPowerStateChanged = Notification.Name("buddyPowerStateChanged")
    static let spritePackChanged = Notification.Name("spritePackChanged")
}

enum BuddyMood: String {
    case normal
    case blush
    case kiss
    case sit
    case surprised
    case music
    case dance
    // Optional extra expressions (auto-used if present in a sprite pack, otherwise adjusted with fallback poses)
    case thinking
    case writing
    case call
    case coding
    case reading
    case celebrate
    case sleepy
    case wave
    case angry
}

@Generable
struct ScreenReactionOutput {
    @Guide(description: "The specific app, code, math problem, song, website, or task visible on screen")
    var detectedSubject: String

    @Guide(description: "One word: blush, kiss, surprised, music (if listening to songs), dance, celebrate (winning/milestones), thinking (puzzles/planning), coding (code/terminal/math), writing (notes/docs), reading (articles/mail/messages), sleepy (tired/late), wave (greeting), or angry (errors/frustration)")
    var expression: String

    @Guide(description: "One short, punchy comment (max 12 words). Give a genuine compliment or opinion; if code or math is on screen, give a quick brainstorm idea or logic tip. No emojis, no quotes.")
    var message: String
}

class DraggableBuddyPanel: NSPanel {
    private var initialMouseScreenPos: NSPoint?
    private var initialWindowOrigin: NSPoint?
    var isActivelyDragging: Bool = false

    override var canBecomeKey: Bool { true }

    /// Allow the transparent thought-cloud area above the sprite to move past the menu bar
    /// so the buddy can follow the cursor all the way to the top edge of the screen.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    override func sendEvent(_ event: NSEvent) {
        if !BuddySettings.shared.followCursor {
            switch event.type {
            case .leftMouseDown:
                initialMouseScreenPos = NSEvent.mouseLocation
                initialWindowOrigin = self.frame.origin
                isActivelyDragging = true
                NotificationCenter.default.post(name: .buddyDraggingChanged, object: true)
                NotificationCenter.default.post(name: .avatarInteracted, object: nil)

            case .leftMouseDragged:
                if let startMouse = initialMouseScreenPos,
                   let startOrigin = initialWindowOrigin {
                    let currentMouse = NSEvent.mouseLocation
                    let dx = currentMouse.x - startMouse.x
                    let dy = currentMouse.y - startMouse.y
                    self.setFrameOrigin(NSPoint(x: startOrigin.x + dx, y: startOrigin.y + dy))
                    NotificationCenter.default.post(name: .avatarInteracted, object: nil)
                    if abs(dx) > 2 {
                        NotificationCenter.default.post(name: .buddyDirectionChanged, object: dx < 0)
                    }
                }

            case .leftMouseUp:
                initialMouseScreenPos = nil
                initialWindowOrigin = nil
                isActivelyDragging = false
                NotificationCenter.default.post(name: .buddyDraggingChanged, object: false)
                NotificationCenter.default.post(name: .avatarInteracted, object: nil)

            default:
                break
            }
        }
        super.sendEvent(event)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static weak var shared: AppDelegate?

    var buddyWindow: DraggableBuddyPanel!
    var settingsWindow: NSWindow?
    var onboardingWindow: NSWindow?
    var loopTimer: Timer?
    var screenChangeTimer: Timer?

    private var statusItem: NSStatusItem?
    private var activeAvatarMenuItem: NSMenuItem?
    private var screenReactionsMenuItem: NSMenuItem?
    private var followCursorMenuItem: NSMenuItem?
    private var openStudioMenuItem: NSMenuItem?
    private var updatesMenuItem: NSMenuItem?

    private var isBuddyHidden: Bool = false
    private var isSystemSuspended: Bool = false
    private var loopInterval: TimeInterval = 0
    private var globalMouseMoveMonitor: Any?
    private var lastHitBoxCheckTime: Date = .distantPast
    private var lastFacingLeft: Bool = false
    private var isWalking: Bool = false
    private var isSitting: Bool = false
    private var isListeningToMusic: Bool = false
    private var isGeneratingReaction: Bool = false

    private var lastObservedWindowKey: String = ""
    private var lastReactedWindowKey: String = ""
    private var lastOCRSignatureWords: Set<String> = []
    private var hasPendingScreenChange: Bool = false
    private var appSwitchDebounceTask: DispatchWorkItem?

    private var lastMousePos: NSPoint = .zero
    private var lastMouseMoveTime: Date = Date()
    private var lastAvatarActivityTime: Date = Date()
    private var lastReactionTime: Date = Date()
    private var lastAmbientCheckInTime: Date = Date()
    private var lastReactionMessage: String = ""
    private var currentTarget: NSPoint?
    private var walkTotalDistance: CGFloat = 0

    private let ambientMessages = [
        "Still locked in? Don't forget to hydrate!",
        "You're doing great, take a quick stretch!",
        "Just checking in on my favorite person.",
        "Need a quick break? I'm right here with you."
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
        NSApp.setActivationPolicy(.accessory)
        setupStatusItem()

        let contentView = BuddyView()
        let hostingView = NSHostingView(rootView: contentView)

        buddyWindow = DraggableBuddyPanel(
            contentRect: NSRect(x: 900, y: 200, width: 290, height: 280),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        buddyWindow.isOpaque = false
        buddyWindow.backgroundColor = .clear
        buddyWindow.hasShadow = false
        buddyWindow.level = .floating
        buddyWindow.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        buddyWindow.ignoresMouseEvents = true
        buddyWindow.acceptsMouseMovedEvents = true
        buddyWindow.contentView = hostingView
        buddyWindow.orderFrontRegardless()

        lastMousePos = NSEvent.mouseLocation
        lastMouseMoveTime = Date()
        lastAvatarActivityTime = Date()
        lastReactionTime = .distantPast
        lastAmbientCheckInTime = Date()

        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleBossKey(event)
        }
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.handleBossKey(event) == true { return nil }
            return event
        }
        // Event-driven mouse tracking avoids 60 Hz polling when the pointer is idle.
        globalMouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            self?.handlePointerMoved()
        }

        NotificationCenter.default.addObserver(forName: .avatarInteracted, object: nil, queue: .main) { [weak self] _ in
            self?.registerAvatarActivity()
        }
        NotificationCenter.default.addObserver(forName: .openBuddySettings, object: nil, queue: .main) { [weak self] _ in
            self?.openSettingsWindow()
        }
        NotificationCenter.default.addObserver(forName: .openBuddyOnboarding, object: nil, queue: .main) { [weak self] _ in
            self?.openOnboardingWindow()
        }
        NotificationCenter.default.addObserver(forName: .checkForUpdates, object: nil, queue: .main) { [weak self] _ in
            self?.openSettingsWindow()
            Task { @MainActor in
                await AppUpdateManager.shared.checkForUpdates(userInitiated: true)
            }
        }
        NotificationCenter.default.addObserver(forName: .triggerAIReaction, object: nil, queue: .main) { [weak self] _ in
            self?.runMicroModelReaction(force: true)
        }
        NotificationCenter.default.addObserver(forName: .toggleBuddyVisibility, object: nil, queue: .main) { [weak self] _ in
            self?.toggleVisibility()
        }
        NotificationCenter.default.addObserver(forName: .buddyDraggingChanged, object: nil, queue: .main) { [weak self] _ in
            self?.updateLoopCadence()
        }
        NotificationCenter.default.addObserver(forName: .musicStateChanged, object: nil, queue: .main) { [weak self] notification in
            guard let self, let playing = notification.object as? Bool else { return }
            self.isListeningToMusic = playing
            if playing {
                self.isSitting = false
            }
            self.updateLoopCadence()
        }
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name.NSProcessInfoPowerStateDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.applyPowerState()
        }

        let wsCenter = NSWorkspace.shared.notificationCenter
        wsCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self else { return }
            let myPID = ProcessInfo.processInfo.processIdentifier
            if let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
               app.processIdentifier == myPID {
                return
            }
            self.scheduleWindowChangeCheck(delay: 0.75)
        }
        wsCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.scheduleWindowChangeCheck(delay: 0.75)
        }
        wsCenter.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isSystemSuspended = true
            self?.applyPowerState()
        }
        wsCenter.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isSystemSuspended = false
            self?.applyPowerState()
        }
        wsCenter.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isSystemSuspended = true
            self?.applyPowerState()
        }
        wsCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isSystemSuspended = false
            self?.applyPowerState()
            Task { @MainActor in
                await AppUpdateManager.shared.performDailyCheckIfDue()
            }
        }
        wsCenter.addObserver(forName: NSWorkspace.sessionDidResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isSystemSuspended = true
            self?.applyPowerState()
        }
        wsCenter.addObserver(forName: NSWorkspace.sessionDidBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isSystemSuspended = false
            self?.applyPowerState()
        }

        if BuddySettings.shared.hasCompletedOnboarding {
            BuddyIntegrationsManager.shared.start(promptIfNotDetermined: false)
        }
        applyPowerState()
        AppUpdateManager.shared.scheduleAutomaticCheckIfNeeded()

        if !BuddySettings.shared.hasCompletedOnboarding {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                self?.openOnboardingWindow()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.offerMoveToApplicationsIfNeeded()
        }
    }

    @discardableResult
    private func handleBossKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags == [.command, .shift], event.charactersIgnoringModifiers?.lowercased() == "d" {
            DispatchQueue.main.async {
                self.toggleVisibility()
            }
            return true
        }
        return false
    }

    private var isIdleSuspended: Bool {
        isBuddyHidden || isSystemSuspended
    }

    private func applyPowerState() {
        let suspended = isIdleSuspended
        BuddyIntegrationsManager.shared.setSuspended(suspended)
        NotificationCenter.default.post(name: .buddyPowerStateChanged, object: suspended)

        if suspended {
            loopTimer?.invalidate()
            loopTimer = nil
            loopInterval = 0
            screenChangeTimer?.invalidate()
            screenChangeTimer = nil
            appSwitchDebounceTask?.cancel()
            setWalking(false)
            currentTarget = nil
        } else {
            startScreenChangeMonitor()
            updateLoopCadence()
        }
    }

    private func handlePointerMoved() {
        guard !isIdleSuspended else { return }
        let now = Date()
        let mouse = NSEvent.mouseLocation

        let mouseDelta = hypot(mouse.x - lastMousePos.x, mouse.y - lastMousePos.y)
        if mouseDelta > 3.0 {
            lastMousePos = mouse
            lastMouseMoveTime = now
        }

        if now.timeIntervalSince(lastHitBoxCheckTime) >= 0.05 {
            lastHitBoxCheckTime = now
            updateHitBox(mouseLocation: mouse)
        }

        if BuddySettings.shared.followCursor {
            updateFollowTarget(for: mouse)
            if loopTimer == nil || (currentTarget != nil && loopInterval > 0.05) {
                updateLoopCadence()
            }
        }
    }

    private func updateFollowTarget(for mouse: NSPoint) {
        let winFrame = self.buddyWindow.frame
        let spriteSize = CGFloat(BuddySettings.shared.spriteSize)
        let buddyCenterX = winFrame.midX
        let horizontalOffset: CGFloat = (buddyCenterX < mouse.x) ? -185 : -95
        let verticalOffset: CGFloat = -(spriteSize * 0.48)

        var targetX = mouse.x + horizontalOffset
        var targetY = mouse.y + verticalOffset

        // Clamp the sprite itself (not the tall invisible thought-cloud area above it)
        // to the active screen so the buddy can walk freely above the menu bar line.
        let activeScreen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main
        if let screenFrame = activeScreen?.frame {
            let halfSpriteW = spriteSize * 0.30
            let minOriginX = screenFrame.minX - (winFrame.width * 0.5) + halfSpriteW
            let maxOriginX = screenFrame.maxX - (winFrame.width * 0.5) - halfSpriteW
            let minOriginY = screenFrame.minY - 8
            let maxOriginY = screenFrame.maxY - (spriteSize * 0.72)

            targetX = max(minOriginX, min(maxOriginX, targetX))
            targetY = max(minOriginY, min(maxOriginY, targetY))
        }

        let desiredTarget = NSPoint(x: targetX, y: targetY)
        let distFromCurrent = hypot(desiredTarget.x - winFrame.origin.x, desiredTarget.y - winFrame.origin.y)

        if distFromCurrent > 36 {
            if let existing = self.currentTarget {
                if hypot(desiredTarget.x - existing.x, desiredTarget.y - existing.y) > 18 {
                    self.currentTarget = desiredTarget
                    self.walkTotalDistance = distFromCurrent
                }
            } else {
                self.currentTarget = desiredTarget
                self.walkTotalDistance = distFromCurrent
            }
        }
    }

    func toggleVisibility() {
        isBuddyHidden.toggle()
        if isBuddyHidden {
            buddyWindow.orderOut(nil)
        } else {
            buddyWindow.orderFrontRegardless()
            registerAvatarActivity()
            NotificationCenter.default.post(name: .triggerExpressionOnly, object: BuddyMood.wave)
        }
        applyPowerState()
    }

    private func registerAvatarActivity() {
        lastAvatarActivityTime = Date()
        if isSitting {
            isSitting = false
            let restMood: BuddyMood = BuddyIntegrationsManager.shared.isMusicPlaying ? .music : .normal
            NotificationCenter.default.post(name: .buddyMoodChanged, object: restMood)
        }
        updateLoopCadence()
    }

    private func updateHitBox(mouseLocation: NSPoint) {
        if isBuddyHidden { return }
        if buddyWindow.isActivelyDragging {
            buddyWindow.ignoresMouseEvents = false
            return
        }

        let spriteSize = CGFloat(BuddySettings.shared.spriteSize)
        let hitWidth = spriteSize * 0.52
        let hitHeight = spriteSize * 0.72
        let bottomPad = spriteSize * SpriteMetrics.bottomPaddingRatio

        let frame = buddyWindow.frame
        let hitRect = NSRect(
            x: frame.midX - (hitWidth / 2.0),
            y: frame.minY + 10.0 + bottomPad,
            width: hitWidth,
            height: hitHeight
        )

        let isOverSprite = hitRect.contains(mouseLocation)
        if buddyWindow.ignoresMouseEvents == isOverSprite {
            buddyWindow.ignoresMouseEvents = !isOverSprite
        }
    }

    private func desiredLoopInterval() -> TimeInterval? {
        guard !isIdleSuspended else { return nil }
        if isWalking || buddyWindow.isActivelyDragging || currentTarget != nil {
            return 1.0 / 60.0
        }
        if BuddySettings.shared.followCursor {
            return ProcessInfo.processInfo.isLowPowerModeEnabled ? 0.6 : 0.35
        }
        if !isSitting && !isListeningToMusic {
            return 2.0
        }
        if !BuddySettings.shared.activeAvatar {
            return 10.0
        }
        // Fully idle (sitting, no cursor follow, activeAvatar on): stop timer completely (0 Hz).
        return nil
    }

    private func updateLoopCadence() {
        let desired = desiredLoopInterval()
        guard let interval = desired else {
            if loopTimer != nil {
                loopTimer?.invalidate()
                loopTimer = nil
                loopInterval = 0
            }
            return
        }

        if loopTimer != nil && abs(loopInterval - interval) < 0.001 {
            return
        }

        loopTimer?.invalidate()
        loopInterval = interval
        let timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.runMainLoopTick()
        }
        if interval >= 0.2 {
            timer.tolerance = interval * 0.25
        }
        loopTimer = timer
    }

    func startMainLoop() {
        updateLoopCadence()
    }

    private func runMainLoopTick() {
        guard !isIdleSuspended else {
            updateLoopCadence()
            return
        }

        let mouse = NSEvent.mouseLocation
        let now = Date()

        self.updateHitBox(mouseLocation: mouse)

        let mouseDelta = hypot(mouse.x - self.lastMousePos.x, mouse.y - self.lastMousePos.y)
        if mouseDelta > 3.0 {
            self.lastMousePos = mouse
            self.lastMouseMoveTime = now
        }

        let avatarIdleSeconds = now.timeIntervalSince(self.lastAvatarActivityTime)

        if avatarIdleSeconds >= 10.0 && !self.isSitting && !self.isWalking && !self.isListeningToMusic && !self.buddyWindow.isActivelyDragging {
            self.isSitting = true
            NotificationCenter.default.post(name: .buddyMoodChanged, object: BuddyMood.sit)
            self.updateLoopCadence()
        }

        if BuddySettings.shared.activeAvatar {
            self.lastAmbientCheckInTime = now
        } else {
            let ambientSeconds = Double(BuddySettings.shared.ambientCheckInMinutes) * 60.0
            if now.timeIntervalSince(self.lastAmbientCheckInTime) >= ambientSeconds && !self.isWalking && !self.isListeningToMusic {
                self.lastAmbientCheckInTime = now
                let line = self.ambientMessages.randomElement() ?? "Just checking in on you!"
                self.registerAvatarActivity()
                NotificationCenter.default.post(name: .buddyMoodChanged, object: BuddyMood.blush)
                NotificationCenter.default.post(name: .triggerAmbientBubble, object: line)
            }
        }

        guard BuddySettings.shared.followCursor else {
            self.setWalking(false)
            self.currentTarget = nil
            self.updateLoopCadence()
            return
        }

        updateFollowTarget(for: mouse)
        if self.currentTarget != nil && self.loopInterval > 0.05 {
            self.updateLoopCadence()
        }

        guard let target = self.currentTarget else {
            self.setWalking(false)
            self.updateLoopCadence()
            return
        }

        let winFrame = self.buddyWindow.frame
        let dx = target.x - winFrame.origin.x
        let dy = target.y - winFrame.origin.y
        let distance = hypot(dx, dy)

        if distance > 3.0 {
            self.setWalking(true)
            self.registerAvatarActivity()

            let progress = self.walkTotalDistance > 0 ? max(0, min(1, 1.0 - (distance / self.walkTotalDistance))) : 0.5
            let easeFactor = 0.45 + sin(progress * .pi) * 0.85
            let baseSpeed = CGFloat(1.6 + BuddySettings.shared.followSpeed * 22.0)
            let step = min(baseSpeed * easeFactor, distance)

            let angle = atan2(dy, dx)
            let curveOffset = cos(progress * .pi) * 1.1
            let perpAngle = angle + (.pi / 2)

            let nextX = winFrame.origin.x + cos(angle) * step + cos(perpAngle) * curveOffset
            let nextY = winFrame.origin.y + sin(angle) * step + sin(perpAngle) * curveOffset
            self.buddyWindow.setFrameOrigin(NSPoint(x: nextX, y: nextY))

            if abs(dx) > 1.5 {
                let facingLeft = dx < 0
                if facingLeft != self.lastFacingLeft {
                    self.lastFacingLeft = facingLeft
                    NotificationCenter.default.post(name: .buddyDirectionChanged, object: facingLeft)
                }
            }
        } else {
            self.currentTarget = nil
            self.setWalking(false)
            self.updateLoopCadence()
        }
    }

    private func setWalking(_ walking: Bool) {
        if walking != isWalking {
            isWalking = walking
            NotificationCenter.default.post(name: .buddyWalkingChanged, object: walking)
            updateLoopCadence()
        }
    }

    private func startScreenChangeMonitor() {
        screenChangeTimer?.invalidate()
        screenChangeTimer = nil

        guard !isIdleSuspended,
              !ProcessInfo.processInfo.isLowPowerModeEnabled else {
            return
        }

        // Lightweight metadata-only check (no screenshots, no GPU usage) to catch window/tab title changes.
        let timer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: true) { [weak self] _ in
            self?.checkForWindowChange()
        }
        timer.tolerance = 1.0
        screenChangeTimer = timer
    }

    private func scheduleWindowChangeCheck(delay: TimeInterval) {
        appSwitchDebounceTask?.cancel()
        let task = DispatchWorkItem { [weak self] in
            self?.checkForWindowChange()
        }
        appSwitchDebounceTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: task)
    }

    private func frontmostAppAndWindowInfo() -> (appName: String, windowID: Int, windowTitle: String) {
        let myPID = ProcessInfo.processInfo.processIdentifier
        let frontApp = NSWorkspace.shared.frontmostApplication
        let activeAppName: String
        let targetPID: pid_t?
        if let front = frontApp, front.processIdentifier != myPID {
            activeAppName = front.localizedName ?? "App"
            targetPID = front.processIdentifier
        } else {
            let otherApp = NSWorkspace.shared.runningApplications.first(where: {
                $0.processIdentifier != myPID && $0.activationPolicy == .regular && !$0.isHidden
            })
            activeAppName = otherApp?.localizedName ?? "Desktop"
            targetPID = otherApp?.processIdentifier
        }

        var windowID = 0
        var windowTitle = ""
        if let pid = targetPID,
           let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] {
            for info in list {
                let ownerPID = (info[kCGWindowOwnerPID as String] as? pid_t) ?? -1
                let layer = (info[kCGWindowLayer as String] as? Int) ?? 0
                if ownerPID == pid && layer == 0 {
                    windowID = (info[kCGWindowNumber as String] as? Int) ?? 0
                    windowTitle = (info[kCGWindowName as String] as? String) ?? ""
                    break
                }
            }
        }
        return (activeAppName, windowID, windowTitle)
    }

    private func checkForWindowChange() {
        guard !isIdleSuspended,
              BuddySettings.shared.screenReactionsEnabled,
              !ProcessInfo.processInfo.isLowPowerModeEnabled,
              !isGeneratingReaction else {
            return
        }

        let info = frontmostAppAndWindowInfo()
        let windowKey = "\(info.appName)|\(info.windowID)|\(info.windowTitle)"

        if windowKey != lastObservedWindowKey {
            lastObservedWindowKey = windowKey
            if windowKey != lastReactedWindowKey {
                hasPendingScreenChange = true
            }
        }

        guard hasPendingScreenChange, !isWalking else { return }

        let cooldown = max(3.0, min(20.0, BuddySettings.shared.aiCheckInterval))
        guard Date().timeIntervalSince(lastReactionTime) >= cooldown else { return }

        hasPendingScreenChange = false
        lastReactedWindowKey = windowKey
        runMicroModelReaction(force: false)
    }

    private func normalizedOCRWords(_ text: String) -> Set<String> {
        let tokens = text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 3 }
        return Set(tokens)
    }

    private func isTechnicalContext(appName: String, ocrText: String) -> Bool {
        let app = appName.lowercased()
        let text = ocrText.lowercased()
        let techApps = ["xcode", "visual studio", "code", "terminal", "iterm", "cursor", "intellij", "pycharm", "webstorm", "calculator", "matlab", "jupyter"]
        if techApps.contains(where: { app.contains($0) }) {
            return true
        }
        let techKeywords = [
            "func ", "struct ", "class ", "import ", "let ", "var ", "def ", "return ", "const ",
            "error:", "warning:", "exception", "stack trace", "git ", "swiftui", "python", "javascript",
            "equation", "integral", "derivative", "matrix", "theorem", "solve for", "formula", "calculus",
            "sin(", "cos(", "sqrt", "∑", "∫", "λ", "θ", "=="
        ]
        return techKeywords.contains(where: { text.contains($0) })
    }

    func runMicroModelReaction(force: Bool = false) {
        guard !isGeneratingReaction, !isIdleSuspended else { return }
        isGeneratingReaction = true
        lastReactionTime = Date()

        let persona = BuddySettings.shared.persona
        let mode = BuddySettings.shared.companionMode
        let activeName = BuddySettings.shared.displayName
        let previousReply = self.lastReactionMessage
        let previousWords = self.lastOCRSignatureWords

        Task {
            defer {
                Task { @MainActor in
                    self.isGeneratingReaction = false
                }
            }

            guard let screenSummary = await captureVisibleScreenContext() else {
                await MainActor.run {
                    self.presentReaction("Allow Screen Recording in Mac Settings!", mood: .surprised)
                }
                return
            }

            // Always feed OCR text to call monitor so WhatsApp, FaceTime & Phone calls update live
            await MainActor.run {
                BuddyIntegrationsManager.shared.updateCallStatusFromScreen(
                    appName: screenSummary.appName,
                    ocrText: screenSummary.ocrText
                )
            }

            // Ignore tiny non-substantive changes unless manually forced
            let currentWords = normalizedOCRWords(screenSummary.ocrText)
            if !force && !previousWords.isEmpty && !currentWords.isEmpty {
                let unionCount = previousWords.union(currentWords).count
                let overlapCount = previousWords.intersection(currentWords).count
                let similarity = unionCount > 0 ? Double(overlapCount) / Double(unionCount) : 1.0
                if similarity > 0.90 {
                    return
                }
            }
            await MainActor.run {
                self.lastOCRSignatureWords = currentWords
            }

            let model = SystemLanguageModel.default
            guard model.isAvailable else {
                await MainActor.run {
                    self.presentReaction("Enable Apple Intelligence in Mac Settings!", mood: .surprised)
                }
                return
            }

            let technical = isTechnicalContext(appName: screenSummary.appName, ocrText: screenSummary.ocrText)
            let instructions = buildInstructions(
                name: activeName,
                persona: persona,
                mode: mode,
                isTechnical: technical,
                previousReply: previousReply
            )

            let fullPrompt = """
            Active App: \(screenSummary.appName)
            Visible Text on Screen:
            \(screenSummary.ocrText)
            """

            let output: ScreenReactionOutput
            do {
                let session = LanguageModelSession(instructions: instructions)
                output = try await session.respond(to: fullPrompt, generating: ScreenReactionOutput.self).content
            } catch LanguageModelError.guardrailViolation, LanguageModelError.refusal {
                // Retry with only the active app name so flagged screen OCR text does not break reactions.
                let fallbackPrompt = "Active App: \(screenSummary.appName)"
                do {
                    let fallbackSession = LanguageModelSession(instructions: instructions)
                    output = try await fallbackSession.respond(to: fallbackPrompt, generating: ScreenReactionOutput.self).content
                } catch {
                    print("Deskbuddy AI skipped after guardrail fallback: \(error.localizedDescription)")
                    return
                }
            } catch {
                print("Deskbuddy AI reaction failed: \(error.localizedDescription)")
                return
            }

            let mappedMood: BuddyMood
            switch output.expression.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) {
            case "kiss":
                mappedMood = .kiss
            case "surprised":
                mappedMood = .surprised
            case "music":
                mappedMood = .music
            case "dance":
                mappedMood = .dance
            case "thinking", "think":
                mappedMood = .thinking
            case "writing", "write":
                mappedMood = .writing
            case "call", "phone":
                mappedMood = .call
            case "coding", "code":
                mappedMood = .coding
            case "reading", "read":
                mappedMood = .reading
            case "celebrate", "cheer":
                mappedMood = .celebrate
            case "sleepy", "tired":
                mappedMood = .sleepy
            case "wave", "hello":
                mappedMood = .wave
            case "angry", "pout":
                mappedMood = .angry
            default:
                mappedMood = technical ? .coding : .blush
            }

            let cleanMsg = output.message
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "\"", with: "")

            await MainActor.run {
                self.lastReactionMessage = cleanMsg
                self.presentReaction(cleanMsg, mood: mappedMood)
            }
        }
    }

    private func buildInstructions(
        name: String,
        persona: BuddyPersona,
        mode: CompanionMode,
        isTechnical: Bool,
        previousReply: String
    ) -> String {
        let taskRule: String
        if isTechnical {
            taskRule = """
            The user is working on CODE or MATH right now. Give ONE sharp brainstorm idea, edge-case check, or next-step logic hint (max 12 words).
            """
        } else if mode == .helper {
            taskRule = """
            Give ONE simple, practical tip, shortcut idea, or concise observation about what is open (max 10 words). No flirting.
            """
        } else if persona == .gf {
            taskRule = """
            Give ONE very simple, short, playful, charmingly flirty and affectionate comment about what the user is doing (max 10 words). Keep it sweet, teasing, and tasteful (PG-13 romantic).
            """
        } else {
            taskRule = """
            Give ONE very simple, short, charming, lightly flirty and supportive comment about what the user is doing (max 10 words). Keep it warm and tasteful.
            """
        }

        let roleDescription: String
        switch mode {
        case .helper:
            roleDescription = "You are \(name), a crisp, practical Mac screen helper."
        case .companion:
            if persona == .gf {
                roleDescription = "You are \(name), a playful, charmingly flirty, sweet, and smart girlfriend watching the user's Mac screen."
            } else {
                roleDescription = "You are \(name), a warm, charming, lightly flirty, and smart boyfriend watching the user's Mac screen."
            }
        }

        return """
        \(roleDescription)
        Your name is \(name).
        \(taskRule)
        - If you see MUSIC (Spotify, Apple Music, YouTube Music, playlists, songs playing): set expression to "music".
        - Only refer to yourself as \(name) or "I".
        - Do NOT repeat your previous comment: "\(previousReply)"
        - No emojis, no hashtags, no quotation marks.
        """
    }

    @MainActor
    private func presentReaction(_ text: String, mood: BuddyMood) {
        self.registerAvatarActivity()

        if mood == .music {
            self.isListeningToMusic = true
            NotificationCenter.default.post(name: .hideBubble, object: nil)
            NotificationCenter.default.post(name: .buddyMoodChanged, object: BuddyMood.music)
            return
        }

        self.isListeningToMusic = BuddyIntegrationsManager.shared.isMusicPlaying

        if mood == .dance {
            NotificationCenter.default.post(name: .hideBubble, object: nil)
            NotificationCenter.default.post(name: .triggerExpressionOnly, object: BuddyMood.dance)
            return
        }

        guard !text.isEmpty else { return }
        if BuddySettings.shared.activeAvatar {
            if !BuddyIntegrationsManager.shared.isMusicPlaying {
                NotificationCenter.default.post(name: .buddyMoodChanged, object: mood)
            }
            NotificationCenter.default.post(name: .triggerBubble, object: text)
        } else {
            NotificationCenter.default.post(name: .triggerExpressionOnly, object: mood)
        }
    }

    private func captureVisibleScreenContext() async -> (appName: String, ocrText: String)? {
        // Never call SCShareableContent unless Screen Recording permission is already granted,
        // otherwise macOS can re-prompt on launch or every window switch.
        guard CGPreflightScreenCaptureAccess() else { return nil }

        let myPID = ProcessInfo.processInfo.processIdentifier
        let frontApp = NSWorkspace.shared.frontmostApplication
        let activeAppName: String
        if let front = frontApp, front.processIdentifier != myPID {
            activeAppName = front.localizedName ?? "App"
        } else {
            let otherApp = NSWorkspace.shared.runningApplications.first(where: {
                $0.processIdentifier != myPID && $0.activationPolicy == .regular && !$0.isHidden
            })
            activeAppName = otherApp?.localizedName ?? "Desktop"
        }

        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first else { return nil }

            let myWindows = content.windows.filter { $0.owningApplication?.processID == myPID }
            let filter = SCContentFilter(display: display, excludingWindows: myWindows)

            let config = SCStreamConfiguration()
            config.width = 1440
            config.height = 900
            config.showsCursor = false

            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            let ocrText = analyzeScreenImage(cgImage: image)
            return (activeAppName, ocrText)
        } catch {
            return nil
        }
    }

    private func analyzeScreenImage(cgImage: CGImage) -> String {
        let textRequest = VNRecognizeTextRequest()
        textRequest.recognitionLevel = .accurate
        textRequest.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([textRequest])

        let customName = BuddySettings.shared.displayName

        let lines = (textRequest.results ?? [])
            .filter { $0.boundingBox.origin.y < 0.94 && $0.boundingBox.origin.y > 0.08 }
            .compactMap { $0.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 4 }
            .map { $0.replacingOccurrences(of: "Deskbuddy", with: customName, options: .caseInsensitive) }
            .prefix(30)

        let joinedText = lines.joined(separator: "\n")
        return joinedText.isEmpty ? "Desktop wallpaper and widgets" : String(joinedText.prefix(750))
    }

    // MARK: - Status Bar Menu (Full-Screen Safe AppKit NSStatusItem)

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            let icon = NSImage(
                systemSymbolName: "sparkles",
                accessibilityDescription: BuddySettings.shared.displayName
            )
            icon?.isTemplate = true
            button.image = icon
            button.toolTip = BuddySettings.shared.displayName
        }

        let menu = NSMenu()
        menu.delegate = self

        let activeItem = NSMenuItem(
            title: "Active Avatar (Text Replies)",
            action: #selector(toggleActiveAvatar(_:)),
            keyEquivalent: ""
        )
        activeItem.target = self
        menu.addItem(activeItem)
        activeAvatarMenuItem = activeItem

        let reactionsItem = NSMenuItem(
            title: "React to Window Changes",
            action: #selector(toggleScreenReactions(_:)),
            keyEquivalent: ""
        )
        reactionsItem.target = self
        menu.addItem(reactionsItem)
        screenReactionsMenuItem = reactionsItem

        let followItem = NSMenuItem(
            title: "Follow Cursor",
            action: #selector(toggleFollowCursor(_:)),
            keyEquivalent: ""
        )
        followItem.target = self
        menu.addItem(followItem)
        followCursorMenuItem = followItem

        let visibilityItem = NSMenuItem(
            title: "Hide / Summon (⌘⇧D)",
            action: #selector(toggleBuddyVisibilityAction(_:)),
            keyEquivalent: "d"
        )
        visibilityItem.keyEquivalentModifierMask = [.command, .shift]
        visibilityItem.target = self
        menu.addItem(visibilityItem)

        menu.addItem(.separator())

        let studioItem = NSMenuItem(
            title: "Open \(BuddySettings.shared.studioTitle)...",
            action: #selector(openStudioAction(_:)),
            keyEquivalent: ""
        )
        studioItem.target = self
        menu.addItem(studioItem)
        openStudioMenuItem = studioItem

        let onboardingItem = NSMenuItem(
            title: "Open Setup Guide...",
            action: #selector(openOnboardingAction(_:)),
            keyEquivalent: ""
        )
        onboardingItem.target = self
        menu.addItem(onboardingItem)

        let updateItem = NSMenuItem(
            title: "Check for Updates...",
            action: #selector(checkForUpdatesAction(_:)),
            keyEquivalent: ""
        )
        updateItem.target = self
        menu.addItem(updateItem)
        updatesMenuItem = updateItem

        let reactItem = NSMenuItem(
            title: "Trigger AI Reaction Now",
            action: #selector(triggerAIReactionAction(_:)),
            keyEquivalent: ""
        )
        reactItem.target = self
        menu.addItem(reactItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Quit",
            action: #selector(quitAction(_:)),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        item.menu = menu
        statusItem = item
    }

    func menuWillOpen(_ menu: NSMenu) {
        let settings = BuddySettings.shared
        statusItem?.button?.toolTip = settings.displayName
        activeAvatarMenuItem?.state = settings.activeAvatar ? .on : .off
        screenReactionsMenuItem?.state = settings.screenReactionsEnabled ? .on : .off
        followCursorMenuItem?.state = settings.followCursor ? .on : .off
        openStudioMenuItem?.title = "Open \(settings.studioTitle)..."
        updatesMenuItem?.title = AppUpdateManager.shared.hasUpdateAvailable
            ? "Install Update Available..."
            : "Check for Updates..."
    }

    @objc private func toggleActiveAvatar(_ sender: Any?) {
        BuddySettings.shared.activeAvatar.toggle()
    }

    @objc private func toggleScreenReactions(_ sender: Any?) {
        BuddySettings.shared.screenReactionsEnabled.toggle()
    }

    @objc private func toggleFollowCursor(_ sender: Any?) {
        BuddySettings.shared.followCursor.toggle()
    }

    @objc private func toggleBuddyVisibilityAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .toggleBuddyVisibility, object: nil)
    }

    @objc private func openStudioAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .openBuddySettings, object: nil)
    }

    @objc private func openOnboardingAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .openBuddyOnboarding, object: nil)
    }

    @objc private func checkForUpdatesAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .checkForUpdates, object: nil)
    }

    @objc private func triggerAIReactionAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .triggerAIReaction, object: nil)
    }

    @objc private func quitAction(_ sender: Any?) {
        NSApplication.shared.terminate(nil)
    }

    func openOnboardingWindow() {
        if let existing = onboardingWindow {
            existing.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            existing.level = .floating
            existing.orderFrontRegardless()
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let view = OnboardingView { [weak self] in
            self?.onboardingWindow?.close()
            self?.onboardingWindow = nil
            BuddyIntegrationsManager.shared.start(promptIfNotDetermined: false)
        }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 560),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.level = .floating
        window.center()
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        window.orderFrontRegardless()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.onboardingWindow = window
    }

    func openSettingsWindow() {
        let title = BuddySettings.shared.studioTitle
        if let existing = settingsWindow {
            existing.title = title
            existing.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            existing.level = .floating
            existing.orderFrontRegardless()
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 490, height: 700),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.level = .floating
        window.center()
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: settingsView)
        window.orderFrontRegardless()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.settingsWindow = window
    }

    // MARK: - Move to Applications (Prevents App Translocation & Repeated TCC Prompts)

    private func offerMoveToApplicationsIfNeeded() {
        let bundleURL = Bundle.main.bundleURL.standardizedFileURL
        let path = bundleURL.path
        guard bundleURL.pathExtension.lowercased() == "app" else { return }
        if path.contains("/DerivedData/") || path.hasPrefix("/Applications/") {
            return
        }

        let isTranslocated = path.contains("/AppTranslocation/")
        let isFromVolume = path.hasPrefix("/Volumes/")
        let isQuarantined = path.withCString { cPath in
            getxattr(cPath, "com.apple.quarantine", nil, 0, 0, 0) > 0
        }

        guard isTranslocated || isFromVolume || isQuarantined else { return }

        let applicationsDir = URL(fileURLWithPath: "/Applications", isDirectory: true)
        let targetAppURL = applicationsDir.appendingPathComponent("Deskbuddy.app", isDirectory: true)
        let canWriteApplications = FileManager.default.isWritableFile(atPath: applicationsDir.path)

        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "Move Deskbuddy to Applications?"
        if canWriteApplications {
            alert.informativeText = "Deskbuddy is running from a temporary, disk image, or quarantined location. macOS can reset privacy permissions every time you reopen it from here.\n\nMove Deskbuddy to /Applications to remember your permissions and enable automatic updates."
            alert.addButton(withTitle: "Move to Applications & Relaunch")
            alert.addButton(withTitle: "Not Now")
        } else {
            alert.informativeText = "Deskbuddy is running from a temporary, disk image, or quarantined location. Drag Deskbuddy.app into /Applications so macOS remembers your permissions and automatic updates work."
            alert.addButton(withTitle: "OK")
        }

        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        guard canWriteApplications && response == .alertFirstButtonReturn else { return }

        moveBundleToApplicationsAndRelaunch(sourceURL: bundleURL, targetURL: targetAppURL)
    }

    private func moveBundleToApplicationsAndRelaunch(sourceURL: URL, targetURL: URL) {
        let fm = FileManager.default
        let pid = ProcessInfo.processInfo.processIdentifier
        let parentDir = targetURL.deletingLastPathComponent()
        let tempDir = fm.temporaryDirectory.appendingPathComponent("DeskbuddyMove-\(UUID().uuidString)", isDirectory: true)
        let stagedURL = parentDir.appendingPathComponent(".Deskbuddy-move-\(UUID().uuidString).app", isDirectory: true)
        let backupURL = parentDir.appendingPathComponent(".Deskbuddy-backup-\(UUID().uuidString).app", isDirectory: true)
        let scriptURL = tempDir.appendingPathComponent("move_app.sh")

        let script = """
        #!/bin/sh
        PID="$1"
        SOURCE="$2"
        STAGED="$3"
        TARGET="$4"
        BACKUP="$5"
        TEMPDIR="$6"

        TRIES=0
        while kill -0 "$PID" 2>/dev/null; do
            sleep 0.15
            TRIES=$((TRIES + 1))
            if [ "$TRIES" -ge 80 ]; then
                break
            fi
        done

        if ! /usr/bin/ditto "$SOURCE" "$STAGED" >/dev/null 2>&1; then
            /bin/rm -rf "$STAGED" "$TEMPDIR"
            /usr/bin/open -n "$SOURCE" >/dev/null 2>&1 || true
            exit 1
        fi

        /usr/bin/xattr -dr com.apple.quarantine "$STAGED" >/dev/null 2>&1 || true

        if [ -d "$TARGET" ]; then
            if ! /bin/mv "$TARGET" "$BACKUP" >/dev/null 2>&1; then
                /bin/rm -rf "$STAGED" "$TEMPDIR"
                /usr/bin/open -n "$SOURCE" >/dev/null 2>&1 || true
                exit 1
            fi
        fi

        if ! /bin/mv "$STAGED" "$TARGET" >/dev/null 2>&1; then
            if [ -d "$BACKUP" ]; then
                /bin/mv "$BACKUP" "$TARGET" >/dev/null 2>&1 || true
            fi
            /bin/rm -rf "$TEMPDIR"
            /usr/bin/open -n "$SOURCE" >/dev/null 2>&1 || true
            exit 1
        fi

        /usr/bin/xattr -dr com.apple.quarantine "$TARGET" >/dev/null 2>&1 || true
        /bin/rm -rf "$BACKUP" "$TEMPDIR"
        /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$TARGET" >/dev/null 2>&1 || true
        sleep 0.25
        /usr/bin/open -n "$TARGET" >/dev/null 2>&1 || /usr/bin/open "$TARGET" >/dev/null 2>&1 || true
        """

        do {
            try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
            try script.write(to: scriptURL, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

            let launcher = Process()
            launcher.executableURL = URL(fileURLWithPath: "/bin/sh")
            launcher.arguments = [
                "-c",
                "nohup /bin/sh \"$1\" \"$2\" \"$3\" \"$4\" \"$5\" \"$6\" \"$7\" </dev/null >/dev/null 2>&1 &",
                "deskbuddy-move-launcher",
                scriptURL.path,
                String(pid),
                sourceURL.path,
                stagedURL.path,
                targetURL.path,
                backupURL.path,
                tempDir.path
            ]
            try launcher.run()
            launcher.waitUntilExit()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                NSApplication.shared.terminate(nil)
            }
        } catch {
            let errAlert = NSAlert()
            errAlert.alertStyle = .warning
            errAlert.messageText = "Could Not Move Deskbuddy"
            errAlert.informativeText = "Please drag Deskbuddy.app into /Applications manually."
            errAlert.runModal()
        }
    }
}
