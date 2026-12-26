import SwiftUI

enum Design {
    static let background = Color(red: 0.035, green: 0.055, blue: 0.085)
    static let panel = Color(red: 0.09, green: 0.13, blue: 0.18)
    static let accent = Color(red: 0.40, green: 0.90, blue: 0.86)
    static let success = Color.mint
    static let warning = Color.orange
    static let danger = Color.red
    static let unknown = Color(white: 0.75)
    static let secondaryText = Color(white: 0.82)

    static let title = Font.title.bold()
    static let headline = Font.headline
    static let body = Font.body
    static let caption = Font.caption

    static let compact: CGFloat = 4
    static let small: CGFloat = 8
    static let large: CGFloat = 24
    static let gap: CGFloat = 16
    static let radius: CGFloat = 22
}

extension View {
    func panel() -> some View {
        padding(Design.gap).frame(maxWidth: .infinity, alignment: .leading)
            .background(Design.panel, in: RoundedRectangle(cornerRadius: Design.radius))
    }

    func secondaryAction() -> some View {
        buttonStyle(.bordered).controlSize(.large).tint(Design.accent)
    }

    func dangerAction() -> some View {
        buttonStyle(.bordered).controlSize(.large).tint(Design.danger)
    }

    func primaryAction() -> some View {
        buttonStyle(.borderedProminent).controlSize(.large).foregroundStyle(Design.background)
    }
}

struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text).font(Design.headline).foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, Design.compact).padding(.horizontal, Design.small)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: Design.small))
            .accessibilityLabel(Text(text))
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: Design.small) {
            Image(systemName: icon).font(Design.title).foregroundStyle(Design.accent)
                .accessibilityHidden(true)
            Text(title).font(Design.headline)
            Text(detail).font(Design.body).foregroundStyle(Design.secondaryText)
        }
        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity).padding(.vertical, Design.large)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title + "。" + detail))
    }
}

struct VehicleHero: View {
    @State private var explaining = false
    var body: some View {
        VStack(spacing: Design.gap) {
            ZStack {
                RadialGradient(colors: [Design.accent.opacity(0.25), Design.background],
                               center: .center, startRadius: 0, endRadius: 180)
                Image(systemName: "car.side.fill").resizable().scaledToFit()
                    .foregroundStyle(.linearGradient(colors: [.white, Design.accent], startPoint: .top, endPoint: .bottom))
                    .padding(36).accessibilityHidden(true)
            }.frame(height: 185)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 128))], spacing: 10) {
                ForEach(["门锁", "车门", "电量", "续航"], id: \.self) { name in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(name).font(.subheadline)
                        StatusBadge(text: "未知", color: Design.unknown)
                    }.panel().accessibilityElement(children: .combine)
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120, maximum: 160))], spacing: Design.gap) {
                ForEach(["上锁", "解锁"], id: \.self) { action in
                    Button { explaining = true } label: {
                        VStack {
                            Image(systemName: action == "上锁" ? "lock.fill" : "lock.open.fill")
                                .font(.title).frame(width: 68, height: 68).background(Design.panel, in: Circle())
                            Text(action)
                        }
                    }.accessibilityLabel(Text(action + "，车控未接通"))
                }
            }
            Text("车控未接通 · 未读取实时车况").font(.subheadline)
        }.alert("车控未接通", isPresented: $explaining) {
            Button("知道了", role: .cancel) {}
        } message: { Text("未发送指令。请通过官方钥匙操作并现场确认门锁。") }
    }
}
