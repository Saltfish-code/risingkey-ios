import SwiftUI
import UIKit

/// 从旧界面「我的 > 车上调试 · 数据采集」打开的真实调试页（不依赖预览替身）。
@MainActor
struct CarDebugHost: View {
    @StateObject private var center = CarDebugCenter()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        let palette = CarPalette.of(systemScheme)
        DebugDataView(center: center, onClose: { dismiss() })
            .environment(\.carPalette, palette)
            .preferredColorScheme(systemScheme)
    }
}

/// 车上调试与数据采集页。按现场优先引导采集；只做只读请求，车控探测仅在用户主动操作时发送。
struct DebugDataView: View {
    @ObservedObject var center: CarDebugCenter
    let onClose: () -> Void

    @Environment(\.carPalette) private var p
    @State private var showProbe = false
    @State private var showExtraProbe = false
    @State private var expandedStepIDs: Set<String> = []
    @State private var expandedSectionIDs: Set<String> = []
    @State private var copiedLabel: String?
    @State private var copiedTask: Task<Void, Never>?
    @State private var showClearConfirm = false
    @State private var sharePayload: PreparedSharePayload?
    @State private var sharedLabel: String?
    @State private var showNewRoundConfirm = false
    @State private var guideExpanded = true
    @State private var showAutoLog = false
    @ObservedObject private var autoRecorder = AutoEventRecorder.shared

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    topBar
                    autoLogEntryCard
                    goalCard
                    guideCard
                    statusCard
                    storageWarningCard
                    progressCard
                    resultsCard
                    wizardList(proxy: proxy)
                    exportBar
                    sectionsList
                    errorsCard
                    snapshotHistoryCard
                    markersCard
                    dangerZone
                    privacyNote
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(p.bg.ignoresSafeArea())
        }
        .onAppear { center.refreshLocalLogChangeState() }
        .sheet(isPresented: $showProbe, onDismiss: {
            center.syncProbeStepSummary(opened: false)
        }) {
            ProbeSheet(snapshotProvider: { center.currentSnapshotLine() },
                       refreshSnapshot: { await center.refreshSnapshotSummaryForProbe() })
                .carSheetSurface()
                .environmentObject(center.probeRunner)
                .environment(\.carPalette, p)
                .preferredColorScheme(p.isDark ? .dark : .light)
                .presentationDetents([.large])
                .presentationBackground(p.sheet)
        }

        .sheet(isPresented: $showExtraProbe, onDismiss: {
            center.syncExtraProbeSection()
        }) {
            ExtraProbeSheet(snapshotProvider: { center.currentSnapshotLine() })
                .carSheetSurface()
                .environmentObject(center.extraProbeRunner)
                .environment(\.carPalette, p)
                .preferredColorScheme(p.isDark ? .dark : .light)
                .presentationDetents([.large])
                .presentationBackground(p.sheet)
        }
        .sheet(isPresented: $showAutoLog) {
            AutoEventLogView()
                .carSheetSurface()
                .environment(\.carPalette, p)
                .preferredColorScheme(p.isDark ? .dark : .light)
                .presentationDetents([.large])
                .presentationBackground(p.sheet)
        }
        .sheet(item: $sharePayload) { payload in
            PreparedShareSheet(text: payload.text) { completed in
                if completed {
                    sharedLabel = "已分享 · \(payload.complete ? "完整" : "部分包") · \(CarDebugCenter.timestamp(Date()))"
                }
            }
            .preferredColorScheme(p.isDark ? .dark : .light)
            .background(p.sheet.ignoresSafeArea())
            .presentationBackground(p.sheet)
            .presentationDetents([.medium, .large])
        }
        .overlay {
            if showClearConfirm {
                CarConfirmDialog(
                    title: "清空本地采集记录？",
                    message: "会新建空白轮次并清空当前本地采集记录，不会退出登录，也不会删除已另存的导出文件与车控联调探测记录；采集中清空后旧请求返回的结果会被丢弃。",
                    actions: [
                        CarDialogAction(title: "取消", role: .cancel) {
                            showClearConfirm = false
                        },
                        CarDialogAction(title: "清空本地采集记录", role: .destructive) {
                            showClearConfirm = false
                            center.clearDebugData()
                        }
                    ],
                    onDismiss: { showClearConfirm = false }
                )
            }
            if showNewRoundConfirm {
                CarConfirmDialog(
                    title: "新建本次采集？",
                    message: "会新开空白轮次，不继承旧轮完成度；历史轮次保留在归档中。",
                    actions: [
                        CarDialogAction(title: "取消", role: .cancel) {
                            showNewRoundConfirm = false
                        },
                        CarDialogAction(title: "新建空白轮次", role: .primary) {
                            showNewRoundConfirm = false
                            center.startNewRound()
                        }
                    ],
                    onDismiss: { showNewRoundConfirm = false }
                )
            }
        }
    }

    private var topBar: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("车上调试 · 数据采集")
                    .font(.car(22, weight: .heavy))
                    .foregroundStyle(p.text)
                Text("按步骤采集，无感日志 + 云端车况/场景 + 探测记录。数据只在本机生成。")
                    .font(.car(12, weight: .medium))
                    .foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button(action: onClose) {
                CarIcon("icon_close", size: 14)
                    .foregroundStyle(p.text2)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(p.surface2))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭")
        }
    }

    // MARK: - 自动记录入口（0.102）

    private var autoLogEntryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "record.circle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(p.accent)
                Text("自动记录与导出")
                    .font(.car(14, weight: .bold))
                    .foregroundStyle(p.text)
            }
            Text("\(autoRecorder.summaryText) · 只记录事件/数据变化，满了自动覆盖最旧记录")
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showAutoLog = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 12, weight: .semibold))
                    Text("打开自动记录").font(.car(13, weight: .semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(CarSecondaryButtonStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    // MARK: - 首屏目标入口与轮次

    private var goalCard: some View {
        let cloudBusy = center.isCollecting || center.runningStepID != nil
        return VStack(alignment: .leading, spacing: 10) {
            Text("本次采集目标").font(.car(14, weight: .bold)).foregroundStyle(p.text)

            VStack(alignment: .leading, spacing: 3) {
                Text("\(center.vehicleContextLabel) · 本轮 \(center.roundID.prefix(8)) · 开始 \(CarDebugCenter.timestamp(center.roundStartedAt))")
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)
                if let ended = center.roundEndedAt {
                    Text("已固化结束：\(CarDebugCenter.timestamp(ended))")
                        .font(.car(11, weight: .medium))
                        .foregroundStyle(p.text3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Button {
                center.collectLocalOnly()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "internaldrive").font(.system(size: 12, weight: .bold))
                    Text("仅采无感日志").font(.car(14, weight: .semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(CarPrimaryButtonStyle())

            Button {
                Task { await center.collectCloudOnly() }
            } label: {
                HStack(spacing: 8) {
                    if cloudBusy {
                        ProgressView().controlSize(.small).tint(p.accent)
                    } else {
                        Image(systemName: "cloud").font(.system(size: 12, weight: .bold))
                    }
                    Text(cloudBusy ? "云端车况采集中…" : "补采云端车况").font(.car(14, weight: .semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .opacity(cloudBusy ? 0.55 : 1)
            }
            .buttonStyle(CarSecondaryButtonStyle())
            .disabled(cloudBusy)

            Text("必须现场：第 7 步本机无感日志（后台事件/停车周期/现场摘要）。云端车辆/整车/驾驶/场景可事后联网补采，按实际时间记录并标注补采。第 8 步车控联调与充电/唤醒联调都可选，均不计入只读采集完成条件。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 8) {
                Button {
                    showNewRoundConfirm = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle").font(.system(size: 12, weight: .semibold))
                        Text("新建本次采集").font(.car(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(CarSecondaryButtonStyle())

                if let resume = center.resumableRound {
                    Button {
                        center.resumeLastRound()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.uturn.backward").font(.system(size: 12, weight: .semibold))
                            Text("继续上次（\(CarDebugCenter.timestamp(resume.startedAt)) · \(resume.vehicleLabel)）")
                                .font(.car(13, weight: .semibold))
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(CarSecondaryButtonStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    // MARK: - 现场采集引导

    private var guideCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) { guideExpanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Text("现场采集引导").font(.car(14, weight: .bold)).foregroundStyle(p.text)
                    Spacer()
                    Text(guideExpanded ? "收起" : "展开")
                        .font(.car(11, weight: .semibold))
                        .foregroundStyle(p.text3)
                    Image(systemName: guideExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.text3)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Text("下一步建议：\(guideNextSuggestion)")
                .font(.car(12, weight: .semibold))
                .foregroundStyle(p.accent)
                .fixedSize(horizontal: false, vertical: true)

            if guideExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    guideStepRow(index: "1", title: "现场实测", state: guideLocalState,
                                 detail: "自然接近/离车；可顺手加手动标记。至少两个不同时间标记才会记为“覆盖已核实”，不标记也能导出但会标未核实。停稳后点“仅采无感日志”。")
                    guideStepRow(index: "2", title: "云端只读", state: guideCloudState,
                                 detail: "点“补采云端车况”（车辆列表/整车/驾驶/场景列表/场景详情）。地库无网可回家或信号好时再补。")
                    guideStepRow(index: "3", title: "可选联调", state: guideProbeState,
                                 detail: "第 8 步车控联调与充电/唤醒联调可选，不做不影响只读采集完成度。充电/唤醒会实际操作车辆，需安全确认。")
                    guideStepRow(index: "4", title: "导出", state: guideExportState,
                                 detail: "第 9 步复制/分享会先固化结束时间、刷新第 7 步本机日志再生成清单；缺项与覆盖核实会如实标注。")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    private func guideStepRow(index: String, title: String, state: (label: String, color: Color), detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(index)
                .font(.car(11, weight: .bold))
                .foregroundStyle(p.accent)
                .frame(width: 20, height: 20)
                .background(Circle().fill(p.accentSoft))
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title).font(.car(12, weight: .bold)).foregroundStyle(p.text)
                    Text(state.label)
                        .font(.car(10, weight: .semibold))
                        .foregroundStyle(state.color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(state.color.opacity(0.12)))
                }
                Text(detail)
                    .font(.car(11))
                    .foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private func stepStatus(for id: String) -> DebugStepStatus {
        center.steps.first(where: { $0.id == id })?.status ?? .pending
    }

    private func isDone(_ status: DebugStepStatus) -> Bool {
        status == .success || status == .warning || status == .skipped
    }

    private var guideLocalState: (label: String, color: Color) {
        let status = stepStatus(for: DebugStepID.localLogs)
        if isDone(status) { return ("已采集", p.mint) }
        if status == .running { return ("采集中", p.accent) }
        if status == .failed { return ("失败可重试", p.red) }
        return ("待现场采集", p.amber)
    }

    private var guideCloudState: (label: String, color: Color) {
        let ids = [DebugStepID.session, DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver, DebugStepID.sceneList, DebugStepID.sceneDetails]
        let relevant = ids.filter { id in
            if id == DebugStepID.sceneDetails { return center.hasUsableSceneList || stepStatus(for: id) != .pending }
            return true
        }
        let statuses = relevant.map { stepStatus(for: $0) }
        if statuses.contains(.running) { return ("采集中", p.accent) }
        let doneCount = statuses.filter { isDone($0) }.count
        if doneCount == 0 { return ("待补采", p.amber) }
        if doneCount == statuses.count { return ("已就绪", p.mint) }
        if statuses.contains(.failed) { return ("部分失败", p.red) }
        return ("部分完成", p.amber)
    }

    private var guideProbeState: (label: String, color: Color) {
        let status = stepStatus(for: DebugStepID.probe)
        if isDone(status) { return ("已记录/跳过", p.text3) }
        if status == .running { return ("进行中", p.accent) }
        return ("可选", p.text3)
    }

    private var guideExportState: (label: String, color: Color) {
        if let prepared = center.preparedExport {
            if center.localLogsChangedAfterPrepared { return ("待刷新", p.amber) }
            return (prepared.complete ? "已准备（完整）" : "已准备（部分）", prepared.complete ? p.mint : p.amber)
        }
        return ("未准备", p.text3)
    }

    private var guideNextSuggestion: String {
        let localStatus = stepStatus(for: DebugStepID.localLogs)
        let cloudIDs = [DebugStepID.session, DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver, DebugStepID.sceneList] + (center.hasUsableSceneList ? [DebugStepID.sceneDetails] : [])
        let cloudReady = cloudIDs.allSatisfy { isDone(stepStatus(for: $0)) }
        let localReady = isDone(localStatus)

        if !localReady {
            if localStatus == .running || center.runningStepID == DebugStepID.localLogs {
                return "第 7 步本机无感日志正在采集中，稍等完成后再看云端缺项。"
            }
            if localStatus == .failed {
                return "第 7 步本机日志采集失败，可在现场停稳后重试“仅采无感日志”。"
            }
            return "现场停稳后先点“仅采无感日志”（第 7 步），这是本次现场证据的关键。"
        }
        if !cloudReady {
            if center.isCollecting || (center.runningStepID != nil && center.runningStepID != DebugStepID.localLogs) {
                return "云端车况正在采集中，完成后再看缺项。"
            }
            return "联网时点“补采云端车况”，把车辆/整车/驾驶/场景补齐；地库无网可稍后补。"
        }
        if center.preparedExport == nil {
            return "本机与云端已就绪，去第 9 步“准备并保存数据包”，再复制或分享。"
        }
        if center.localLogsChangedAfterPrepared {
            return "导出包已过旧（本机日志有新记录），去第 9 步重新准备后再复制/分享。"
        }
        return "已准备好，可复制/分享全部；如又做了新的现场测试，请新建本次采集。"
    }

    private var statusCard: some View {
        let rawColor: Color = center.localRawStatus == .ok ? p.mint : p.amber
        return VStack(alignment: .leading, spacing: 10) {
            Text("当前状态").font(.car(14, weight: .bold)).foregroundStyle(p.text)
            statusRow(icon: "person.crop.circle", text: center.sessionLine, tint: p.text2)
            statusRow(icon: "cloud", text: center.cloudLine, tint: p.text2)
            statusRow(icon: "car", text: center.snapshotLine, tint: p.text2)
            statusRow(icon: "internaldrive", text: "本机原始日志：\(center.localRawStatus.label)", tint: rawColor)
            if let evidence = center.localEvidence {
                let lastText = evidence.lastEventAt.map { CarDebugCenter.timestamp($0) } ?? "无"
                statusRow(icon: "waveform.path.ecg",
                          text: "后台实际事件：\(evidence.eventCount) 条 · 最后事件 \(lastText) · 重试计划 \(evidence.retryPlanCount) 条 · 停车周期 \(evidence.parkingCycleCount) 个",
                          tint: evidence.eventCount > 0 ? p.text2 : p.amber)
            }
            if let coverage = center.localEventCoverage {
                statusRow(icon: "checkmark.shield",
                          text: "事件覆盖：\(coverage.verified ? "已核实" : "未核实") · \(coverage.detail)",
                          tint: coverage.verified ? p.mint : p.amber)
            }
            statusRow(icon: "list.bullet", text: "有效场景列表：\(center.hasUsableSceneList ? "可用" : "不可用")", tint: center.hasUsableSceneList ? p.text2 : p.amber)
            if let date = center.lastCollectedAt {
                statusRow(icon: "clock", text: "最近采集：\(CarDebugCenter.timestamp(date)) · \(center.sections.count) 个数据段", tint: p.text3)
            } else {
                statusRow(icon: "clock", text: "最近采集：尚未采集 · \(center.sections.count) 个数据段", tint: p.text3)
            }
            Button {
                center.refreshSession()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.clockwise").font(.system(size: 11, weight: .bold))
                    Text("重新读取登录会话").font(.car(12, weight: .semibold))
                }
                .foregroundStyle(p.accent)
                .frame(minHeight: 34)
                .padding(.horizontal, 10)
                .background(Capsule().fill(p.accentSoft))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    private func statusRow(icon: String, text: String, tint: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(p.text3)
                .frame(width: 18)
            Text(text)
                .font(.car(12, weight: .medium))
                .foregroundStyle(tint)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var storageWarningCard: some View {
        if let warning = center.storageWarning {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(p.red)
                    Text("存储告警")
                        .font(.car(14, weight: .bold))
                        .foregroundStyle(p.red)
                }
                Text(warning)
                    .font(.car(12, weight: .medium))
                    .foregroundStyle(p.text)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    let prepared = center.prepareExport()
                    copy(prepared.text, label: "全部数据 · 已准备 \(CarDebugCenter.timestamp(prepared.preparedAt))")
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.on.doc").font(.system(size: 12, weight: .semibold))
                        Text("立即准备导出").font(.car(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(CarSecondaryButtonStyle())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .carCard(padding: 14, radius: 20)
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(p.red.opacity(0.45), lineWidth: 1)
            )
        }
    }

    private var progressCard: some View {
        let done = center.completedCount
        let total = center.totalActionableCount
        let progress = total == 0 ? 0 : Double(done) / Double(total)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("采集进度").font(.car(14, weight: .bold)).foregroundStyle(p.text)
                Spacer()
                Text("\(done) / \(total) 步")
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.text2)
            }
            ProgressView(value: progress)
                .tint(p.accent)
            Text(currentStepHint)
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
            Text("第 8 步车控联调与充电/唤醒联调可选跳过，不计入只读采集完成条件；云端各只读步骤相互独立（仅第 6 步场景详情依赖有效场景列表）；失败可重试，已成功的快照与错误历史都会保留。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    private var currentStepHint: String {
        guard let id = center.currentStepID else {
            return "主要只读步骤已完成；可随时导出，缺项会在清单中标明。"
        }
        let title = center.steps.first(where: { $0.id == id })?.title ?? id
        return "当前步骤：\(title) · 失败可重试，已采集到的数据会保留。"
    }

    // MARK: - 本轮结果卡

    @ViewBuilder
    private var resultsCard: some View {
        if !center.resultItems.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("本轮采集结果").font(.car(14, weight: .bold)).foregroundStyle(p.text)
                ForEach(center.resultItems) { item in
                    resultRow(item)
                }
                Text("HTTP 成功不等于数据齐全；缺失、过期、读取失败、未核实、可选跳过会按实际情况标出。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .carCard(padding: 14, radius: 20)
        }
    }

    private func resultRow(_ item: DebugResultItem) -> some View {
        HStack(alignment: .top, spacing: 8) {
            resultStatePill(item.state)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(item.detail)
                    .font(.car(11))
                    .foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private func resultStateColor(_ state: DebugResultState) -> Color {
        switch state {
        case .collected: return p.mint
        case .missing, .stale: return p.amber
        case .failed: return p.red
        case .unverified: return p.amber
        case .optionalSkipped: return p.text3
        }
    }

    private func resultStatePill(_ state: DebugResultState) -> some View {
        let color = resultStateColor(state)
        return Text(state.label)
            .font(.car(10, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.12)))
    }

    // MARK: - 步骤向导

    private func wizardList(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("采集步骤").font(.car(14, weight: .bold)).foregroundStyle(p.text)
            ForEach(Array(center.steps.enumerated()), id: \.element.id) { index, step in
                stepCard(step, index: index, proxy: proxy)
                    .id(step.id)
            }
        }
    }

    private func stepCard(_ step: DebugStepRecord, index: Int, proxy: ScrollViewProxy) -> some View {
        let isCurrent = center.currentStepID == step.id || (step.id == DebugStepID.export && center.currentStepID == nil)
        let unlocked = center.isStepUnlocked(step.id)
        let expanded = expandedStepIDs.contains(step.id) || isCurrent || step.status == .failed || step.status == .warning || step.status == .running
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                guard unlocked else { return }
                if expandedStepIDs.contains(step.id) { expandedStepIDs.remove(step.id) } else { expandedStepIDs.insert(step.id) }
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    stepBadge(index: index, status: step.status)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(step.title)
                                .font(.car(14, weight: .bold))
                                .foregroundStyle(unlocked ? p.text : p.text3)
                            statusPill(step.status)
                        }
                        if step.id == DebugStepID.localLogs {
                            Text("本机优先 · 不等待云端")
                                .font(.car(10, weight: .bold))
                                .foregroundStyle(p.mint)
                        }
                        Text(step.summary)
                            .font(.car(12, weight: .medium))
                            .foregroundStyle(unlocked ? p.text2 : p.text3)
                            .fixedSize(horizontal: false, vertical: true)
                        if !step.attempts.isEmpty {
                            Text("已尝试 \(step.attempts.count) 次")
                                .font(.car(11, weight: .medium))
                                .foregroundStyle(p.text3)
                        }
                    }
                    Spacer()
                    Image(systemName: expanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.text3)
                        .padding(.top, 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!unlocked)

            if !unlocked {
                Text(step.id == DebugStepID.sceneDetails ? "仅第 6 步依赖有效场景列表：请先成功读取场景列表（第 5 步）。" : "先完成上一步，再执行这里。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if expanded && unlocked {
                Text(step.purpose)
                    .font(.car(12))
                    .foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)

                if let guidance = step.guidance, !guidance.isEmpty, step.status == .failed || step.status == .warning || step.status == .skipped {
                    guidanceBox(guidance, status: step.status)
                }

                actionArea(for: step, index: index, proxy: proxy)

                if step.attempts.count > 1 {
                    DisclosureGroup("查看历史尝试（\(step.attempts.count)）") {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(step.attempts.reversed()) { attempt in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(CarDebugCenter.timestamp(attempt.at)) · \(attempt.status.label)")
                                        .font(.car(11, weight: .semibold))
                                        .foregroundStyle(p.text2)
                                    Text(attempt.summary)
                                        .font(.car(11))
                                        .foregroundStyle(p.text3)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if let guidance = attempt.guidance, !guidance.isEmpty {
                                        Text("怎么办：\(guidance)")
                                            .font(.car(11))
                                            .foregroundStyle(p.amber)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                        }
                        .padding(.top, 4)
                    }
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(p.text3)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
        .opacity(unlocked ? 1 : 0.55)
    }

    private func stepBadge(index: Int, status: DebugStepStatus) -> some View {
        let fill: Color
        let text: String
        switch status {
        case .success: fill = p.mint; text = "✓"
        case .warning: fill = p.amber; text = "!"
        case .failed: fill = p.red; text = "!"
        case .running: fill = p.accent; text = "\(index + 1)"
        case .skipped: fill = p.text3; text = "–"
        case .pending: fill = p.surface2; text = "\(index + 1)"
        }
        return ZStack {
            Circle().fill(fill.opacity(status == .pending ? 1 : 0.18))
            if status == .running {
                ProgressView().controlSize(.small).tint(p.accent)
            } else {
                Text(text)
                    .font(.car(12, weight: .bold))
                    .foregroundStyle(status == .pending ? p.text3 : fill)
            }
        }
        .frame(width: 30, height: 30)
    }

    private func statusPill(_ status: DebugStepStatus) -> some View {
        let color: Color = {
            switch status {
            case .success: return p.mint
            case .warning: return p.amber
            case .failed: return p.red
            case .running: return p.accent
            case .skipped, .pending: return p.text3
            }
        }()
        return Text(status.label)
            .font(.car(10, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.12)))
    }

    private func guidanceBox(_ text: String, status: DebugStepStatus) -> some View {
        let color = status == .failed ? p.red : p.amber
        return HStack(alignment: .top, spacing: 8) {
            Image(systemName: status == .failed ? "exclamationmark.triangle.fill" : "info.circle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)
            Text("怎么办：\(text)")
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(color.opacity(0.10)))
    }

    @ViewBuilder
    private func actionArea(for step: DebugStepRecord, index: Int, proxy: ScrollViewProxy) -> some View {
        if step.id == DebugStepID.probe {
            probeActions(step: step)
        } else if step.id == DebugStepID.export {
            exportActions(step: step)
        } else {
            normalStepActions(step: step, index: index, proxy: proxy)
        }
    }

    private func normalStepActions(step: DebugStepRecord, index: Int, proxy: ScrollViewProxy) -> some View {
        let isRunning = center.runningStepID == step.id
        let isLocalLogs = step.id == DebugStepID.localLogs
        let blockedByOtherStep = !isLocalLogs && center.runningStepID != nil
        return VStack(alignment: .leading, spacing: 8) {
            if isLocalLogs {
                Text("不访问网络，可随时单独执行；建议实测离车后再点，以覆盖最新后台事件。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                Task { @MainActor in
                    await center.runStep(step.id)
                    let finalStatus = center.step(step.id)?.status
                    if finalStatus == .success || finalStatus == .warning || finalStatus == .skipped {
                        jumpToNext(after: step.id, proxy: proxy)
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    if isRunning {
                        ProgressView().controlSize(.small).tint(p.accentInk)
                    } else {
                        Image(systemName: step.status == .pending ? "play.fill" : "arrow.clockwise")
                            .font(.system(size: 12, weight: .bold))
                    }
                    Text(isRunning ? "正在执行…" : primaryButtonTitle(for: step, index: index))
                        .font(.car(14, weight: .semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .opacity(blockedByOtherStep ? 0.55 : 1)
            }
            .buttonStyle(CarPrimaryButtonStyle())
            .disabled(isRunning || blockedByOtherStep)

            if (step.status == .success || step.status == .warning || step.status == .skipped), let next = nextStep(after: step.id), center.isStepUnlocked(next.id) {
                Button {
                    jumpTo(stepID: next.id, proxy: proxy)
                } label: {
                    HStack {
                        Text("下一步：\(next.title)")
                            .font(.car(12, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(p.accent)
                    .frame(minHeight: 20)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func probeActions(step: DebugStepRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            let confirmed = ProbeCatalog.plans.filter { center.probeRunner.confirmedProfile(for: $0.command.contractType) != nil }.count
            Text("可选步骤，默认可跳过，不计入只读采集完成条件；只在你主动操作时发送。")
                .font(.car(12, weight: .semibold))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
            Text("已记录 \(center.probeRunner.records.count) 条探测，已确认档位 \(confirmed)/\(ProbeCatalog.plans.count)。")
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)
            Text("建议顺序：寻车 30 秒 → 停止寻车 → 空调开关/温度 → 后窗除雾 → 座椅加热 → 车窗 → 后备箱 → 锁/解锁。每次只发一条，发完回车旁核实。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button {
                    center.markProbeOpened()
                    showProbe = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "wrench.and.screwdriver")
                        Text("打开车控联调")
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarPrimaryButtonStyle())

                Button {
                    center.skipProbeStep()
                } label: {
                    Text("跳过此步")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())
            }

            Button {
                showExtraProbe = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.car")
                    Text("打开充电与唤醒联调（已记录 \(center.extraProbeRunner.records.count) 条）")
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(CarSecondaryButtonStyle())
        }
    }

    // MARK: - 导出准备 / 复制 / 分享

    private func exportActions(step: DebugStepRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let guidance = step.guidance, !guidance.isEmpty {
                Text(guidance)
                    .font(.car(12))
                    .foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let prepared = center.preparedExport {
                preparedExportCard(prepared)
            }
            HStack(spacing: 8) {
                Button {
                    let prepared = center.prepareExport()
                    copy(prepared.text, label: "全部数据 · \(prepared.complete ? "完整" : "部分包") · 已准备 \(CarDebugCenter.timestamp(prepared.preparedAt))")
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.on.doc").font(.system(size: 12, weight: .semibold))
                        Text("复制全部").font(.car(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())

                Button {
                    let prepared = center.prepareExport()
                    sharePayload = PreparedSharePayload(text: prepared.text, roundID: prepared.roundID, complete: prepared.complete)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 12, weight: .semibold))
                        Text("分享全部").font(.car(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())
            }
            if center.preparedExport != nil {
                Button {
                    center.resetPreparedExport()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.counterclockwise").font(.system(size: 10, weight: .bold))
                        Text("重新准备").font(.car(11, weight: .semibold))
                    }
                    .foregroundStyle(p.accent)
                    .frame(minHeight: 30)
                    .padding(.horizontal, 10)
                    .background(Capsule().fill(p.accentSoft))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func preparedExportCard(_ prepared: DebugPreparedExport) -> some View {
        let completeColor: Color = prepared.complete ? p.mint : p.amber
        return VStack(alignment: .leading, spacing: 6) {
            Text("已准备数据包：\(CarDebugCenter.timestamp(prepared.preparedAt)) · 固化结束 \(CarDebugCenter.timestamp(prepared.endedAt)) · 轮次 \(prepared.roundID.prefix(8))")
                .font(.car(12, weight: .semibold))
                .foregroundStyle(p.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(prepared.complete ? "完整（所有所需数据已成功采集且无错误）" : "部分包 · 缺项 \(prepared.missingNotes.count) 项（不显示为完整）")
                .font(.car(12, weight: .bold))
                .foregroundStyle(completeColor)
                .fixedSize(horizontal: false, vertical: true)
            if !prepared.missingNotes.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(prepared.missingNotes.enumerated()), id: \.offset) { _, note in
                        Text("- \(note)")
                            .font(.car(11))
                            .foregroundStyle(p.amber)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if prepared.fileSaved {
                Text("已另存不可变文件：\(prepared.fileURL?.lastPathComponent ?? "")")
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(p.mint)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("未写入本地文件：\(prepared.fileError ?? "未保存")；仍可复制或分享当前内容")
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(p.amber)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if center.localLogsChangedAfterPrepared {
                Text("已准备包生成后本机日志有新记录（当前包截止 \(CarDebugCenter.timestamp(prepared.endedAt))）")
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(p.amber)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    center.resetPreparedExport()
                    let fresh = center.prepareExport()
                    sharePayload = PreparedSharePayload(text: fresh.text, roundID: fresh.roundID, complete: fresh.complete)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.clockwise")
                        Text("刷新并分享最新日志")
                    }
                    .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(CarSecondaryButtonStyle())
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.surface2))
    }

    private var exportBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let copiedLabel {
                Text("已复制：\(copiedLabel)")
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.mint)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let sharedLabel {
                Text(sharedLabel)
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.mint)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if center.localLogsChangedAfterPrepared {
                Text("已准备包生成后本机日志有新记录：复制/分享会自动重新准备并采集最新第 7 步（旧文件保持不变）。")
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(p.amber)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("复制/分享都会先执行同一次显式准备：固化本轮结束时间 → 刷新第 7 步本机日志 → 生成缺项清单与不可变文件（同一状态复用同一份结果）。准备完成不等于已复制/已分享/已写入文件。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
            Text("导出包含：导出核实清单 + 向导记录 + 当前数据段（含采集时间）+ 历史成功快照全文 + 最近错误 + 手动标记 + 有记录时的探测；数据只在本机生成。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - 数据段 / 错误 / 历史 / 手动标记

    private var sectionsList: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("原始数据段（\(center.sections.count)）").font(.car(14, weight: .bold)).foregroundStyle(p.text)
                Spacer()
            }
            if center.sections.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray").font(.system(size: 24)).foregroundStyle(p.text3)
                    Text("还没有数据段").font(.car(14, weight: .semibold)).foregroundStyle(p.text)
                    Text("点上面的「仅采无感日志」即可立即采集第 7 步本机日志；云端步骤成功后也会生成对应数据段。")
                        .font(.car(12))
                        .foregroundStyle(p.text2)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
                .carCard(padding: 16, radius: 20)
            } else {
                ForEach(center.sections) { section in
                    sectionCard(section)
                }
            }
        }
    }

    private func sectionCard(_ section: CollectedSection) -> some View {
        let isOpen = expandedSectionIDs.contains(section.id)
        let isPlaceholder = center.isSectionPlaceholder(section)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    if isOpen { expandedSectionIDs.remove(section.id) } else { expandedSectionIDs.insert(section.id) }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isOpen ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(p.text3)
                            .frame(width: 14)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(section.title)
                                .font(.car(13, weight: .semibold))
                                .foregroundStyle(p.text)
                                .multilineTextAlignment(.leading)
                            HStack(spacing: 6) {
                                Text("\(section.charCount) 字")
                                    .font(.car(11, weight: .medium))
                                    .foregroundStyle(p.text3)
                                if isPlaceholder {
                                    Text("仅占位（未采集）")
                                        .font(.car(10, weight: .bold))
                                        .foregroundStyle(p.amber)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(p.amberSoft))
                                }
                            }
                            if let at = center.sectionCollectedAt(section) {
                                Text("采集于 \(CarDebugCenter.timestamp(at))")
                                    .font(.car(11, weight: .medium))
                                    .foregroundStyle(p.text3)
                            } else {
                                Text("未记录采集时间")
                                    .font(.car(11, weight: .medium))
                                    .foregroundStyle(p.amber)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    copy(section.text, label: section.title)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(p.accent)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(p.accentSoft))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("复制\(section.title)")

                ShareLink(item: section.text) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(p.text2)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(p.surface2))
                }
                .buttonStyle(.plain)
            }

            if isOpen {
                ScrollView {
                    Text(section.text)
                        .font(.system(size: 10, weight: .regular, design: .monospaced))
                        .foregroundStyle(p.text2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(maxHeight: 230)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.inputBg))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 12, radius: 18)
    }

    @ViewBuilder
    private var errorsCard: some View {
        if !center.latestErrors.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("最近采集错误（\(center.latestErrors.count)）").font(.car(14, weight: .bold)).foregroundStyle(p.text)
                ForEach(center.latestErrors) { error in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(CarDebugCenter.timestamp(error.at)) · \(error.title)")
                            .font(.car(12, weight: .semibold))
                            .foregroundStyle(p.text)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(error.message)
                            .font(.car(11))
                            .foregroundStyle(p.red)
                            .fixedSize(horizontal: false, vertical: true)
                        if let resolved = center.errorResolution(error) {
                            Text("已恢复：后续成功快照 \(CarDebugCenter.timestamp(resolved)) 已覆盖")
                                .font(.car(11, weight: .semibold))
                                .foregroundStyle(p.mint)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text("未解决 · \(center.lastSuccessLabel(for: error.sectionID))")
                                .font(.car(11))
                                .foregroundStyle(p.amber)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.redSoft))
                }
                Text("成功快照不会被后续失败覆盖；保留错误历史，但已恢复（后续成功）的错误不再计入缺项。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .carCard(padding: 14, radius: 20)
        }
    }

    private var snapshotGroups: [SnapshotGroup] {
        let grouped = Dictionary(grouping: center.snapshots, by: { $0.sectionID })
        return grouped.keys.sorted().compactMap { key -> SnapshotGroup? in
            guard let list = grouped[key], !list.isEmpty else { return nil }
            let sorted = list.sorted { $0.collectedAt > $1.collectedAt }
            return SnapshotGroup(id: key, title: sorted.first?.title ?? key, items: sorted)
        }
    }

    @ViewBuilder
    private var snapshotHistoryCard: some View {
        if !center.snapshots.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                DisclosureGroup("成功快照历史（\(center.snapshots.count)）") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(snapshotGroups) { group in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(group.title)（\(group.items.count)）")
                                    .font(.car(12, weight: .semibold))
                                    .foregroundStyle(p.text)
                                    .fixedSize(horizontal: false, vertical: true)
                                ForEach(group.items) { snapshot in
                                    snapshotRow(snapshot)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.top, 6)
                }
                .font(.car(13, weight: .bold))
                .foregroundStyle(p.text)
                Text("同段保留最近多次成功（含最近两次 A/B），按采集时间倒序；失败不会覆盖已成功快照。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .carCard(padding: 14, radius: 20)
        }
    }

    private func snapshotRow(_ snapshot: DebugSectionSnapshot) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text("\(CarDebugCenter.timestamp(snapshot.collectedAt)) · \(snapshot.title) · 轮次 \(snapshot.roundID.prefix(8)) · \(snapshot.text.count) 字")
                .font(.car(11))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
            if snapshot.isPlaceholder {
                Text("仅占位")
                    .font(.car(10, weight: .bold))
                    .foregroundStyle(p.amber)
            }
            Spacer(minLength: 0)
        }
    }

    private var markersCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("现场手动标记（相对本轮开始）").font(.car(14, weight: .bold)).foregroundStyle(p.text)
            Text("可事后补点，按点击时刻记录相对本轮开始的偏移；接近/到门/离车/折返/实际结果等标记同时用于核对第 7 步后台事件覆盖时间段；不需要接近前把 App 切到前台，实际事件以第 7 步后台事件明细为准。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                ForEach(DebugEventMarker.Kind.allCases, id: \.self) { kind in
                    Button {
                        center.addMarker(kind)
                    } label: {
                        Text(kind.label)
                            .font(.car(12, weight: .semibold))
                            .foregroundStyle(p.text)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.surface2))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(p.line2, lineWidth: 1)
                            )
                    }
                    .buttonStyle(PressableButtonStyle())
                }
            }
            if center.markers.isEmpty {
                Text("尚未添加手动标记（可选）")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(center.markers.reversed()) { marker in
                        Text("\(DebugExportBuilder.formatOffset(marker.offsetSeconds)) · \(CarDebugCenter.timestamp(marker.at)) · \(marker.kind.label)")
                            .font(.car(11, weight: .medium))
                            .foregroundStyle(p.text2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    private var dangerZone: some View {
        Button {
            showClearConfirm = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "trash")
                Text("清空本地采集记录")
            }
            .font(.car(12, weight: .semibold))
            .foregroundStyle(p.red)
            .frame(maxWidth: .infinity, minHeight: 40)
        }
        .buttonStyle(.plain)
    }

    private var privacyNote: some View {
        Text("隐私提醒：采集包只在本机生成，不上传。里面可能包含车辆位置坐标、场景配置、蓝牙原始诊断与车架号尾号；只保存给自己或发给可信的人，不要贴到公开仓库、公开群聊或 Issue。导出文件会另存到本机 Documents/RisingKeyExports，只保存在本机，请勿公开发布。")
            .font(.car(11))
            .foregroundStyle(p.text3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 4)
    }

    private func primaryButtonTitle(for step: DebugStepRecord, index: Int) -> String {
        switch step.status {
        case .pending: return "开始第 \(index + 1) 步 · \(step.title)"
        case .running: return "正在执行…"
        case .success: return "重新执行本步"
        case .warning: return "重试本步"
        case .failed: return "重试本步"
        case .skipped: return "重新执行本步"
        }
    }

    private func nextStep(after id: String) -> DebugStepRecord? {
        guard let idx = center.steps.firstIndex(where: { $0.id == id }) else { return nil }
        let next = center.steps.index(after: idx)
        guard next < center.steps.endIndex else { return nil }
        return center.steps[next]
    }

    private func jumpToNext(after id: String, proxy: ScrollViewProxy) {
        guard let next = nextStep(after: id) else { return }
        jumpTo(stepID: next.id, proxy: proxy)
    }

    private func jumpTo(stepID: String, proxy: ScrollViewProxy) {
        expandedStepIDs.insert(stepID)
        withAnimation(.easeInOut(duration: 0.2)) {
            proxy.scrollTo(stepID, anchor: .top)
        }
    }

    private func copy(_ text: String, label: String) {
        UIPasteboard.general.string = text
        copiedLabel = label
        copiedTask?.cancel()
        copiedTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            if !Task.isCancelled { copiedLabel = nil }
        }
    }
}

// MARK: - 导出分享载荷与系统分享面板

private struct PreparedSharePayload: Identifiable {
    let id = UUID()
    let text: String
    let roundID: String
    let complete: Bool
}

private struct PreparedShareSheet: UIViewControllerRepresentable {
    let text: String
    let onComplete: (Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        vc.completionWithItemsHandler = { _, completed, _, _ in
            DispatchQueue.main.async { onComplete(completed) }
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - 快照历史分组

private struct SnapshotGroup: Identifiable {
    let id: String
    let title: String
    let items: [DebugSectionSnapshot]
}
