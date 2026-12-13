import Foundation

public enum UsageFormat {
    public static func tokenCount(_ value: Int?, language: ResolvedLanguage? = nil) -> String {
        guard let value else { return L10n.unknown(language) }
        return value.formatted(.number.grouping(.automatic))
    }

    /// 33%；nil 一律「未知」，绝不显示 0%。
    /// 有真实用量但不足 1% 时给一位小数，避免把「0.4%」说成「0%」。
    public static func percent(_ value: Double?, language: ResolvedLanguage? = nil) -> String {
        guard let value, value.isFinite else { return L10n.unknown(language) }
        let clamped = min(max(value, 0), 100)
        if clamped > 0, clamped < 1 {
            return String(format: "%.1f%%", clamped)
        }
        return "\(Int(clamped.rounded()))%"
    }

    /// 「已用 33%」/「未知」。
    public static func usedText(_ value: Double?, language: ResolvedLanguage? = nil) -> String {
        guard let value, value.isFinite else { return L10n.unknown(language) }
        return L10n.usedPercentText(percent(value, language: language), language)
    }

    /// 0…1 的进度比例；nil = 未知，UI 不画填充。
    public static func fraction(_ value: Double?) -> Double? {
        guard let value, value.isFinite else { return nil }
        return min(max(value / 100, 0), 1)
    }

    /// 「2 小时 13 分后重置」/「45 分后重置」/「已过重置时间」。
    public static func resetCountdown(until date: Date?, now: Date = Date(), language: ResolvedLanguage? = nil) -> String? {
        guard let date else { return nil }
        let seconds = date.timeIntervalSince(now)
        guard seconds.isFinite else { return nil }
        if seconds <= 0 { return L10n.windowExpired(language) }
        guard let rawMinutes = NativeProbeSupport.checkedInt(fromTruncating: (seconds / 60).rounded(.up)) else {
            return nil
        }
        let minutes = max(1, rawMinutes)
        if minutes < 60 { return L10n.resetsInMinutes(minutes, language) }
        if minutes < 24 * 60 {
            let hours = minutes / 60
            let remainder = minutes % 60
            return remainder == 0
                ? L10n.resetsInHours(hours, language)
                : L10n.resetsInHoursMinutes(hours, remainder, language)
        }
        let days = minutes / (24 * 60)
        let hours = (minutes % (24 * 60)) / 60
        return L10n.resetsInDaysHours(days, hours, language)
    }

    /// 「刚刚」/「3 小时前」/「5 天前」；nil = 不知道数据时间。
    public static func dataAgeText(from date: Date?, now: Date = Date(), language: ResolvedLanguage? = nil) -> String? {
        guard let date else { return nil }
        let rawSeconds = max(0, now.timeIntervalSince(date))
        guard let seconds = NativeProbeSupport.checkedInt(fromTruncating: rawSeconds) else {
            return L10n.longAgo(language)
        }
        if seconds < 3600 { return L10n.justNow(language) }
        if seconds < 86_400 { return L10n.hoursAgo(seconds / 3600, language) }
        return L10n.daysAgo(seconds / 86_400, language)
    }

    /// expired 窗口的说明文案：不显示倒计时，只说明数据有多旧。
    public static func expiredMessage(observedAt: Date?, now: Date = Date(), language: ResolvedLanguage? = nil) -> String {
        guard let age = dataAgeText(from: observedAt, now: now, language: language) else {
            return L10n.windowExpired(language)
        }
        return L10n.expiredWithAge(age, language)
    }

    /// stale 数据的说明文案。
    public static func staleMessage(observedAt: Date?, now: Date = Date(), language: ResolvedLanguage? = nil) -> String {
        guard let age = dataAgeText(from: observedAt, now: now, language: language) else {
            return L10n.dataTimeUnknown(language)
        }
        return L10n.dataFromAge(age, language)
    }

    /// 「刚刚更新」/「3 分钟前更新」/「2 小时前更新」。
    public static func updatedText(at date: Date?, now: Date = Date(), language: ResolvedLanguage? = nil) -> String {
        guard let date else { return L10n.notUpdatedYet(language) }
        let rawSeconds = max(0, now.timeIntervalSince(date))
        guard let seconds = NativeProbeSupport.checkedInt(fromTruncating: rawSeconds) else {
            return L10n.updatedLongAgo(language)
        }
        if seconds < 60 { return L10n.updatedJustNow(language) }
        if seconds < 3600 { return L10n.updatedMinutesAgo(seconds / 60, language) }
        if seconds < 86_400 { return L10n.updatedHoursAgo(seconds / 3600, language) }
        return L10n.updatedDaysAgo(seconds / 86_400, language)
    }

    public static func updatedClockText(at date: Date?, timeZone: TimeZone = .current, language: ResolvedLanguage? = nil) -> String {
        guard let date else { return L10n.notUpdatedYet(language) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.hour, .minute, .second], from: date)
        let hour = components.hour ?? 0
        let minute = components.minute ?? 0
        let second = components.second ?? 0
        let clock = String(format: "%02d:%02d:%02d", hour, minute, second)
        return L10n.updatedAtClock(clock, language)
    }

    /// `¥12.34` / `$0.42` / `12.34 EUR`。
    public static func money(_ amount: Double?, currency: String?) -> String? {
        guard let amount, amount.isFinite else { return nil }
        let formatted = String(format: "%.2f", amount)
        switch currency?.uppercased() {
        case "CNY", "RMB": return "¥\(formatted)"
        case "USD": return "$\(formatted)"
        case .some(let other) where !other.isEmpty: return "\(formatted) \(other)"
        default: return formatted
        }
    }

    /// `server` → 服务端；`local` → 本地推导。
    public static func basisLabel(_ basis: String?, language: ResolvedLanguage? = nil) -> String? {
        switch basis?.lowercased() {
        case "server": return L10n.basisServer(language)
        case "local": return L10n.basisLocal(language)
        case .some(let raw) where !raw.isEmpty: return raw
        default: return nil
        }
    }

    /// `official` → 官方；`estimate` → 估算；`local` → 本地统计。
    public static func sourceLabel(_ source: String?, language: ResolvedLanguage? = nil) -> String? {
        switch source?.lowercased() {
        case "official": return L10n.sourceOfficial(language)
        case "estimate": return L10n.sourceEstimate(language)
        case "local": return L10n.sourceLocal(language)
        case .some(let raw) where !raw.isEmpty: return raw
        default: return nil
        }
    }

    public static func windowLabel(_ window: ProbeWindow, language: ResolvedLanguage? = nil) -> String {
        L10n.localizedWindowLabel(id: window.id, rawLabel: window.label, language)
    }

    /// `plus` / `pro` → `Plus` / `Pro`。
    public static func planLabel(_ plan: String?) -> String? {
        guard let plan, !plan.isEmpty else { return nil }
        let normalized = plan.replacingOccurrences(of: "_", with: " ")
        return normalized
            .split(separator: " ")
            .map { String($0.prefix(1)).uppercased() + String($0.dropFirst()) }
            .joined(separator: " ")
    }

    public static func maskedAccountLabel(_ raw: String?) -> String? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        guard let atIndex = trimmed.lastIndex(of: "@") else {
            return "*****"
        }
        let localPart = trimmed[..<atIndex]
        let domainPart = trimmed[trimmed.index(after: atIndex)...]
        guard !localPart.isEmpty,
              !domainPart.isEmpty,
              domainPart.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
            return "*****"
        }
        return "*****@\(domainPart)"
    }
}
