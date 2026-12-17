import SwiftUI
import AppKit
import Combine

struct SpritePadding {
    let top: CGFloat
    let bottom: CGFloat
    let aspectRatio: CGFloat

    var contentHeight: CGFloat {
        max(0.1, 1.0 - top - bottom)
    }
}

enum SpriteMetrics {
    private static var cache: [String: SpritePadding] = [:]

    static func measure(_ imageName: String) -> SpritePadding {
        if let cached = cache[imageName] {
            return cached
        }

        let fallback = SpritePadding(top: 0.15, bottom: 0.15, aspectRatio: 1.0)
        guard let nsImage = NSImage(named: imageName),
              let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return fallback
        }

        let width = cgImage.width
        let height = cgImage.height
        guard width > 0, height > 0 else { return fallback }

        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        var pixelData = [UInt8](repeating: 0, count: height * bytesPerRow)

        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return fallback
        }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var highestOpaqueRow: Int? = nil
        var lowestOpaqueRow = 0

        for y in 0..<height {
            for x in 0..<width {
                let alpha = pixelData[y * bytesPerRow + x * bytesPerPixel + 3]
                if alpha > 80 {
                    if highestOpaqueRow == nil { highestOpaqueRow = y }
                    lowestOpaqueRow = y
                    break
                }
            }
        }

        let topEmpty = CGFloat(highestOpaqueRow ?? 0)
        let bottomEmpty = CGFloat(max(0, (height - 1) - lowestOpaqueRow))
        let result = SpritePadding(
            top: topEmpty / CGFloat(height),
            bottom: bottomEmpty / CGFloat(height),
            aspectRatio: CGFloat(width) / CGFloat(height)
        )
        cache[imageName] = result
        return result
    }

    static func metrics(for persona: BuddyPersona) -> SpritePadding {
        if persona == .bf, NSImage(named: "bf_idle") != nil {
            return measure("bf_idle")
        }
        return measure("buddy_idle")
    }

    static func scaleFactor(for persona: BuddyPersona) -> CGFloat {
        guard persona == .bf, NSImage(named: "bf_idle") != nil else { return 1.0 }
        let gfHeight = measure("buddy_idle").contentHeight
        let bfHeight = measure("bf_idle").contentHeight
        return min(1.25, max(0.60, gfHeight / bfHeight))
    }

    static var topPaddingRatio: CGFloat {
        metrics(for: BuddySettings.shared.persona).top
    }

    static var bottomPaddingRatio: CGFloat {
        metrics(for: BuddySettings.shared.persona).bottom
    }
}

struct AnimatedBuddySprite: View {
    let persona: BuddyPersona
    let spriteSize: Double
    let theme: BubbleTheme
    let followCursor: Bool
    let isDragging: Bool
    let isWalking: Bool
    let mood: BuddyMood
    let showBubble: Bool
    @Binding var facingLeft: Bool

    @State private var walkFrame: Int = 0
    @State private var danceFrame: Int = 0
    @State private var idleFrame: Int = 0
    @State private var tickCount: Int = 0

    private let pixelFontName = "PressStart2P-Regular"
    private let animTimer = Timer.publish(every: 0.14, on: .main, in: .common).autoconnect()

    private func safeSprite(_ names: String...) -> String {
        for name in names {
            if NSImage(named: name) != nil {
                return name
            }
        }
        return "buddy_idle"
    }

    private var currentSpriteName: String {
        let isBF = (persona == .bf)
        if isDragging {
            return isBF ? safeSprite("bf_surprised", "buddy_surprised") : safeSprite("buddy_surprised")
        }
        if isWalking {
            if walkFrame == 0 {
                return isBF ? safeSprite("bf_walk1", "buddy_walk1") : safeSprite("buddy_walk1")
            } else {
                return isBF ? safeSprite("bf_walk2", "buddy_walk2") : safeSprite("buddy_walk2")
            }
        }
        switch mood {
        case .blush:
            return isBF ? safeSprite("bf_blush", "Blush", "buddy_blush") : safeSprite("Blush", "buddy_blush")
        case .kiss:
            return isBF ? safeSprite("bf_kiss", "buddy_kiss") : safeSprite("buddy_kiss", "Blush")
        case .sit:
            return isBF ? safeSprite("bf_sit", "buddy_sit") : safeSprite("buddy_sit")
        case .surprised:
            return isBF ? safeSprite("bf_surprised", "buddy_surprised") : safeSprite("buddy_surprised")
        case .music:
            return isBF ? safeSprite("bf_music", "bf_idle", "buddy_idle") : safeSprite("buddy_music", "buddy_idle")
        case .dance:
            if danceFrame == 0 {
                return isBF ? safeSprite("bf_dance1", "bf_walk1", "bf_idle") : safeSprite("buddy_dance1", "buddy_walk1", "buddy_idle")
            } else {
                return isBF ? safeSprite("bf_dance2", "bf_walk2", "bf_idle") : safeSprite("buddy_dance2", "buddy_walk2", "buddy_idle")
            }
        case .normal:
            return isBF ? safeSprite("bf_idle", "buddy_idle") : "buddy_idle"
        }
    }

    private var activeMetrics: SpritePadding {
        SpriteMetrics.metrics(for: persona)
    }

    private var effectiveSpriteSize: CGFloat {
        CGFloat(spriteSize) * SpriteMetrics.scaleFactor(for: persona)
    }

    private var pixelStepY: CGFloat {
        if isDragging { return -6 }
        if isWalking {
            return (walkFrame == 0) ? -5 : 0
        }
        if mood == .dance {
            return (danceFrame == 0) ? -4 : 0
        }
        if mood == .music {
            return (idleFrame == 1) ? -3 : 0
        }
        if mood == .sit {
            return 2
        }
        return (idleFrame == 1) ? -2 : 0
    }

    private var strideLean: Double {
        if isWalking {
            let direction: Double = facingLeft ? -1.0 : 1.0
            return (walkFrame == 0) ? (3.5 * direction) : (1.0 * direction)
        }
        if mood == .dance {
            return (danceFrame == 0) ? -4.0 : 4.0
        }
        if mood == .music {
            return (idleFrame == 0) ? -2.0 : 2.0
        }
        return 0
    }

    private var moodBadgeText: String? {
        if isDragging { return "!" }
        if mood == .sit { return "Zzz" }
        switch mood {
        case .blush, .kiss: return "♥"
        case .surprised:    return "!"
        case .sit:          return "Zzz"
        case .music:        return "♪"
        case .dance:        return "♫"
        case .normal:       return nil
        }
    }

    private var shoeBottomOffsetY: CGFloat {
        let renderedHeight: CGFloat = (activeMetrics.aspectRatio > 1.0)
            ? (effectiveSpriteSize / activeMetrics.aspectRatio)
            : effectiveSpriteSize
        let halfHeight = renderedHeight * 0.5
        let paddingPixels = renderedHeight * activeMetrics.bottom
        let personaTweak: CGFloat = (persona == .bf) ? -4.0 : 1.0
        return (halfHeight - paddingPixels) + personaTweak
    }

    var body: some View {
        ZStack {
            PixelGroundShadow(
                width: effectiveSpriteSize * ((isWalking && walkFrame == 0) || (mood == .dance && danceFrame == 0) ? 0.34 : 0.42),
                opacity: isDragging ? 0.15 : (isWalking && walkFrame == 0 ? 0.24 : 0.36)
            )
            .offset(y: shoeBottomOffsetY)

            Image(currentSpriteName)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(width: effectiveSpriteSize, height: effectiveSpriteSize)
                .rotationEffect(.degrees(strideLean))
                .scaleEffect(x: facingLeft ? -1 : 1, y: 1)
                .offset(y: pixelStepY)

            if let badge = moodBadgeText {
                Text(badge)
                    .font(.custom(pixelFontName, size: 8))
                    .foregroundColor(theme.textColor)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(theme.bgColor)
                    .overlay(Rectangle().stroke(theme.borderColor, lineWidth: 1.5))
                    .offset(
                        x: effectiveSpriteSize * 0.24,
                        y: -effectiveSpriteSize * (0.45 - activeMetrics.top)
                    )
            }
        }
        .onReceive(animTimer) { _ in
            tickCount += 1

            if isWalking {
                walkFrame = (walkFrame == 0) ? 1 : 0
            } else {
                walkFrame = 0
                if mood == .dance && tickCount % 2 == 0 {
                    danceFrame = (danceFrame == 0) ? 1 : 0
                }
                if tickCount % 4 == 0 {
                    idleFrame = (idleFrame == 0) ? 1 : 0
                }
                if !followCursor && !isDragging && mood == .normal && tickCount % 22 == 0 {
                    facingLeft.toggle()
                }
            }
        }
    }
}

struct BuddyView: View {
    @ObservedObject private var settings = BuddySettings.shared
    @State private var message: String = ""
    @State private var showBubble: Bool = false
    @State private var facingLeft: Bool = false
    @State private var isWalking: Bool = false
    @State private var mood: BuddyMood = .normal
    @State private var isDragging: Bool = false
    @State private var resetTask: DispatchWorkItem?

    @State private var clickCount: Int = 0
    @State private var clickDebounceTask: DispatchWorkItem?
    @State private var nextClickIsKiss: Bool = false

    private func triggerTemporaryPose(_ newMood: BuddyMood, text: String?, duration: Double = 5.0) {
        resetTask?.cancel()
        mood = newMood
        if newMood == .music || newMood == .dance {
            showBubble = false
        } else if let text = text, !text.isEmpty {
            message = text
            showBubble = true
        } else {
            showBubble = false
        }

        let task = DispatchWorkItem {
            mood = .normal
            showBubble = false
        }
        resetTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: task)
    }

    private func handleAvatarClick() {
        NotificationCenter.default.post(name: .avatarInteracted, object: nil)
        clickCount += 1
        clickDebounceTask?.cancel()

        if clickCount >= 3 {
            clickCount = 0
            settings.activeAvatar.toggle()
            let statusText = settings.activeAvatar
                ? "Active Avatar ON! I can talk now!"
                : "Active Avatar OFF! Expressions only."
            triggerTemporaryPose(settings.activeAvatar ? .kiss : .blush, text: statusText, duration: 3.0)
            return
        }

        let task = DispatchWorkItem {
            clickCount = 0
            if nextClickIsKiss {
                triggerTemporaryPose(.kiss, text: "Mwah! You're my favorite human!", duration: 4.0)
            } else {
                triggerTemporaryPose(.blush, text: "Hehe, why are you clicking me?", duration: 4.0)
            }
            nextClickIsKiss.toggle()
        }
        clickDebounceTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30, execute: task)
    }

    private var thoughtBubblePullDown: CGFloat {
        let effectiveSize = CGFloat(settings.spriteSize) * SpriteMetrics.scaleFactor(for: settings.persona)
        let topPad = SpriteMetrics.metrics(for: settings.persona).top
        return (effectiveSize * topPad) - 4
    }

    var body: some View {
        VStack(spacing: 0) {
            if showBubble && !message.isEmpty && !isDragging {
                ThoughtCloudView(
                    text: message,
                    theme: settings.bubbleTheme
                )
                .allowsHitTesting(false)
                .offset(x: 0, y: thoughtBubblePullDown)
                .transition(.scale(scale: 0.88, anchor: .bottom).combined(with: .opacity))
                .zIndex(2)
            }

            AnimatedBuddySprite(
                persona: settings.persona,
                spriteSize: settings.spriteSize,
                theme: settings.bubbleTheme,
                followCursor: settings.followCursor,
                isDragging: isDragging,
                isWalking: isWalking,
                mood: mood,
                showBubble: showBubble,
                facingLeft: $facingLeft
            )
            .frame(width: settings.spriteSize * 0.60, height: settings.spriteSize)
            .contentShape(Rectangle())
            .onTapGesture {
                handleAvatarClick()
            }
            .contextMenu {
                Toggle("Active Avatar (Text Replies)", isOn: $settings.activeAvatar)
                Toggle("Follow Cursor", isOn: $settings.followCursor)
                Button("Hide / Summon (⌘⇧D)") {
                    NotificationCenter.default.post(name: .toggleBuddyVisibility, object: nil)
                }
                Divider()
                Menu("Preview Pose") {
                    Button("Blush") {
                        triggerTemporaryPose(.blush, text: "Hehe, why are you clicking me?", duration: 4.0)
                    }
                    Button("Blow Kiss") {
                        triggerTemporaryPose(.kiss, text: "Mwah! You're my favorite human!", duration: 4.0)
                    }
                    Button("Listen to Music") {
                        resetTask?.cancel()
                        mood = .music
                        showBubble = false
                    }
                    Button("Dance") {
                        triggerTemporaryPose(.dance, text: nil, duration: 6.0)
                    }
                    Button("Sit") {
                        triggerTemporaryPose(.sit, text: "Taking a quick rest.", duration: 4.0)
                    }
                    Button("Idle") {
                        resetTask?.cancel()
                        mood = .normal
                        showBubble = false
                    }
                }
                Button("Trigger AI Reaction Now") {
                    NotificationCenter.default.post(name: .triggerAIReaction, object: nil)
                }
                Button("Open \(settings.studioTitle)...") {
                    NotificationCenter.default.post(name: .openBuddySettings, object: nil)
                }
                Divider()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
            }
        }
        .animation(.spring(response: 0.30, dampingFraction: 0.80), value: showBubble)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, 10)
        .onReceive(NotificationCenter.default.publisher(for: .buddyDraggingChanged)) { notification in
            if let dragging = notification.object as? Bool {
                isDragging = dragging
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .buddyWalkingChanged)) { notification in
            if let walking = notification.object as? Bool {
                isWalking = walking
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .buddyMoodChanged)) { notification in
            if let newMood = notification.object as? BuddyMood {
                if newMood == .music || newMood == .dance {
                    resetTask?.cancel()
                    showBubble = false
                }
                mood = newMood
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .triggerBubble)) { notification in
            if let newText = notification.object as? String {
                triggerTemporaryPose(mood == .normal ? .blush : mood, text: newText, duration: 6.5)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .triggerAmbientBubble)) { notification in
            if let newText = notification.object as? String {
                triggerTemporaryPose(.blush, text: newText, duration: 3.0)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .triggerExpressionOnly)) { notification in
            if let exprMood = notification.object as? BuddyMood {
                triggerTemporaryPose(exprMood, text: nil, duration: 5.0)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .hideBubble)) { _ in
            showBubble = false
        }
        .onReceive(NotificationCenter.default.publisher(for: .buddyDirectionChanged)) { notification in
            if let isLeft = notification.object as? Bool {
                facingLeft = isLeft
            }
        }
    }
}

struct ThoughtCloudView: View {
    let text: String
    let theme: BubbleTheme

    private var surfaceFill: Color {
        switch theme {
        case .classicCream:
            return Color(red: 0.99, green: 0.98, blue: 0.96).opacity(0.95)
        case .darkTerminal:
            return Color(red: 0.11, green: 0.11, blue: 0.13).opacity(0.94)
        case .sakuraPink:
            return Color(red: 1.0, green: 0.96, blue: 0.98).opacity(0.95)
        }
    }

    private var hairlineStroke: Color {
        switch theme {
        case .classicCream:
            return Color.black.opacity(0.10)
        case .darkTerminal:
            return Color.white.opacity(0.16)
        case .sakuraPink:
            return Color(red: 0.88, green: 0.35, blue: 0.55).opacity(0.24)
        }
    }

    private var labelColor: Color {
        switch theme {
        case .classicCream:
            return Color(red: 0.13, green: 0.13, blue: 0.15)
        case .darkTerminal:
            return Color(red: 0.95, green: 0.96, blue: 0.98)
        case .sakuraPink:
            return Color(red: 0.34, green: 0.10, blue: 0.20)
        }
    }

    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            Text(text)
                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                .foregroundColor(labelColor)
                .multilineTextAlignment(.center)
                .lineSpacing(2.5)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .frame(maxWidth: 205)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(.ultraThinMaterial)
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(surfaceFill)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(hairlineStroke, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)
                .shadow(color: Color.black.opacity(0.04), radius: 2, x: 0, y: 1)

            // Centered directly above the avatar's head, tapering inward toward the crown
            Circle()
                .fill(surfaceFill)
                .overlay(Circle().stroke(hairlineStroke, lineWidth: 1))
                .frame(width: 8, height: 8)
                .shadow(color: Color.black.opacity(0.10), radius: 3, x: 0, y: 2)
                .offset(x: -4)

            Circle()
                .fill(surfaceFill)
                .overlay(Circle().stroke(hairlineStroke, lineWidth: 1))
                .frame(width: 5, height: 5)
                .shadow(color: Color.black.opacity(0.10), radius: 2, x: 0, y: 1)
                .offset(x: 0)
        }
    }
}

struct PixelGroundShadow: View {
    let width: CGFloat
    let opacity: Double

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.black.opacity(opacity * 0.65))
                .frame(width: width * 0.72, height: 2)
            Rectangle()
                .fill(Color.black.opacity(opacity))
                .frame(width: width, height: 3)
            Rectangle()
                .fill(Color.black.opacity(opacity * 0.65))
                .frame(width: width * 0.72, height: 2)
        }
    }
}
