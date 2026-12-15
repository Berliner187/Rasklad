import Cocoa

extension Notification.Name {
    static let flagsChanged = Notification.Name("Rasklad.flagsChanged")
    static let prefsChanged = Notification.Name("Rasklad.prefsChanged")
}

/// Хранит флаги: пользовательские картинки из Application Support имеют приоритет
/// над встроенными Flags/ внутри бандла.
final class FlagStore {
    static let shared = FlagStore()

    private let fm = FileManager.default
    private let exts = ["pdf", "png", "jpg", "jpeg", "tiff"]

    let flagsDir: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Rasklad", isDirectory: true)
            .appendingPathComponent("Flags", isDirectory: true)
    }()

    struct FlagError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    private init() {}

    func customFlagURL(for code: String) -> URL? {
        for ext in exts {
            let url = flagsDir.appendingPathComponent("\(code).\(ext)")
            if fm.fileExists(atPath: url.path) { return url }
        }
        return nil
    }

    func bundleFlagURL(for code: String) -> URL? {
        for ext in ["pdf", "png", "jpg", "jpeg", "tiff"] {
            if let url = Bundle.main.url(forResource: code, withExtension: ext, subdirectory: "Flags") {
                return url
            }
        }
        return nil
    }

    func hasCustomFlag(_ code: String) -> Bool {
        customFlagURL(for: code) != nil
    }

    func flagImage(_ code: String, height: CGFloat) -> NSImage? {
        guard let url = customFlagURL(for: code) ?? bundleFlagURL(for: code),
              let img = NSImage(contentsOf: url), img.size.height > 0 else { return nil }
        let ratio = img.size.width / img.size.height
        img.size = NSSize(width: height * ratio, height: height)
        img.isTemplate = false
        return img
    }

    func setCustomFlag(from source: URL, for code: String) throws {
        guard let img = NSImage(contentsOf: source), img.size.width > 0, img.size.height > 0 else {
            throw FlagError(message: "Файл не является поддерживаемым изображением.")
        }
        let ext = source.pathExtension.lowercased()
        guard exts.contains(ext) else {
            throw FlagError(message: "Поддерживаются PNG, JPG, PDF и TIFF.")
        }
        try fm.createDirectory(at: flagsDir, withIntermediateDirectories: true)
        removeCustomFlag(code)
        let dest = flagsDir.appendingPathComponent("\(code).\(ext)")
        try fm.copyItem(at: source, to: dest)
        NotificationCenter.default.post(name: .flagsChanged, object: nil)
    }

    func removeCustomFlag(_ code: String) {
        for ext in exts {
            let url = flagsDir.appendingPathComponent("\(code).\(ext)")
            try? fm.removeItem(at: url)
        }
    }

    func removeCustomFlagAndNotify(_ code: String) {
        removeCustomFlag(code)
        NotificationCenter.default.post(name: .flagsChanged, object: nil)
    }

    func openFlagsFolder() {
        try? fm.createDirectory(at: flagsDir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(flagsDir)
    }
}
