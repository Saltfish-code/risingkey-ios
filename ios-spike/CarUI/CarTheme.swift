import SwiftUI
import UIKit

/// 首页空调快捷开关的本地记忆：只保存上次目标温度，不涉及账号或车辆标识。
enum CarClimateMemory {
    private static let targetKey = "car.climate.lastTarget"

    static func lastTarget(fallback: Double? = nil) -> Double {
        if let stored = UserDefaults.standard.object(forKey: targetKey) as? Double {
            return min(32, max(18, stored))
        }
        if let fallback { return min(32, max(18, fallback)) }
        return 22
    }

    static func remember(target: Double) {
        guard target.isFinite else { return }
        UserDefaults.standard.set(min(32, max(18, target)), forKey: targetKey)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

/// 原型 v6 的日夜两套色板（取自 `risingkey-design/styles.css` 的 CSS 变量）。
struct CarPalette {
    let isDark: Bool
    let bg: Color
    let text: Color
    let text2: Color
    let text3: Color
    let surface: Color
    let surface2: Color
    let surface3: Color
    let hairline: Color
    let line2: Color
    let accent: Color
    let accentInk: Color
    let accentSoft: Color
    let cool: Color
    let coolSoft: Color
    let warm: Color
    let warmSoft: Color
    let mint: Color
    let mintSoft: Color
    let amber: Color
    let amberSoft: Color
    let red: Color
    let redSoft: Color
    let sheet: Color
    let inputBg: Color
    let segBg: Color
    let segActiveBg: Color
    let dockText: Color
    let glass: Color
    let dockActive: Color
    let dockActiveText: Color
    let socTrack: Color
    let ambient1: Color
    let ambient2: Color
    let glow: Color
    let carShadow: Color
    let carShadowSoft: Color

    static func of(_ scheme: ColorScheme) -> CarPalette {
        scheme == .dark ? .dark : .light
    }

    static let dark = CarPalette(
        isDark: true,
        bg: Color(hex: 0x070A0F),
        text: Color(hex: 0xF4F7FB),
        text2: Color(hex: 0x8E9BAE),
        text3: Color(hex: 0x5B6778),
        surface: Color(hex: 0x10151E),
        surface2: Color(hex: 0xFFFFFF, opacity: 0.06),
        surface3: Color(hex: 0xFFFFFF, opacity: 0.10),
        hairline: Color(hex: 0xFFFFFF, opacity: 0.065),
        line2: Color(hex: 0xFFFFFF, opacity: 0.13),
        accent: Color(hex: 0x6EA8FF),
        accentInk: Color(hex: 0x07111F),
        accentSoft: Color(hex: 0x6EA8FF, opacity: 0.15),
        cool: Color(hex: 0x5FD0FF),
        coolSoft: Color(hex: 0x5FD0FF, opacity: 0.14),
        warm: Color(hex: 0xFFB066),
        warmSoft: Color(hex: 0xFFB066, opacity: 0.15),
        mint: Color(hex: 0x4FE0AA),
        mintSoft: Color(hex: 0x4FE0AA, opacity: 0.14),
        amber: Color(hex: 0xFFD166),
        amberSoft: Color(hex: 0xFFD166, opacity: 0.14),
        red: Color(hex: 0xFF6B6B),
        redSoft: Color(hex: 0xFF6B6B, opacity: 0.14),
        sheet: Color(hex: 0x111722),
        inputBg: Color(hex: 0xFFFFFF, opacity: 0.06),
        segBg: Color(hex: 0xFFFFFF, opacity: 0.06),
        segActiveBg: Color(hex: 0xFFFFFF, opacity: 0.13),
        dockText: Color(hex: 0x8B98AB),
        glass: Color(hex: 0x0C1119, opacity: 0.82),
        dockActive: Color(hex: 0xFFFFFF, opacity: 0.10),
        dockActiveText: Color(hex: 0xF5F8FC),
        socTrack: Color(hex: 0xFFFFFF, opacity: 0.10),
        ambient1: Color(hex: 0x3E64C4, opacity: 0.30),
        ambient2: Color(hex: 0x223C70, opacity: 0.20),
        glow: Color(hex: 0x6C96FF, opacity: 0.40),
        carShadow: Color(hex: 0x000000, opacity: 0.92),
        carShadowSoft: Color(hex: 0x000000, opacity: 0.34))

    static let light = CarPalette(
        isDark: false,
        bg: Color(hex: 0xF2F4F7),
        text: Color(hex: 0x0C1522),
        text2: Color(hex: 0x6B788B),
        text3: Color(hex: 0x99A5B4),
        surface: Color(hex: 0xFFFFFF),
        surface2: Color(hex: 0xF1F3F6),
        surface3: Color(hex: 0xE7EBF1),
        hairline: Color(hex: 0x0D192A, opacity: 0.07),
        line2: Color(hex: 0x0D192A, opacity: 0.12),
        accent: Color(hex: 0x1F63E8),
        accentInk: Color(hex: 0xFFFFFF),
        accentSoft: Color(hex: 0x1F63E8, opacity: 0.10),
        cool: Color(hex: 0x0D93D0),
        coolSoft: Color(hex: 0x0D93D0, opacity: 0.11),
        warm: Color(hex: 0xE4762C),
        warmSoft: Color(hex: 0xE4762C, opacity: 0.12),
        mint: Color(hex: 0x0B9C72),
        mintSoft: Color(hex: 0x0B9C72, opacity: 0.11),
        amber: Color(hex: 0xBD7F10),
        amberSoft: Color(hex: 0xBD7F10, opacity: 0.13),
        red: Color(hex: 0xD94646),
        redSoft: Color(hex: 0xD94646, opacity: 0.10),
        sheet: Color(hex: 0xFFFFFF),
        inputBg: Color(hex: 0xF1F3F6),
        segBg: Color(hex: 0x0D192A, opacity: 0.05),
        segActiveBg: Color(hex: 0xFFFFFF),
        dockText: Color(hex: 0x758297),
        glass: Color(hex: 0xFFFFFF, opacity: 0.86),
        dockActive: Color(hex: 0x0D1726, opacity: 0.07),
        dockActiveText: Color(hex: 0x0C1522),
        socTrack: Color(hex: 0x0D192A, opacity: 0.09),
        ambient1: Color(hex: 0x9EC0FF, opacity: 0.42),
        ambient2: Color(hex: 0xDEEAF8, opacity: 0.55),
        glow: Color(hex: 0x7AA4F6, opacity: 0.30),
        carShadow: Color(hex: 0x142844, opacity: 0.34),
        carShadowSoft: Color(hex: 0x142844, opacity: 0.10))
}

/// 原型字体：中文 Noto Sans SC、数字/英文 Manrope（子集字体在 ios-spike/Fonts，由 Info.plist UIAppFonts 注册）。
/// 缺字时由系统字体回退；CarUI 里的 `.font(.system(...))` 可按需替换为 `.font(.car(...))` / `.font(.carNumber(...))`。
extension Font {
    static func car(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom(carFontName(weight, numeric: false), size: size)
    }

    static func carNumber(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .custom(carFontName(weight, numeric: true), size: size)
    }
}

private func carFontName(_ weight: Font.Weight, numeric: Bool) -> String {
    if numeric {
        switch weight {
        case .heavy, .black: return "Manrope-ExtraBold"
        case .bold: return "Manrope-Bold"
        case .semibold: return "Manrope-SemiBold"
        default: return "Manrope-Medium"
        }
    }
    switch weight {
    case .heavy, .black, .bold: return "NotoSansSC-Bold"
    case .semibold: return "NotoSansSC-SemiBold"
    case .medium: return "NotoSansSC-Medium"
    default: return "NotoSansSC-Regular"
    }
}

private struct CarPaletteKey: EnvironmentKey {
    static let defaultValue: CarPalette = .dark
}

extension EnvironmentValues {
    var carPalette: CarPalette {
        get { self[CarPaletteKey.self] }
        set { self[CarPaletteKey.self] = newValue }
    }
}

enum AppTheme: String, CaseIterable, Identifiable {
    case auto
    case light
    case dark

    var id: String { rawValue }
    var label: String {
        switch self {
        case .auto: return "跟随系统"
        case .light: return "日间"
        case .dark: return "夜间"
        }
    }
}

/// 外观与偏好。只存 UserDefaults；不涉及账号或令牌。
@MainActor
final class AppearanceStore: ObservableObject {
    @Published var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: "car.theme") }
    }
    @Published var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: "car.notifications") }
    }
    @Published var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: "car.haptics") }
    }
    @Published var faceIDConfirmEnabled: Bool {
        didSet { defaults.set(faceIDConfirmEnabled, forKey: "car.faceid.confirm") }
    }
    /// 设备系统外观；不依赖 SwiftUI 环境里可能被旧界面强制成深色的 colorScheme。
    @Published private(set) var systemScheme: ColorScheme

    private let defaults: UserDefaults
    private var sceneObserver: NSObjectProtocol?
    private var observedScenes = Set<ObjectIdentifier>()
    private var traitRegistrations: [Any] = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        theme = AppTheme(rawValue: defaults.string(forKey: "car.theme") ?? "") ?? .auto
        notificationsEnabled = defaults.object(forKey: "car.notifications") as? Bool ?? true
        hapticsEnabled = defaults.object(forKey: "car.haptics") as? Bool ?? true
        faceIDConfirmEnabled = defaults.object(forKey: "car.faceid.confirm") as? Bool ?? false
        systemScheme = Self.currentSystemScheme() ?? .light
        observeSystemScheme()
    }

    /// 跟随系统：使用系统外观（随系统切换实时更新）；手动日间/夜间覆盖系统设置。
    func preferredScheme() -> ColorScheme {
        switch theme {
        case .light: return .light
        case .dark: return .dark
        case .auto: return systemScheme
        }
    }

    func refreshSystemScheme() {
        guard let next = Self.currentSystemScheme(), next != systemScheme else { return }
        systemScheme = next
    }

    private func observeSystemScheme() {
        if sceneObserver == nil {
            sceneObserver = NotificationCenter.default.addObserver(forName: UIScene.didActivateNotification,
                                                                    object: nil,
                                                                    queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.attachSceneObservers()
                    self?.refreshSystemScheme()
                }
            }
        }
        attachSceneObservers()
    }

    private func attachSceneObservers() {
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            let id = ObjectIdentifier(scene)
            guard !observedScenes.contains(id) else { continue }
            observedScenes.insert(id)
            let token = scene.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { [weak self] (_: UIWindowScene, _: UITraitCollection) in
                Task { @MainActor in self?.refreshSystemScheme() }
            }
            traitRegistrations.append(token)
        }
    }

    /// UIScreen 反映设备系统外观；取不到时再退回当前窗口场景的 trait。
    private static func currentSystemScheme() -> ColorScheme? {
        let screenStyle = UIScreen.main.traitCollection.userInterfaceStyle
        if screenStyle != .unspecified { return screenStyle == .dark ? .dark : .light }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let style = scenes.first(where: { $0.activationState == .foregroundActive })?.traitCollection.userInterfaceStyle
            ?? scenes.first?.traitCollection.userInterfaceStyle
        guard let style, style != .unspecified else { return nil }
        return style == .dark ? .dark : .light
    }
}
