import SwiftUI

enum ControlGroup: String, Identifiable {
    case locks = "门锁"
    case climate = "空调组"
    case bodywork = "车身组"
    case locate = "灯光寻车"
    case charging = "充电组"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .locks: return "lock"
        case .climate: return "thermometer.medium"
        case .bodywork: return "car.side"
        case .locate: return "lightbulb"
        case .charging: return "bolt"
        }
    }
}

/// Isolated preview. It has no network, login, Bluetooth or vehicle-control dependencies.
struct LocalControls: View {
    var group: ControlGroup? = nil
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @AppStorage("preview.target") private var target = 22
    @AppStorage("preview.recirc") private var recirc = false
    @State private var selection: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Design.gap) {
                    StatusBadge(text: "本地预览·未接通", color: Design.warning)
                    Text("设置仅用于本地模拟，点按按钮查看说明。不会发送指令。")
                        .font(Design.body).foregroundStyle(Design.secondaryText)
                    if group == nil || group == .locks { section("门锁", "lock", ["上锁", "解锁"]) }
                    if group == nil || group == .climate {
                        Stepper("模拟目标温度 " + String(target) + "°C", value: $target, in: 16...30)
                        Toggle(recirc ? "内循环" : "外循环", isOn: $recirc)
                        section("空调", "fan", ["开启空调", "关闭空调"])
                        section("座椅", "car.side", ["主驾通风", "主驾加热", "副驾通风", "副驾加热"])
                        section("除霜与加热", "snowflake", ["前窗除霜", "后窗除霜", "方向盘加热"])
                    }
                    if group == nil || group == .bodywork {
                        section("车窗", "rectangle.split.2x2", ["全部关闭", "全部通风", "全部打开", "左前窗", "右前窗", "左后窗", "右后窗"])
                        section("车身", "car.side", ["尾门", "天窗", "后视镜"])
                    }
                    if group == nil || group == .locate {
                        section("灯光寻车", "lightbulb", ["闪灯寻车", "鸣笛"])
                    }
                    if group == nil || group == .charging {
                        section("充电", "bolt", ["充电口", "开始充电", "目标电量", "预约充电", "放电"])
                    }
                }.padding(Design.gap)
            }.background(Design.background).navigationTitle(group?.rawValue ?? "车控预览")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") { dismiss() }
                    }
                }
        }
    }

    private func section(_ title: String, _ icon: String, _ actions: [String]) -> some View {
        VStack(alignment: .leading, spacing: Design.small) {
            Label(title, systemImage: icon).font(Design.headline).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Design.columns(for: typeSize), spacing: Design.small) {
                ForEach(actions, id: \.self) { action in
                    Button {
                        selection = action
                        UIAccessibility.post(notification: .announcement, argument: explanation(action))
                    } label: {
                        Text(action).font(Design.body).fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: Design.target)
                    }.buttonStyle(TouchActionStyle()).accessibilityLabel(Text(action + "，本地预览，未接通"))
                        .accessibilityHint("显示操作说明，不发送指令")
                }
            }
            if let selection, actions.contains(selection) {
                Text(explanation(selection)).font(Design.body).foregroundStyle(Design.warning)
            }
        }.padding(Design.gap).background(Design.panel, in: RoundedRectangle(cornerRadius: Design.radius))
    }

    private func explanation(_ action: String) -> String {
        "「" + action + "」未接通，未发送指令。请使用官方车控。"
    }
}
