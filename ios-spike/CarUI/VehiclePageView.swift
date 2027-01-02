import SwiftUI

struct VehiclePageView: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p
    @Binding var segment: VehicleSegment
    let openSheet: (CarSheet) -> Void
    let openClimate: () -> Void
    @State private var selectedTrip: TripsPayload.Trip?
    @State private var syncing = false

    private var snapshot: CarSnapshot { store.snapshot }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 10)

            ScrollView(showsIndicators: false) {
                if segment == .status {
                    statusPage
                } else {
                    tripsPage
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .refreshable {
                await store.refreshAll()
                store.showToast(store.lastError ?? "已刷新")
            }
            .padding(.horizontal, 18)
        }
        .sheet(item: $selectedTrip) { trip in
            TripDetailSheet(trip: trip)
                .carSheetSurface()
                .environmentObject(store)
                .environment(\.carPalette, p)
                .preferredColorScheme(p.isDark ? .dark : .light)
                .presentationDetents([.medium, .large])
                .presentationBackground(p.sheet)
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("车辆").font(.car(23, weight: .heavy)).foregroundStyle(p.text)
            CarOnlineDot(online: snapshot.vehicle.online)
            Button {
                guard !syncing && !store.isLoadingSnapshot else { return }
                syncing = true
                Task {
                    await store.refreshAll()
                    syncing = false
                    let msg = store.lastError ?? (store.snapshot.vehicle.online == false ? "已刷新 · 车辆仍离线" : "已刷新")
                    store.showToast(msg)
                }
            } label: {
                if syncing || store.isLoadingSnapshot {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 34, height: 34)
                } else {
                    CarIcon("icon_refresh", size: 15)
                        .foregroundStyle(p.text2)
                        .frame(width: 34, height: 34)
                }
            }
            .buttonStyle(.plain)
            .disabled(syncing || store.isLoadingSnapshot)
            .accessibilityLabel(syncing || store.isLoadingSnapshot ? "同步中" : "同步车况")
            Spacer()
            CarSegmented(items: [("状态", VehicleSegment.status), ("行程", VehicleSegment.trips)], selection: $segment)
                .frame(width: 132)
        }
    }

    // MARK: - 状态页

    private var statusPage: some View {
        VStack(spacing: 10) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("车内温度")
                        .font(.car(10.5, weight: .medium))
                        .foregroundStyle(p.text2)
                    Text(cabinTempValueText)
                        .font(.carNumber(17, weight: .bold))
                        .foregroundStyle(p.text)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("上次更新")
                        .font(.car(10.5, weight: .medium))
                        .foregroundStyle(p.text2)
                    Text(syncTimeText)
                        .font(.carNumber(11.5, weight: .medium))
                        .foregroundStyle(p.text2)
                }
            }
            .padding(.horizontal, 4)

            topViewCard

            batteryCard

            healthCard

            detailRows
        }
        .padding(.bottom, 16)
    }

    private var cabinTempValueText: String {
        guard let c = snapshot.climate?.cabinC else { return "--°C" }
        return String(format: "%.0f°C", c)
    }

    private var syncTimeText: String {
        guard let date = snapshot.vehicle.lastSyncAt else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d HH:mm"
        return formatter.string(from: date)
    }

    private var topViewCard: some View {
        Button {
            openSheet(.tiresDoors)
        } label: {
            ZStack {
                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [p.isDark ? Color(hex: 0x9CC4FF).opacity(0.20) : p.accent.opacity(0.10), Color.clear],
                            center: .center,
                            startRadius: 8,
                            endRadius: 150
                        )
                    )
                    .frame(width: 300, height: 232)

                Image(p.isDark ? "R7TopDark" : "R7TopLight")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 238)
                    .shadow(color: p.isDark ? .black.opacity(0.35) : .black.opacity(0.12), radius: 14, y: 10)
                    .shadow(color: p.isDark ? Color(hex: 0x9CC4FF).opacity(0.30) : .clear, radius: 18)

                GeometryReader { geo in
                    let cx = geo.size.width / 2
                    let cy = geo.size.height / 2
                    tireLabel(.frontLeft)
                        .frame(width: 64, alignment: .trailing)
                        .position(x: cx - 104, y: cy - 71)
                    tireLabel(.frontRight)
                        .frame(width: 64, alignment: .leading)
                        .position(x: cx + 104, y: cy - 71)
                    tireLabel(.rearLeft)
                        .frame(width: 64, alignment: .trailing)
                        .position(x: cx - 104, y: cy + 66)
                    tireLabel(.rearRight)
                        .frame(width: 64, alignment: .leading)
                        .position(x: cx + 104, y: cy + 66)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 244)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("胎压与门窗")
    }

    private func tireLabel(_ corner: CarCorner) -> some View {
        let reading = snapshot.tires?[corner]
        let pressure = reading?.bar
        let abnormal = pressure.map { $0 < 2.0 || $0 > 2.9 } ?? false
        let color = abnormal ? p.amber : p.text
        return HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(pressure.map { String(format: "%.1f", $0) } ?? "--")
                .font(.carNumber(19, weight: .bold))
                .foregroundStyle(color)
            Text("bar")
                .font(.car(9.5, weight: .semibold))
                .foregroundStyle(abnormal ? p.amber : p.text2)
        }
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(corner.label)胎压 \(pressure.map { String(format: "%.1f bar", $0) } ?? "未知")")
    }

    private var batteryCard: some View {
        Button {
            openSheet(.charging)
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    HStack(spacing: 6) {
                        CarIcon(batteryStateIcon, size: 16)
                            .foregroundStyle(batteryStateColor)
                        Text(energyStateLine)
                            .font(.car(12, weight: .semibold))
                            .foregroundStyle(batteryStateColor)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(rangeNumberText)
                            .font(.carNumber(23, weight: .bold))
                            .foregroundStyle(p.text)
                        Text("km")
                            .font(.car(11, weight: .semibold))
                            .foregroundStyle(p.text2)
                    }
                    CarIcon("icon_chevron", size: 12)
                        .foregroundStyle(p.text3)
                }
                CarBatteryBar(soc: snapshot.battery?.soc, charging: snapshot.charging == true, height: 5)
                HStack {
                    Spacer()
                    Text(energyHintText)
                        .font(.car(11, weight: .bold))
                        .foregroundStyle(energyHintColor)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 11)
            .padding(.bottom, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(p.surface)
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(p.hairline, lineWidth: 1))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("充电状态、预约充电与充电控制")
    }

    private var batteryStateIcon: String {
        if snapshot.charging == true { return "icon_bolt" }
        if snapshot.charging == nil { return "icon_battery" }
        if snapshot.lowBattery { return "icon_battery" }
        return "icon_battery"
    }

    private var batteryStateColor: Color {
        if snapshot.charging == true { return p.mint }
        if snapshot.charging == nil { return p.text2 }
        if snapshot.lowBattery { return p.amber }
        return p.text2
    }

    private var energyStateLine: String {
        let soc = snapshot.battery?.soc.map { String(format: "%.0f%%", $0) } ?? "--"
        let soh = snapshot.battery?.sohPct.map { String(format: "%.0f%%", $0) } ?? "--"
        return "电量 \(soc) · 健康 \(soh)"
    }

    private var energyHintText: String {
        snapshot.charging == true ? "充电详情" : "预约充电 · 充电控制"
    }

    private var energyHintColor: Color {
        if snapshot.charging == true { return p.mint }
        if snapshot.lowBattery { return p.amber }
        return p.accent
    }

    private var rangeNumberText: String {
        guard let range = snapshot.battery?.rangeKm else { return "--" }
        return String(format: "%.0f", range)
    }

    private var healthCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                healthCell(icon: "icon_gauge", title: "总行驶里程", value: odometerValueText, detail: odometerDetailText, tint: p.accent, warn: false, charging: false)
                Rectangle().fill(p.hairline).frame(width: 1).padding(.vertical, 10)
                healthCell(icon: "icon_battery", title: "动力电池", value: hvTitle, detail: hvDetail, tint: snapshot.charging == true ? p.mint : p.accent, warn: snapshot.lowBattery && snapshot.charging != true, charging: snapshot.charging == true)
            }
            Rectangle().fill(p.hairline).frame(height: 1).padding(.horizontal, 10)
            HStack(spacing: 0) {
                healthCell(icon: "icon_battery_12v", title: "12V 蓄电池", value: voltageTitle, detail: voltageDetail, tint: p.accent, warn: (snapshot.telemetry?.voltage12v ?? 99) < 12.0, charging: false)
                Rectangle().fill(p.hairline).frame(width: 1).padding(.vertical, 10)
                healthCell(icon: "icon_tire", title: "胎压监测", value: tireTitle, detail: tireDetail, tint: p.accent, warn: tireWarning, charging: false)
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(p.surface)
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.hairline, lineWidth: 1))
        )
    }

    private var odometerValueText: String {
        guard let km = snapshot.telemetry?.odometerKm else { return "--" }
        return String(format: "%.0f", km)
    }

    private var odometerDetailText: String {
        "km"
    }

    private var hvTitle: String {
        if snapshot.charging == true { return "充电中" }
        if snapshot.charging == nil { return "充电状态未知" }
        if snapshot.lowBattery { return "电量偏低" }
        return "正常"
    }

    private var hvDetail: String {
        if let soh = snapshot.battery?.sohPct { return String(format: "健康 %.0f%%", soh) }
        return "健康 --"
    }

    private var voltageTitle: String {
        guard let v = snapshot.telemetry?.voltage12v else { return "未知" }
        return String(format: "%.1f V", v)
    }

    private var voltageDetail: String { "电压" }

    private var tireWarning: Bool {
        guard let tires = snapshot.tires else { return false }
        let values = [tires.fl?.bar, tires.fr?.bar, tires.rl?.bar, tires.rr?.bar].compactMap { $0 }
        return values.contains { $0 < 2.0 || $0 > 2.9 }
    }

    private var lowTireCorner: CarCorner? {
        guard let tires = snapshot.tires else { return nil }
        return CarCorner.allCases.first { corner in
            guard let bar = tires[corner]?.bar else { return false }
            return bar < 2.0
        }
    }

    private var tireTitle: String {
        guard let corner = lowTireCorner, let bar = snapshot.tires?[corner]?.bar else {
            return snapshot.tires == nil ? "未知" : "正常"
        }
        return "\(corner.label)偏低"
    }

    private var tireDetail: String {
        if let corner = lowTireCorner, let bar = snapshot.tires?[corner]?.bar {
            return String(format: "%.1f bar", bar)
        }
        if let tires = snapshot.tires {
            let values = [tires.fl?.bar, tires.fr?.bar, tires.rl?.bar, tires.rr?.bar].compactMap { $0 }
            if let minV = values.min(), let maxV = values.max() {
                if minV == maxV { return String(format: "%.1f bar", minV) }
                return String(format: "%.1f–%.1f bar", minV, maxV)
            }
        }
        return "四轮压力"
    }

    private func healthCell(icon: String, title: String, value: String, detail: String, tint: Color, warn: Bool, charging: Bool) -> some View {
        let iconColor = warn ? p.amber : (charging ? p.mint : tint)
        let iconBg = warn ? p.amberSoft : (charging ? p.mintSoft : p.accentSoft)
        let valueColor = warn ? p.amber : (charging ? p.mint : p.text)
        return HStack(spacing: 9) {
            ZStack {
                Circle().fill(iconBg)
                CarIcon(icon, size: 16)
                    .foregroundStyle(iconColor)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.car(10, weight: .medium))
                    .foregroundStyle(p.text2)
                    .lineLimit(1)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(value)
                        .font(.car(14, weight: .bold))
                        .foregroundStyle(valueColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(detail)
                        .font(.car(10, weight: .semibold))
                        .foregroundStyle(warn ? p.amber.opacity(0.9) : p.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var detailRows: some View {
        VStack(spacing: 0) {
            detailRow(icon: "icon_lock", title: "门窗与后备箱", value: doorsSummary) { openSheet(.tiresDoors) }
            Rectangle().fill(p.hairline).frame(height: 1).padding(.leading, 40)
            detailRow(icon: "icon_fan", title: "空调", value: acSummary) { openClimate() }
            Rectangle().fill(p.hairline).frame(height: 1).padding(.leading, 40)
            detailRow(icon: "icon_pin", title: "停放位置", value: parkingSummary) { openSheet(.parking) }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 2)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(p.surface)
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(p.hairline, lineWidth: 1))
        )
    }

    private var doorsSummary: String {
        let windows = snapshot.security?.anyWindowOpen == true ? "车窗未关" : "车窗已关"
        let trunk = snapshot.security?.trunkOpen == true ? "后备箱已开" : ""
        return trunk.isEmpty ? windows : trunk
    }

    private var acSummary: String {
        guard let climate = snapshot.climate else { return "未知" }
        return climate.power == true ? String(format: "空调已开 · %.1f°C", climate.targetC ?? 22) : "空调已关"
    }

    private var parkingSummary: String {
        snapshot.location?.displayPlaceLine ?? "未知"
    }

    private func detailRow(icon: String, title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                CarIcon(icon, size: 17)
                    .foregroundStyle(p.text2)
                    .frame(width: 26, height: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.car(10, weight: .medium))
                        .foregroundStyle(p.text2)
                    Text(value)
                        .font(.car(12.5, weight: .semibold))
                        .foregroundStyle(p.text)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                CarIcon("icon_chevron", size: 12)
                    .foregroundStyle(p.text3)
            }
            .padding(.horizontal, 4)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 行程页

    private var tripsPage: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                periodChip(.today)
                periodChip(.week)
                Spacer()
                Text(store.snapshot.vehicle.online == false ? "车辆离线，显示缓存" : "本地统计")
                    .font(.car(11, weight: .medium))
                    .foregroundStyle(p.text3)
            }

            tripSummaryCard
            weekChartCard
            recentTripsCard
        }
        .padding(.bottom, 16)
    }

    private func periodChip(_ period: TripPeriod) -> some View {
        Button {
            Task { await store.selectTripPeriod(period) }
        } label: {
            Text(period.label)
                .font(.car(13, weight: .semibold))
                .foregroundStyle(store.tripPeriod == period ? p.accentInk : p.text2)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(store.tripPeriod == period ? p.accent : p.surface2))
        }
        .buttonStyle(.plain)
    }

    private var tripSummaryCard: some View {
        let summary = store.trips.summary
        return HStack(spacing: 0) {
            summaryCell(title: "里程", value: String(format: "%.1f", summary.distanceKm), unit: "km")
            summaryCell(title: "行程", value: "\(summary.tripCount)", unit: "次")
            summaryCell(title: "耗电", value: String(format: "%.1f", summary.energyKwh), unit: "kWh")
            summaryCell(title: "电耗", value: String(format: "%.1f", summary.consumptionKwhPer100Km), unit: "kWh/100km")
        }
        .carCard(padding: 14, radius: 20)
    }

    private func summaryCell(title: String, value: String, unit: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.carNumber(19, weight: .bold)).foregroundStyle(p.text).lineLimit(1).minimumScaleFactor(0.7)
            Text(unit).font(.car(10, weight: .medium)).foregroundStyle(p.text3)
            Text(title).font(.car(11, weight: .semibold)).foregroundStyle(p.text2)
        }
        .frame(maxWidth: .infinity)
    }

    private var weekChartCard: some View {
        let buckets = store.trips.weekBuckets
        let maxValue = max(buckets.map { $0.distanceKm }.max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 12) {
            Text("近 7 天").font(.car(14, weight: .bold)).foregroundStyle(p.text)
            if buckets.isEmpty {
                Text("暂无行程数据").font(.car(13)).foregroundStyle(p.text3).frame(maxWidth: .infinity, minHeight: 90)
            } else {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(buckets) { bucket in
                        VStack(spacing: 6) {
                            Text(bucket.distanceKm > 0 ? String(format: "%.0f", bucket.distanceKm) : "")
                                .font(.car(9, weight: .semibold))
                                .foregroundStyle(p.text3)
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(bucket.distanceKm > 0 ? p.accent.opacity(bucket.label == "今" ? 1 : 0.55) : p.surface2)
                                .frame(height: max(6, 82 * CGFloat(bucket.distanceKm / maxValue)))
                            Text(bucket.label).font(.car(11, weight: .semibold)).foregroundStyle(bucket.label == "今" ? p.accent : p.text2)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .carCard(padding: 14, radius: 20)
    }

    private var recentTripsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("最近行程").font(.car(14, weight: .bold)).foregroundStyle(p.text).padding(.bottom, 4)
            if store.trips.trips.isEmpty {
                VStack(spacing: 8) {
                    CarIconBox("icon_car_side", width: 34, height: 24).foregroundStyle(p.text3)
                    Text("暂无行程记录").font(.car(13, weight: .semibold)).foregroundStyle(p.text2)
                    Text("行程数据需要本地采样或后续接入官方行程接口。")
                        .font(.car(11)).foregroundStyle(p.text3).multilineTextAlignment(.center)
                    Button("刷新行程") {
                        Task { await store.refreshTrips() }
                    }
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.accent)
                    .frame(minHeight: 36)
                    .padding(.horizontal, 16)
                    .background(Capsule().fill(p.surface2))
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, minHeight: 100)
            } else {
                ForEach(store.trips.trips) { trip in
                    Button {
                        selectedTrip = trip
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(trip.dateLabel) · \(trip.timeRangeText)")
                                    .font(.car(11, weight: .medium)).foregroundStyle(p.text3)
                                Text("\(trip.fromLabel) → \(trip.toLabel)")
                                    .font(.car(14, weight: .semibold)).foregroundStyle(p.text)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 3) {
                                Text(String(format: "%.1f km", trip.distanceKm))
                                    .font(.carNumber(15, weight: .bold)).foregroundStyle(p.text)
                                Text("\(trip.durationMin) 分钟" + (trip.consumptionKwhPer100Km.map { String(format: " · %.1f kWh/100km", $0) } ?? ""))
                                    .font(.car(10, weight: .medium)).foregroundStyle(p.text3)
                            }
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if trip.id != store.trips.trips.last?.id {
                        Divider().overlay(p.hairline)
                    }
                }
            }
        }
        .carCard(padding: 14, radius: 20)
    }
}

// MARK: - 分段控件

struct CarSegmented<Value: Hashable>: View {
    let items: [(String, Value)]
    @Binding var selection: Value
    @Environment(\.carPalette) private var p

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items, id: \.1) { item in
                Button {
                    selection = item.1
                } label: {
                    Text(item.0)
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(selection == item.1 ? p.text : p.text2)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(selection == item.1 ? p.segActiveBg : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.segBg))
    }
}

// MARK: - 行程详情

struct TripDetailSheet: View {
    let trip: TripsPayload.Trip
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if store.service.isMock {
                    CarPreviewStrip(isMock: true)
                }
                CarSheetHeader(title: "行程详情", subtitle: "\(trip.dateLabel) · \(trip.timeRangeText)") { dismiss() }

                HStack(spacing: 8) {
                    CarIcon("icon_pin", size: 18).foregroundStyle(p.accent)
                    Text("\(trip.fromLabel) → \(trip.toLabel)").font(.car(16, weight: .bold)).foregroundStyle(p.text)
                }

                HStack(spacing: 10) {
                    metric("里程", String(format: "%.1f km", trip.distanceKm))
                    metric("时长", "\(trip.durationMin) 分钟")
                    metric("耗电", String(format: "%.1f kWh", trip.energyKwh ?? 0))
                }

                VStack(spacing: 0) {
                    row("平均速度", trip.avgSpeedKmh.map { String(format: "%.1f km/h", $0) } ?? "--")
                    Divider().overlay(p.hairline)
                    row("最高速度", trip.maxSpeedKmh.map { String(format: "%.0f km/h", $0) } ?? "--")
                    Divider().overlay(p.hairline)
                    row("出发 / 到达电量", "\(trip.startSocPct.map { String(format: "%.0f%%", $0) } ?? "--") → \(trip.endSocPct.map { String(format: "%.0f%%", $0) } ?? "--")")
                    Divider().overlay(p.hairline)
                    row("表显续航变化", trip.rangeDeltaKm.map { String(format: "%.0f km", $0) } ?? "--")
                    Divider().overlay(p.hairline)
                    row("动能回收", trip.regenKwh.map { String(format: "%.1f kWh", $0) } ?? "--")
                }
                .carCard(padding: 4, radius: 18)

                if let samples = trip.speedSamplesKmh, !samples.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("车速采样").font(.car(13, weight: .bold)).foregroundStyle(p.text)
                        speedChart(samples)
                    }
                    .carCard(padding: 14, radius: 18)
                }
            }
            .padding(18)
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.carNumber(15, weight: .bold)).foregroundStyle(p.text).lineLimit(1).minimumScaleFactor(0.7)
            Text(title).font(.car(11, weight: .medium)).foregroundStyle(p.text3)
        }
        .frame(maxWidth: .infinity)
        .carCard(padding: 10, radius: 16)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.car(13, weight: .medium)).foregroundStyle(p.text2)
            Spacer()
            Text(value).font(.car(13, weight: .semibold)).foregroundStyle(p.text)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 42)
    }

    private func speedChart(_ samples: [Double]) -> some View {
        let maxValue = max(samples.max() ?? 1, 1)
        return HStack(alignment: .bottom, spacing: 6) {
            ForEach(Array(samples.enumerated()), id: \.offset) { _, value in
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(p.accent.opacity(0.75))
                    .frame(maxWidth: .infinity)
                    .frame(height: max(4, 68 * CGFloat(value / maxValue)))
            }
        }
        .frame(height: 70, alignment: .bottom)
    }
}
