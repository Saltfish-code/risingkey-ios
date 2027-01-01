import SwiftUI

/// 真机字段探测页（我的 → 车控联调）。逐条试发候选 `application` 字段，确认后写入「已确认档位」。
struct ProbeSheet: View {
    @EnvironmentObject private var runner: ProbeRunner
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    /// 发送前后用于对照的车况摘要；不传时显示「未提供车况」。
    var snapshotProvider: (() -> String)? = nil
    /// 探测页可注入“重新读取整车信息并返回车况摘要”的闭包，用于发送后/确认有效时刷新 stateAfter。
    var refreshSnapshot: (() async -> String?)? = nil

    @State private var planId: String = ProbeCatalog.plans.first?.id ?? ""
    @State private var candidateIndex = 0
    @State private var safetyConfirmed = false
    @State private var sending = false

    private var plan: ProbePlan {
        ProbeCatalog.plans.first { $0.id == planId } ?? ProbeCatalog.plans[0]
    }

    private var commandType: String {
        CloudCommandTable.commandType(for: plan.command) ?? "-"
    }

    private var candidates: [CloudCommandCandidate] {
        CloudCommandTable.candidates(for: plan.command)
    }

    private var confirmedProfile: ConfirmedCommandProfile? {
        runner.confirmedProfile(for: plan.command.contractType)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "车控联调", subtitle: "真机字段探测 · 一次只发一条，不自动重试") { dismiss() }

                if !runner.isConfigured {
                    noticeCard(icon: "wifi.exclamationmark",
                               title: "未接入云端会话",
                               text: "当前是本地预览或尚未绑定登录会话。接入真实账号后，这里会用已登录的 TSP 令牌发送候选字段并轮询 vcResult。")
                }

                planCard
                candidateCard
                safetyCard
                if let message = runner.lastMessage {
                    Text(message).font(.car(12, weight: .semibold)).foregroundStyle(p.amber)
                }
                recordsSection
            }
            .padding(18)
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

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("1. 选择要探测的动作").font(.car(13, weight: .bold)).foregroundStyle(p.text)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ProbeCatalog.plans) { item in
                        Button {
                            planId = item.id
                            candidateIndex = 0
                        } label: {
                            Text(item.title)
                                .font(.car(12, weight: .semibold))
                                .foregroundStyle(planId == item.id ? p.accentInk : p.text2)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 34)
                                .background(Capsule().fill(planId == item.id ? p.accent : p.surface2))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("command_type：\(commandType) · 合同类型：\(plan.command.contractType)")
                .font(.car(11, weight: .medium)).foregroundStyle(p.text3)
            if let profile = confirmedProfile {
                Text("已确认档位：候选 #\(profile.candidateIndex)（\(profile.note)）")
                    .font(.car(11, weight: .semibold)).foregroundStyle(p.mint)
            } else {
                Text("尚未确认档位：正式车控界面不会发送这个动作").font(.car(11, weight: .semibold)).foregroundStyle(p.amber)
            }
        }
        .carCard(padding: 14, radius: 20)
    }

    private var candidateCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("2. 选择候选 application 字段").font(.car(13, weight: .bold)).foregroundStyle(p.text)
            if candidates.isEmpty {
                Text("这个动作还没有候选字段。").font(.car(12)).foregroundStyle(p.text3)
            }
            ForEach(Array(candidates.enumerated()), id: \.offset) { index, candidate in
                Button {
                    candidateIndex = index
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: candidateIndex == index ? "largecircle.fill.circle" : "circle")
                            .foregroundStyle(candidateIndex == index ? p.accent : p.text3)
                            .padding(.top, 2)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("#\(index) \(candidate.summary)")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundStyle(p.text)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("\(candidate.note) · \(candidate.evidence)")
                                .font(.car(11, weight: .medium)).foregroundStyle(p.text2)
                        }
                        Spacer()
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(candidateIndex == index ? p.accentSoft.opacity(0.6) : p.surface2))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .carCard(padding: 14, radius: 20)
    }

    private var safetyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("3. 安全确认并发送").font(.car(13, weight: .bold)).foregroundStyle(p.text)
            Text(plan.safetyNote).font(.car(12, weight: .medium)).foregroundStyle(p.amber)
            Toggle(isOn: $safetyConfirmed) {
                Text("车辆已停稳，周围安全，实体钥匙在手；我确认只发送这一条。")
                    .font(.car(12, weight: .medium)).foregroundStyle(p.text)
            }
            .tint(p.mint)

            Button {
                let before = snapshotSummary()
                sending = true
                Task {
                    let sent = await runner.send(plan: plan, candidateIndex: candidateIndex,
                                                 safetyConfirmed: safetyConfirmed, snapshotBefore: before)
                    if let refreshSnapshot, let sent {
                        if let after = await refreshSnapshot() {
                            runner.setStateAfter(after, for: sent.id)
                        }
                    }
                    sending = false
                }
            } label: {
                HStack(spacing: 8) {
                    if sending { ProgressView().controlSize(.small).tint(p.accentInk) }
                    Text(sending ? "等待回执…" : "发送这一条")
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(CarPrimaryButtonStyle())
            .disabled(!safetyConfirmed || sending || runner.running || candidates.isEmpty)

            Text("判定标准：受理成功（eventId）只代表已提交；以 vcResult 的 controlResult 与车况/实物变化一致才算确认有效。")
                .font(.car(11)).foregroundStyle(p.text3).fixedSize(horizontal: false, vertical: true)
        }
        .carCard(padding: 14, radius: 20)
    }

    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("探测记录（\(runner.records.count)）").font(.car(13, weight: .bold)).foregroundStyle(p.text)
                Spacer()
                if !runner.records.isEmpty {
                    Button("清空") { runner.clearRecords() }
                        .font(.car(12, weight: .semibold)).foregroundStyle(p.red)
                }
            }
            if runner.records.isEmpty {
                Text("还没有探测记录。每条记录只保存 command_type、application 字段和脱敏回执摘要。")
                    .font(.car(12)).foregroundStyle(p.text3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .carCard(padding: 14, radius: 18)
            }
            ForEach(runner.records) { record in
                recordCard(record)
            }
        }
    }

    private func recordCard(_ record: ProbeRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(record.title).font(.car(13, weight: .bold)).foregroundStyle(p.text)
                Spacer()
                Text(record.verdict.label)
                    .font(.car(11, weight: .bold))
                    .foregroundStyle(record.verdict == .confirmed ? p.mint : (record.verdict == .pending ? p.amber : p.text2))
            }
            Text("\(record.commandType) · \(record.applicationText)")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
            Text(ProbeEvaluation.summaryLine(record))
                .font(.car(11, weight: .medium)).foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
            if let business = record.businessMessage, !business.isEmpty {
                Text("服务消息：\(business)").font(.car(11)).foregroundStyle(p.amber)
            }
            if !record.note.isEmpty {
                Text("备注：\(record.note)").font(.car(11)).foregroundStyle(p.text3)
            }
            if let before = record.stateBefore {
                Text("发送前：\(before)").font(.car(11)).foregroundStyle(p.text3)
            }
            if let after = record.stateAfter {
                Text("发送后：\(after)").font(.car(11)).foregroundStyle(p.text3)
            }
            if let submit = record.submitResponse, !submit.isEmpty {
                DisclosureGroup("受理响应 JSON（点击展开）") {
                    Text(submit).font(.system(size: 10, design: .monospaced)).foregroundStyle(p.text3)
                        .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                }
                .font(.car(11, weight: .semibold)).foregroundStyle(p.text3)
            }
            if let polls = record.pollSnapshots, !polls.isEmpty {
                DisclosureGroup("轮询回执快照（\(polls.count) 条）") {
                    Text(polls.joined(separator: "\n---\n"))
                        .font(.system(size: 10, design: .monospaced)).foregroundStyle(p.text3)
                        .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                }
                .font(.car(11, weight: .semibold)).foregroundStyle(p.text3)
            }
            HStack(spacing: 6) {
                verdictButton("确认有效", .confirmed, record, tint: p.mint)
                verdictButton("无变化", .noEffect, record, tint: p.text2)
                verdictButton("失败", .failed, record, tint: p.red)
                verdictButton("不确定", .unknown, record, tint: p.amber)
            }
            if record.verdict == .confirmed {
                Text("已写入「\(record.contractType)」的已确认档位（候选 #\(record.candidateIndex)）。")
                    .font(.car(11, weight: .semibold)).foregroundStyle(p.mint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 12, radius: 18)
    }

    private func verdictButton(_ title: String, _ verdict: ProbeVerdict, _ record: ProbeRecord, tint: Color) -> some View {
        let selected = record.verdict == verdict
        return Button {
            Task { @MainActor in
                var after = record.stateAfter
                if verdict == .confirmed {
                    if let refreshSnapshot, let refreshed = await refreshSnapshot() {
                        after = refreshed
                    } else {
                        after = snapshotSummary()
                    }
                }
                runner.setVerdict(verdict, for: record.id, stateAfter: after)
            }
        } label: {
            Text(title)
                .font(.car(11, weight: .semibold))
                .foregroundStyle(selected ? p.accentInk : tint)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? tint : p.surface2))
        }
        .buttonStyle(.plain)
    }

    private func snapshotSummary() -> String {
        snapshotProvider?() ?? "未提供车况"
    }
}
