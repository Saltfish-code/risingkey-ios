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

/// 车上调试与数据采集页。按步骤引导采集；只做只读请求，车控探测仅在用户主动操作时发送。
struct DebugDataView: View {
    @ObservedObject var center: CarDebugCenter
    let onClose: () -> Void

    @Environment(\.carPalette) private var p
    @State private var showProbe = false
    @State private var expandedStepIDs: Set<String> = []
    @State private var expandedSectionIDs: Set<String> = []
    @State private var copiedLabel: String?
    @State private var copiedTask: Task<Void, Never>?
    @State private var showClearConfirm = false

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    topBar
                    statusCard
                    progressCard
                    wizardList(proxy: proxy)
                    exportBar
                    sectionsList
                    dangerZone
                    privacyNote
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(p.bg.ignoresSafeArea())
        }
        .sheet(isPresented: $showProbe, onDismiss: {
            center.syncProbeStepSummary(opened: false)
        }) {
            ProbeSheet(snapshotProvider: { center.currentSnapshotLine() },
                       refreshSnapshot: { await center.refreshSnapshotSummaryForProbe() })
                .environmentObject(center.probeRunner)
                .environment(\.carPalette, p)
                .presentationDetents([.large])
                .presentationBackground(p.sheet)
        }
        .confirmationDialog("清空本地采集记录？", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("清空本地采集记录", role: .destructive) {
                center.clearDebugData()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("会清空向导记录和已采集的数据段，不会退出登录，也不会删除车控联调里已保存的探测记录。")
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
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(p.text2)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(p.surface2))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭")
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("当前状态").font(.car(14, weight: .bold)).foregroundStyle(p.text)
            statusRow(icon: "person.crop.circle", text: center.sessionLine, tint: p.text2)
            statusRow(icon: "cloud", text: center.cloudLine, tint: p.text2)
            statusRow(icon: "car", text: center.snapshotLine, tint: p.text2)
            if let date = center.lastCollectedAt {
                statusRow(icon: "clock", text: "最近采集：\(CarDebugCenter.timestamp(date)) · \(center.sections.count) 个数据段", tint: p.text3)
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
            Text(center.currentStepID == nil ? "主要步骤已完成，可以导出数据包。" : "按顺序执行当前步骤；失败可重试，已采集到的数据会保留。")
                .font(.car(11))
                .foregroundStyle(p.text3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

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
                Text("先完成上一步，再执行这里。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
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
        VStack(alignment: .leading, spacing: 8) {
            let isRunning = center.runningStepID == step.id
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
            }
            .buttonStyle(CarPrimaryButtonStyle())
            .disabled(isRunning || center.runningStepID != nil)

            if (step.status == .success || step.status == .warning || step.status == .skipped), let next = nextStep(after: step.id) {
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
            Text("已记录 \(center.probeRunner.records.count) 条探测，已确认档位 \(confirmed)/\(ProbeCatalog.plans.count)。")
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)
            Text("建议顺序：寻车 3 秒 → 停止寻车 → 空调开关/温度 → 后窗除雾 → 座椅加热 → 车窗 → 后备箱 → 锁/解锁。每次只发一条，发完回车旁核实。")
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
        }
    }

    private func exportActions(step: DebugStepRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let guidance = step.guidance, !guidance.isEmpty {
                Text(guidance).font(.car(12)).foregroundStyle(p.text2).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Button {
                    center.markExportReady()
                    copy(center.bundleText(), label: "全部数据")
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.on.doc").font(.system(size: 12, weight: .semibold))
                        Text("复制全部").font(.car(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())

                ShareLink(item: center.bundleText()) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 12, weight: .semibold))
                        Text("分享全部").font(.car(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())
                .simultaneousGesture(TapGesture().onEnded { center.markExportReady() })
            }
        }
    }

    private var exportBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let copiedLabel {
                Text("已复制：\(copiedLabel)")
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.mint)
            }
            Text("导出会包含：采集向导记录（每次尝试的时间/结果/怎么办）+ 所有原始数据段。数据只在本机生成，不会上传。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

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
                    Text("从上面的第 1 步开始，成功后会自动生成对应数据段。")
                        .font(.car(12))
                        .foregroundStyle(p.text2)
                        .multilineTextAlignment(.center)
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
                            Text("\(section.charCount) 字")
                                .font(.car(11, weight: .medium))
                                .foregroundStyle(p.text3)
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
        Text("隐私提醒：采集包只在本机生成，不上传。里面可能包含车辆位置坐标、场景配置、蓝牙原始诊断与车架号尾号；只保存给自己或发给可信的人，不要贴到公开仓库、公开群聊或 Issue。")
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
