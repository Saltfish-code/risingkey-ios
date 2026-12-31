import SwiftUI
import UIKit

/// 从旧界面「我的 → 车上调试 · 数据采集」打开的真实调试页（不依赖预览替身）。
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

/// 车上调试与数据采集页。只做只读采集；探测记录只来自用户主动操作的「车控联调」。
struct DebugDataView: View {
    @ObservedObject var center: CarDebugCenter
    let onClose: () -> Void

    @Environment(\.carPalette) private var p
    @State private var showProbe = false
    @State private var expanded: Set<String> = ["env"]
    @State private var copiedLabel: String?
    @State private var copiedTask: Task<Void, Never>?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                topBar
                statusCard
                actionCard
                if let notice = center.notice {
                    Text(notice)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(p.mint)
                }
                exportBar
                sectionsList
                privacyNote
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .background(p.bg.ignoresSafeArea())
        .sheet(isPresented: $showProbe) {
            ProbeSheet(snapshotProvider: { center.currentSnapshotLine() })
                .environmentObject(center.probeRunner)
                .environment(\.carPalette, p)
                .presentationDetents([.large])
                .presentationBackground(p.sheet)
        }
    }

    private var topBar: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("车上调试 · 数据采集")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(p.text)
                Text("只读采集无感日志 + 云端车况/场景 + 探测记录，生成的文本只在本机")
                    .font(.system(size: 12, weight: .medium))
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
            Text("当前状态").font(.system(size: 14, weight: .bold)).foregroundStyle(p.text)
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
                    Text("重新读取登录会话").font(.system(size: 12, weight: .semibold))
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
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(tint)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("采集").font(.system(size: 14, weight: .bold)).foregroundStyle(p.text)

            Button {
                Task { await center.collectAll() }
            } label: {
                HStack(spacing: 8) {
                    if center.isCollecting {
                        ProgressView().controlSize(.small).tint(p.accentInk)
                    } else {
                        Image(systemName: "tray.and.arrow.down.fill").font(.system(size: 14, weight: .bold))
                    }
                    Text(center.isCollecting ? "正在采集…" : "一键采集（无感 + 云端只读）")
                        .font(.system(size: 15, weight: .semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(CarPrimaryButtonStyle())
            .disabled(center.isCollecting)

            HStack(spacing: 8) {
                Button {
                    center.collectLocalOnly()
                } label: {
                    Text("只刷新无感日志").frame(maxWidth: .infinity, minHeight: 42)
                }
                .buttonStyle(CarSecondaryButtonStyle())
                .disabled(center.isCollecting)

                Button {
                    Task { await center.collectCloudOnly() }
                } label: {
                    Text("只采集云端只读").frame(maxWidth: .infinity, minHeight: 42)
                }
                .buttonStyle(CarSecondaryButtonStyle())
                .disabled(center.isCollecting)
            }

            Button {
                showProbe = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "wrench.and.screwdriver").font(.system(size: 13, weight: .semibold))
                    Text("车控联调（真机字段探测）").font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(p.text2)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    private var exportBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    copy(center.bundleText(), label: "全部数据")
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.on.doc").font(.system(size: 12, weight: .semibold))
                        Text("复制全部").font(.system(size: 13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())

                ShareLink(item: center.bundleText()) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 12, weight: .semibold))
                        Text("分享全部").font(.system(size: 13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())
            }
            if let copiedLabel {
                Text("已复制：\(copiedLabel)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(p.mint)
            }
            Text("先点「一键采集」，再点「复制全部」或「分享全部」；分享对象选自己的文件传输助手 / 备忘录即可。")
                .font(.system(size: 11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var sectionsList: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("数据段（\(center.sections.count)）").font(.system(size: 14, weight: .bold)).foregroundStyle(p.text)
                Spacer()
            }
            if center.sections.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray").font(.system(size: 24)).foregroundStyle(p.text3)
                    Text("还没有采集").font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text)
                    Text("点上方「一键采集」。无感日志来自现有无感引擎；云端只读需要已登录并选择车辆。")
                        .font(.system(size: 12))
                        .foregroundStyle(p.text2)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 150)
                .carCard(padding: 16, radius: 20)
            } else {
                ForEach(center.sections) { section in
                    sectionCard(section)
                }
            }
        }
    }

    private func sectionCard(_ section: CollectedSection) -> some View {
        let isOpen = expanded.contains(section.id)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    toggle(section.id)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isOpen ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(p.text3)
                            .frame(width: 14)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(section.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(p.text)
                                .multilineTextAlignment(.leading)
                            Text("\(section.charCount) 字")
                                .font(.system(size: 11, weight: .medium))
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

    private var privacyNote: some View {
        Text("隐私提醒：采集包只在本机生成，不上传。里面可能包含车辆位置坐标、场景配置、蓝牙原始诊断与车架号尾号；只保存给自己或发给可信的人，不要贴到公开仓库、公开群聊或 Issue。")
            .font(.system(size: 11))
            .foregroundStyle(p.text3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 4)
    }

    private func toggle(_ id: String) {
        if expanded.contains(id) { expanded.remove(id) } else { expanded.insert(id) }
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
