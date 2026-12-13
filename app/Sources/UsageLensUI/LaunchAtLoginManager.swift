import Foundation
import ServiceManagement
import UsageLensKit

/// 使用系统的登录项服务管理开机自启；不写 LaunchAgent，也不保存额外凭据或配置。
@MainActor
public final class LaunchAtLoginManager: ObservableObject {
    @Published public private(set) var isEnabled: Bool
    @Published public private(set) var errorMessage: String?

    public init() {
        isEnabled = SMAppService.mainApp.status == .enabled
        errorMessage = nil
    }

    public func toggle() {
        do {
            if isEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
            isEnabled = SMAppService.mainApp.status == .enabled
            errorMessage = isEnabled ? nil : L10n.launchAtLoginNotEnabled()
        } catch {
            errorMessage = L10n.launchAtLoginUpdateFailed(error.localizedDescription)
            isEnabled = SMAppService.mainApp.status == .enabled
        }
    }

    public func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        toggle()
    }

    public func dismissError() {
        errorMessage = nil
    }
}
