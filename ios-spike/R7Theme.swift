import SwiftUI

enum R7Theme {
    private static func rgb(_ hex: Int) -> Color {
        Color(red: Double(hex >> 16) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }

    static let bgCanvas = rgb(0x080A0E)
    static let bgSurface1 = rgb(0x12161D)
    static let bgSurface2 = rgb(0x1A2029)
    static let pressed = rgb(0x242C38)
    static let accentPrimary = rgb(0x64B5FF)
    static let accentDeep = rgb(0x1E4F9A)
    static let stateLocked = rgb(0x22D3A6)
    static let stateUnlocked = rgb(0x38BDF8)
    static let warning = rgb(0xF5B73B)
    static let danger = rgb(0xF05252)
    static let textPrimary = rgb(0xE8EDF5)
    static let secondary = rgb(0x9AA4B2)
    static let tertiary = rgb(0x8591A3)
    static let rim = LinearGradient(colors: [.white.opacity(0.24), .white.opacity(0.05)],
                                    startPoint: .top, endPoint: .bottom)
}

struct CapsuleItemStyle: ButtonStyle {
    let selected: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(selected ? Design.accent : Design.secondaryText)
            .background(configuration.isPressed ? R7Theme.pressed :
                        (selected ? R7Theme.accentDeep.opacity(0.35) : Color.clear), in: Capsule())
            .scaleEffect(configuration.isPressed && !reduced ? 0.96 : 1)
            .animation(reduced ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
