import Foundation

/// User-selectable application language persisted in UserDefaults (`usageLens.language`).
public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system = "system"
    case zhHans = "zh-Hans"
    case en = "en"

    public static let userDefaultsKey = "usageLens.language"

    public var id: String { rawValue }

    public static var current: AppLanguage {
        let raw = UserDefaults.standard.string(forKey: userDefaultsKey) ?? ""
        return AppLanguage(rawValue: raw) ?? .system
    }

    public var resolved: ResolvedLanguage {
        resolve()
    }

    public func resolve(preferredLanguages: [String] = Locale.preferredLanguages) -> ResolvedLanguage {
        switch self {
        case .zhHans:
            return .zhHans
        case .en:
            return .en
        case .system:
            guard let primary = preferredLanguages.first?.lowercased() else {
                return .en
            }
            return primary.hasPrefix("zh") ? .zhHans : .en
        }
    }
}

/// Concrete resolved language used for string lookup.
public enum ResolvedLanguage: String, Sendable, Equatable {
    case zhHans = "zh-Hans"
    case en = "en"

    public static var current: ResolvedLanguage {
        AppLanguage.current.resolved
    }

    public func pick(_ zh: String, _ en: String) -> String {
        switch self {
        case .zhHans: return zh
        case .en: return en
        }
    }
}

/// Centralized type-safe bilingual strings for UsageLensKit, UsageLensUI, and UsageLens.
public enum L10n {
    public static func current(_ language: ResolvedLanguage? = nil) -> ResolvedLanguage {
        language ?? ResolvedLanguage.current
    }

    // MARK: - Formatting & Time

    public static func unknown(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("未知", "Unknown")
    }

    public static func usedPercentText(_ percentString: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已用 \(percentString)", "\(percentString) used")
    }

    public static func windowExpired(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("窗口已过期", "Window expired")
    }

    public static func resetsInMinutes(_ minutes: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(minutes) 分后重置", "Resets in \(minutes)m")
    }

    public static func resetsInHours(_ hours: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(hours) 小时后重置", "Resets in \(hours)h")
    }

    public static func resetsInHoursMinutes(_ hours: Int, _ minutes: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(hours) 小时 \(minutes) 分后重置", "Resets in \(hours)h \(minutes)m")
    }

    public static func resetsInDaysHours(_ days: Int, _ hours: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(days) 天 \(hours) 小时后重置", "Resets in \(days)d \(hours)h")
    }

    public static func longAgo(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("很久以前", "A long time ago")
    }

    public static func justNow(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("刚刚", "Just now")
    }

    public static func minutesAgo(_ minutes: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(minutes) 分钟前", "\(minutes)m ago")
    }

    public static func hoursAgo(_ hours: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(hours) 小时前", "\(hours)h ago")
    }

    public static func daysAgo(_ days: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(days) 天前", "\(days)d ago")
    }

    public static func expiredWithAge(_ age: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("窗口已过期（数据 \(age)）", "Window expired (data \(age))")
    }

    public static func dataTimeUnknown(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("数据时间未知", "Data time unknown")
    }

    public static func dataFromAge(_ age: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("数据来自 \(age)", "Data from \(age)")
    }

    public static func notUpdatedYet(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("尚未更新", "Not updated yet")
    }

    public static func updatedLongAgo(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("很久以前更新", "Updated long ago")
    }

    public static func updatedJustNow(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("刚刚更新", "Updated just now")
    }

    public static func updatedMinutesAgo(_ minutes: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(minutes) 分钟前更新", "Updated \(minutes)m ago")
    }

    public static func updatedHoursAgo(_ hours: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(hours) 小时前更新", "Updated \(hours)h ago")
    }

    public static func updatedDaysAgo(_ days: Int, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(days) 天前更新", "Updated \(days)d ago")
    }

    public static func updatedAtClock(_ clock: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(clock) 更新", "Updated \(clock)")
    }

    public static func basisServer(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("服务端", "Server")
    }

    public static func basisLocal(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("本地推导", "Local")
    }

    public static func sourceOfficial(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("官方", "Official")
    }

    public static func sourceEstimate(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("估算", "Estimate")
    }

    public static func sourceLocal(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("本地统计", "Local")
    }

    public static func localizedWindowLabel(id: String, rawLabel: String?, _ language: ResolvedLanguage? = nil) -> String {
        let lang = current(language)
        let normID = id.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normLabel = rawLabel?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if normID == "5h" || normLabel == "5 小时" || normLabel == "5小时" || normLabel == "5h" || normLabel == "5 hours" {
            return lang.pick("5 小时", "5 Hours")
        }
        if normID == "7d" || normLabel == "7 天" || normLabel == "7天" || normLabel == "7d" || normLabel == "7 days" {
            return lang.pick("7 天", "7 Days")
        }
        return rawLabel ?? id
    }

    public static func windowFallbackName(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("窗口", "Window")
    }

    public static func tensionFullLabel(providerName: String, windowTitle: String, percentText: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "\(providerName) · \(windowTitle) 已用 \(percentText)",
            "\(providerName) · \(windowTitle) \(percentText) used"
        )
    }

    // MARK: - Probe Contract / Runner / Stores

    public static func incompatibleProbeOutput(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("探针输出格式不兼容", "Incompatible probe output format")
    }

    public static func incompatibleProbeOutputWithDetail(_ detail: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("探针输出格式不兼容（\(detail)）", "Incompatible probe output (\(detail))")
    }

    public static func missingSchemaField(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("缺少 schema 字段", "Missing schema field")
    }

    public static func schemaMismatch(_ schema: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("schema 不符：\(schema)", "Schema mismatch: \(schema)")
    }

    public static func missingNativeProbe(_ providerID: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("未安装原生探针 \(providerID)", "Native probe not installed: \(providerID)")
    }

    public static func probeCancelled(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("探针已取消", "Probe cancelled")
    }

    public static func probeTimedOut(_ seconds: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("探针超时（>\(seconds)s）", "Probe timed out (>\(seconds)s)")
    }

    public static func probeNoOutput(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("探针没有输出内容", "Probe produced no output")
    }

    public static func probeInvalidJSON(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("探针输出无法解析为 JSON", "Probe output is not valid JSON")
    }

    public static func openCodeNotIntegrated(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("OpenCode 暂未接入原生用量探针", "OpenCode native usage probe is not yet integrated")
    }

    public static func keychainAccessError(_ status: OSStatus, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("无法访问 macOS 钥匙串（错误码 \(status)）", "Cannot access macOS Keychain (error \(status))")
    }

    public static func apiKeyEmpty(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("API Key 不能为空", "API Key cannot be empty")
    }

    public static func apiKeyValidationFailed(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("API Key 验证失败，请检查后重试", "API Key verification failed. Please check and try again")
    }

    public static func geminiEmailEmpty(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("Gemini 账号邮箱不能为空", "Gemini account email cannot be empty")
    }

    public static func accessTokenEmpty(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("访问令牌不能为空", "Access token cannot be empty")
    }

    public static func geminiValidationFailed(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("Gemini 账号验证失败，请检查后重试", "Gemini account verification failed. Please check and try again")
    }

    public static func nonHTTPResponse(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("非 HTTP 响应", "Non-HTTP response")
    }

    // MARK: - App & MenuBar

    public static func criticalUsageTooltip(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("usage-lens：用量已达 90%", "usage-lens: Usage reached 90%")
    }

    public static func aboutWindowTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("关于 usage-lens", "About usage-lens")
    }

    public static func settingsWindowTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("UsageLens 配置", "UsageLens Settings")
    }

    public static func menuBarTooltip(_ fullLabel: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(fullLabel) · 点击查看全部 provider", "\(fullLabel) · Click to view all providers")
    }

    public static func menuBarNoDataTooltip(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("usage-lens · 暂无数据", "usage-lens · No data")
    }

    // MARK: - Launch at Login

    public static func launchAtLoginNotEnabled(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("系统没有启用登录后启动", "macOS did not enable Launch at Login")
    }

    public static func launchAtLoginUpdateFailed(_ detail: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("无法更新登录后启动：\(detail)", "Failed to update Launch at Login: \(detail)")
    }

    // MARK: - Theme

    public static func themeTitle(_ id: String, _ language: ResolvedLanguage? = nil) -> String {
        let lang = current(language)
        switch id {
        case "tech": return lang.pick("科技感", "Cyber Tech")
        case "anime": return lang.pick("二次元", "Pastel Anime")
        default: return lang.pick("跟随系统", "Follow System")
        }
    }

    public static func themeSubtitle(_ id: String, _ language: ResolvedLanguage? = nil) -> String {
        let lang = current(language)
        switch id {
        case "tech": return lang.pick("深空底色 · 霓虹青蓝", "Deep space · Neon cyan")
        case "anime": return lang.pick("梦幻粉紫 · 柔和彩色点缀", "Soft pink & violet accents")
        default: return lang.pick("自动适配 macOS 明暗外观", "Adapts to macOS appearance")
        }
    }

    // MARK: - Language Options

    public static func languageSectionTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("界面语言", "Language")
    }

    public static func languageOptionTitle(_ option: AppLanguage, _ language: ResolvedLanguage? = nil) -> String {
        let lang = current(language)
        switch option {
        case .system: return lang.pick("跟随系统", "System")
        case .zhHans: return "简体中文"
        case .en: return "English"
        }
    }

    // MARK: - About Panel

    public static func aboutTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("关于", "About")
    }

    public static func aboutVersionBuild(_ version: String, _ build: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(version)（构建 \(build)）", "Version \(version) (Build \(build))")
    }

    public static func aboutProductSummary(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "菜单栏用量看板 · Codex / AGY / Gemini / OpenCode / DeepSeek",
            "Menu bar usage monitor · Codex / AGY / Gemini / OpenCode / DeepSeek"
        )
    }

    // MARK: - Panel View

    public static func providerUsageAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(name) 用量", "\(name) usage")
    }

    public static func noAgyAccountDetected(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("未检测到 AGY 账号", "No AGY account detected")
    }

    public static func noAccountProvided(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("未提供账号", "No account")
    }

    public static func readingProbe(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("读取探针…", "Reading probe…")
    }

    public static func noAgyLiveQuota(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "暂无 AGY 实时窗口配额（终端运行 agy acp --login 登录后点击刷新，无需复制 token）",
            "No live AGY window quota (run agy acp --login in Terminal, then click Refresh; no token copy needed)"
        )
    }

    public static func noWindowQuota(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("该服务无窗口配额", "No window quota for this provider")
    }

    public static func openSettings(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("前往配置", "Open Settings")
    }

    public static func openSettingsAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("前往配置 \(name) 账号", "Configure \(name) account")
    }

    public static func recheckAgy(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("重新检测 AGY", "Re-check AGY")
    }

    public static func recheckAgyAccessibility(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("重新检测 AGY 登录态并刷新", "Re-check AGY auth and refresh")
    }

    public static func openCodeNotIntegratedTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("OpenCode 暂未接入原生用量探针", "OpenCode Probe Not Yet Integrated")
    }

    public static func noLoginDetectedTitle(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("未检测到 \(name) 登录态", "No \(name) Login Detected")
    }

    public static func agyAccessDeniedTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("AGY 访问被服务端拒绝", "AGY Access Denied")
    }

    public static func agyAuthExpiredTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("AGY 登录态已过期或不可用", "AGY Login Expired or Unavailable")
    }

    public static func agyAuthSkippedTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("AGY 登录态检测已跳过", "AGY Auth Check Skipped")
    }

    public static func agyKeychainUnreadableTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("无法读取 AGY 钥匙串凭据", "Cannot Read AGY Keychain")
    }

    public static func agyNoLoginTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("未检测到 AGY 登录态", "No AGY Login Detected")
    }

    public static func noDataTitle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("无数据", "No Data")
    }

    public static func openCodeReservedReason(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "当前为预留标签，OpenCode 暂未接入原生用量探针（无需填写 token）；如暂不需要，可在右下角「配置 → 模型厂商」中移除该标签。",
            "Reserved tab: OpenCode native usage probe is not yet integrated (no token needed). You can remove it in Settings → Providers."
        )
    }

    public static func probeNotInstalled(_ path: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("未安装探针 \(path)", "Probe not installed: \(path)")
    }

    public static func geminiEmptyReason(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "首次使用：在终端运行 gemini 并选择浏览器 Google 登录，将自动复用 ~/.gemini/oauth_creds.json，通常无需手动 token；完成后点击左下角「刷新」。",
            "First time: run gemini in Terminal and sign in with Google in your browser. It reuses ~/.gemini/oauth_creds.json automatically, then click Refresh."
        )
    }

    public static func agyEmptyReasonFallback(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "未检测到本机 AGY 登录态，暂时无法获取 5 小时与 7 天实时配额。",
            "No local AGY login detected; 5-hour and 7-day live quotas are unavailable."
        )
    }

    public static func codexEmptyReason(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "首次使用：请先在终端运行 codex 登录并使用以生成本地记录，再点击左下角「刷新」。",
            "First time: run codex in Terminal to sign in and create local usage records, then click Refresh."
        )
    }

    public static func deepSeekEmptyReason(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "官方余额需在配置页验证并保存 API Key；本地花费为估算值，缺少本地记录时显示无数据。",
            "Official balance requires verifying and saving an API Key in Settings. Local spend is estimated and shows No Data when no local logs exist."
        )
    }

    public static func noWindowDataReturned(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("探针没有返回窗口数据", "Probe returned no window data")
    }

    public static func geminiGuidanceHint(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "如果你使用的是 Antigravity，请切换到顶部「AGY」标签页（若缺少 AGY，点击右下角「配置 → 添加模型厂商 → 添加 AGY」）；也可点击下方按钮进行可选高级手动覆盖。",
            "If you use Antigravity, switch to the AGY tab (or add AGY in Settings → Add Provider). You can also use the button below for optional manual override."
        )
    }

    public static func agyIsolatedGuidanceHint(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "当前处于隔离环境，已跳过本机钥匙串；在正常桌面环境中于终端运行 agy acp --login（或 agy）完成浏览器 Google 登录后，返回点击「重新检测 AGY」（无需手动复制 OAuth token）。",
            "Isolated environment detected; local Keychain was skipped. Run agy acp --login (or agy) in Terminal in a normal desktop session, then click Re-check AGY (no manual OAuth token copy needed)."
        )
    }

    public static func agyKeychainGuidanceHint(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "请先解锁 macOS 登录钥匙串并允许访问，或在终端运行 agy acp --login（或 agy）完成浏览器 Google 登录；将自动复用本机 AGY 登录态，无需手动复制 OAuth token，完成后点击「重新检测 AGY」。",
            "Unlock macOS login Keychain and allow access, or run agy acp --login (or agy) in Terminal to sign in with Google. Local AGY auth is reused automatically (no manual OAuth token copy needed); click Re-check AGY when done."
        )
    }

    public static func agyDefaultGuidanceHint(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "使用步骤：在终端运行 agy acp --login（或 agy）完成浏览器 Google 登录，将自动复用本机 AGY 登录态，无需手动复制 OAuth token；完成后点击「重新检测 AGY」。",
            "How to sign in: run agy acp --login (or agy) in Terminal and complete browser Google sign-in. Local AGY auth is reused automatically (no manual OAuth token copy needed); click Re-check AGY when done."
        )
    }

    public static func metricBalance(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("余额", "Balance")
    }

    public static func metricNotFetched(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("未获取", "Unavailable")
    }

    public static func metricTodaySpend(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("今日花费", "Today Spend")
    }

    public static func metric7DaySpend(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("近 7 天花费", "7-Day Spend")
    }

    public static func metricTodayTokens(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("今日 tokens", "Today Tokens")
    }

    public static func staleBannerTitleFallback(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("探针失败，显示上次成功值", "Probe failed; showing last known values")
    }

    public static func staleBannerTitle(relativePhrase: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "探针失败，显示\(relativePhrase)的上次成功值",
            "Probe failed; showing last values (\(relativePhrase))"
        )
    }

    public static func resetTimeUnknown(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("重置时间未知", "Reset time unknown")
    }

    public static func aboutMenuHelp(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("关于 usage-lens", "About usage-lens")
    }

    public static func settingsHelp(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "配置（主题、添加模型厂商、查看使用说明）",
            "Settings (theme, providers, language & guide)"
        )
    }

    public static func refreshHelp(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("重新检测登录态并刷新用量", "Re-check login and refresh usage")
    }

    public static func settingsAccessibility(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("配置", "Settings")
    }

    public static func refreshedLabel(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已刷新", "Refreshed")
    }

    public static func refreshingLabel(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("刷新中", "Refreshing")
    }

    public static func refreshLabel(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("刷新", "Refresh")
    }

    public static func quitHelp(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("退出 usage-lens", "Quit usage-lens")
    }

    // MARK: - Settings Panel

    public static func settingsHeading(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("配置", "Settings")
    }

    public static func themeSectionHeading(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("外观主题", "Appearance")
    }

    public static func launchAtLoginToggle(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("登录后启动 UsageLens", "Launch UsageLens at login")
    }

    public static func launchAtLoginCaption(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "启用后，登录 macOS 时会自动启动菜单栏看板。",
            "Automatically starts the menu bar monitor when you log in to macOS."
        )
    }

    public static func providersSectionHeading(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("模型厂商", "Providers")
    }

    public static func addProviderMenuItem(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("添加 \(name)", "Add \(name)")
    }

    public static func addProviderLabel(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("添加模型厂商", "Add Provider")
    }

    public static func removeProviderAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("删除模型厂商 \(name)", "Remove provider \(name)")
    }

    public static func configureAPIKeyAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("配置 \(name) API Key", "Configure \(name) API Key")
    }

    public static func configureAccountAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("配置 \(name) 账号", "Configure \(name) account")
    }

    public static func providersManagementCaption(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "管理要显示的模型厂商。先在终端登录对应工具，再切回面板选择标签并点击「刷新」。",
            "Choose which providers to show. Sign in via Terminal first, then select a tab and click Refresh."
        )
    }

    public static func savedAPIKeyAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已保存的 \(name) API Key", "Saved \(name) API Key")
    }

    public static func deleteButton(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("删除", "Delete")
    }

    public static func savedKeyMaskedCaption(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "已保存的密钥以掩码显示，不会读取或显示明文。",
            "Saved key is masked and never displayed in plaintext."
        )
    }

    public static func pasteAPIKeyPlaceholder(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("粘贴 \(name) API Key", "Paste \(name) API Key")
    }

    public static func verifyingButton(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("正在验证…", "Verifying…")
    }

    public static func verifyAndSaveButton(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("验证并保存", "Verify & Save")
    }

    public static func apiKeyInputCaption(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "密钥输入全程以 ✳ 掩码显示；仅验证成功后才会写入本机钥匙串。",
            "Key input is masked; stored in macOS Keychain only after verification."
        )
    }

    public static func usageGuideHeadline(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "使用说明：先在终端登录对应工具 → 选择对应标签 → 点击「刷新」",
            "Quick Guide: Sign in via Terminal → Select tab → Click Refresh"
        )
    }

    public static func usageGuideItems(_ language: ResolvedLanguage? = nil) -> [(title: String, detail: String)] {
        let lang = current(language)
        return [
            (
                lang.pick("AGY（Antigravity）", "AGY (Antigravity)"),
                lang.pick(
                    "终端运行 agy acp --login（或 agy）完成浏览器 Google 登录，自动复用本机登录态，无需手动复制 OAuth token，也无需填写 Gemini 凭据。旧版升级后若缺少 AGY 标签，点击上方「添加模型厂商 → 添加 AGY」并切回面板选择 AGY 即可。",
                    "Run agy acp --login (or agy) in Terminal to sign in with Google. Local auth is reused automatically without copying OAuth tokens or Gemini credentials. If missing after upgrade, use Add Provider → Add AGY."
                )
            ),
            (
                lang.pick("Gemini（Gemini CLI / Code Assist）", "Gemini (Gemini CLI / Code Assist)"),
                lang.pick(
                    "终端运行 gemini 并选择浏览器 Google 登录，自动复用 ~/.gemini/oauth_creds.json，通常无需手动 token；点击上方 Gemini 行可展开可选高级手动覆盖（勿填 API Key）。",
                    "Run gemini in Terminal and sign in with Google. Reuses ~/.gemini/oauth_creds.json automatically. Click the Gemini row above for optional manual override (do not enter an API Key)."
                )
            ),
            (
                "Codex",
                lang.pick(
                    "先在终端运行 codex 登录并使用，以生成实时配额会话或本地记录。",
                    "Run codex in Terminal to sign in and generate live quota sessions or local usage logs."
                )
            ),
            (
                "OpenCode",
                lang.pick(
                    "当前为预留标签，原生用量探针尚未接入（无需在 UsageLens 填写 token）；如暂不需要，可点击上方 OpenCode 右侧「-」按钮移除。",
                    "Reserved tab; native usage probe is not yet integrated (no token required). Click '-' next to OpenCode above to hide it."
                )
            ),
            (
                "DeepSeek",
                lang.pick(
                    "查询官方余额需点击上方 DeepSeek 行验证并保存 API Key；本地花费为估算值，缺少记录时不保证有数值。",
                    "Click the DeepSeek row above to verify and save your API Key for official balance. Local spend is estimated from local logs."
                )
            ),
        ]
    }

    public static func geminiLocalAutoReuseSummary(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "推荐：在终端运行 gemini 并选择浏览器 Google 登录，UsageLens 将自动只读复用 ~/.gemini/oauth_creds.json，通常无需手动寻找 OAuth token。",
            "Recommended: run gemini in Terminal and sign in with Google. UsageLens reuses ~/.gemini/oauth_creds.json read-only without manual OAuth tokens."
        )
    }

    public static func geminiManualOverrideHeading(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "可选高级手动覆盖（优先级高于本机 CLI，勿填入 API Key）",
            "Optional Manual Override (overrides local CLI; do not enter API Key)"
        )
    }

    public static func geminiManualOverrideCaption(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "仅在需要覆盖本机 Gemini CLI 账号时填写邮箱、OAuth Access Token 及可选 Google Cloud Project ID；不要填入 Gemini API Key。令牌全程以掩码输入，仅验证成功后写入本机钥匙串。",
            "Only fill email, OAuth Access Token, and optional Google Cloud Project ID if overriding local Gemini CLI. Do not enter a Gemini API Key. Saved to Keychain only after verification."
        )
    }

    public static func geminiEmailPlaceholder(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("Gemini 账号邮箱（例如 user@gmail.com）", "Gemini email (e.g. user@gmail.com)")
    }

    public static func geminiTokenPlaceholder(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("粘贴 Gemini OAuth Token（勿填 API Key）", "Paste Gemini OAuth Token (not API Key)")
    }

    public static func geminiProjectIDPlaceholder(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("Google Cloud 项目 ID（可选，留空自动发现）", "Google Cloud Project ID (optional)")
    }

    public static func geminiAccountSectionTitle(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("\(name) 账号（Gemini CLI / Code Assist）", "\(name) Account (Gemini CLI / Code Assist)")
    }

    public static func geminiManualOverrideActive(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已启用手动高级覆盖（优先于本机 CLI）", "Manual override active (overrides local CLI)")
    }

    public static func savedAccountAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已保存的 \(name) 账号", "Saved \(name) account")
    }

    public static func savedAccessTokenAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已保存的 \(name) 访问令牌", "Saved \(name) access token")
    }

    public static func geminiManualDeleteCaption(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "已保存的账号与访问令牌均以掩码显示，不会读取或显示明文；删除后将恢复自动复用本机 ~/.gemini/oauth_creds.json。",
            "Saved account and token are masked. Deleting restores automatic reuse of ~/.gemini/oauth_creds.json."
        )
    }

    public static func geminiLocalCLIActive(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已自动复用本机 Gemini CLI 登录态", "Automatically reusing local Gemini CLI auth")
    }

    public static func localReusedAccountAccessibility(_ name: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("本机复用的 \(name) 账号", "Locally reused \(name) account")
    }

    public static func geminiLocalCLICaption(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick(
            "正在只读复用本机 ~/.gemini/oauth_creds.json，通常无需手动填写 token；如需覆盖，可使用下方可选高级配置。",
            "Reusing ~/.gemini/oauth_creds.json read-only. Use the optional manual override below only if needed."
        )
    }

    public static func verificationFailed(_ message: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("验证失败：\(message)", "Verification failed: \(message)")
    }

    public static func saveFailed(_ message: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("保存失败：\(message)", "Save failed: \(message)")
    }

    public static func deletedFromKeychain(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已从钥匙串删除。", "Deleted from Keychain.")
    }

    public static func deleteFailed(_ message: String, _ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("删除失败：\(message)", "Delete failed: \(message)")
    }

    public static func verifiedAndSavedToKeychain(_ language: ResolvedLanguage? = nil) -> String {
        current(language).pick("已验证并保存到钥匙串。", "Verified and saved to Keychain.")
    }

    public static func statusIsFailure(_ text: String) -> Bool {
        text.contains("失败") || text.localizedCaseInsensitiveContains("failed")
    }
}
