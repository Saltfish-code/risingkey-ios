import Foundation
import Combine

struct AccountDevice: Equatable, Identifiable {
    let id: String
    var name: String
    var current: Bool
    var lastActiveText: String
}

struct AccountProfile: Equatable {
    var name: String
    var maskedPhone: String
    var devices: [AccountDevice]
}

/// 登录与账号能力。正式实现待接入现有 `PresenceModel` 的易盾 + 短信登录链（见 `docs/handoff/`）；
/// 那之前预览与演示使用 `MockAccountService`。
@MainActor
protocol AccountServicing: AnyObject {
    /// 当前已恢复的登录资料；未登录或没有会话时为 nil。
    var currentProfile: AccountProfile? { get }
    func sendCode(phone: String) async throws
    func login(phone: String, code: String) async throws -> AccountProfile
    func logout() async
}

enum AccountError: LocalizedError {
    case invalidPhone
    case invalidCode
    case notSupported

    var errorDescription: String? {
        switch self {
        case .invalidPhone: return "请输入正确的 11 位手机号"
        case .invalidCode: return "请输入 6 位短信验证码"
        case .notSupported: return "当前版本未接入真实登录"
        }
    }
}

@MainActor
final class MockAccountService: AccountServicing {
    var loggedInProfile: AccountProfile?

    init(initialProfile: AccountProfile? = AccountProfile(name: "R7 车主", maskedPhone: "138****8826",
                                                          devices: [AccountDevice(id: "dev_1", name: "iPhone 17", current: true, lastActiveText: "刚刚")])) {
        loggedInProfile = initialProfile
    }

    var currentProfile: AccountProfile? { loggedInProfile }

    func sendCode(phone: String) async throws {
        guard phone.count == 11, phone.hasPrefix("1") else { throw AccountError.invalidPhone }
        try? await Task.sleep(nanoseconds: 350_000_000)
    }

    func login(phone: String, code: String) async throws -> AccountProfile {
        guard phone.count == 11, phone.hasPrefix("1") else { throw AccountError.invalidPhone }
        guard code.count == 6, code.allSatisfy({ $0.isNumber }) else { throw AccountError.invalidCode }
        try? await Task.sleep(nanoseconds: 450_000_000)
        let masked = String(phone.prefix(3)) + "****" + String(phone.suffix(4))
        let profile = AccountProfile(name: "R7 车主", maskedPhone: masked,
                                     devices: [AccountDevice(id: "dev_1", name: "iPhone 17", current: true, lastActiveText: "刚刚")])
        loggedInProfile = profile
        return profile
    }

    func logout() async {
        loggedInProfile = nil
    }
}

@MainActor
final class AccountStore: ObservableObject {
    @Published private(set) var profile: AccountProfile?
    @Published var phone = ""
    @Published var code = ""
    @Published private(set) var secondsLeft = 0
    @Published private(set) var codeSent = false
    @Published private(set) var busy = false
    @Published var error: String?
    @Published var info: String?
    @Published private(set) var avatarPreset: Int
    @Published var avatarPhoto: Data?

    let demoHint = "演示环境：验证码可输入任意 6 位数字"
    let service: AccountServicing
    private let defaults: UserDefaults
    private var countdownTask: Task<Void, Never>?

    init(service: AccountServicing, defaults: UserDefaults = .standard) {
        self.service = service
        self.defaults = defaults
        self.profile = service.currentProfile
        self.avatarPreset = defaults.integer(forKey: "car.avatarPreset")
    }

    /// 会话可能由旧界面稍后才恢复（例如首次解锁后读取 Keychain），回到账号页时刷新一次登录资料。
    func refreshProfile() {
        if let current = service.currentProfile {
            profile = current
        } else if profile != nil, !(service is MockAccountService) {
            profile = nil
        }
    }

    var isLoggedIn: Bool { profile != nil }

    var isRealService: Bool { service is PresenceAccountService }

    var maskedPhone: String { profile?.maskedPhone ?? "" }

    func selectAvatarPreset(_ index: Int) {
        avatarPreset = max(0, min(5, index))
        avatarPhoto = nil
        defaults.set(avatarPreset, forKey: "car.avatarPreset")
    }

    func setAvatarPhoto(_ data: Data?) {
        avatarPhoto = data
    }

    func sendCode() async {
        guard secondsLeft == 0, !busy else { return }
        error = nil
        info = nil
        do {
            let valid = phone.trimmingCharacters(in: .whitespacesAndNewlines)
            try await service.sendCode(phone: valid)
            codeSent = true
            info = "验证码已发送"
            startCountdown()
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? "验证码发送失败"
        }
    }

    func login() async {
        guard !busy else { return }
        error = nil
        info = nil
        let validPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let validCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        busy = true
        defer { busy = false }
        do {
            let result = try await service.login(phone: validPhone, code: validCode)
            profile = result
            code = ""
            info = "登录成功"
            countdownTask?.cancel()
            secondsLeft = 0
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? "登录失败"
        }
    }

    func logout() async {
        await service.logout()
        profile = nil
        code = ""
        codeSent = false
        info = nil
        error = nil
        countdownTask?.cancel()
        secondsLeft = 0
    }

    private func startCountdown() {
        countdownTask?.cancel()
        secondsLeft = 60
        countdownTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, self.secondsLeft > 0 else { return }
                self.secondsLeft -= 1
            }
        }
    }
}
