import Foundation
import Observation

enum AppLanguage: String, CaseIterable, Identifiable {
    case chinese = "zh-Hans"
    case japanese = "ja"
    case english = "en"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .chinese: return "简体中文"
        case .japanese: return "日本語"
        case .english: return "English"
        }
    }

    var locale: Locale { Locale(identifier: rawValue) }

    static var systemDefault: AppLanguage {
        let preferred = Locale.preferredLanguages.first ?? "en"
        if preferred.hasPrefix("zh") { return .chinese }
        if preferred.hasPrefix("ja") { return .japanese }
        return .english
    }
}

enum LoginMessage {
    case usernameRequired
    case passwordRequired
    case invalidCredentials
    case networkUnavailable
    case serviceUnavailable
    case configurationMissing
}

@MainActor
@Observable
final class LoginViewModel {
    private static let languagePreferenceKey = "app.selectedLanguage"

    private let authenticationService: PlannerAuthenticationService

    var username = ""
    var password = ""
    var isLoading = false
    var isAuthenticated = false
    var message: LoginMessage?

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.languagePreferenceKey)
        }
    }

    init(authenticationService: PlannerAuthenticationService = PlannerAuthenticationService()) {
        self.authenticationService = authenticationService

        if let savedLanguage = UserDefaults.standard.string(forKey: Self.languagePreferenceKey),
           let language = AppLanguage(rawValue: savedLanguage) {
            self.language = language
        } else {
            self.language = AppLanguage.systemDefault
        }
    }

    var strings: LoginStrings {
        LoginStrings(appLanguage: language)
    }

    func signIn() async {
        guard !isLoading else { return }

        guard !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            message = .usernameRequired
            return
        }

        guard !password.isEmpty else {
            message = .passwordRequired
            return
        }

        message = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await authenticationService.signIn(username: username, password: password)
            password = ""
            isAuthenticated = true
        } catch let error as PlannerAuthenticationError {
            password = ""
            switch error {
            case .notConfigured:
                message = .configurationMissing
            case .invalidCredentials:
                message = .invalidCredentials
            case .networkUnavailable:
                message = .networkUnavailable
            case .serviceUnavailable:
                message = .serviceUnavailable
            }
        } catch {
            password = ""
            message = .serviceUnavailable
        }
    }

    func clearMessage() {
        message = nil
    }
}

struct LoginStrings {
    let appLanguage: AppLanguage

    var welcome: String {
        switch appLanguage {
        case .chinese: return "欢迎回来"
        case .japanese: return "おかえりなさい"
        case .english: return "Welcome Back"
        }
    }

    var description: String {
        switch appLanguage {
        case .chinese: return "登录后继续你的个人计划"
        case .japanese: return "ログインして自分のプランを続けましょう"
        case .english: return "Sign in to continue to your personal planner"
        }
    }

    var username: String {
        switch appLanguage {
        case .chinese: return "用户名"
        case .japanese: return "ユーザー名"
        case .english: return "Username"
        }
    }

    var usernamePlaceholder: String {
        switch appLanguage {
        case .chinese: return "请输入用户名"
        case .japanese: return "ユーザー名を入力してください"
        case .english: return "Enter username"
        }
    }

    var password: String {
        switch appLanguage {
        case .chinese: return "密码"
        case .japanese: return "パスワード"
        case .english: return "Password"
        }
    }

    var passwordPlaceholder: String {
        switch appLanguage {
        case .chinese: return "请输入密码"
        case .japanese: return "パスワードを入力してください"
        case .english: return "Enter password"
        }
    }

    var signIn: String {
        switch appLanguage {
        case .chinese: return "登录"
        case .japanese: return "ログイン"
        case .english: return "Sign In"
        }
    }

    var language: String {
        switch appLanguage {
        case .chinese: return "语言"
        case .japanese: return "言語"
        case .english: return "Language"
        }
    }

    var footer: String {
        switch appLanguage {
        case .chinese: return "慢慢计划 · 每一天都值得认真安排"
        case .japanese: return "慢慢計画 · 毎日を大切に計画しましょう"
        case .english: return "Daily Weekly Planner"
        }
    }

    func message(for message: LoginMessage) -> String {
        switch (appLanguage, message) {
        case (.chinese, .usernameRequired): return "请输入用户名。"
        case (.japanese, .usernameRequired): return "ユーザー名を入力してください。"
        case (.english, .usernameRequired): return "Please enter your username."
        case (.chinese, .passwordRequired): return "请输入密码。"
        case (.japanese, .passwordRequired): return "パスワードを入力してください。"
        case (.english, .passwordRequired): return "Please enter your password."
        case (.chinese, .invalidCredentials): return "用户名或密码不正确。"
        case (.japanese, .invalidCredentials): return "ユーザー名またはパスワードが正しくありません。"
        case (.english, .invalidCredentials): return "The username or password is incorrect."
        case (.chinese, .networkUnavailable): return "网络连接失败，请检查网络后重试。"
        case (.japanese, .networkUnavailable): return "ネットワークに接続できません。接続を確認して再試行してください。"
        case (.english, .networkUnavailable): return "Network connection failed. Check your connection and try again."
        case (.chinese, .serviceUnavailable): return "登录服务暂时不可用，请稍后重试。"
        case (.japanese, .serviceUnavailable): return "ログインサービスを利用できません。しばらくしてから再試行してください。"
        case (.english, .serviceUnavailable): return "The sign-in service is unavailable. Please try again later."
        case (.chinese, .configurationMissing): return "尚未配置云端连接信息，请先完成应用配置。"
        case (.japanese, .configurationMissing): return "クラウド接続設定がありません。アプリの設定を確認してください。"
        case (.english, .configurationMissing): return "Cloud connection is not configured. Check the app configuration."
        }
    }
}
