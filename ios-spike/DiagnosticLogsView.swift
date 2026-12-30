import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 0.92：独立诊断日志页，只做只读复制与导出，不展示大段原始内容。
struct DiagnosticLogsView: View {
    @ObservedObject var model: PresenceModel
    @State private var copied: String?

    var body: some View {
        List {
            Section("诊断概览") {
                VStack(alignment: .leading, spacing: Design.small) {
                    Text(model.diagnosticHeaderText)
                        .font(Design.headline)
                        .foregroundStyle(Design.primaryText)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("无感状态：\(model.passiveDisplayStatus)")
                        .font(Design.body)
                        .foregroundStyle(model.passiveHealthOK ? Design.accent : Design.secondaryText)
                    Text(model.passiveHealthSummary)
                        .font(Design.caption.monospaced())
                        .foregroundStyle(Design.secondaryText)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Section {
                copyButton("复制系统日志", done: "已复制系统日志", text: model.systemLogText,
                           disabled: model.logs.isEmpty)
                copyButton("复制原始诊断", done: "已复制原始诊断", text: model.rawNotifyText,
                           disabled: model.rawNotifyText.isEmpty)
                if FileManager.default.fileExists(atPath: model.rawDiagFileURLForExport.path) {
                    ShareLink(item: model.rawDiagFileURLForExport) {
                        Label("导出原始诊断文件", systemImage: "square.and.arrow.up")
                    }
                }
                copyButton("复制安全摘要", done: "已复制安全摘要", text: model.fieldSummaryText)
                ShareLink(item: model.fieldSummaryText) {
                    Label("导出安全摘要", systemImage: "square.and.arrow.up")
                }
                copyButton("复制常驻健康摘要", done: "已复制常驻健康摘要", text: model.passiveHealthSummary)
            } footer: {
                Text("原始诊断含 BLE 收发帧，系统日志含本地事件；不要公开发布，仅发给开发者排查。")
                    .font(Design.caption)
                    .foregroundStyle(Design.secondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Design.background)
        .navigationTitle("诊断日志")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: copied) {
            guard copied != nil else { return }
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            copied = nil
        }
    }

    private func copyButton(_ title: String, done: String, text: String, disabled: Bool = false) -> some View {
        let active = copied == done
        return Button {
            UIPasteboard.general.string = text
            copied = done
            UIAccessibility.post(notification: .announcement, argument: done)
        } label: {
            Label(active ? done : title, systemImage: active ? "checkmark" : "doc.on.doc")
                .foregroundStyle(active ? Design.accent : Design.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .disabled(disabled)
    }
}
