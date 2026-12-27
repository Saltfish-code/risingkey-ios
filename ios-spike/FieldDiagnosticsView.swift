import SwiftUI
import UIKit

/// 现场安全诊断：离线可看、可复制、可存到「文件」；只展示脱敏摘要，不展示原始日志或设备列表。
struct FieldDiagnosticsView: View {
    @ObservedObject var model: PresenceModel
    @State private var latest = ""
    @State private var copied = false
    @State private var confirmClear = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("现场安全摘要").font(.headline)
            Text(summaryLine).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if model.fieldSnap.saveFailed {
                Label("写盘失败，本机历史可能未更新；请用「复制安全摘要」保留", systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let notice = model.fieldSnap.recoveryNotice {
                Text(notice).font(.caption).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ShareLink(item: model.fieldSummaryText) {
                Label("保存 / 分享安全摘要（可存储到「文件」）", systemImage: "square.and.arrow.up")
            }
            Button {
                UIPasteboard.general.string = model.fieldSummaryText
                copied = true
            } label: {
                Label(copied ? "已复制安全摘要" : "复制安全摘要", systemImage: "doc.on.doc")
            }
            Button {
                latest = model.latestFieldSummary()
            } label: {
                Label("查看最近一次保存", systemImage: "clock.arrow.circlepath")
            }
            if !latest.isEmpty {
                Text(latest)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                    .privacySensitive()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("清除本机历史摘要", role: .destructive) { confirmClear = true }
            Text("摘要仅含固定枚举、错误域白名单、单调毫秒与序号；不含账号、VIN、广播名、地址或原始报文。取消分享不会删除本机原件。")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .confirmationDialog("清除本机全部现场历史摘要？", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("清除历史", role: .destructive) {
                model.clearFieldHistory()
                latest = ""
            }
            Button("取消", role: .cancel) {}
        }
    }

    private var summaryLine: String {
        let snap = model.fieldSnap
        let round = snap.roundIndex > 0 ? "第 \(snap.roundIndex) 轮 · " : ""
        return "\(round)结果 \(snap.status) · 写盘序号 \(snap.lastPersistedSeq) · 车辆确认 否（未知）"
    }
}
