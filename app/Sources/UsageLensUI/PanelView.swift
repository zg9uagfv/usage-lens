import AppKit
import SwiftUI
import UsageLensKit

/// UI 的入口视图：provider tab + 当前 provider 详情 + 底部刷新。
public struct PanelView: View {
    @ObservedObject private var store: UsageStore
    @StateObject private var launchAtLogin: LaunchAtLoginManager
    @Environment(\.displayScaleMetrics) private var metrics
    @AppStorage("usageLens.theme") private var themeRawValue = UsageLensTheme.system.rawValue
    @AppStorage("usageLens.providers") private var providerIDs = ProviderCatalog.defaultActiveIDs.joined(separator: ",")
    @AppStorage(AppLanguage.userDefaultsKey) private var languageRawValue = AppLanguage.system.rawValue
    @ObservedObject private var themeSignal = ThemeChangeSignal.shared
    @ObservedObject private var languageSignal = LanguageChangeSignal.shared
    private let showSettings: () -> Void
    private let showAbout: () -> Void

    @MainActor public init(
        store: UsageStore,
        launchAtLogin: LaunchAtLoginManager? = nil,
        showSettings: @escaping () -> Void = {},
        showAbout: @escaping () -> Void = {}
    ) {
        self.store = store
        _launchAtLogin = StateObject(wrappedValue: launchAtLogin ?? LaunchAtLoginManager())
        self.showSettings = showSettings
        self.showAbout = showAbout
    }

    public var body: some View {
        let selectedTheme = UsageLensTheme(rawValue: themeRawValue) ?? .system
        return VStack(spacing: 0) {
            ProviderTabBar(store: store)
            Divider().opacity(0.35)
            ProviderDetailView(
                state: store.state(for: store.selected),
                showSettings: showSettings,
                refreshProvider: { provider in
                    store.credentialsDidChange(
                        for: provider,
                        allowInteractiveAuth: provider.id == ProviderCatalog.agy.id
                    )
                }
            )
                .padding(.horizontal, metrics.scaledSpacing(14))
                .padding(.top, metrics.scaledSpacing(12))
                .padding(.bottom, metrics.scaledSpacing(14))
            Divider().opacity(0.35)
            FooterBar(store: store, launchAtLogin: launchAtLogin, showSettings: showSettings, showAbout: showAbout)
        }
        .frame(width: metrics.panelWidth)
        .background(selectedTheme.panelBackground)
        .tint(selectedTheme.accent)
        .preferredColorScheme(selectedTheme.colorScheme)
        // revision 变化 → 整棵子树重建，SwiftUI 用新 colorScheme/语言 重渲文字/卡片。
        .id("panel-\(selectedTheme.rawValue)-\(themeSignal.revision)-\(languageRawValue)-\(languageSignal.revision)")
        .background(ThemeHostBridge())
        .onChange(of: providerIDs) { _, _ in
            let active = ProviderCatalog.active
            if !active.contains(store.selected) {
                store.selected = active.first ?? ProviderCatalog.codex
            }
            store.refresh()
        }
    }
}

/// 把自己（NSViewRepresentable 产出的 NSView）登记到 ThemeHostRegistrar；
/// registrar 会沿 superview 链向上找到真正的 NSHostingView 宿主。
private struct ThemeHostBridge: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        // 入窗后再登记：此时 superview 链已挂上 NSHostingView。
        DispatchQueue.main.async { ThemeHostRegistrar.register(view) }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

// MARK: - Tab 头

struct ProviderTabBar: View {
    @ObservedObject var store: UsageStore
    @Environment(\.displayScaleMetrics) private var metrics

    var body: some View {
        let dotSize = metrics.scaledSpacing(6)
        let tabCorner = metrics.scaledSpacing(8)
        HStack(spacing: metrics.scaledSpacing(3)) {
            ForEach(ProviderCatalog.active) { provider in
                let isSelected = store.selected == provider
                Button {
                    store.selected = provider
                } label: {
                    HStack(spacing: metrics.scaledSpacing(5)) {
                        Circle()
                            .fill(Theme.statusColor(store.state(for: provider).status))
                            .frame(width: dotSize, height: dotSize)
                        Text(provider.displayName)
                            .font(metrics.font(12, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, metrics.scaledSpacing(9))
                    .padding(.vertical, metrics.scaledSpacing(6))
                    .background(
                        RoundedRectangle(cornerRadius: tabCorner, style: .continuous)
                            .fill(isSelected ? Color.primary.opacity(0.10) : Color.clear)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: tabCorner, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.providerUsageAccessibility(provider.displayName))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, metrics.scaledSpacing(10))
        .padding(.vertical, metrics.scaledSpacing(9))
    }
}

// MARK: - 详情

struct ProviderDetailView: View {
    let state: ProviderState
    var showSettings: () -> Void = {}
    var refreshProvider: (Provider) -> Void = { _ in }
    @Environment(\.displayScaleMetrics) private var metrics

    private var isDimmed: Bool { state.isDimmed }

    private var isAgyProvider: Bool {
        state.provider.id == ProviderCatalog.agy.id
    }

    private var agyAuthDiagnosticWarning: String? {
        guard isAgyProvider else { return nil }
        return state.visibleWarnings.first { warning in
            warning.contains("AGY") && (
                warning.contains("登录态")
                || warning.contains("钥匙串")
                || warning.contains("凭据")
                || warning.localizedCaseInsensitiveContains("login")
                || warning.localizedCaseInsensitiveContains("auth")
                || warning.localizedCaseInsensitiveContains("keychain")
                || warning.localizedCaseInsensitiveContains("credential")
            )
        }
    }

    private var isAgyAuthEmptyState: Bool {
        isAgyProvider
            && state.hasLoaded
            && !state.isMissingProbe
            && !state.isIncompatibleSchema
            && state.windows.isEmpty
            && !hasMetrics
            && (state.failureReason != nil || agyAuthDiagnosticWarning != nil || state.accountLabel == nil)
    }

    private var needsAccountConfiguration: Bool {
        state.provider.requiresAccount
            && state.hasLoaded
            && !state.isMissingProbe
            && !state.isIncompatibleSchema
            && state.failureReason == nil
            && state.windows.isEmpty
            && !hasMetrics
            && state.accountLabel == nil
    }

    private var displayedWarnings: [String] {
        if needsAccountConfiguration {
            return state.visibleWarnings.filter {
                !$0.contains("请先在配置中提供") && !$0.localizedCaseInsensitiveContains("configure")
            }
        }
        if isAgyAuthEmptyState, let diagnostic = agyAuthDiagnosticWarning {
            return state.visibleWarnings.filter { $0 != diagnostic }
        }
        return state.visibleWarnings
    }

    var body: some View {
        VStack(alignment: .leading, spacing: metrics.scaledSpacing(12)) {
            header

            if state.isDataStale {
                staleDataNote
            }

            if !state.hasLoaded {
                loadingRow
            } else if !state.windows.isEmpty {
                windowsSection
                    .saturation(isDimmed ? 0.2 : 1)
                    .opacity(isDimmed ? 0.55 : 1)
            } else if hasMetrics {
                noWindowCaption
            } else {
                emptyTile
            }

            if hasMetrics {
                metricsRow
                    .saturation(isDimmed ? 0.4 : 1)
                    .opacity(isDimmed ? 0.7 : 1)
            }

            if state.isStale, let failure = state.failureReason {
                staleBanner(failure)
            }

            if !displayedWarnings.isEmpty {
                warningsList
            }
        }
    }

    private var hasMetrics: Bool {
        state.envelope?.balance != nil || state.envelope?.spend != nil || state.envelope?.usage != nil
    }

    private var maskedAccountLabel: String? {
        UsageFormat.maskedAccountLabel(state.accountLabel)
    }

    internal var displayedAccountText: String {
        maskedAccountLabel ?? (isAgyProvider ? L10n.noAgyAccountDetected() : L10n.noAccountProvided())
    }

    private var header: some View {
        HStack(spacing: metrics.scaledSpacing(6)) {
            Text(displayedAccountText)
                .font(metrics.font(11.5, weight: .medium))
                .foregroundStyle(maskedAccountLabel == nil ? Color.secondary : Color.primary)
                .lineLimit(1)
                .truncationMode(.middle)

            if let plan = UsageFormat.planLabel(state.planLabel) {
                Text(plan)
                    .font(metrics.font(9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, metrics.scaledSpacing(5))
                    .padding(.vertical, metrics.scaledSpacing(1.5))
                    .background(Capsule().fill(Color.primary.opacity(0.07)))
            }
            Spacer(minLength: 0)
        }
    }

    private var staleDataNote: some View {
        HStack(spacing: metrics.scaledSpacing(5)) {
            Image(systemName: "clock")
                .font(metrics.font(10, weight: .medium))
            Text(UsageFormat.staleMessage(observedAt: state.observedAt))
                .font(metrics.font(10.5, weight: .medium))
            Spacer(minLength: 0)
        }
        .foregroundStyle(.secondary)
    }

    private var loadingRow: some View {
        HStack(spacing: metrics.scaledSpacing(7)) {
            ProgressView().controlSize(.small)
            Text(L10n.readingProbe()).font(metrics.font(11)).foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(.vertical, metrics.scaledSpacing(18))
    }

    private var windowsSection: some View {
        VStack(spacing: metrics.scaledSpacing(8)) {
            ForEach(state.windows) { window in
                WindowRowView(window: window, observedAt: state.observedAt)
            }
        }
    }

    // 没有窗口概念的服务（例如 DeepSeek）或 AGY 缺少实时配额时，不画进度条，只说明。
    internal var noWindowText: String {
        isAgyProvider
            ? L10n.noAgyLiveQuota()
            : L10n.noWindowQuota()
    }

    private var noWindowCaption: some View {
        HStack(spacing: metrics.scaledSpacing(5)) {
            Image(systemName: isAgyProvider ? "person.crop.circle.badge.exclamationmark" : "minus.circle")
                .font(metrics.font(10))
            Text(noWindowText)
                .font(metrics.font(11))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.secondary)
    }

    private var emptyTile: some View {
        let isActionableAuth = needsAccountConfiguration || isAgyAuthEmptyState
        return VStack(spacing: metrics.scaledSpacing(6)) {
            Image(systemName: isActionableAuth ? "person.crop.circle.badge.exclamationmark" : "chart.bar.xaxis")
                .font(metrics.font(18, weight: .regular))
                .foregroundStyle(isActionableAuth ? Color.secondary : Color.secondary.opacity(0.6))
            Text(emptyTitle)
                .font(metrics.font(12.5, weight: .semibold))
                .foregroundStyle(isActionableAuth ? .primary : .secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let reason = emptyReason {
                Text(reason)
                    .font(metrics.font(10.5))
                    .foregroundStyle(isActionableAuth ? .secondary : .tertiary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let guidance = emptyGuidanceHint {
                Text(guidance)
                    .font(metrics.font(10))
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if needsAccountConfiguration {
                Button {
                    showSettings()
                } label: {
                    Text(L10n.openSettings())
                        .font(metrics.font(11, weight: .semibold))
                        .padding(.horizontal, metrics.scaledSpacing(12))
                        .padding(.vertical, metrics.scaledSpacing(5))
                        .background(Capsule().fill(Color.accentColor.opacity(0.16)))
                        .foregroundStyle(Color.accentColor)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, metrics.scaledSpacing(4))
                .accessibilityLabel(L10n.openSettingsAccessibility(state.provider.displayName))
            } else if isAgyAuthEmptyState {
                Button {
                    refreshProvider(state.provider)
                } label: {
                    Text(L10n.recheckAgy())
                        .font(metrics.font(11, weight: .semibold))
                        .padding(.horizontal, metrics.scaledSpacing(12))
                        .padding(.vertical, metrics.scaledSpacing(5))
                        .background(Capsule().fill(Color.accentColor.opacity(0.16)))
                        .foregroundStyle(Color.accentColor)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, metrics.scaledSpacing(4))
                .accessibilityLabel(L10n.recheckAgyAccessibility())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, metrics.scaledSpacing(18))
        .padding(.horizontal, metrics.scaledSpacing(12))
        .cardBackground(opacity: 0.04)
    }

    internal var emptyTitle: String {
        if state.status == .incompatible {
            return L10n.incompatibleProbeOutput()
        }
        if state.isMissingProbe && state.provider.id == ProviderCatalog.opencode.id {
            return L10n.openCodeNotIntegratedTitle()
        }
        if needsAccountConfiguration {
            return L10n.noLoginDetectedTitle(state.provider.displayName)
        }
        if isAgyAuthEmptyState {
            if let failure = state.failureReason {
                if failure.contains("HTTP 403") {
                    return L10n.agyAccessDeniedTitle()
                }
                return L10n.agyAuthExpiredTitle()
            }
            if let warning = agyAuthDiagnosticWarning {
                if warning.contains("隔离") || warning.localizedCaseInsensitiveContains("isolated") {
                    return L10n.agyAuthSkippedTitle()
                }
                if (warning.contains("钥匙串") && !warning.contains("未找到"))
                    || (warning.localizedCaseInsensitiveContains("keychain") && !warning.localizedCaseInsensitiveContains("not found")) {
                    return L10n.agyKeychainUnreadableTitle()
                }
            }
            return L10n.agyNoLoginTitle()
        }
        return L10n.noDataTitle()
    }

    internal var emptyReason: String? {
        if state.status == .incompatible {
            return state.failureReason?
                .replacingOccurrences(of: "探针输出格式不兼容（", with: "")
                .replacingOccurrences(of: "）", with: "")
                .replacingOccurrences(of: "Incompatible probe output (", with: "")
                .replacingOccurrences(of: ")", with: "")
        }
        if state.isMissingProbe {
            if state.provider.id == ProviderCatalog.opencode.id {
                return L10n.openCodeReservedReason()
            }
            return L10n.probeNotInstalled(state.provider.probeRelativePath)
        }
        if let failure = state.failureReason {
            return failure
        }
        guard state.hasLoaded else { return L10n.readingProbe() }
        if needsAccountConfiguration {
            return L10n.geminiEmptyReason()
        }
        if isAgyAuthEmptyState {
            return agyAuthDiagnosticWarning ?? L10n.agyEmptyReasonFallback()
        }
        switch state.provider.id {
        case ProviderCatalog.codex.id:
            return L10n.codexEmptyReason()
        case ProviderCatalog.opencode.id:
            return L10n.openCodeReservedReason()
        case ProviderCatalog.deepseek.id:
            return L10n.deepSeekEmptyReason()
        default:
            return L10n.noWindowDataReturned()
        }
    }

    internal var emptyGuidanceHint: String? {
        if needsAccountConfiguration {
            return L10n.geminiGuidanceHint()
        }
        if isAgyAuthEmptyState {
            if let warning = agyAuthDiagnosticWarning {
                if warning.contains("隔离") || warning.localizedCaseInsensitiveContains("isolated") {
                    return L10n.agyIsolatedGuidanceHint()
                }
                if (warning.contains("钥匙串") && !warning.contains("未找到"))
                    || (warning.localizedCaseInsensitiveContains("keychain") && !warning.localizedCaseInsensitiveContains("not found")) {
                    return L10n.agyKeychainGuidanceHint()
                }
            }
            return L10n.agyDefaultGuidanceHint()
        }
        return nil
    }

    private var metricsRow: some View {
        HStack(spacing: metrics.scaledSpacing(8)) {
            if let balance = state.envelope?.balance {
                MetricTile(
                    title: L10n.metricBalance(),
                    value: UsageFormat.money(balance.amount, currency: balance.currency) ?? L10n.unknown(),
                    note: UsageFormat.sourceLabel(balance.source)
                )
            } else if state.envelope != nil {
                MetricTile(title: L10n.metricBalance(), value: L10n.unknown(), note: L10n.metricNotFetched())
            }

            if let spend = state.envelope?.spend {
                if spend.today != nil {
                    MetricTile(
                        title: L10n.metricTodaySpend(),
                        value: UsageFormat.money(spend.today, currency: spend.currency) ?? L10n.unknown(),
                        note: UsageFormat.sourceLabel(spend.source)
                    )
                }
                if spend.window != nil {
                    MetricTile(
                        title: L10n.metric7DaySpend(),
                        value: UsageFormat.money(spend.window, currency: spend.currency) ?? L10n.unknown(),
                        note: UsageFormat.sourceLabel(spend.source)
                    )
                }
            }

            if let usage = state.envelope?.usage, usage.todayTokens != nil {
                MetricTile(
                    title: L10n.metricTodayTokens(),
                    value: UsageFormat.tokenCount(usage.todayTokens),
                    note: UsageFormat.sourceLabel(usage.source)
                )
            }
        }
    }

    private func staleBanner(_ failure: String) -> some View {
        HStack(alignment: .top, spacing: metrics.scaledSpacing(7)) {
            Image(systemName: "clock.arrow.circlepath")
                .font(metrics.font(10.5, weight: .medium))
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: metrics.scaledSpacing(2)) {
                Text(staleTitle)
                    .font(metrics.font(11, weight: .medium))
                Text(failure)
                    .font(metrics.font(10.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(metrics.scaledSpacing(9))
        .background(
            RoundedRectangle(cornerRadius: metrics.scaledSpacing(8), style: .continuous)
                .fill(Color.orange.opacity(0.12))
        )
    }

    private var staleTitle: String {
        guard let date = state.lastDataAt else { return L10n.staleBannerTitleFallback() }
        let phrase = UsageFormat.updatedText(at: date)
            .replacingOccurrences(of: "更新", with: "")
            .replacingOccurrences(of: "Updated ", with: "")
            .trimmingCharacters(in: .whitespaces)
        return L10n.staleBannerTitle(relativePhrase: phrase)
    }

    private var warningsList: some View {
        VStack(alignment: .leading, spacing: metrics.scaledSpacing(4)) {
            ForEach(displayedWarnings, id: \.self) { warning in
                HStack(alignment: .top, spacing: metrics.scaledSpacing(5)) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(metrics.font(9))
                        .foregroundStyle(.orange)
                        .padding(.top, metrics.scaledSpacing(1.5))
                    Text(warning)
                        .font(metrics.font(10.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
    }
}

// MARK: - 单个窗口

struct WindowRowView: View {
    let window: ProbeWindow
    /// 数据源时间，用来写「窗口已过期（数据 3 天前）」。
    let observedAt: Date?
    @Environment(\.displayScaleMetrics) private var metrics

    /// 窗口过了重置时间：数值仍是最后一帧，但不能再画成「活跃」的高饱和色。
    private var isExpired: Bool {
        window.isExpired()
    }

    private var barTint: Color {
        isExpired ? Color.orange : Theme.tint(for: window.usedPercent)
    }

    private var percentTint: Color {
        guard window.usedPercent != nil else { return .secondary }
        return isExpired ? Color.orange : Theme.tint(for: window.usedPercent)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: metrics.scaledSpacing(7)) {
            HStack(alignment: .firstTextBaseline, spacing: metrics.scaledSpacing(8)) {
                Text(UsageFormat.windowLabel(window))
                    .font(metrics.font(12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
                Text(UsageFormat.usedText(window.usedPercent))
                    .font(metrics.font(12, weight: .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .foregroundStyle(percentTint)
            }

            ProgressTrack(
                fraction: UsageFormat.fraction(window.usedPercent),
                tint: barTint
            )

            HStack(spacing: metrics.scaledSpacing(6)) {
                if isExpired {
                    // 过期窗口不显示倒计时，只说数据有多旧。
                    Text(UsageFormat.expiredMessage(observedAt: observedAt))
                        .foregroundStyle(.orange)
                } else if let reset = UsageFormat.resetCountdown(until: window.resetsAt) {
                    Text(reset)
                } else {
                    Text(L10n.resetTimeUnknown()).foregroundStyle(.tertiary)
                }
                Spacer(minLength: 0)
                if let basis = UsageFormat.basisLabel(window.basis) {
                    Text(basis).foregroundStyle(.tertiary)
                }
            }
            .font(metrics.font(10.5))
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        .padding(.horizontal, metrics.scaledSpacing(11))
        .padding(.vertical, metrics.scaledSpacing(10))
        .cardBackground()
        .accessibilityElement(children: .combine)
    }
}

struct ProgressTrack: View {
    let fraction: Double?
    let tint: Color
    @Environment(\.displayScaleMetrics) private var metrics

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Theme.progressTrack)
                if let fraction {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.88), tint],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(proxy.size.width * fraction, metrics.scaledSpacing(4, minimum: 3)))
                } else {
                    Capsule()
                        .strokeBorder(
                            Color.primary.opacity(0.18),
                            style: StrokeStyle(lineWidth: 1, dash: [2.5, 2.5])
                        )
                }
            }
        }
        .frame(height: metrics.scaledSpacing(Theme.barHeight, minimum: 4))
        .animation(.easeOut(duration: 0.25), value: fraction)
        .accessibilityHidden(true)
    }
}

struct MetricTile: View {
    let title: String
    let value: String
    let note: String?
    @Environment(\.displayScaleMetrics) private var metrics

    var body: some View {
        VStack(alignment: .leading, spacing: metrics.scaledSpacing(2)) {
            Text(title)
                .font(metrics.font(9.5, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Text(value)
                .font(metrics.font(14, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if let note {
                Text(note)
                    .font(metrics.font(9))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(metrics.scaledSpacing(9))
        .cardBackground(corner: 9)
    }
}

// MARK: - 底部

struct FooterBar: View {
    @ObservedObject var store: UsageStore
    @ObservedObject var launchAtLogin: LaunchAtLoginManager
    @Environment(\.displayScaleMetrics) private var metrics
    @State private var awaitingManualRefresh = false
    @State private var showRefreshedConfirmation = false
    @State private var confirmationResetTask: Task<Void, Never>?
    let showSettings: () -> Void
    let showAbout: () -> Void

    var body: some View {
        HStack(spacing: metrics.scaledSpacing(10)) {
            refreshButton
            Spacer(minLength: 0)
            Text(UsageFormat.updatedClockText(at: store.state(for: store.selected).lastDataAt))
                .font(metrics.font(10.5))
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            aboutButton
            settingsButton
            quitButton
        }
        .padding(.horizontal, metrics.scaledSpacing(12))
        .padding(.vertical, metrics.scaledSpacing(8))
        .onChange(of: store.isRefreshing) { wasRefreshing, isNowRefreshing in
            if wasRefreshing, !isNowRefreshing, awaitingManualRefresh {
                awaitingManualRefresh = false
                showRefreshedConfirmation = true
                confirmationResetTask?.cancel()
                confirmationResetTask = Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 1_200_000_000)
                    guard !Task.isCancelled else { return }
                    showRefreshedConfirmation = false
                }
            }
        }
        .onDisappear {
            confirmationResetTask?.cancel()
            confirmationResetTask = nil
            awaitingManualRefresh = false
            showRefreshedConfirmation = false
        }
    }

    private var aboutButton: some View {
        let buttonSize = metrics.scaledDimension(24, minimum: 20)
        return Button {
            showAbout()
        } label: {
            Image(systemName: "info.circle")
                .font(metrics.font(10, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: buttonSize, height: buttonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(L10n.aboutMenuHelp())
        .accessibilityLabel(L10n.aboutMenuHelp())
    }

    internal static var settingsHelpText: String { L10n.settingsHelp() }
    internal static var refreshHelpText: String { L10n.refreshHelp() }

    private var settingsButton: some View {
        let buttonSize = metrics.scaledDimension(24, minimum: 20)
        return Button {
            showSettings()
        } label: {
            Image(systemName: "gearshape")
                .font(metrics.font(10, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: buttonSize, height: buttonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(Self.settingsHelpText)
        .accessibilityLabel(L10n.settingsAccessibility())
    }

    private var refreshButton: some View {
        Button {
            confirmationResetTask?.cancel()
            showRefreshedConfirmation = false
            awaitingManualRefresh = true
            let allowInteractiveAgy = store.selected.id == ProviderCatalog.agy.id
                && store.state(for: ProviderCatalog.agy).windows.isEmpty
            store.refresh(allowInteractiveAgyAuth: allowInteractiveAgy)
        } label: {
            HStack(spacing: metrics.scaledSpacing(4)) {
                if showRefreshedConfirmation && !store.isRefreshing {
                    Image(systemName: "checkmark")
                        .font(metrics.font(9.5, weight: .semibold))
                        .foregroundStyle(.green)
                    Text(L10n.refreshedLabel())
                        .font(metrics.font(10.5, weight: .medium))
                        .foregroundStyle(.green)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                } else {
                    Image(systemName: "arrow.clockwise")
                        .font(metrics.font(9.5, weight: .semibold))
                        .rotationEffect(.degrees(store.isRefreshing ? 360 : 0))
                        .animation(
                            store.isRefreshing
                                ? .linear(duration: 0.8).repeatForever(autoreverses: false)
                                : .default,
                            value: store.isRefreshing
                        )
                    Text(store.isRefreshing ? L10n.refreshingLabel() : L10n.refreshLabel())
                        .font(metrics.font(10.5, weight: .medium))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .padding(.horizontal, metrics.scaledSpacing(9))
            .padding(.vertical, metrics.scaledSpacing(4.5))
            .background(Capsule().fill(Color.primary.opacity(0.08)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(store.isRefreshing)
        .help(Self.refreshHelpText)
    }

    private var quitButton: some View {
        Button {
            NSApp.terminate(nil)
        } label: {
            Image(systemName: "power")
                .font(metrics.font(9.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(metrics.scaledSpacing(5))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(L10n.quitHelp())
    }
}
