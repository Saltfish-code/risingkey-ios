import SwiftUI

/// 充电模块：展示现有快照里的充电状态；预约充电与充电控制暂为本地界面演示。
/// 接口层目前没有充电启停、限值与预约充电指令，按钮不会向车辆下发任何请求。
struct ChargingSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    @State private var scheduleEnabled = false
    @State private var scheduleTime: Date = Calendar.current.date(bySettingHour: 23, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var chargeLimit: Double = 90
    @State private var didLoadLimit = false
    @State private var didEditLimit = false

    private var snapshot: CarSnapshot { store.snapshot }
    private var charging: Bool? { snapshot.charging }

    private var limitDraftBinding: Binding<Double> {
        Binding(
            get: { chargeLimit },
            set: { chargeLimit = $0; didEditLimit = true }
        )
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                CarSheetHeader(title: "充电", subtitle: statusSubtitle) { dismiss() }
                statusCard
                scheduleCard
                controlCard
                Text("预约充电与充电控制目前是界面演示：接口层尚未提供充电启停、充电限值与预约充电指令，这里的操作不会下发到车辆。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
            }
            .padding(18)
        }
        .onAppear {
            guard !didLoadLimit else { return }
            didLoadLimit = true
            if let limit = snapshot.battery?.chargeLimitPct {
                chargeLimit = min(100, max(50, limit))
            }
        }
        .onChange(of: snapshot.battery?.chargeLimitPct) { _, limit in
            guard !didEditLimit, let limit else { return }
            chargeLimit = min(100, max(50, limit))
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
                    Text("到设定时间后自动开始充电")
                        .font(.car(12))
                        .foregroundStyle(p.text3)
                }
                Spacer()
                Toggle("", isOn: $scheduleEnabled).labelsHidden().tint(p.mint)
            }
            if scheduleEnabled {
                Divider().overlay(p.hairline).padding(.vertical, 14)
                HStack {
                    Text("开始时间")
                        .font(.car(14, weight: .semibold))
                        .foregroundStyle(p.text2)
                    Spacer()
                    DatePicker("开始时间", selection: $scheduleTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .font(.car(15, weight: .semibold))
                        .foregroundStyle(p.text)
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                }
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
                Text("演示草稿")
                    .font(.car(10, weight: .semibold))
                    .foregroundStyle(p.text3)
                Spacer()
                Text(String(format: "%.0f%%", chargeLimit))
                    .font(.carNumber(16, weight: .bold))
                    .foregroundStyle(p.text)
            }
            .padding(.top, 14)
            .padding(.bottom, 10)

            Slider(value: limitDraftBinding, in: 50...100, step: 5)
                .tint(p.accent)
                .accessibilityLabel("充电上限")

            HStack {
                Text("50%")
                Spacer()
                Text("100%")
            }
            .font(.car(11, weight: .semibold))
            .foregroundStyle(p.text3)
            .padding(.top, 6)
            .padding(.bottom, 14)

            Button {
                store.showToast(charging == true ? "停止充电接口待接入，当前仅展示" : (charging == false ? "开始充电接口待接入，当前仅展示" : "充电控制接口待接入，当前仅展示"))
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: charging == true ? "stop.fill" : (charging == false ? "bolt.fill" : "questionmark.circle"))
                        .font(.system(size: 15, weight: .bold))
                    Text(charging == true ? "停止充电" : (charging == false ? "开始充电" : "充电控制"))
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(CarPrimaryButtonStyle())

            Text("当前车辆状态：\(snapshot.chargingStateLabel)")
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
}
