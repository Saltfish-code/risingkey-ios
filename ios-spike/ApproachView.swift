import SwiftUI

struct ApproachView: View {
    @ObservedObject var model: PresenceModel
    @State private var confirm = false

    var body: some View {
        GroupBox("近车验证 · 不控制车门") {
            VStack(alignment: .leading, spacing: Design.small) {
                Text(model.step).font(Design.headline)
                if let band = model.band {
                    Text(band.summary).font(Design.body.monospacedDigit())
                    Text(model.zoneText).foregroundStyle(Design.secondaryText)
                }
                Text(model.link).font(Design.caption).foregroundStyle(Design.secondaryText)
                if model.armed || model.probing {
                    Button("取消单次连接测试") { model.cancelProbe() }
                } else {
                    Button("下一次由远到近时测试连接") { confirm = true }
                        .disabled(!model.canArm)
                        .confirmationDialog("只对已确认属于自己的车测试。连通后立即请求断开，不发车控指令。", isPresented: $confirm) {
                            Button("确认是我的车，启用一次") { model.arm() }
                        }
                }
                Toggle("下次打开时恢复目标扫描", isOn: $model.resumeScan)
                    .disabled(!model.running || model.suffix.isEmpty)
                Text("仅保存本机扫描目标和标定结果。停止扫描会取消恢复。重启后不会自动连接。")
                    .font(Design.caption).foregroundStyle(Design.secondaryText)
                if !model.running {
                    Button("忘记本机目标与标定", role: .destructive) { model.forgetProfile() }
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, Design.compact)
        }
    }
}
