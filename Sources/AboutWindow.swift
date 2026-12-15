import Cocoa
import SwiftUI

private let repoURL = URL(string: "https://github.com/Berliner187/Rasklad")!
private let siteURL = URL(string: "https://berliner187.github.io")!
private let releasesURL = URL(string: "https://github.com/Berliner187/Rasklad/releases")!
private let licenseURL = URL(string: "https://github.com/Berliner187/Rasklad/blob/main/LICENSE")!

private let panelBackground = Color(red: 0.055, green: 0.055, blue: 0.065)

struct AboutView: View {
    let onClose: () -> Void

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var iconImage: NSImage? {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        return NSApp.applicationIconImage
    }

    var body: some View {
        VStack(spacing: 0) {
            if let icon = iconImage {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 104, height: 104)
                    .padding(.top, 26)
            }
            Text("Rasklad")
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(.white)
                .padding(.top, 12)
            Text("Версия \(version)")
                .font(.system(size: 13, weight: .medium, design: .monospaced))
                .foregroundColor(Color(white: 0.65))
                .padding(.top, 4)
            Text("Индикатор раскладки клавиатуры в строке меню macOS.\nФлаги, свои иконки, экранная клавиатура и автозапуск при входе.")
                .font(.system(size: 13))
                .foregroundColor(Color(white: 0.72))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 16)
                .padding(.horizontal, 30)

            HStack(spacing: 8) {
                badge("macOS 13+")
                badge("Swift")
                badge("MIT")
            }
            .padding(.top, 16)

            Divider()
                .background(Color.white.opacity(0.14))
                .padding(.vertical, 18)
                .padding(.horizontal, 26)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                linkButton("GitHub", "chevron.left.forwardslash.chevron.right", repoURL)
                linkButton("Website", "globe", siteURL)
                linkButton("MIT License", "doc.text", licenseURL)
                linkButton("Releases", "tag", releasesURL)
            }
            .padding(.horizontal, 26)

            Divider()
                .background(Color.white.opacity(0.14))
                .padding(.vertical, 18)
                .padding(.horizontal, 26)

            HStack {
                HStack(spacing: 0) {
                    Text("Design & Dev by ").foregroundColor(Color(white: 0.55))
                    Button("Kozak") { NSWorkspace.shared.open(siteURL) }
                        .buttonStyle(.plain)
                        .foregroundColor(.white)
                    Text(" • 2026").foregroundColor(Color(white: 0.55))
                }
                .font(.system(size: 12, weight: .medium))

                Spacer()

                Button("Закрыть") { onClose() }
                    .buttonStyle(AboutCloseButton())
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 22)
        }
        .frame(width: 460, height: 600)
        .background(panelBackground)
        .preferredColorScheme(.dark)
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(Color(white: 0.85))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    private func linkButton(_ title: String, _ symbol: String, _ url: URL) -> some View {
        Button(action: { NSWorkspace.shared.open(url) }) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                Text(title)
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.04)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.14), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

private struct AboutCloseButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 9).fill(Color.white.opacity(configuration.isPressed ? 0.14 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.white.opacity(0.16), lineWidth: 1))
    }
}

@MainActor
final class AboutWindowController: NSWindowController {
    static let shared = AboutWindowController()

    private init() {
        var closeHandler: (() -> Void)?
        let host = NSHostingView(rootView: AboutView(onClose: { closeHandler?() }))
        host.frame = NSRect(x: 0, y: 0, width: 460, height: 600)
        let win = NSWindow(
            contentRect: host.frame,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.title = "О программе Rasklad"
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.isMovableByWindowBackground = true
        win.appearance = NSAppearance(named: .darkAqua)
        win.backgroundColor = NSColor(red: 0.055, green: 0.055, blue: 0.065, alpha: 1)
        win.contentView = host
        win.isReleasedWhenClosed = false
        win.center()
        super.init(window: win)
        closeHandler = { [weak win] in win?.performClose(nil) }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
