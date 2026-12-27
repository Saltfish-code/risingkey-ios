import SwiftUI

/// Isolated preview. It has no network, login, Bluetooth or vehicle-control dependencies.
struct LocalControls: View {
    let preview: GarageRoute?
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selection: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Design.gap) {
                    StatusBadge(text: "本地预览·未接通", color: Design.warning)
                    if let preview, selection == nil {
                        VStack(alignment: .leading, spacing: Design.small) {
                            Label(preview.title, systemImage: preview.symbol)
                                .font(Design.title).accessibilityAddTraits(.isHeader)
                            Text(explanation(preview.title)).foregroundStyle(Design.warning)
                        }.panel().accessibilityElement(children: .combine)
                    }
                    Text("点按查看说明。这里不显示实时车况，也不会发送指令。")
                        .font(Design.body).foregroundStyle(Design.secondaryText)
                    group("门锁与寻车", "lock", ["上锁", "解锁", "寻车", "后备箱"])
                    group("空调", "fan", ["开启空调", "关闭空调", "目标温度", "后窗除霜"])
                    group("座椅", "car.side", ["主驾通风", "主驾加热", "副驾通风", "副驾加热"])
                    group("车窗", "rectangle.split.2x2", ["全部关闭", "全部通风", "全部打开", "左前窗", "右前窗", "左后窗", "右后窗"])
                    group("充电", "bolt", ["开始充电", "目标电量"])
                }.padding(Design.gap)
            }.background(Design.background).navigationTitle("车控预览")
        }
    }

    private func group(_ title: String, _ icon: String, _ actions: [String]) -> some View {
        VStack(alignment: .leading, spacing: Design.small) {
            Label(title, systemImage: icon).font(Design.headline).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: typeSize >= .xxLarge ? 1 : 2), spacing: Design.small) {
                ForEach(actions, id: \.self) { action in
                    Button {
                        selection = action
                        UIAccessibility.post(notification: .announcement, argument: explanation(action))
                    } label: {
                        Text(action).font(Design.body).fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: Design.target)
                    }.secondaryAction().accessibilityLabel(Text(action + "，本地预览，未接通"))
                        .accessibilityHint("显示操作说明，不发送指令")
                }
            }
            if let selection, actions.contains(selection) {
                Text(explanation(selection)).font(Design.body).foregroundStyle(Design.warning)
            }
        }.panel()
    }

    private func explanation(_ action: String) -> String {
        "「" + action + "」未接通，未发送指令。请使用官方车控。"
    }
}
