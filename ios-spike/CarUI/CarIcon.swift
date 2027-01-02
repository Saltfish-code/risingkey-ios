import SwiftUI

/// 设计稿导出的单色图标：统一进 template 着色，按框等比缩放，不额外加系统字重/字宽。
struct CarIcon: View {
    let name: String
    var size: CGFloat = 20

    init(_ name: String, size: CGFloat = 20) {
        self.name = name
        self.size = size
    }

    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// 宽高比与正方形不同的图标（如 28×20 的车侧图）单独指定外框。
struct CarIconBox: View {
    let name: String
    var width: CGFloat
    var height: CGFloat

    init(_ name: String, width: CGFloat, height: CGFloat) {
        self.name = name
        self.width = width
        self.height = height
    }

    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: width, height: height)
            .accessibilityHidden(true)
    }
}

/// 列表单选/多选的圆形勾选标记，替代系统 checkmark.circle.fill / circle。
struct CarSelectCircle: View {
    let selected: Bool
    @Environment(\.carPalette) private var p

    var body: some View {
        ZStack {
            Circle()
                .fill(selected ? p.accent : Color.clear)
            Circle()
                .stroke(selected ? Color.clear : p.line2, lineWidth: 1.5)
            if selected {
                CarIcon("icon_check", size: 11)
                    .foregroundStyle(p.accentInk)
            }
        }
        .frame(width: 20, height: 20)
        .accessibilityHidden(true)
    }
}

/// 确认弹窗里的方形勾选框，替代系统 checkmark.square.fill / square。
struct CarCheckSquare: View {
    let selected: Bool
    @Environment(\.carPalette) private var p

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(selected ? p.accent : Color.clear)
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(selected ? Color.clear : p.line2, lineWidth: 1.5)
            if selected {
                CarIcon("icon_check", size: 12)
                    .foregroundStyle(p.accentInk)
            }
        }
        .frame(width: 20, height: 20)
        .accessibilityHidden(true)
    }
}
