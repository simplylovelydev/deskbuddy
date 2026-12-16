import SwiftUI
import AppKit
import ScreenCaptureKit
import Vision
import FoundationModels

@main
struct DeskbuddyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @ObservedObject private var settings = BuddySettings.shared

    var body: some Scene {
        MenuBarExtra(settings.displayName, systemImage: "sparkles") {
            Toggle("Active Avatar (Text Replies)", isOn: $settings.activeAvatar)
            Toggle("Global Screen Check (Every \(Int(settings.aiCheckInterval))s)", isOn: $settings.screenReactionsEnabled)
            Toggle("Follow Cursor", isOn: $settings.followCursor)
            Button("Hide / Summon (⌘⇧D)") {
                NotificationCenter.default.post(name: .toggleBuddyVisibility, object: nil)
            }
            .keyboardShortcut("d", modifiers: [.command, .shift])
            Divider()
            Button("Open \(settings.studioTitle)...") {
                NotificationCenter.default.post(name: .openBuddySettings, object: nil)
            }
            Button("Open Setup Guide...") {
                NotificationCenter.default.post(name: .openBuddyOnboarding, object: nil)
            }
            Button("Trigger AI Reaction Now") {
                NotificationCenter.default.post(name: .triggerAIReaction, object: nil)
            }
            Divider()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}

extension Notification.Name {
    static let triggerBubble = Notification.Name("triggerBubble")
    static let triggerAmbientBubble = Notification.Name("triggerAmbientBubble")
    static let triggerExpressionOnly = Notification.Name("triggerExpressionOnly")
    static let hideBubble = Notification.Name("hideBubble")
    static let buddyDirectionChanged = Notification.Name("buddyDirectionChanged")
    static let buddyWalkingChanged = Notification.Name("buddyWalkingChanged")
    static let buddyMoodChanged = Notification.Name("buddyMoodChanged")
    static let buddyDraggingChanged = Notification.Name("buddyDraggingChanged")
    static let avatarInteracted = Notification.Name("avatarInteracted")
    static let openBuddySettings = Notification.Name("openBuddySettings")
    static let openBuddyOnboarding = Notification.Name("openBuddyOnboarding")
    static let triggerAIReaction = Notification.Name("triggerAIReaction")
    static let toggleBuddyVisibility = Notification.Name("toggleBuddyVisibility")
}

enum BuddyMood: String {
    case normal
    case blush
    case kiss
    case sit
    case surprised
    case music
    case dance
}

@Generable
struct ScreenReactionOutput {
    @Guide(description: "The specific app, code, math problem, song, website, or task visible on screen")
    var detectedSubject: String

    @Guide(description: "One word: blush, kiss, surprised, music (if listening to songs/Spotify/Apple Music/YouTube Music), or dance (if celebrating)")
    var expression: String

    @Guide(description: "One short, punchy comment (max 12 words). Give a genuine compliment or opinion; if code or math is on screen, give a quick brainstorm idea or logic tip. No emojis, no quotes.")
    var message: String
}

class DraggableBuddyPanel: NSPanel {
    private var initialMouseScreenPos: NSPoint?
    private var initialWindowOrigin: NSPoint?
    var isActivelyDragging: Bool = false

    override var canBecomeKey: Bool { true }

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

class AppDelegate: NSObject, NSApplicationDelegate {
    static weak var shared: AppDelegate?

    var buddyWindow: DraggableBuddyPanel!
    var settingsWindow: NSWindow?
    var onboardingWindow: NSWindow?
    var loopTimer: Timer?

    private var isBuddyHidden: Bool = false
    private var lastFacingLeft: Bool = false
    private var isWalking: Bool = false
    private var isSitting: Bool = false
    private var isListeningToMusic: Bool = false
    private var isGeneratingReaction: Bool = false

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
        lastReactionTime = Date()
        lastAmbientCheckInTime = Date()

        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleBossKey(event)
        }
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.handleBossKey(event) == true { return nil }
            return event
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
        NotificationCenter.default.addObserver(forName: .triggerAIReaction, object: nil, queue: .main) { [weak self] _ in
            self?.runMicroModelReaction()
        }
        NotificationCenter.default.addObserver(forName: .toggleBuddyVisibility, object: nil, queue: .main) { [weak self] _ in
            self?.toggleVisibility()
        }

        if !BuddySettings.shared.hasCompletedOnboarding {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                self?.openOnboardingWindow()
            }
        }

        startMainLoop()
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

    func toggleVisibility() {
        isBuddyHidden.toggle()
        if isBuddyHidden {
            buddyWindow.orderOut(nil)
        } else {
            buddyWindow.orderFrontRegardless()
            registerAvatarActivity()
        }
    }

    private func registerAvatarActivity() {
        lastAvatarActivityTime = Date()
        if isSitting {
            isSitting = false
            NotificationCenter.default.post(name: .buddyMoodChanged, object: BuddyMood.normal)
        }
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

    func startMainLoop() {
        loopTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            guard let self = self, !self.isBuddyHidden else { return }

            let mouse = NSEvent.mouseLocation
            let now = Date()

            self.updateHitBox(mouseLocation: mouse)

            let mouseDelta = hypot(mouse.x - self.lastMousePos.x, mouse.y - self.lastMousePos.y)
            if mouseDelta > 3.0 {
                self.lastMousePos = mouse
                self.lastMouseMoveTime = now
            }

            let mouseIdleSeconds = now.timeIntervalSince(self.lastMouseMoveTime)
            let avatarIdleSeconds = now.timeIntervalSince(self.lastAvatarActivityTime)
            let sinceLastReaction = now.timeIntervalSince(self.lastReactionTime)

            if avatarIdleSeconds >= 10.0 && !self.isSitting && !self.isWalking && !self.isListeningToMusic && !self.buddyWindow.isActivelyDragging {
                self.isSitting = true
                NotificationCenter.default.post(name: .buddyMoodChanged, object: BuddyMood.sit)
            }

            let interval = max(10.0, min(20.0, BuddySettings.shared.aiCheckInterval))
            if BuddySettings.shared.screenReactionsEnabled &&
                sinceLastReaction >= interval &&
                !self.isGeneratingReaction &&
                !self.isWalking {
                self.lastReactionTime = now
                self.runMicroModelReaction()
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
                return
            }

            if mouseIdleSeconds >= 0.75 {
                let winFrame = self.buddyWindow.frame
                let buddyCenterX = winFrame.midX
                let horizontalOffset: CGFloat = (buddyCenterX < mouse.x) ? -185 : -95
                let desiredTarget = NSPoint(x: mouse.x + horizontalOffset, y: mouse.y - 65)

                let distFromCurrent = hypot(desiredTarget.x - winFrame.origin.x, desiredTarget.y - winFrame.origin.y)
                if distFromCurrent > 40 && self.currentTarget == nil {
                    self.currentTarget = desiredTarget
                    self.walkTotalDistance = distFromCurrent
                }
            }

            guard let target = self.currentTarget else {
                self.setWalking(false)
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
            }
        }
    }

    private func setWalking(_ walking: Bool) {
        if walking != isWalking {
            isWalking = walking
            NotificationCenter.default.post(name: .buddyWalkingChanged, object: walking)
        }
    }

    func runMicroModelReaction() {
        guard !isGeneratingReaction, !isBuddyHidden else { return }
        isGeneratingReaction = true
        lastReactionTime = Date()

        let persona = BuddySettings.shared.persona
        let activeName = BuddySettings.shared.displayName
        let previousReply = self.lastReactionMessage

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

            do {
                let model = SystemLanguageModel.default
                guard model.isAvailable else {
                    await MainActor.run {
                        self.presentReaction("Enable Apple Intelligence in Mac Settings!", mood: .surprised)
                    }
                    return
                }

                let personaRole = (persona == .bf)
                    ? "You are \(activeName), a supportive, smart, chill boyfriend watching the user's Mac screen."
                    : "You are \(activeName), a warm, smart, observant girlfriend watching the user's Mac screen."

                let instructions = """
                \(personaRole)
                Your name is \(activeName).
                Respond in ONE short, natural sentence (max 12 words) based on what is on screen right now:
                - If you see MUSIC (Spotify, Apple Music, YouTube Music, playlists, songs playing): set expression to "music".
                - If you see CODE (Xcode, VS Code, Terminal, Swift, Python, JS) or MATHS (equations, calculus, formulas, problems): give a quick, sharp brainstorm spark, edge-case reminder, or logic hint about it.
                - For everything else (browsing, design, videos, chats, shopping): share a warm opinion or genuine compliment about what the user is looking at or working on.
                - Only refer to yourself as \(activeName) or "I".
                - Do NOT repeat your previous comment: "\(previousReply)"
                - No emojis, no hashtags, no quotation marks.
                """

                let session = LanguageModelSession(instructions: instructions)
                let prompt = """
                Active App: \(screenSummary.appName)
                Visible Text on Screen:
                \(screenSummary.ocrText)
                """

                let result = try await session.respond(to: prompt, generating: ScreenReactionOutput.self)
                let output = result.content

                let mappedMood: BuddyMood
                switch output.expression.lowercased() {
                case "kiss":
                    mappedMood = .kiss
                case "surprised":
                    mappedMood = .surprised
                case "music":
                    mappedMood = .music
                case "dance":
                    mappedMood = .dance
                default:
                    mappedMood = .blush
                }

                let cleanMsg = output.message
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "\"", with: "")

                await MainActor.run {
                    self.lastReactionMessage = cleanMsg
                    self.presentReaction(cleanMsg, mood: mappedMood)
                }
            } catch {
                await MainActor.run {
                    self.presentReaction("AI Error: \(error.localizedDescription)", mood: .surprised)
                }
            }
        }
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

        self.isListeningToMusic = false

        if mood == .dance {
            NotificationCenter.default.post(name: .hideBubble, object: nil)
            NotificationCenter.default.post(name: .triggerExpressionOnly, object: BuddyMood.dance)
            return
        }

        guard !text.isEmpty else { return }
        if BuddySettings.shared.activeAvatar {
            NotificationCenter.default.post(name: .buddyMoodChanged, object: mood)
            NotificationCenter.default.post(name: .triggerBubble, object: text)
        } else {
            NotificationCenter.default.post(name: .triggerExpressionOnly, object: mood)
        }
    }

    private func captureVisibleScreenContext() async -> (appName: String, ocrText: String)? {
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

    func openOnboardingWindow() {
        if let existing = onboardingWindow {
            existing.level = .floating
            existing.orderFrontRegardless()
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let view = OnboardingView { [weak self] in
            self?.onboardingWindow?.close()
            self?.onboardingWindow = nil
        }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 430),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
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
            existing.level = .floating
            existing.orderFrontRegardless()
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 680),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.level = .floating
        window.center()
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: settingsView)
        window.orderFrontRegardless()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.settingsWindow = window
    }
}
