import SwiftUI
import UIKit

/// 0.96：后台运行分析页（只读报告 + 复制/导出脱敏事件）。
struct BackgroundReportView: View {
    @ObservedObject var model: PresenceModel
    @State private var copied: String?

    var body: some View {
        List {
            Section("后台运行报告") {
                Text(model.backgroundRuntimeReportText)
                    .font(Design.caption.monospaced())
                    .foregroundStyle(Design.primaryText)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Button {
                    UIPasteboard.general.string = model.backgroundRuntimeReportText
                    copied = "报告"
                    UIAccessibility.post(notification: .announcement, argument: "已复制后台报告")
                } label: {
                    Label(copied == "报告" ? "已复制后台报告" : "复制后台报告", systemImage: "doc.on.doc")
                }
                Button {
                    UIPasteboard.general.string = model.backgroundRuntimeEventsText
                    copied = "事件"
                    UIAccessibility.post(notification: .announcement, argument: "已复制运行事件")
                } label: {
                    Label(copied == "事件" ? "已复制运行事件" : "复制运行事件", systemImage: "doc.on.doc")
                }
                ShareLink(item: model.backgroundRuntimeEventsText) {
                    Label("导出运行事件", systemImage: "square.and.arrow.up")
                }
            } footer: {
                Text("只记录固定事件类型、时间与错误域/错误码，不含账号、VIN、设备标识或报文；本地滚动保留最近 48 小时。")
                    .font(Design.caption)
                    .foregroundStyle(Design.secondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Design.background)
        .navigationTitle("后台运行分析")
        .navigationBarTitleDisplayMode(.inline)
    }
}
