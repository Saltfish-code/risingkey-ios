import SwiftUI

struct FieldTestView: View {
    @ObservedObject var model: PresenceModel

    var body: some View {
        GroupBox("信号标定") {
            VStack(alignment: .leading, spacing: Design.small) {
                Text("选好车辆并开始扫描后，在每个位置站定，保持手机朝向一致。每档保持亮屏 20 秒。")
                    .font(Design.caption).foregroundStyle(Design.secondaryText)
                VStack(alignment: .leading, spacing: Design.small) {
                    ForEach(SignalSample.positions, id: \.self) { position in
                        Button(position) { model.beginSample(position) }
                            .accessibilityLabel(Text("开始标定，" + position))
                    }
                }
                .secondaryAction()
                .disabled(!model.running || model.suffix.isEmpty || model.sample != nil || model.armed || model.probing || model.conflict)
                if let sample = model.sample {
                    ProgressView(value: Double(model.elapsed), total: Double(SignalSample.duration))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: Design.small) {
                        Text("\(sample.position) · 还剩 \(SignalSample.duration - model.elapsed) 秒 · \(sample.points.count) 个读数")
                            .font(Design.caption.monospacedDigit())
                        Button("取消") { model.cancelSample() }
                            .accessibilityLabel("取消本次信号标定")
                    }
                }
                ForEach(SignalSample.positions, id: \.self) { position in
                    if let result = model.results[position] {
                        Text(result.summary).font(.body).foregroundStyle(Design.primaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text("仅记录信号，不触发车控。标定结束再锁屏测试。")
                    .font(Design.caption).foregroundStyle(Design.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Design.compact)
        }
    }
}

struct ReportView: View {
    @ObservedObject var model: PresenceModel
    @State private var confirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: Design.small) {
            ShareLink(item: FieldReport.calibration(model.report)) {
                Text("分享信号报告")
            }.primaryAction()
            Text("本机保存最近 3 轮已归档的报告。分享前可先复制到备忘录核对。")
                .font(Design.caption).foregroundStyle(Design.secondaryText)
            if !model.history.isEmpty {
                DisclosureGroup("历史报告") {
                    ForEach(model.history.indices, id: \.self) { index in
                        let report = FieldReport.calibration(model.history[index])
                        ShareLink(item: report) {
                            Text("历史报告 \(index + 1)").frame(minHeight: Design.target)
                        }
                        .accessibilityLabel("分享历史信号报告，第 \(index + 1) 份")
                        .padding(.vertical, Design.compact)
                    }
                    Button("清空本机历史报告", role: .destructive) { confirm = true }
                        .confirmationDialog("清空历史报告？当前日志保留。", isPresented: $confirm) {
                            Button("清空", role: .destructive) { model.clearHistory() }
                        }
                }
            }
        }
    }
}
