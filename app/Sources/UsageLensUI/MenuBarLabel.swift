import SwiftUI
import UsageLensKit

/// 菜单栏常驻标签：取跨 provider 最紧张的窗口，例如 `Codex 5h 33%`。
/// 没有任何可用百分比时只留图标 —— 不编造数字。
public struct MenuBarLabel: View {
    @ObservedObject private var store: UsageStore
    @AppStorage(AppLanguage.userDefaultsKey) private var languageRawValue = AppLanguage.system.rawValue
    @ObservedObject private var languageSignal = LanguageChangeSignal.shared

    public init(store: UsageStore) {
        self.store = store
    }

    public var body: some View {
        let _ = languageRawValue
        let _ = languageSignal.revision
        if let tension = store.mostTense {
            HStack(spacing: 4) {
                Image(systemName: "speedometer")
                    .font(.system(size: 12, weight: .medium))
                Text(tension.compactLabel)
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .help(L10n.menuBarTooltip(tension.fullLabel))
        } else {
            Image(systemName: "speedometer")
                .help(L10n.menuBarNoDataTooltip())
        }
    }
}
