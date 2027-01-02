import SwiftUI

/// 充电模块：展示快照里的充电状态；充电启停、上限、电流、充电口盖与预约充电都走云端指令，车辆离线时由云端先唤醒。
struct ChargingSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    private var snapshot: CarSnapshot { store.snapshot }
    private var charging: Bool? { snapshot.charging }

    /// 预约充电开关直接读写车端快照，不在本地保留草稿。
    private var reserveBinding: Binding<Bool> {
        Binding(
            get: { snapshot.battery?.reserveEnabled ?? false },
            set: { newValue in
                _ = store.sendCharge(newValue ? .reserveOn : .reserveOff)
            }
        )
    }

    /// 车端已上报预约开始/结束时间就显示车端值，否则显示官方预设时段。
    private var reserveTimeText: String {
        let start = snapshot.battery?.reserveStart?.trimmingCharacters(in: .whitespacesAndNewlines)
        let end = snapshot.battery?.reserveEnd?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let start, !start.isEmpty, let end, !end.isEmpty { return "\(start)–\(end)" }
        return "00:00–07:59"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                CarSheetHeader(title: "充电", subtitle: statusSubtitle) { dismiss() }
                statusCard
                scheduleCard
                controlCard
                Text("充电指令走云端，车辆离线时会先自动唤醒；回执与状态会自动刷新。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
            }
            .padding(18)
        }
    }

    private var statusSubtitle: String {
        if charging == true {
            if let remain = snapshot.battery?.remainMin, remain > 0 { return "\(chargeStatusLabel) · 还需 \(remain) 分钟" }
        }
        return chargeStatusLabel
    }

    /// 官方 bmsChargeStatus 码表映射（慢充中/快充中/充电完成/已连接未充电/充电已预约等），没有码时按已确认布尔/未知区分。
    private var chargeStatusLabel: String {
        if let code = snapshot.battery?.chargeStatusCode {
            if code == 0 { return "未插枪" }
            return snapshot.battery?.chargeStatusText ?? "未知"
        }
        if let charging {
            return charging ? "充电中" : "未在充电"
        }
        return "充电状态未知"
    }

    private var statusTitle: String {
        snapshot.chargingStateLabel
    }

    private var statusColor: Color {
        if charging == true { return p.mint }
        if snapshot.lowBattery && charging == false { return p.red }
        if charging == nil { return p.text2 }
        return p.text
    }

    private var socText: String {
        guard let soc = snapshot.battery?.soc else { return "--%" }
        return String(format: "%.0f%%", soc)
    }

    private var rangeText: String {
        guard let range = snapshot.battery?.rangeKm else { return "-- km" }
        return String(format: "%.0f km", range)
    }

    private var sohText: String {
        guard let soh = snapshot.battery?.sohPct else { return "--" }
        return String(format: "%.0f%%", soh)
    }

    private var chargingLine: String {
        if let remain = snapshot.battery?.remainMin, remain > 0 { return "还需 \(remain) 分钟" }
        return chargeStatusLabel
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(statusTitle)
                    .font(.car(16, weight: .bold))
                    .foregroundStyle(statusColor)
                Spacer()
                HStack(spacing: 4) {
                    Text("电池健康")
                        .font(.car(12, weight: .medium))
                        .foregroundStyle(p.text3)
                    Text(sohText)
                        .font(.car(12, weight: .bold))
                        .foregroundStyle(p.text2)
                }
            }
            .padding(.bottom, 10)

            HStack(alignment: .firstTextBaseline) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(socText)
                        .font(.carNumber(40, weight: .heavy))
                        .foregroundStyle(charging == true ? p.mint : p.text)
                    Text("电量")
                        .font(.car(13, weight: .bold))
                        .foregroundStyle(p.text3)
                }
                Spacer()
                Text(rangeText)
                    .font(.carNumber(18, weight: .bold))
                    .foregroundStyle(p.text2)
            }
            .padding(.bottom, 12)

            CarBatteryBar(soc: snapshot.battery?.soc, charging: charging == true, height: 8)
                .padding(.bottom, 12)
            HStack(spacing: 6) {
                Image(systemName: charging == true ? "bolt.fill" : (charging == false ? "bolt.slash" : "questionmark.circle"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(charging == true ? p.mint : p.text3)
                Text(charging == true ? chargingLine : chargeStatusLabel)
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(charging == true ? p.mint : p.text2)
                Spacer()
                if charging == true, let powerText = snapshot.battery?.confirmedChargePowerText {
                    Text(powerText + " · ")
                        .font(.carNumber(12, weight: .medium))
                        .foregroundStyle(p.text3)
                }
                Text(snapshot.battery?.chargeLimitText ?? "上限未知")
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.text3)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(p.surface)
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(p.hairline, lineWidth: 1))
        )
    }

    private var scheduleCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("预约充电")
                        .font(.car(15, weight: .bold))
                        .foregroundStyle(p.text)
                    Text("预设时段 00:00–07:59")
                        .font(.car(12))
                        .foregroundStyle(p.text3)
                }
                Spacer()
                Toggle("", isOn: reserveBinding)
                    .labelsHidden()
                    .tint(p.mint)
                    .disabled(store.isCommandBusy)
                    .accessibilityLabel("预约充电")
            }
            Divider().overlay(p.hairline).padding(.vertical, 14)
            HStack(alignment: .firstTextBaseline) {
                Text("车端预约时段")
                    .font(.car(14, weight: .semibold))
                    .foregroundStyle(p.text2)
                Spacer()
                Text(reserveTimeText)
                    .font(.carNumber(15, weight: .bold))
                    .foregroundStyle(p.text)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(p.surface)
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(p.hairline, lineWidth: 1))
        )
    }

    private var controlCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("充电控制")
                .font(.car(15, weight: .bold))
                .foregroundStyle(p.text)

            HStack(spacing: 6) {
                Text("充电上限")
                    .font(.car(14, weight: .medium))
                    .foregroundStyle(p.text2)
                Spacer()
                Text(snapshot.battery?.chargeLimitText ?? "上限未知")
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.text3)
            }
            .padding(.top, 14)
            .padding(.bottom, 8)

            HStack(spacing: 8) {
                ForEach([80, 90, 100], id: \.self) { pct in
                    optionButton("\(pct)%", selected: isLimitSelected(pct)) {
                        _ = store.sendCharge(limitCommand(pct))
                    }
                    .accessibilityLabel("充电上限 \(pct)%")
                }
            }
            .padding(.bottom, 14)

            Text("充电电流")
                .font(.car(14, weight: .medium))
                .foregroundStyle(p.text2)
                .padding(.bottom, 8)

            HStack(spacing: 8) {
                optionButton("16A", selected: false) {
                    _ = store.sendCharge(.current16A)
                }
                .accessibilityLabel("充电电流 16A")
                optionButton("MAX", selected: false) {
                    _ = store.sendCharge(.currentMax)
                }
                .accessibilityLabel("充电电流最大")
            }
            .padding(.bottom, 14)

            Text("充电口盖")
                .font(.car(14, weight: .medium))
                .foregroundStyle(p.text2)
                .padding(.bottom, 8)

            HStack(spacing: 8) {
                optionButton("打开", selected: false) {
                    _ = store.sendCharge(.capOpen)
                }
                .accessibilityLabel("打开充电口盖")
                optionButton("关闭", selected: false) {
                    _ = store.sendCharge(.capClose)
                }
                .accessibilityLabel("关闭充电口盖")
            }
            .padding(.bottom, 14)

            Button {
                _ = store.sendCharge(charging == true ? .stop : .start)
            } label: {
                HStack(spacing: 8) {
                    if store.isCommandBusy {
                        ProgressView().controlSize(.small).tint(p.accentInk)
                        Text("指令执行中…")
                    } else {
                        Image(systemName: charging == true ? "stop.fill" : "bolt.fill")
                            .font(.system(size: 15, weight: .bold))
                        Text(charging == true ? "停止充电" : "开始充电")
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(CarPrimaryButtonStyle())
            .disabled(store.isCommandBusy)
            .opacity(store.isCommandBusy ? 0.7 : 1)

            Text(chargingNote)
                .font(.car(12))
                .foregroundStyle(p.text3)
                .frame(maxWidth: .infinity)
                .padding(.top, 10)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(p.surface)
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(p.hairline, lineWidth: 1))
        )
    }

    private var chargingNote: String {
        if charging == nil {
            return "充电状态未知，点按将按开始充电下发 · 当前：\(snapshot.chargingStateLabel)"
        }
        return "当前车辆状态：\(snapshot.chargingStateLabel)"
    }

    private func isLimitSelected(_ pct: Int) -> Bool {
        guard let limit = snapshot.battery?.chargeLimitPct, limit.isFinite else { return false }
        return abs(limit - Double(pct)) < 1
    }

    private func limitCommand(_ pct: Int) -> CarChargeCommand {
        switch pct {
        case 80: return .limit80
        case 100: return .limit100
        default: return .limit90
        }
    }

    /// 充电上限 / 电流 / 口盖共用的小选项按钮；只高亮车端快照确认过的选项。
    private func optionButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.car(13, weight: selected ? .bold : .semibold))
                .foregroundStyle(selected ? p.accentInk : p.text)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(selected ? p.accent : p.surface2)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(selected ? Color.clear : p.hairline, lineWidth: 1)
                )
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(store.isCommandBusy)
        .opacity(store.isCommandBusy ? 0.6 : 1)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
