import Foundation
import ServiceManagement

enum LoginItem {
    private static let disabledKey = "loginItemDisabledByUser"

    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Возвращает текст ошибки или nil при успехе.
    @discardableResult
    static func setEnabled(_ enabled: Bool) -> String? {
        let defaults = UserDefaults.standard
        if enabled {
            defaults.removeObject(forKey: disabledKey)
        } else {
            defaults.set(true, forKey: disabledKey)
        }
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    /// Автозапуск включается при первом запуске и восстанавливается после переезда приложения.
    static func registerOnFirstLaunch() {
        let defaults = UserDefaults.standard
        let path = Bundle.main.bundlePath
        let previousPath = defaults.string(forKey: "appBundlePath")
        let firstLaunch = !defaults.bool(forKey: "didSetupLoginItem")
        defaults.set(true, forKey: "didSetupLoginItem")
        defaults.set(path, forKey: "appBundlePath")
        guard !defaults.bool(forKey: disabledKey) else { return }
        if firstLaunch || previousPath != path {
            try? SMAppService.mainApp.unregister()
            _ = setEnabled(true)
        } else if SMAppService.mainApp.status == .notRegistered {
            _ = setEnabled(true)
        }
    }
}
