import Cocoa
import Carbon
import SwiftUI
import UniformTypeIdentifiers

struct LayoutItem: Identifiable, Equatable {
    let id: String
    let code: String
    let name: String
}

@MainActor
final class SettingsModel: ObservableObject {
    @Published var showFlags: Bool
    @Published var launchAtLogin: Bool
    @Published var items: [LayoutItem] = []
    @Published var note: String?

    init() {
        showFlags = UserDefaults.standard.bool(forKey: "showFlags")
        launchAtLogin = LoginItem.isEnabled
        reloadItems()
    }

    func reload() {
        showFlags = UserDefaults.standard.bool(forKey: "showFlags")
        launchAtLogin = LoginItem.isEnabled
        note = nil
        reloadItems()
    }

    func reloadItems() {
        var seen = Set<String>()
        var out: [LayoutItem] = []
        for src in enabledSources() {
            let sid = stringProp(src, kTISPropertyInputSourceID) ?? UUID().uuidString
            if seen.contains(sid) { continue }
            seen.insert(sid)
            out.append(LayoutItem(
                id: sid,
                code: countryCode(for: src),
                name: stringProp(src, kTISPropertyLocalizedName) ?? "?"
            ))
        }
        items = out
    }

    func setShowFlags(_ value: Bool) {
        showFlags = value
        UserDefaults.standard.set(value, forKey: "showFlags")
        NotificationCenter.default.post(name: .prefsChanged, object: nil)
    }

    func setLaunchAtLogin(_ value: Bool) {
        if let error = LoginItem.setEnabled(value) {
            note = "Не удалось изменить автозапуск: \(error)"
        } else {
            note = value ? "Приложение будет запускаться при входе в систему." : nil
        }
        launchAtLogin = LoginItem.isEnabled
    }

    func chooseImage(for item: LayoutItem) {
        let panel = NSOpenPanel()
        panel.title = "Флаг для \(item.code)"
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .pdf]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try FlagStore.shared.setCustomFlag(from: url, for: item.code)
            note = nil
            reloadItems()
        } catch {
            note = "Не удалось загрузить картинку: \(error.localizedDescription)"
        }
    }

    func resetFlag(for item: LayoutItem) {
        FlagStore.shared.removeCustomFlagAndNotify(item.code)
        reloadItems()
    }

    func revealFlagsFolder() {
        FlagStore.shared.openFlagsFolder()
    }
}

struct FlagPreview: View {
    let code: String

    var body: some View {
        Group {
            if let img = FlagStore.shared.flagImage(code, height: 18) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 30, height: 18)
            } else {
                Text(emojiFlag(for: code))
                    .font(.system(size: 16))
                    .frame(width: 30, height: 18)
            }
        }
    }
}

struct SettingsView: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        Form {
            Section {
                Toggle("Показывать флаги", isOn: Binding(
                    get: { model.showFlags },
                    set: { model.setShowFlags($0) }
                ))
                Toggle("Запускать при входе", isOn: Binding(
                    get: { model.launchAtLogin },
                    set: { model.setLaunchAtLogin($0) }
                ))
                if let note = model.note {
                    Text(note)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section("Свои флаги") {
                if model.items.isEmpty {
                    Text("Нет включённых раскладок")
                        .foregroundColor(.secondary)
                }
                ForEach(model.items) { item in
                    HStack(spacing: 10) {
                        FlagPreview(code: item.code)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.code)
                                .font(.system(.body, design: .monospaced))
                                .bold()
                            Text(item.name)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button("Выбрать…") { model.chooseImage(for: item) }
                        Button("Сбросить") { model.resetFlag(for: item) }
                            .disabled(!FlagStore.shared.hasCustomFlag(item.code))
                    }
                }
                HStack {
                    Spacer()
                    Button("Открыть папку флагов") { model.revealFlagsFolder() }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 520)
    }
}

@MainActor
final class SettingsWindowController: NSWindowController {
    static let shared = SettingsWindowController()

    private let model = SettingsModel()

    private init() {
        let host = NSHostingView(rootView: SettingsView(model: model))
        host.frame = NSRect(x: 0, y: 0, width: 480, height: 520)
        let win = NSWindow(
            contentRect: host.frame,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = "Настройки Rasklad"
        win.contentView = host
        win.isReleasedWhenClosed = false
        win.center()
        super.init(window: win)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        model.reload()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
