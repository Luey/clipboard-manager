import AppKit
import SwiftUI

/// Borderless, non-activating panel: it takes keyboard focus without
/// activating our app, so the app you were in stays frontmost for pasting.
final class PickerPanel: NSPanel {
    init(size: NSSize) {
        super.init(contentRect: NSRect(origin: .zero, size: size),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        becomesKeyOnlyIfNeeded = false
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class PickerController: NSObject, NSWindowDelegate {
    private let store: ClipboardStore
    private let model: PickerModel
    private let panel: PickerPanel
    private let container: NSVisualEffectView
    private var keyMonitor: Any?
    private var previousApp: NSRunningApplication?
    private let size = NSSize(width: 780, height: 480)
    private let cornerRadius: CGFloat = 12

    init(store: ClipboardStore) {
        self.store = store
        self.model = PickerModel(store: store)
        self.panel = PickerPanel(size: size)

        container = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        container.material = .popover
        container.blendingMode = .behindWindow
        container.state = .active
        container.maskImage = Self.roundedMask(radius: cornerRadius)
        super.init()

        panel.contentView = container
        panel.delegate = self

        let host = NSHostingView(rootView: PickerView(
            model: model,
            onPaste: { [weak self] item in self?.choose(item, paste: true) },
            onCopy: { [weak self] item in self?.choose(item, paste: false) }
        ))
        host.sizingOptions = []
        host.frame = container.bounds
        host.autoresizingMask = [.width, .height]
        container.addSubview(host)
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() { isVisible ? hide() : show() }

    func show() {
        let front = NSWorkspace.shared.frontmostApplication
        if front?.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            previousApp = front
        }
        model.reset()
        positionOnActiveScreen()
        panel.makeKeyAndOrderFront(nil)
        panel.invalidateShadow()
        installKeyMonitor()
    }

    func hide() {
        removeKeyMonitor()
        if panel.isVisible { panel.orderOut(nil) }
    }

    func windowDidResignKey(_ notification: Notification) { hide() }

    /// Debug helper: renders the panel's contents to a PNG (used by `--snapshot <path>`).
    func snapshot(to url: URL) {
        let view = container
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    /// Debug helper for `--snapshot`: lay out the panel without showing it or taking focus.
    func prepareForSnapshot() {
        model.reset()
        panel.setFrame(NSRect(origin: NSPoint(x: -10_000, y: -10_000), size: size), display: true)
    }

    /// Debug helper for `--snapshot`: move the selection without a key press.
    func debugMove(_ delta: Int) { model.move(delta) }

    // MARK: - Choosing an item

    private func choose(_ item: ClipboardItem, paste: Bool, plainText: Bool = false) {
        store.copyToPasteboard(item, plainText: plainText)
        hide()
        guard paste else { return }
        guard Paster.isTrusted else {
            // Without Accessibility we can only put it on the clipboard.
            NSSound.beep()
            return
        }
        if let app = previousApp, !app.isActive {
            app.activate(options: [])
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            Paster.sendPasteKeystroke()
        }
    }

    // MARK: - Keyboard

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window === self.panel else { return event }
            return self.handle(event) ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// Returns true when the event was handled (and should be swallowed).
    private func handle(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let command = flags.contains(.command)
        let control = flags.contains(.control)
        let option = flags.contains(.option)

        switch event.keyCode {
        case 126: model.move(-1); return true // ↑
        case 125: model.move(1); return true  // ↓
        case 116: model.move(-8); return true // page up
        case 121: model.move(8); return true  // page down
        case 36, 76: // return / enter
            if let item = model.selected { choose(item, paste: !option, plainText: command) }
            return true
        case 53: hide(); return true // esc
        case 51 where command: model.deleteSelected(); return true // ⌘⌫
        default: break
        }

        let chars = event.charactersIgnoringModifiers ?? ""
        if control && chars == "n" { model.move(1); return true }
        if control && chars == "p" { model.move(-1); return true }
        if command, let digit = Int(chars), (1...9).contains(digit) {
            if let item = model.item(at: digit - 1) { choose(item, paste: true) }
            return true
        }
        if command && chars == "w" { hide(); return true }
        return false
    }

    // MARK: - Layout

    private func positionOnActiveScreen() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }
        let origin = NSPoint(x: visible.midX - size.width / 2,
                             y: visible.midY - size.height / 2 + visible.height * 0.08)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
    }

    private static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
