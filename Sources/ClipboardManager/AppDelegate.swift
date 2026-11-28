import AppKit
import Carbon
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store = ClipboardStore()
    private var picker: PickerController!
    private var hotKey: HotKey?
    private var statusItem: NSStatusItem!
    private var launchAtLoginItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        store.start()
        picker = PickerController(store: store)

        hotKey = HotKey(keyCode: kVK_ANSI_V, modifiers: cmdKey | shiftKey) { [weak self] in
            self?.picker.toggle()
        }
        if hotKey == nil {
            NSLog("ClipboardManager: ⇧⌘V is already registered by another app")
        }

        setUpStatusItem()

        // Ask once; after that the picker footer and menu link to the setting.
        let promptedKey = "didPromptForAccessibility"
        if !Paster.isTrusted && !UserDefaults.standard.bool(forKey: promptedKey) {
            UserDefaults.standard.set(true, forKey: promptedKey)
            Paster.requestAccessIfNeeded()
        }

        let args = CommandLine.arguments
        if args.contains("--show") { picker.show() }
        if let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count {
            let base = URL(fileURLWithPath: args[i + 1])
            picker.prepareForSnapshot()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.picker.snapshot(to: base.appendingPathExtension("1.png"))
                self.picker.debugMove(2)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.picker.snapshot(to: base.appendingPathExtension("2.png"))
                }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.save()
    }

    // MARK: - Menu bar

    private func setUpStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = MenuBarIcon.make()

        let menu = NSMenu()
        menu.delegate = self

        let open = NSMenuItem(title: "Open Clipboard History", action: #selector(openPicker), keyEquivalent: "v")
        open.keyEquivalentModifierMask = [.command, .shift]
        open.target = self
        menu.addItem(open)
        menu.addItem(.separator())

        launchAtLoginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchAtLoginItem.target = self
        menu.addItem(launchAtLoginItem)

        let accessibility = NSMenuItem(title: "Accessibility Settings…", action: #selector(openAccessibility), keyEquivalent: "")
        accessibility.target = self
        menu.addItem(accessibility)

        let clear = NSMenuItem(title: "Clear History…", action: #selector(clearHistory), keyEquivalent: "")
        clear.target = self
        menu.addItem(clear)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Clipboard Manager", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    func menuWillOpen(_ menu: NSMenu) {
        launchAtLoginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func openPicker() {
        // Let the menu finish closing before the panel takes key focus.
        DispatchQueue.main.async { self.picker.show() }
    }

    @objc private func openAccessibility() { Paster.openAccessibilitySettings() }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = "\(error.localizedDescription)\n\nMake sure you're running the bundled app (ClipboardManager.app), ideally from /Applications."
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }

    @objc private func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "Clear clipboard history?"
        alert.informativeText = "This permanently removes all \(store.items.count) items."
        alert.addButton(withTitle: "Clear")
        alert.addButton(withTitle: "Cancel")
        alert.buttons.first?.hasDestructiveAction = true
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { store.clear() }
    }
}
