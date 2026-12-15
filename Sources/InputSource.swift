import Carbon
import Foundation

// Код языка (ISO 639) -> отображаемый код страны
let codeOverrides: [String: String] = [
    "uk": "UA", "ja": "JP", "zh": "CN", "ko": "KR", "sv": "SE",
    "cs": "CZ", "el": "GR", "da": "DK", "he": "IL", "hi": "IN",
]

func stringProp(_ src: TISInputSource, _ key: CFString) -> String? {
    guard let p = TISGetInputSourceProperty(src, key) else { return nil }
    return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
}

func countryCode(for src: TISInputSource) -> String {
    let id = stringProp(src, kTISPropertyInputSourceID) ?? ""
    var lang = "??"
    if let p = TISGetInputSourceProperty(src, kTISPropertyInputSourceLanguages) {
        let arr = Unmanaged<CFArray>.fromOpaque(p).takeUnretainedValue() as NSArray
        lang = String((arr.firstObject as? String ?? "??").prefix(2)).lowercased()
    }
    if lang == "en" {
        if id.contains("British") { return "GB" }
        if id.contains("Australian") { return "AU" }
        if id.contains("Canadian") { return "CA" }
        if id.contains("Irish") { return "IE" }
        return "US"
    }
    return codeOverrides[lang] ?? lang.uppercased()
}

func enabledSources() -> [TISInputSource] {
    let filter = [
        kTISPropertyInputSourceIsSelectCapable as String: true,
        kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
    ] as CFDictionary
    guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource]
    else { return [] }
    return list
}

/// Флаг-эмодзи по двухбуквенному коду страны (US -> 🇺🇸), если нет своей картинки.
func emojiFlag(for code: String) -> String {
    let scalars = Array(code.uppercased().unicodeScalars)
    guard scalars.count == 2,
          scalars.allSatisfy({ $0.value >= 65 && $0.value <= 90 }) else { return code }
    var result = ""
    for s in scalars {
        if let indicator = UnicodeScalar(0x1F1E6 + s.value - 65) {
            result.unicodeScalars.append(indicator)
        }
    }
    return result
}
