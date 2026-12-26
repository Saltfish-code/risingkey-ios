import SwiftUI

enum Design {
    static let background = Color(red: 0.035, green: 0.055, blue: 0.085)
    static let panel = Color(red: 0.09, green: 0.13, blue: 0.18)
    static let accent = Color(red: 0.40, green: 0.90, blue: 0.86)
    static let gap: CGFloat = 16
    static let radius: CGFloat = 22
}

extension View {
    func panel() -> some View {
        padding(Design.gap).frame(maxWidth: .infinity, alignment: .leading)
            .background(Design.panel, in: RoundedRectangle(cornerRadius: Design.radius))
    }

    func primaryAction() -> some View {
        buttonStyle(.borderedProminent).controlSize(.large).foregroundStyle(Design.background)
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
                        Text("未知").font(.title3.bold())
                    }.panel().accessibilityElement(children: .combine)
                }
            }
            HStack(spacing: 56) {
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
            Label("无感解锁未接通 · 仅支持蓝牙实测", systemImage: "key").panel()
        }.alert("车控未接通", isPresented: $explaining) {
            Button("知道了", role: .cancel) {}
        } message: { Text("未发送指令。请通过官方钥匙操作并现场确认门锁。") }
    }
}
