import Cocoa
import Carbon
import CoreGraphics

struct KeySpec {
    let code: CGKeyCode?
    let specialLabel: String?
    let width: CGFloat

    init(_ code: CGKeyCode, width: CGFloat = 1) {
        self.code = code
        self.specialLabel = nil
        self.width = width
    }

    init(special code: CGKeyCode?, _ label: String, width: CGFloat) {
        self.code = code
        self.specialLabel = label
        self.width = width
    }
}

private let keyRows: [[KeySpec]] = [
    [
        KeySpec(50), KeySpec(18), KeySpec(19), KeySpec(20), KeySpec(21), KeySpec(23),
        KeySpec(22), KeySpec(26), KeySpec(28), KeySpec(25), KeySpec(29), KeySpec(27),
        KeySpec(24), KeySpec(special: 51, "⌫", width: 1.5),
    ],
    [
        KeySpec(special: 48, "⇥", width: 1.5),
        KeySpec(12), KeySpec(13), KeySpec(14), KeySpec(15), KeySpec(17), KeySpec(16),
        KeySpec(32), KeySpec(31), KeySpec(35), KeySpec(34), KeySpec(33), KeySpec(30),
        KeySpec(42),
    ],
    [
        KeySpec(special: 57, "⇪", width: 1.75),
        KeySpec(0), KeySpec(1), KeySpec(2), KeySpec(3), KeySpec(5), KeySpec(4),
        KeySpec(38), KeySpec(40), KeySpec(37), KeySpec(41), KeySpec(39),
        KeySpec(special: 36, "⏎", width: 1.75),
    ],
    [
        KeySpec(special: 56, "⇧", width: 2.25),
        KeySpec(6), KeySpec(7), KeySpec(8), KeySpec(9), KeySpec(11), KeySpec(45),
        KeySpec(46), KeySpec(43), KeySpec(47), KeySpec(44),
        KeySpec(special: 60, "⇧", width: 2.25),
    ],
    [
        KeySpec(special: 59, "⌃", width: 1.25),
        KeySpec(special: 58, "⌥", width: 1.25),
        KeySpec(special: 55, "⌘", width: 1.25),
        KeySpec(special: 49, "␣", width: 7),
        KeySpec(special: 54, "⌘", width: 1.25),
        KeySpec(special: 61, "⌥", width: 1.25),
        KeySpec(special: 62, "⌃", width: 1.25),
    ],
]

enum KeyboardLayoutData {
    static var allCodes: [CGKeyCode] {
        keyRows.flatMap { $0 }.compactMap { $0.code }
    }

    /// Подписи клавиш текущей раскладки через UCKeyTranslate.
    static func labels() -> [CGKeyCode: String] {
        guard let src = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let prop = TISGetInputSourceProperty(src, kTISPropertyUnicodeKeyLayoutData)
        else { return [:] }
        let cfData = Unmanaged<CFData>.fromOpaque(prop).takeUnretainedValue()
        let data = cfData as Data
        var result: [CGKeyCode: String] = [:]
        let kbdType = UInt32(LMGetKbdType())
        data.withUnsafeBytes { raw in
            guard let base = raw.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return }
            for spec in keyRows.flatMap({ $0 }) where spec.specialLabel == nil {
                guard let code = spec.code else { continue }
                var deadKeyState: UInt32 = 0
                var chars = [UniChar](repeating: 0, count: 4)
                var length = 0
                let status = UCKeyTranslate(
                    base, UInt16(code), UInt16(kUCKeyActionDisplay), 0, kbdType, 0,
                    &deadKeyState, chars.count, &length, &chars
                )
                if status == noErr, length > 0 {
                    result[code] = String(utf16CodeUnits: chars, count: length)
                }
            }
        }
        return result
    }
}

final class KeyboardView: NSView {
    private let unit: CGFloat = 30
    private let gap: CGFloat = 4
    private let pad: CGFloat = 12

    private var labels: [CGKeyCode: String] = [:]
    private var pressed: Set<CGKeyCode> = []

    override var isFlipped: Bool { true }

    static func preferredSize() -> NSSize {
        let unit: CGFloat = 30
        let gap: CGFloat = 4
        let pad: CGFloat = 12
        let maxUnits = keyRows.map { $0.reduce(0) { $0 + $1.width } }.max() ?? 14.5
        let width = maxUnits * (unit + gap) - gap + pad * 2
        let height = CGFloat(keyRows.count) * (unit + gap) - gap + pad * 2
        return NSSize(width: ceil(width), height: ceil(height))
    }

    func reloadLayout() {
        labels = KeyboardLayoutData.labels()
        needsDisplay = true
    }

    func setPressed(_ new: Set<CGKeyCode>) {
        guard new != pressed else { return }
        pressed = new
        needsDisplay = true
    }

    private func label(for spec: KeySpec) -> String {
        if let s = spec.specialLabel { return s }
        guard let code = spec.code, var s = labels[code] else { return "?" }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return "?" }
        if s.count == 1, let ch = s.first, ch.isLetter { s = s.uppercased() }
        return s
    }

    override func draw(_ dirtyRect: NSRect) {
        let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let bg = NSColor.windowBackgroundColor.withAlphaComponent(0.96)
        bg.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 12, yRadius: 12).fill()

        var y = pad
        for row in keyRows {
            var x = pad
            for spec in row {
                let width = spec.width * unit + (spec.width - 1) * gap
                let rect = NSRect(x: x, y: y, width: width, height: unit)
                let isPressed = spec.code.map { pressed.contains($0) } ?? false

                if isPressed {
                    NSColor.controlAccentColor.setFill()
                } else {
                    (isDark ? NSColor(white: 1, alpha: 0.12) : NSColor(white: 0, alpha: 0.07)).setFill()
                }
                NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).fill()

                let text = label(for: spec)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.systemFont(ofSize: 13, weight: .regular),
                    .foregroundColor: isPressed ? NSColor.white : NSColor.labelColor,
                ]
                let str = NSAttributedString(string: text, attributes: attrs)
                let size = str.size()
                str.draw(at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2))

                x += width + gap
            }
            y += unit + gap
        }
    }
}

final class KeyViewerPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class KeyboardViewerController {
    static let shared = KeyboardViewerController()

    private var panel: KeyViewerPanel?
    private var view: KeyboardView?
    private var timer: Timer?

    var isVisible: Bool { panel?.isVisible ?? false }

    private init() {}

    func toggle() {
        if isVisible { hide() } else { show() }
    }

    func show() {
        ensurePanel()
        view?.reloadLayout()
        view?.setPressed(currentPressed())
        panel?.orderFrontRegardless()
        startTimer()
    }

    func hide() {
        timer?.invalidate()
        timer = nil
        panel?.orderOut(nil)
    }

    private func ensurePanel() {
        guard panel == nil else { return }
        let size = KeyboardView.preferredSize()
        let p = KeyViewerPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        p.hidesOnDeactivate = false
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.isMovableByWindowBackground = true
        p.isFloatingPanel = true
        p.becomesKeyOnlyIfNeeded = true
        p.worksWhenModal = true

        let v = KeyboardView(frame: NSRect(origin: .zero, size: size))
        v.autoresizingMask = [.width, .height]
        p.contentView = v

        p.setFrameAutosaveName("RaskladKeyboardViewer")
        if p.frame.origin == .zero, let screen = NSScreen.main {
            let vf = screen.visibleFrame
            p.setFrameOrigin(NSPoint(x: vf.midX - size.width / 2, y: vf.maxY - size.height - 120))
        }

        view = v
        panel = p

        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(layoutChanged),
            name: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil, suspensionBehavior: .deliverImmediately
        )
    }

    @objc private func layoutChanged() {
        DispatchQueue.main.async { [weak self] in
            self?.view?.reloadLayout()
        }
    }

    private func startTimer() {
        timer?.invalidate()
        let t = Timer(timeInterval: 0.05, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    @objc private func tick() {
        view?.setPressed(currentPressed())
    }

    private func currentPressed() -> Set<CGKeyCode> {
        var result = Set<CGKeyCode>()
        for code in KeyboardLayoutData.allCodes {
            if CGEventSource.keyState(.combinedSessionState, key: code) {
                result.insert(code)
            }
        }
        return result
    }
}
