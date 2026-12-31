import SwiftUI
import UIKit

/// 现场安全诊断：离线可看、可复制、可存到「文件」；只展示脱敏摘要，不展示原始日志或设备列表。
struct FieldDiagnosticsView: View {
    @ObservedObject var model: PresenceModel
    @State private var latest = ""
    @State private var copied = false
    @State private var confirmClear = false
    @State private var clearRejected = false
    @State private var rawCopied = false
    @State private var parkingCopied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("现场安全摘要").font(.headline)
            Text(summaryLine).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("钥匙准备：\(model.keyPrepStatusText)").font(.caption).foregroundStyle(.secondary)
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
            VStack(alignment: .leading, spacing: 6) {
                Text("官方 App（副卡）蓝牙钥匙状态（只读记录）").font(.subheadline)
                Text("当前：\(model.fieldSnap.officialKeyState)").font(.caption).foregroundStyle(.secondary)
                Text("来源：用户目视官方 App 页面。可在开始扫描前记录，开始新一轮时自动带入本次观察；切换账号或车辆后重置为未知。只显示“未连接/已关闭”时选「未连接（激活未知）」，只有官方明确显示已激活才选「已激活未连接」。出现替换/解绑提示时停止操作，不点确认。").font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("未知") { model.noteOfficialKeyState("unknown") }
                    Button("未激活") { model.noteOfficialKeyState("notActivated") }
                }
                HStack {
                    Button("未连接（激活未知）") { model.noteOfficialKeyState("notConnectedUnknown") }
                    Button("已激活未连接") { model.noteOfficialKeyState("activatedNotConnected") }
                }
                HStack {
                    Button("已连接") { model.noteOfficialKeyState("connected") }
                    Button("提示替换/解绑（已停止）") { model.noteOfficialKeyState("replacePrompt") }
                }
                Button("本次未测（跳过，不影响步骤）") { model.noteOfficialKeyState("notTested") }
                Text("官方显示已连接不代表自研 App 车辆确认或可执行 RKE。").font(.caption2).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 6) {
                Text("本轮弹窗目视补充（仅记选项，不收配对码）").font(.subheadline)
                Text("当前：\(model.fieldSnap.pairingObservation ?? "未补充")").font(.caption).foregroundStyle(.secondary)
                Text(PairingNotice.policy + PairingNotice.record)
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("未见弹窗") { model.notePairingObservation("noneSeen") }
                    Button("直接确认") { model.notePairingObservation("directConfirm") }
                    Button("核对数字一致") { model.notePairingObservation("numberMatched") }
                }
                HStack {
                    Button("要求输入配对码") { model.notePairingObservation("codeRequired") }
                    Button("提示替换/解绑") { model.notePairingObservation("replacePrompt") }
                    Button("不确定") { model.notePairingObservation("unsure") }
                }
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 6) {
                Text("弹窗细节补记（仅选固定类别，不收配对码）").font(.subheadline)
                Text("当前：\(model.fieldSnap.pairingDetailSummary.isEmpty ? "未补记" : model.fieldSnap.pairingDetailSummary)").font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(PairingNotice.codePrivacy + "请先与车机显示核对一致，再在 iOS 系统弹窗手动输入一次；不一致、码失效或出现替换/解绑/覆盖提示就取消并停止，不重试。").font(.caption2).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
                Text("提示来源").font(.caption2).foregroundStyle(.secondary)
                HStack {
                    Button("iOS 系统") { model.notePairingDetail(kind: "source", token: "ios") }
                    Button("车机") { model.notePairingDetail(kind: "source", token: "car") }
                    Button("不明") { model.notePairingDetail(kind: "source", token: "unknown") }
                }
                Text("本次码显示位置").font(.caption2).foregroundStyle(.secondary)
                HStack {
                    Button("车机") { model.notePairingDetail(kind: "codeLocation", token: "carScreen") }
                    Button("iOS 系统") { model.notePairingDetail(kind: "codeLocation", token: "iosSystem") }
                    Button("App(未验证)") { model.notePairingDetail(kind: "codeLocation", token: "appUnverified") }
                    Button("未见码") { model.notePairingDetail(kind: "codeLocation", token: "notSeen") }
                }
                Text("要求哪端输入").font(.caption2).foregroundStyle(.secondary)
                HStack {
                    Button("手机") { model.notePairingDetail(kind: "inputSide", token: "ios") }
                    Button("车机") { model.notePairingDetail(kind: "inputSide", token: "car") }
                    Button("不确定") { model.notePairingDetail(kind: "inputSide", token: "unsure") }
                }
                Text("本轮实际操作（仅选固定类别，不收数字）").font(.caption2).foregroundStyle(.secondary)
                HStack {
                    Button("已手动确认") { model.notePairingDetail(kind: "outcome", token: "confirmed") }
                    Button("已输入一次") { model.notePairingDetail(kind: "outcome", token: "entered") }
                    Button("取消未输入") { model.notePairingDetail(kind: "outcome", token: "cancelled") }
                }
                HStack {
                    Button("码已失效") { model.notePairingDetail(kind: "outcome", token: "expired") }
                    Button("结果未知") { model.notePairingDetail(kind: "outcome", token: "unknown") }
                }
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 6) {
                Text("停车周期统计（最近3个周期，仅相对时间与固定枚举）").font(.subheadline)
                Text(model.parkingCyclesText)
                    .font(.caption2.monospaced())
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    UIPasteboard.general.string = model.parkingCyclesText
                    parkingCopied = true
                } label: {
                    Label(parkingCopied ? "已复制停车周期统计" : "一键复制停车周期统计", systemImage: "doc.on.doc")
                }
                Text("到门现场结果（只能事后人工选择，不能用蓝牙连接/断开代替锁态）：").font(.caption2).foregroundStyle(.secondary)
                HStack {
                    Button("到门已开") { model.noteParkingArrivalOutcome("opened") }
                    Button("稍等") { model.noteParkingArrivalOutcome("waited") }
                    Button("需人工") { model.noteParkingArrivalOutcome("needsManual") }
                }
                HStack {
                    Button("门把手已开") { model.noteParkingDoorAction("opened") }
                    Button("未开门把手") { model.noteParkingDoorAction("notOpened") }
                }
                .font(.caption)
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 6) {
                Text("原始收发诊断（仅本机，不进安全摘要）").font(.subheadline)
                Text("记录所有收到的通知与发出的帧十六进制，仅用于连接异常定位；不写进上方安全摘要。排查时可整段复制或分享给开发者。").font(.caption2).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if model.rawNotifyText.isEmpty {
                    Text("尚未记录到通知").font(.caption).foregroundStyle(.secondary)
                } else {
                    ShareLink(item: model.rawNotifyText) {
                        Label("保存 / 分享原始收发诊断", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        UIPasteboard.general.string = model.rawNotifyText
                        rawCopied = true
                    } label: {
                        Label(rawCopied ? "已复制原始收发诊断" : "复制原始收发诊断", systemImage: "doc.on.doc")
                    }
                }
            }
            .padding(.vertical, 4)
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
                .disabled(!model.canClearFieldHistory)
            if !model.canClearFieldHistory || clearRejected {
                Text(clearRejected ? "当前轮仍在进行，已拒绝清除；请先停止扫描/断开并保存后再清除。" : "当前正在扫描、连接或本轮尚未结束，不能清除历史；请先停止并保存。")
                    .font(.caption).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("摘要仅含固定枚举、错误域白名单、单调毫秒与序号；不含账号、VIN、广播名、地址或原始报文。取消分享不会删除本机原件。")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .confirmationDialog("清除本机全部现场历史摘要？", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("清除历史", role: .destructive) {
                if model.clearFieldHistory() {
                    latest = ""
                    clearRejected = false
                } else {
                    clearRejected = true
                }
            }
            Button("取消", role: .cancel) {}
        }
        .onChange(of: model.canClearFieldHistory) { _, canClear in
            if canClear { clearRejected = false }
        }
    }

    private var summaryLine: String {
        let snap = model.fieldSnap
        let round = snap.roundIndex > 0 ? "第 \(snap.roundIndex) 轮 · " : ""
        return "\(round)结果 \(snap.status) · 写盘序号 \(snap.lastPersistedSeq) · 车辆确认 否（未知）"
    }
}
