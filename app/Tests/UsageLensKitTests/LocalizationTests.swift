import Foundation
import XCTest
@testable import UsageLensKit

final class LocalizationTests: XCTestCase {
    private var previousLanguage: String?

    override func setUp() {
        super.setUp()
        previousLanguage = UserDefaults.standard.string(forKey: AppLanguage.userDefaultsKey)
        UserDefaults.standard.removeObject(forKey: AppLanguage.userDefaultsKey)
    }

    override func tearDown() {
        if let previousLanguage {
            UserDefaults.standard.set(previousLanguage, forKey: AppLanguage.userDefaultsKey)
        } else {
            UserDefaults.standard.removeObject(forKey: AppLanguage.userDefaultsKey)
        }
        super.tearDown()
    }

    func testAppLanguageResolutionForSystemAndExplicitSelections() {
        XCTAssertEqual(AppLanguage.system.resolve(preferredLanguages: ["zh-Hans-CN", "en-US"]), .zhHans)
        XCTAssertEqual(AppLanguage.system.resolve(preferredLanguages: ["zh-Hant-TW"]), .zhHans)
        XCTAssertEqual(AppLanguage.system.resolve(preferredLanguages: ["en-US", "zh-Hans-CN"]), .en)
        XCTAssertEqual(AppLanguage.system.resolve(preferredLanguages: ["ja-JP"]), .en)
        XCTAssertEqual(AppLanguage.system.resolve(preferredLanguages: []), .en)

        XCTAssertEqual(AppLanguage.zhHans.resolve(preferredLanguages: ["en-US"]), .zhHans)
        XCTAssertEqual(AppLanguage.en.resolve(preferredLanguages: ["zh-Hans-CN"]), .en)
    }

    func testUserDefaultsPersistenceAndDynamicSwitching() {
        UserDefaults.standard.set(AppLanguage.zhHans.rawValue, forKey: AppLanguage.userDefaultsKey)
        XCTAssertEqual(AppLanguage.current, .zhHans)
        XCTAssertEqual(L10n.current(), .zhHans)
        XCTAssertEqual(L10n.refreshLabel(), "刷新")
        XCTAssertEqual(L10n.settingsHeading(), "配置")

        UserDefaults.standard.set(AppLanguage.en.rawValue, forKey: AppLanguage.userDefaultsKey)
        XCTAssertEqual(AppLanguage.current, .en)
        XCTAssertEqual(L10n.current(), .en)
        XCTAssertEqual(L10n.refreshLabel(), "Refresh")
        XCTAssertEqual(L10n.settingsHeading(), "Settings")

        UserDefaults.standard.set("invalid-lang", forKey: AppLanguage.userDefaultsKey)
        XCTAssertEqual(AppLanguage.current, .system)
    }

    func testUsageFormatBilingualOutputs() {
        let now = Date(timeIntervalSince1970: 1_763_800_000)

        // Percent & used text
        XCTAssertEqual(UsageFormat.percent(nil, language: .en), "Unknown")
        XCTAssertEqual(UsageFormat.percent(nil, language: .zhHans), "未知")
        XCTAssertEqual(UsageFormat.usedText(42, language: .en), "42% used")
        XCTAssertEqual(UsageFormat.usedText(42, language: .zhHans), "已用 42%")

        // Reset countdown
        XCTAssertEqual(
            UsageFormat.resetCountdown(until: now.addingTimeInterval(2 * 3600 + 13 * 60), now: now, language: .en),
            "Resets in 2h 13m"
        )
        XCTAssertEqual(
            UsageFormat.resetCountdown(until: now.addingTimeInterval(2 * 3600 + 13 * 60), now: now, language: .zhHans),
            "2 小时 13 分后重置"
        )
        XCTAssertEqual(
            UsageFormat.resetCountdown(until: now.addingTimeInterval(-10), now: now, language: .en),
            "Window expired"
        )
        XCTAssertEqual(
            UsageFormat.resetCountdown(until: now.addingTimeInterval(-10), now: now, language: .zhHans),
            "窗口已过期"
        )

        // Data age & stale / expired messages
        let twoHoursAgo = now.addingTimeInterval(-2 * 3600)
        XCTAssertEqual(UsageFormat.dataAgeText(from: twoHoursAgo, now: now, language: .en), "2h ago")
        XCTAssertEqual(UsageFormat.dataAgeText(from: twoHoursAgo, now: now, language: .zhHans), "2 小时前")
        XCTAssertEqual(UsageFormat.expiredMessage(observedAt: twoHoursAgo, now: now, language: .en), "Window expired (data 2h ago)")
        XCTAssertEqual(UsageFormat.expiredMessage(observedAt: twoHoursAgo, now: now, language: .zhHans), "窗口已过期（数据 2 小时前）")
        XCTAssertEqual(UsageFormat.staleMessage(observedAt: twoHoursAgo, now: now, language: .en), "Data from 2h ago")
        XCTAssertEqual(UsageFormat.staleMessage(observedAt: twoHoursAgo, now: now, language: .zhHans), "数据来自 2 小时前")

        // Updated text & clock
        XCTAssertEqual(UsageFormat.updatedText(at: nil, now: now, language: .en), "Not updated yet")
        XCTAssertEqual(UsageFormat.updatedText(at: nil, now: now, language: .zhHans), "尚未更新")
        XCTAssertEqual(UsageFormat.updatedText(at: now.addingTimeInterval(-180), now: now, language: .en), "Updated 3m ago")
        XCTAssertEqual(UsageFormat.updatedText(at: now.addingTimeInterval(-180), now: now, language: .zhHans), "3 分钟前更新")
        let utc = TimeZone(secondsFromGMT: 0)!
        XCTAssertTrue(UsageFormat.updatedClockText(at: now, timeZone: utc, language: .en).hasPrefix("Updated "))
        XCTAssertTrue(UsageFormat.updatedClockText(at: now, timeZone: utc, language: .zhHans).hasSuffix(" 更新"))

        // Source, basis, window label & token count
        XCTAssertEqual(UsageFormat.sourceLabel("official", language: .en), "Official")
        XCTAssertEqual(UsageFormat.sourceLabel("official", language: .zhHans), "官方")
        XCTAssertEqual(UsageFormat.sourceLabel("estimate", language: .en), "Estimate")
        XCTAssertEqual(UsageFormat.sourceLabel("estimate", language: .zhHans), "估算")
        XCTAssertEqual(UsageFormat.basisLabel("server", language: .en), "Server")
        XCTAssertEqual(UsageFormat.basisLabel("server", language: .zhHans), "服务端")
        XCTAssertEqual(UsageFormat.basisLabel("local", language: .en), "Local")
        XCTAssertEqual(UsageFormat.basisLabel("local", language: .zhHans), "本地推导")

        let win5h = ProbeWindow(id: "5h", label: "5 小时", usedPercent: 10)
        let win7d = ProbeWindow(id: "7d", label: "7 天", usedPercent: 20)
        XCTAssertEqual(UsageFormat.windowLabel(win5h, language: .en), "5 Hours")
        XCTAssertEqual(UsageFormat.windowLabel(win5h, language: .zhHans), "5 小时")
        XCTAssertEqual(UsageFormat.windowLabel(win7d, language: .en), "7 Days")
        XCTAssertEqual(UsageFormat.windowLabel(win7d, language: .zhHans), "7 天")

        XCTAssertEqual(UsageFormat.tokenCount(nil, language: .en), "Unknown")
        XCTAssertEqual(UsageFormat.tokenCount(nil, language: .zhHans), "未知")
        XCTAssertEqual(UsageFormat.tokenCount(12_345, language: .en), "12,345")
    }

    func testStatusIsFailureAndThemeTitles() {
        XCTAssertTrue(L10n.statusIsFailure("Verification failed: HTTP 401"))
        XCTAssertTrue(L10n.statusIsFailure("验证失败：HTTP 401"))
        XCTAssertFalse(L10n.statusIsFailure("Verified and saved to Keychain."))
        XCTAssertFalse(L10n.statusIsFailure("已验证并保存到钥匙串。"))

        XCTAssertEqual(L10n.themeTitle("tech", .en), "Cyber Tech")
        XCTAssertEqual(L10n.themeTitle("tech", .zhHans), "科技感")
        XCTAssertEqual(L10n.themeTitle("anime", .en), "Pastel Anime")
        XCTAssertEqual(L10n.themeTitle("anime", .zhHans), "二次元")
        XCTAssertEqual(L10n.themeTitle("system", .en), "Follow System")
        XCTAssertEqual(L10n.themeTitle("system", .zhHans), "跟随系统")
    }
}
