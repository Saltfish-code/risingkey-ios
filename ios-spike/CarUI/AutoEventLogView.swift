import SwiftUI
import UIKit

/// 0.102：自动记录子页。只做查看、上限设置与导出；现有调试页/探测页保留作旧调试。
struct AutoEventLogView: View {
    @ObservedObject private var recorder: AutoEventRecorder = AutoEventRecorder.shared
    @Environment(\.carPalette) private var p
    @Environment(\.dismiss) private var dismiss

    @State private var copiedLabel: String?
    @State private var copiedTask: Task<Void, Never>?
    @State private var showClearConfirm = false

    private static let eventOptions = [300, 500, 1000, 2000]
    private static let byteOptions = [524_288, 1_000_000, 2_000_000]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                CarSheetHeader(title: "自动记录", subtitle: recorder.summaryText) { dismiss() }
                settingsCard
                actionCard
                recordsCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 30)
        }
        .background(p.sheet.ignoresSafeArea())
        .overlay {
            if showClearConfirm {
                CarConfirmDialog(
                    title: "清空自动记录？",
                    message: "会删除本机保存的全部自动记录（Documents/RisingKeyAutoEvents.json）；不影响现有调试页的采集数据和探测记录，也不会退出登录。",
                    actions: [
                        CarDialogAction(title: "取消", role: .cancel) {
                            showClearConfirm = false
                        },
                        CarDialogAction(title: "清空自动记录", role: .destructive) {
                            showClearConfirm = false
                            copiedTask?.cancel()
                            copiedLabel = nil
                            recorder.clear()
                        }
                    ],
                    onDismiss: { showClearConfirm = false }
                )
            }
        }
        .onDisappear {
            copiedTask?.cancel()
            copiedTask = nil
        }
    }

    // MARK: - 上限设置

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("记录上限").font(.car(14, weight: .bold)).foregroundStyle(p.text)

            Text("事件上限（条）").font(.car(12, weight: .semibold)).foregroundStyle(p.text2)
            Picker("事件上限", selection: eventSelection) {
                ForEach(Self.eventOptions, id: \.self) { value in
                    Text("\(value) 条").tag(value)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Text("大小上限").font(.car(12, weight: .semibold)).foregroundStyle(p.text2)
            Picker("大小上限", selection: byteSelection) {
                ForEach(Self.byteOptions, id: \.self) { value in
                    Text(Self.byteLabel(value)).tag(value)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Text("当前占用：\(recorder.summaryText)（\(recorder.totalBytes) 字节）")
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)

            Text("每条事件写入后立即落盘（Documents/RisingKeyAutoEvents.json），App 被杀也不丢已记录的数据。超过条数或大小任一上限时，自动覆盖最旧的记录并保留最新。只记录事件和数据变化，不写账号、VIN、手机号、token、密钥。位置诊断按已确认口径保留 5–6 位小数，其余原有采集包仍按 2 位脱敏。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    private var eventSelection: Binding<Int> {
        Binding(
            get: {
                Self.eventOptions.min(by: { abs($0 - recorder.maxEvents) < abs($1 - recorder.maxEvents) })
                    ?? recorder.maxEvents
            },
            set: { recorder.maxEvents = $0 }
        )
    }

    private var byteSelection: Binding<Int> {
        Binding(
            get: {
                Self.byteOptions.min(by: { abs($0 - recorder.maxBytes) < abs($1 - recorder.maxBytes) })
                    ?? recorder.maxBytes
            },
            set: { recorder.maxBytes = $0 }
        )
    }

    private static func byteLabel(_ bytes: Int) -> String {
        switch bytes {
        case 524_288: return "512 KB"
        case 1_000_000: return "1 MB"
        case 2_000_000: return "2 MB"
        default: return String(format: "%.1f MB", Double(bytes) / 1_000_000.0)
        }
    }

    // MARK: - 操作

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let copiedLabel {
                Text(copiedLabel)
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.mint)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Button {
                    copyText()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.on.doc").font(.system(size: 12, weight: .semibold))
                        Text("复制文本").font(.car(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())

                ShareLink(item: recorder.exportText()) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 12, weight: .semibold))
                        Text("分享文本").font(.car(13, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(CarSecondaryButtonStyle())
            }

            Button {
                showClearConfirm = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "trash").font(.system(size: 12, weight: .semibold))
                    Text("清空自动记录").font(.car(13, weight: .semibold))
                }
                .foregroundStyle(recorder.records.isEmpty ? p.text3 : p.red)
                .frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(.plain)
            .disabled(recorder.records.isEmpty)

            Text("复制和分享都导出文本格式：每行一条，按时间正序，格式为「ISO 时间 | 分类 | 事件 | key=value」。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    private func copyText() {
        let text = recorder.exportText()
        UIPasteboard.general.string = text
        copiedLabel = text.isEmpty ? "还没有记录可复制" : "已复制 \(recorder.records.count) 条 · \(recorder.summaryText)"
        copiedTask?.cancel()
        copiedTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            if !Task.isCancelled { copiedLabel = nil }
        }
    }

    // MARK: - 记录列表

    private var recordsCard: some View {
        let latest = Array(recorder.records.reversed().prefix(200))
        let title = recorder.records.count > 200
            ? "记录（共 \(recorder.records.count) 条，最新在前，列表只显示最近 200 条，导出包含全部）"
            : "记录（\(recorder.records.count) 条，最新在前）"
        return VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.car(14, weight: .bold))
                .foregroundStyle(p.text)
                .fixedSize(horizontal: false, vertical: true)

            if latest.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray").font(.system(size: 22)).foregroundStyle(p.text3)
                    Text("还没有自动记录").font(.car(13, weight: .semibold)).foregroundStyle(p.text)
                    Text("App 运行期间只要有事件或数据变化就会写入这里；后台进出、接近/离开车辆、恢复/重连时会出现新记录。")
                        .font(.car(11))
                        .foregroundStyle(p.text2)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: 110)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(latest) { record in
                        recordRow(record)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 14, radius: 20)
    }

    private func recordRow(_ record: AutoEventRecord) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Text(timeText(record.at))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.text2)
                Text(record.category)
                    .font(.car(10, weight: .bold))
                    .foregroundStyle(p.accent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(p.accentSoft))
                Text(record.event)
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.text)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
            if !record.details.isEmpty {
                Text(detailsLine(record.details))
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .foregroundStyle(p.text2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.surface2))
    }

    private func timeText(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        return String(format: "%02d:%02d:%02d", parts.hour ?? 0, parts.minute ?? 0, parts.second ?? 0)
    }

    private func detailsLine(_ details: [String: String]) -> String {
        details.keys.sorted().map { "\($0)=\(details[$0] ?? "")" }.joined(separator: "  ")
    }
}
