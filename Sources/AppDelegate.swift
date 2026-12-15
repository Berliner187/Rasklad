import Cocoa
import Carbon

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var showFlags: Bool { UserDefaults.standard.bool(forKey: "showFlags") }

    func applicationDidFinishLaunching(_ n: Notification) {
        UserDefaults.standard.register(defaults: ["showFlags": true])

        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        update()

        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(update),
            name: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil, suspensionBehavior: .deliverImmediately)

        NotificationCenter.default.addObserver(
            self, selector: #selector(update), name: .flagsChanged, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(update), name: .prefsChanged, object: nil)

        LoginItem.registerOnFirstLaunch()
    }

    // Меню собирается заново при каждом открытии — список раскладок всегда актуален
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let currentID: String? = {
            guard let cur = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
            return stringProp(cur, kTISPropertyInputSourceID)
        }()

        for src in enabledSources() {
            let mi = NSMenuItem(
                title: stringProp(src, kTISPropertyLocalizedName) ?? "?",
                action: #selector(pickSource(_:)), keyEquivalent: "")
            mi.target = self
            mi.representedObject = src
            if stringProp(src, kTISPropertyInputSourceID) == currentID { mi.state = .on }
            mi.image = FlagStore.shared.flagImage(countryCode(for: src), height: 12)
            menu.addItem(mi)
        }

        menu.addItem(.separator())
        menu.addItem(action("Эмодзи и символы", #selector(showEmoji)))
        let keyboardTitle = KeyboardViewerController.shared.isVisible
            ? "Скрыть клавиатуру" : "Показать клавиатуру"
        menu.addItem(action(keyboardTitle, #selector(toggleKeyboardViewer)))
        menu.addItem(.separator())
        let settingsItem = action("Настройки…", #selector(openSettings))
        settingsItem.keyEquivalent = ","
        menu.addItem(settingsItem)
        menu.addItem(action("Настройки клавиатуры…", #selector(openKeyboardSettings)))
        menu.addItem(.separator())
        let flagsItem = action("Показывать флаги", #selector(toggleFlags))
        flagsItem.state = showFlags ? .on : .off
        menu.addItem(flagsItem)
        menu.addItem(.separator())
        menu.addItem(action("О программе Rasklad", #selector(openAbout)))
        menu.addItem(NSMenuItem(title: "Выход", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    func action(_ title: String, _ sel: Selector) -> NSMenuItem {
        let mi = NSMenuItem(title: title, action: sel, keyEquivalent: "")
        mi.target = self
        return mi
    }

    @objc func pickSource(_ sender: NSMenuItem) {
        guard let src = sender.representedObject else { return }
        TISSelectInputSource((src as! TISInputSource))
    }

    @objc func showEmoji() { NSApp.orderFrontCharacterPalette(nil) }

    @objc func toggleKeyboardViewer() {
        KeyboardViewerController.shared.toggle()
    }

    @objc func openSettings() { SettingsWindowController.shared.show() }

    @objc func openAbout() { AboutWindowController.shared.show() }

    @objc func openKeyboardSettings() {
        let urls = ["x-apple.systempreferences:com.apple.Keyboard-Settings.extension",
                    "x-apple.systempreferences:com.apple.preference.keyboard"]
        for s in urls {
            if let u = URL(string: s), NSWorkspace.shared.open(u) { return }
        }
    }

    @objc func toggleFlags() {
        let value = !showFlags
        UserDefaults.standard.set(value, forKey: "showFlags")
        NotificationCenter.default.post(name: .prefsChanged, object: nil)
        update()
    }

    @objc func update() {
        DispatchQueue.main.async { self.refreshStatusItem() }
    }

    private func refreshStatusItem() {
        guard let src = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return }
        let code = countryCode(for: src)
        guard let button = item.button else { return }
        if showFlags, let img = FlagStore.shared.flagImage(code, height: 14) {
            button.image = img
            button.title = ""
        } else {
            button.image = nil
            button.title = showFlags ? emojiFlag(for: code) : code
        }
    }
}
