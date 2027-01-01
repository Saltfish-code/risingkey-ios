import SwiftUI

/// 充电与唤醒联调探测页：与第 8 步车控探测分开记录，但放在同一调试向导步骤内。
/// 只读检查（充电绑定/OTA、功能权限）不操作车辆；唤醒与充电动作会实际影响车辆，需安全确认。
struct ExtraProbeSheet: View {
    @EnvironmentObject private var runner: ExtraProbeRunner
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    let snapshotProvider: () -> String

    @State private var selectedId: String = ExtraProbeCatalog.all.first?.id ?? ""
    @State private var safetyConfirmed = false
    @State private var sending = false

    private var selectedAction: ExtraProbeAction {
        ExtraProbeCatalog.all.first { $0.id == selectedId } ?? ExtraProbeCatalog.all[0]
    }

    private var isBusy: Bool { sending || runner.running }

    /// 只读查询不操作车辆，无需安全确认；唤醒与充电动作会实际影响车辆，必须确认。
    private var requiresSafety: Bool {
        selectedAction.kind == .wakeup || selectedAction.kind == .charge
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "充电与唤醒联调", subtitle: "一次只发一条；与第 8 步车控探测分开记录") { dismiss() }

                Text("只读检查（充电绑定/OTA、功能权限）不操作车辆；唤醒与充电动作会实际影响车辆，发送前需安全确认。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)

                if !runner.isConfigured {
                    noticeCard(icon: "wifi.exclamationmark",
                               title: "未配置云端会话",
                               text: "需要已登录且已选择车辆（VIN）后才能发送。这里只做调试探测，不会自动重试。")
                }

                actionCard
                safetyCard
                if let message = runner.lastMessage {
                    Text(message)
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.amber)
                        .fixedSize(horizontal: false, vertical: true)
                }
                recordsSection
            }
            .padding(18)
        }
        .onChange(of: selectedId) { _, _ in
            safetyConfirmed = false
        }
    }

    private func noticeCard(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundStyle(p.amber)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.car(13, weight: .bold)).foregroundStyle(p.text)
                Text(text).font(.car(11)).foregroundStyle(p.text2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 12, radius: 18)
    }

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("1. 选择动作").font(.car(13, weight: .bold)).foregroundStyle(p.text)
            actionGroup(title: "只读检查", actions: ExtraProbeCatalog.readOnlyActions)
            actionGroup(title: "唤醒", actions: ExtraProbeCatalog.wakeupActions)
            actionGroup(title: "充电动作", actions: ExtraProbeCatalog.chargingActions)

            Text(selectedAction.detail)
                .font(.car(11, weight: .medium))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
            Text(selectedAction.safetyNote)
                .font(.car(11, weight: .semibold))
                .foregroundStyle(p.amber)
                .fixedSize(horizontal: false, vertical: true)
        }
        .carCard(padding: 14, radius: 20)
    }

    private func actionGroup(title: String, actions: [ExtraProbeAction]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.car(11, weight: .semibold)).foregroundStyle(p.text3)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(actions) { action in
                        Button {
                            selectedId = action.id
                            safetyConfirmed = false
                        } label: {
                            Text(action.title)
                                .font(.car(12, weight: .semibold))
                                .foregroundStyle(selectedId == action.id ? p.accentInk : p.text2)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 34)
                                .background(Capsule().fill(selectedId == action.id ? p.accent : p.surface2))
                        }
                        .buttonStyle(.plain)
                        .disabled(isBusy)
                    }
                }
            }
        }
    }

    private var safetyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("2. 安全确认后发送").font(.car(13, weight: .bold)).foregroundStyle(p.text)
            if requiresSafety {
                Toggle(isOn: $safetyConfirmed) {
                    Text(safetyConfirmText)
                        .font(.car(12, weight: .medium)).foregroundStyle(p.text)
                }
                .tint(p.mint)
                .disabled(isBusy)
            } else {
                Text("只读查询，无需安全确认，直接发送。")
                    .font(.car(12, weight: .medium))
                    .foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                let action = selectedAction
                let snap = snapshotProvider()
                let confirmed = requiresSafety ? safetyConfirmed : true
                guard runner.isConfigured else { return }
                sending = true
                Task { @MainActor in
                    _ = await runner.send(action: action, safetyConfirmed: confirmed, snapshotBefore: snap)
                    safetyConfirmed = false
                    sending = false
                }
            } label: {
                HStack(spacing: 8) {
                    if isBusy { ProgressView().controlSize(.small).tint(p.accentInk) }
                    Text(isBusy ? "发送中..." : "发送：\(selectedAction.title)")
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(CarPrimaryButtonStyle())
            .disabled(!runner.isConfigured || (requiresSafety && !safetyConfirmed) || isBusy)

            Text("充电命令会轮询 car/charge/vcResult（最多 10 次）获取 controlResult 摘要；唤醒/权限查询只记录一次响应摘要。")
                .font(.car(11)).foregroundStyle(p.text3).fixedSize(horizontal: false, vertical: true)
        }
        .carCard(padding: 14, radius: 20)
    }

    private var safetyConfirmText: String {
        if selectedAction.kind == .wakeup {
            return "车辆停稳、周围安全、实体钥匙在手；我确认唤醒会消耗车辆电量，仅在需要时发送。"
        }
        return "车辆停稳、周围安全、实体钥匙在手；已确认插枪状态与充电口周围安全。"
    }

    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("探测记录（\(runner.records.count) 条）").font(.car(13, weight: .bold)).foregroundStyle(p.text)
                Spacer()
                if !runner.records.isEmpty {
                    Button("清空") { runner.clearRecords() }
                        .font(.car(12, weight: .semibold)).foregroundStyle(p.red)
                }
            }
            if runner.records.isEmpty {
                Text("还没有充电/唤醒探测记录。记录会单独保存，不会混入第 8 步车控探测。")
                    .font(.car(12)).foregroundStyle(p.text3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .carCard(padding: 14, radius: 18)
            }
            ForEach(runner.records) { record in
                recordCard(record)
            }
        }
    }

    private func recordCard(_ record: ExtraProbeRecord) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(record.title).font(.car(13, weight: .bold)).foregroundStyle(p.text)
                Spacer()
                Text(record.kind).font(.car(10, weight: .semibold)).foregroundStyle(p.text3)
            }
            Text(timestamp(record.at)).font(.car(11)).foregroundStyle(p.text3)
            Text("请求：\(record.requestSummary)")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
            Text("HTTP \(record.httpStatus.map(String.init) ?? "-") · 业务码 \(record.businessCode.map(String.init) ?? "-") · \(record.businessMessage ?? "")")
                .font(.car(11, weight: .medium))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
            if let result = record.resultSummary, !result.isEmpty {
                Text("回执/结果：\(result)")
                    .font(.car(11)).foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("回执/结果：无")
                    .font(.car(11)).foregroundStyle(p.text3)
            }
            if !record.note.isEmpty {
                Text("备注：\(record.note)")
                    .font(.car(11)).foregroundStyle(p.amber)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 12, radius: 18)
    }

    private func timestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}
