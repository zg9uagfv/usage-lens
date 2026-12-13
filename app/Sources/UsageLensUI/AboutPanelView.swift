import AppKit
import SwiftUI
import UsageLensKit

/// 「关于 usage-lens」：图标 + 名称 + 版本/构建号。
public struct AboutPanelView: View {
    @Environment(\.displayScaleMetrics) private var metrics
    @AppStorage("usageLens.theme") private var themeRawValue = UsageLensTheme.system.rawValue
    @AppStorage(AppLanguage.userDefaultsKey) private var languageRawValue = AppLanguage.system.rawValue
    @ObservedObject private var languageSignal = LanguageChangeSignal.shared

    private var selectedTheme: UsageLensTheme {
        UsageLensTheme(rawValue: themeRawValue) ?? .system
    }

    internal static var productSummary: String {
        L10n.aboutProductSummary()
    }

    public init() {}

    public var body: some View {
        let _ = languageRawValue
        let _ = languageSignal.revision
        VStack(spacing: metrics.scaledSpacing(14)) {
            Text(L10n.aboutTitle())
                .font(metrics.font(17, weight: .semibold))

            // 菜单栏同款「眼睛」图标，放大展示。
            MenuBarIconImage()
                .frame(width: metrics.scaledDimension(64), height: metrics.scaledDimension(54))

            VStack(spacing: metrics.scaledSpacing(3)) {
                Text("usage-lens")
                    .font(metrics.font(15, weight: .semibold))
                Text(L10n.aboutVersionBuild(appVersion, buildNumber))
                    .font(metrics.font(11.5))
                    .foregroundStyle(.secondary)
                Text(Self.productSummary)
                    .font(metrics.font(10.5))
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, metrics.scaledSpacing(12))
            }
        }
        .frame(width: metrics.aboutWindowSize.width, height: metrics.aboutWindowSize.height)
        .background(selectedTheme.panelBackground)
        .preferredColorScheme(selectedTheme.colorScheme)
        .id("about-\(selectedTheme.rawValue)-\(languageRawValue)-\(languageSignal.revision)")
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    }

    private var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }
}

/// 菜单栏同款「眼睛」品牌图标：按当前主题 accent 重绘两只圆眼睛。
private struct MenuBarIconImage: NSViewRepresentable {
    func makeNSView(context: Context) -> NSImageView {
        let imageView = NSImageView()
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.image = Self.makeImage()
        return imageView
    }

    func updateNSView(_ nsView: NSImageView, context: Context) {
        nsView.image = Self.makeImage()
    }

    private static func makeImage() -> NSImage {
        let theme = UsageLensTheme(rawValue: UserDefaults.standard.string(forKey: "usageLens.theme") ?? "") ?? .system
        let accent = NSColor(theme.accent)
        let image = NSImage(size: NSSize(width: 24, height: 20))
        image.lockFocus()
        accent.setStroke()
        accent.setFill()
        for centerX in [7.0, 17.0] {
            let eye = NSBezierPath(ovalIn: NSRect(x: centerX - 3.7, y: 5, width: 7.4, height: 10))
            eye.lineWidth = 1.7
            eye.stroke()
            NSBezierPath(ovalIn: NSRect(x: centerX - 1.1, y: 8.1, width: 2.2, height: 2.5)).fill()
        }
        image.unlockFocus()
        return image
    }
}
