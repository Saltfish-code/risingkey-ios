import SwiftUI

enum Design {
    static let background = Color(red: 0.035, green: 0.055, blue: 0.085)
    static let panel = Color(red: 0.09, green: 0.13, blue: 0.18)
    static let accent = Color(red: 0.40, green: 0.90, blue: 0.86)
    static let success = Color.mint
    static let warning = Color(red: 1, green: 0.65, blue: 0.18)
    static let danger = Color(red: 1, green: 0.58, blue: 0.56)
    static let unknown = Color(white: 0.75)
    static let secondaryText = Color(white: 0.82)

    static let target: CGFloat = 44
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
    let snapshot: VehicleSnapshot?
    let doors: [String]?
    let sourceTitle: String

    private var charge: String {
        guard let period = snapshot?.period else { return "未知" }
        let preferred = period.bmsPackSocDsp.flatMap { (0...100).contains($0) ? $0 : nil }
        return period.display(preferred ?? period.bmsPackSoc, 0...100, "%")
    }

    private var doorRecord: String {
        guard let doors else { return "未知" }
        let count = doors.prefix(4).filter { $0 != "未知" }.count
        return count == 0 ? "未知" : "有记录 · \(count)/4"
    }

    private func tile(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Design.small) {
            Text(name).font(Design.body)
            StatusBadge(text: value, color: value == "未知" ? Design.unknown : Design.accent)
        }.panel().accessibilityElement(children: .combine)
    }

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
            Text(sourceTitle).font(Design.headline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 136), spacing: Design.small)], spacing: Design.small) {
                tile("当前门锁", "未知")
                tile("车门记录", doorRecord)
                tile("文件电量", charge)
                tile("文件续航", snapshot?.period?.display(snapshot?.period?.imcuVehElecRng, 0...3000, " km") ?? "未知")
            }
            Text("车控未接通 · 以下按钮仅显示说明").font(Design.body)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120, maximum: 160))], spacing: Design.gap) {
                ForEach(["上锁", "解锁"], id: \.self) { action in
                    Button { explaining = true } label: {
                        VStack {
                            Image(systemName: action == "上锁" ? "lock.fill" : "lock.open.fill")
                                .font(Design.title).frame(width: 68, height: 68).background(Design.panel, in: Circle())
                            Text(action)
                        }
                    }.accessibilityHint("显示说明，不发送指令").accessibilityLabel(Text(action + "，车控未接通"))
                }
            }
        }.alert("车控未接通", isPresented: $explaining) {
            Button("知道了", role: .cancel) {}
        } message: { Text("未发送指令。请通过官方钥匙操作并现场确认门锁。") }
    }
}
