import SwiftUI
import UsageLensKit

/// 配置页：外观主题、模型厂商与登录后启动选项。
public struct SettingsPanelView: View {
    @ObservedObject public var launchAtLogin: LaunchAtLoginManager
    @Environment(\.displayScaleMetrics) private var metrics
    @Environment(\.colorScheme) private var systemColorScheme
    @AppStorage("usageLens.providers") private var storedProviderIDs = ProviderCatalog.defaultActiveIDs.joined(separator: ",")
    @AppStorage("usageLens.theme") private var themeRawValue = UsageLensTheme.system.rawValue
    @AppStorage(AppLanguage.userDefaultsKey) private var languageRawValue = AppLanguage.system.rawValue
    @ObservedObject private var languageSignal = LanguageChangeSignal.shared
    @State private var expandedCredentialProviderID: String?
    @State private var apiKeyDraft = ""
    @State private var hasSavedAPIKey: Bool
    @State private var apiKeyStatus: String?
    @State private var isVerifyingAPIKey = false

    @State private var geminiEmailDraft = ""
    @State private var geminiTokenDraft = ""
    @State private var geminiProjectIDDraft = ""
    @State private var geminiCredentialSource: GeminiCredentialSource
    @State private var geminiAccountStatus: String?
    @State private var isVerifyingGeminiAccount = false

    private let onAPIKeyChange: () -> Void
    private let onCredentialChange: ((Provider) -> Void)?

    public init(
        launchAtLogin: LaunchAtLoginManager,
        hasSavedAPIKey: Bool? = nil,
        savedGeminiAccountEmail: String?? = nil,
        geminiCredentialSource: GeminiCredentialSource? = nil,
        initialExpandedProviderID: String? = nil,
        onCredentialChange: ((Provider) -> Void)? = nil,
        onAPIKeyChange: @escaping () -> Void = {}
    ) {
        self.launchAtLogin = launchAtLogin
        _hasSavedAPIKey = State(initialValue: hasSavedAPIKey ?? DeepSeekAPIKeyStore.hasSavedKey)
        let resolvedGeminiSource: GeminiCredentialSource
        if let explicitSource = geminiCredentialSource {
            resolvedGeminiSource = explicitSource
        } else if let override = savedGeminiAccountEmail {
            if let email = override {
                resolvedGeminiSource = .manualKeychain(email: email)
            } else {
                resolvedGeminiSource = .unconfigured
            }
        } else if hasSavedAPIKey != nil {
            resolvedGeminiSource = .unconfigured
        } else {
            resolvedGeminiSource = GeminiAccountStore.credentialSource()
        }
        _geminiCredentialSource = State(initialValue: resolvedGeminiSource)
        _expandedCredentialProviderID = State(initialValue: initialExpandedProviderID)
        self.onCredentialChange = onCredentialChange
        self.onAPIKeyChange = onAPIKeyChange
    }

    public var body: some View {
        let _ = languageRawValue
        let _ = languageSignal.revision
        let dotSize = metrics.scaledDimension(13, minimum: 10)
        ScrollView {
          VStack(alignment: .leading, spacing: metrics.scaledSpacing(16)) {
            Text(L10n.settingsHeading())
                .font(metrics.font(17, weight: .semibold))

            VStack(alignment: .leading, spacing: metrics.scaledSpacing(8)) {
                Text(L10n.themeSectionHeading())
                    .font(metrics.font(13, weight: .semibold))
                ForEach(UsageLensTheme.allCases) { theme in
                    Button {
                        themeRawValue = theme.rawValue
                    } label: {
                        HStack(spacing: metrics.scaledSpacing(9)) {
                            Circle()
                                .fill(theme.accent)
                                .frame(width: dotSize, height: dotSize)
                            VStack(alignment: .leading, spacing: metrics.scaledSpacing(2)) {
                                Text(theme.title).font(metrics.font(11, weight: .semibold))
                                Text(theme.subtitle).font(metrics.font(9)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if theme.rawValue == themeRawValue {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(metrics.font(13))
                                    .foregroundStyle(theme.accent)
                            }
                        }
                        .padding(metrics.scaledSpacing(8))
                        .background(RoundedRectangle(cornerRadius: metrics.scaledSpacing(9)).fill(theme.cardSurface))
                    }
                    .buttonStyle(.plain)
                    .environment(\.colorScheme, theme.colorScheme ?? systemColorScheme)
                }
            }

            VStack(alignment: .leading, spacing: metrics.scaledSpacing(8)) {
                Text(L10n.languageSectionTitle())
                    .font(metrics.font(13, weight: .semibold))
                Picker(L10n.languageSectionTitle(), selection: $languageRawValue) {
                    ForEach(AppLanguage.allCases) { option in
                        Text(L10n.languageOptionTitle(option)).tag(option.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Toggle(L10n.launchAtLoginToggle(), isOn: Binding(
                get: { launchAtLogin.isEnabled },
                set: { launchAtLogin.setEnabled($0) }
            ))
            .font(metrics.font(13))
            .toggleStyle(.switch)

            Text(L10n.launchAtLoginCaption())
                .font(metrics.font(11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let error = launchAtLogin.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(metrics.font(11))
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(L10n.providersSectionHeading())
                .font(metrics.font(13, weight: .semibold))

            VStack(spacing: metrics.scaledSpacing(5)) {
                ForEach(activeProviders) { provider in
                    HStack(spacing: metrics.scaledSpacing(8)) {
                        Button {
                            if provider.requiresCredentials {
                                expandedCredentialProviderID = expandedCredentialProviderID == provider.id ? nil : provider.id
                                apiKeyStatus = nil
                                geminiAccountStatus = nil
                            }
                        } label: {
                            HStack(spacing: metrics.scaledSpacing(8)) {
                                Image(systemName: "building.2.crop.circle")
                                    .font(metrics.font(13))
                                    .foregroundStyle(UsageLensTheme.current.accent)
                                Text(provider.displayName)
                                    .font(metrics.font(11, weight: .medium))
                                if provider.requiresAPIKey {
                                    Image(systemName: "key.fill")
                                        .font(metrics.font(10))
                                        .foregroundStyle(.secondary)
                                } else if provider.requiresAccount {
                                    Image(
                                        systemName: isGeminiCredentialActive
                                            ? "person.crop.circle.badge.checkmark"
                                            : "person.crop.circle"
                                    )
                                    .font(metrics.font(11))
                                    .foregroundStyle(isGeminiCredentialActive ? Color.green : Color.secondary)
                                }
                                Spacer(minLength: metrics.scaledSpacing(4))
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(!provider.requiresCredentials)
                        .accessibilityLabel(providerAccessibilityLabel(for: provider))
                        if provider.id != ProviderCatalog.codex.id {
                            Button(role: .destructive) {
                                setProviderEnabled(provider, enabled: false)
                            } label: {
                                Image(systemName: "minus.circle")
                                    .font(metrics.font(13))
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L10n.removeProviderAccessibility(provider.displayName))
                        }
                    }
                    .padding(.vertical, metrics.scaledSpacing(3))
                }
            }

            Menu {
                ForEach(addableProviders) { provider in
                    Button(L10n.addProviderMenuItem(provider.displayName)) {
                        setProviderEnabled(provider, enabled: true)
                    }
                }
            } label: {
                Label(L10n.addProviderLabel(), systemImage: "plus.circle")
                    .font(metrics.font(11, weight: .medium))
            }
            .disabled(addableProviders.isEmpty)

            Text(L10n.providersManagementCaption())
                .font(metrics.font(10))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)

            usageGuidanceSection

            if let provider = activeProviders.first(where: { $0.id == expandedCredentialProviderID && $0.requiresCredentials }) {
                Divider()
                if provider.requiresAPIKey {
                    apiKeySettings(for: provider)
                } else if provider.requiresAccount {
                    geminiAccountSettings(for: provider)
                }
            }
          }
          .padding(metrics.scaledSpacing(20))
        }
        .frame(
            width: metrics.settingsWindowSize.width,
            height: metrics.settingsWindowSize.height,
            alignment: .topLeading
        )
        .background(UsageLensTheme.current.panelBackground)
        .tint(UsageLensTheme.current.accent)
        .preferredColorScheme(UsageLensTheme.current.colorScheme)
    }

    private func providerAccessibilityLabel(for provider: Provider) -> String {
        if provider.requiresAPIKey {
            return L10n.configureAPIKeyAccessibility(provider.displayName)
        }
        if provider.requiresAccount {
            return L10n.configureAccountAccessibility(provider.displayName)
        }
        return provider.displayName
    }

    private var activeProviders: [Provider] {
        let ids = Set(storedProviderIDs.split(separator: ",").map(String.init))
        let providers = ProviderCatalog.available.filter { ids.contains($0.id) }
        return providers.isEmpty ? [ProviderCatalog.codex] : providers
    }

    private var addableProviders: [Provider] {
        let activeIDs = Set(activeProviders.map(\.id))
        return ProviderCatalog.available.filter { !activeIDs.contains($0.id) }
    }

    private func setProviderEnabled(_ provider: Provider, enabled: Bool) {
        var ids = activeProviders.map(\.id)
        if enabled, !ids.contains(provider.id) {
            ids.append(provider.id)
        } else if !enabled, provider.id != ProviderCatalog.codex.id {
            ids.removeAll { $0 == provider.id }
        }
        storedProviderIDs = ids.joined(separator: ",")
        if !enabled, expandedCredentialProviderID == provider.id {
            expandedCredentialProviderID = nil
        }
    }

    private var trimmedAPIKey: String {
        apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedGeminiEmail: String {
        geminiEmailDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedGeminiToken: String {
        geminiTokenDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedGeminiProjectID: String {
        geminiProjectIDDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @ViewBuilder
    private func apiKeySettings(for provider: Provider) -> some View {
        VStack(alignment: .leading, spacing: metrics.scaledSpacing(8)) {
            Text("\(provider.displayName) API Key")
                .font(metrics.font(13, weight: .semibold))

            if hasSavedAPIKey {
                // 从钥匙串读取的密钥永不回填到 UI；只表明已有密钥并允许删除。
                TextField("", text: .constant("****************"))
                    .font(metrics.font(12))
                    .textFieldStyle(.roundedBorder)
                    .disabled(true)
                    .accessibilityLabel(L10n.savedAPIKeyAccessibility(provider.displayName))

                HStack(spacing: metrics.scaledSpacing(8)) {
                    Button(L10n.deleteButton(), role: .destructive, action: deleteAPIKey)
                        .font(metrics.font(12))
                    Spacer(minLength: 0)
                }
                Text(L10n.savedKeyMaskedCaption())
                    .font(metrics.font(10))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                SecureField(
                    L10n.pasteAPIKeyPlaceholder(provider.displayName),
                    text: $apiKeyDraft
                )
                .font(metrics.font(12))
                .textFieldStyle(.roundedBorder)
                .onSubmit(saveAPIKey)

                HStack(spacing: metrics.scaledSpacing(8)) {
                    Button(isVerifyingAPIKey ? L10n.verifyingButton() : L10n.verifyAndSaveButton(), action: saveAPIKey)
                        .font(metrics.font(12))
                        .disabled(trimmedAPIKey.isEmpty || isVerifyingAPIKey)
                    Spacer(minLength: 0)
                }
                Text(L10n.apiKeyInputCaption())
                    .font(metrics.font(10))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let apiKeyStatus {
                Text(apiKeyStatus)
                    .font(metrics.font(10))
                    .foregroundStyle(L10n.statusIsFailure(apiKeyStatus) ? .orange : .green)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    internal static var usageGuideHeadline: String { L10n.usageGuideHeadline() }
    internal static var usageGuideItems: [(title: String, detail: String)] { L10n.usageGuideItems() }

    internal static var geminiLocalAutoReuseSummary: String {
        L10n.geminiLocalAutoReuseSummary()
    }
    internal static var geminiManualOverrideHeading: String {
        L10n.geminiManualOverrideHeading()
    }
    internal static var geminiManualOverrideCaption: String {
        L10n.geminiManualOverrideCaption()
    }

    @ViewBuilder
    private var usageGuidanceSection: some View {
        VStack(alignment: .leading, spacing: metrics.scaledSpacing(6)) {
            Text(Self.usageGuideHeadline)
                .font(metrics.font(10.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(Self.usageGuideItems, id: \.title) { item in
                VStack(alignment: .leading, spacing: metrics.scaledSpacing(1.5)) {
                    Text(item.title)
                        .font(metrics.font(10, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(item.detail)
                        .font(metrics.font(9.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(metrics.scaledSpacing(9))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: metrics.scaledSpacing(8), style: .continuous)
                .fill(Color.primary.opacity(0.04))
        )
    }

    private var isGeminiCredentialActive: Bool {
        switch geminiCredentialSource {
        case .manualKeychain, .localCLI:
            return true
        case .unconfigured:
            return false
        }
    }

    @ViewBuilder
    private func geminiManualConfigForm(caption: String) -> some View {
        Text(Self.geminiManualOverrideHeading)
            .font(metrics.font(10.5, weight: .medium))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

        TextField(
            L10n.geminiEmailPlaceholder(),
            text: $geminiEmailDraft
        )
        .font(metrics.font(12))
        .textFieldStyle(.roundedBorder)

        SecureField(
            L10n.geminiTokenPlaceholder(),
            text: $geminiTokenDraft
        )
        .font(metrics.font(12))
        .textFieldStyle(.roundedBorder)
        .onSubmit(saveGeminiAccount)

        TextField(
            L10n.geminiProjectIDPlaceholder(),
            text: $geminiProjectIDDraft
        )
        .font(metrics.font(12))
        .textFieldStyle(.roundedBorder)

        HStack(spacing: metrics.scaledSpacing(8)) {
            Button(isVerifyingGeminiAccount ? L10n.verifyingButton() : L10n.verifyAndSaveButton(), action: saveGeminiAccount)
                .font(metrics.font(12))
                .disabled(trimmedGeminiEmail.isEmpty || trimmedGeminiToken.isEmpty || isVerifyingGeminiAccount)
            Spacer(minLength: 0)
        }
        Text(caption)
            .font(metrics.font(10))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func geminiAccountSettings(for provider: Provider) -> some View {
        VStack(alignment: .leading, spacing: metrics.scaledSpacing(8)) {
            Text(L10n.geminiAccountSectionTitle(provider.displayName))
                .font(metrics.font(13, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)

            switch geminiCredentialSource {
            case .manualKeychain(let email):
                Label(L10n.geminiManualOverrideActive(), systemImage: "checkmark.circle.fill")
                    .font(metrics.font(10, weight: .medium))
                    .foregroundStyle(.green)
                    .fixedSize(horizontal: false, vertical: true)

                TextField("", text: .constant(UsageFormat.maskedAccountLabel(email) ?? "*****"))
                    .font(metrics.font(12))
                    .textFieldStyle(.roundedBorder)
                    .disabled(true)
                    .accessibilityLabel(L10n.savedAccountAccessibility(provider.displayName))

                TextField("", text: .constant("****************"))
                    .font(metrics.font(12))
                    .textFieldStyle(.roundedBorder)
                    .disabled(true)
                    .accessibilityLabel(L10n.savedAccessTokenAccessibility(provider.displayName))

                HStack(spacing: metrics.scaledSpacing(8)) {
                    Button(L10n.deleteButton(), role: .destructive, action: deleteGeminiAccount)
                        .font(metrics.font(12))
                    Spacer(minLength: 0)
                }
                Text(L10n.geminiManualDeleteCaption())
                    .font(metrics.font(10))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

            case .localCLI(let email):
                Label(L10n.geminiLocalCLIActive(), systemImage: "checkmark.circle.fill")
                    .font(metrics.font(10, weight: .medium))
                    .foregroundStyle(.green)
                    .fixedSize(horizontal: false, vertical: true)

                if let maskedEmail = UsageFormat.maskedAccountLabel(email) {
                    TextField("", text: .constant(maskedEmail))
                        .font(metrics.font(12))
                        .textFieldStyle(.roundedBorder)
                        .disabled(true)
                        .accessibilityLabel(L10n.localReusedAccountAccessibility(provider.displayName))
                }

                Text(L10n.geminiLocalCLICaption())
                    .font(metrics.font(10))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                geminiManualConfigForm(
                    caption: Self.geminiManualOverrideCaption
                )

            case .unconfigured:
                Text(Self.geminiLocalAutoReuseSummary)
                    .font(metrics.font(10.5))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                geminiManualConfigForm(
                    caption: Self.geminiManualOverrideCaption
                )
            }

            if let geminiAccountStatus {
                Text(geminiAccountStatus)
                    .font(metrics.font(10))
                    .foregroundStyle(L10n.statusIsFailure(geminiAccountStatus) ? .orange : .green)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func saveAPIKey() {
        let candidate = trimmedAPIKey
        guard !candidate.isEmpty, !isVerifyingAPIKey else { return }
        isVerifyingAPIKey = true
        apiKeyStatus = nil
        Task { @MainActor in
            if let message = await DeepSeekAPIKeyStore.validationMessage(for: candidate) {
                isVerifyingAPIKey = false
                apiKeyStatus = L10n.verificationFailed(message)
                return
            }
            do {
                try DeepSeekAPIKeyStore.save(candidate)
                hasSavedAPIKey = true
                apiKeyDraft = ""
                expandedCredentialProviderID = nil
                apiKeyStatus = nil
                notifyCredentialChange(for: ProviderCatalog.deepseek)
            } catch {
                apiKeyStatus = L10n.saveFailed(error.localizedDescription)
            }
            isVerifyingAPIKey = false
        }
    }

    private func deleteAPIKey() {
        do {
            try DeepSeekAPIKeyStore.delete()
            hasSavedAPIKey = false
            apiKeyDraft = ""
            expandedCredentialProviderID = ProviderCatalog.deepseek.id
            apiKeyStatus = L10n.deletedFromKeychain()
            notifyCredentialChange(for: ProviderCatalog.deepseek)
        } catch {
            apiKeyStatus = L10n.deleteFailed(error.localizedDescription)
        }
    }

    private func saveGeminiAccount() {
        let email = trimmedGeminiEmail
        let token = trimmedGeminiToken
        let projectID = trimmedGeminiProjectID.isEmpty ? nil : trimmedGeminiProjectID
        guard !email.isEmpty, !token.isEmpty, !isVerifyingGeminiAccount else { return }
        isVerifyingGeminiAccount = true
        geminiAccountStatus = nil
        Task { @MainActor in
            if let message = await GeminiAccountStore.validationMessage(
                email: email,
                accessToken: token,
                projectID: projectID
            ) {
                isVerifyingGeminiAccount = false
                geminiAccountStatus = L10n.verificationFailed(message)
                return
            }
            do {
                try GeminiAccountStore.save(email: email, accessToken: token, projectID: projectID)
                geminiCredentialSource = .manualKeychain(email: email)
                geminiEmailDraft = ""
                geminiTokenDraft = ""
                geminiProjectIDDraft = ""
                geminiAccountStatus = L10n.verifiedAndSavedToKeychain()
                notifyCredentialChange(for: ProviderCatalog.gemini)
            } catch {
                geminiAccountStatus = L10n.saveFailed(error.localizedDescription)
            }
            isVerifyingGeminiAccount = false
        }
    }

    private func deleteGeminiAccount() {
        do {
            try GeminiAccountStore.delete()
            geminiCredentialSource = GeminiAccountStore.credentialSource()
            geminiEmailDraft = ""
            geminiTokenDraft = ""
            geminiProjectIDDraft = ""
            expandedCredentialProviderID = ProviderCatalog.gemini.id
            geminiAccountStatus = L10n.deletedFromKeychain()
            notifyCredentialChange(for: ProviderCatalog.gemini)
        } catch {
            geminiAccountStatus = L10n.deleteFailed(error.localizedDescription)
        }
    }

    private func notifyCredentialChange(for provider: Provider) {
        onCredentialChange?(provider)
        onAPIKeyChange()
    }
}
